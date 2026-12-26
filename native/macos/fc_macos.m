#import "fc_macos_internal.h"

#include <crt_externs.h>
#include <dlfcn.h>
#include <mach-o/dyld.h>
#include <mach-o/loader.h>
#include <math.h>
#include <stdatomic.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef int (*FcDartEntry)(int, char **, char **);

static _Atomic(FcEventCallback) gEventCallback = NULL;
static _Atomic(uint64_t) gNextWindowId = 1;
static NSMutableDictionary<NSNumber *, id> *gWindows = nil;
static id gAppDelegate = nil;

#pragma mark - Shared Core Utilities

void fc_emit(FcEvent *event) {
  FcEventCallback callback = atomic_load(&gEventCallback);
  if (callback == NULL) return;
  FcEvent *copy = malloc(sizeof(FcEvent));
  if (copy == NULL) abort();
  *copy = *event;
  callback(copy);
}

void fc_emit_simple(uint64_t window, int32_t type, double x, double y,
                    double dx, double dy) {
  FcEvent event;
  memset(&event, 0, sizeof(event));
  event.window = window;
  event.type = type;
  event.x = x;
  event.y = y;
  event.delta_x = dx;
  event.delta_y = dy;
  fc_emit(&event);
}

void fc_emit_pv_event(uint64_t window, uint64_t view_id, NSString *kind,
                      NSString *payload) {
  FcEvent ev;
  memset(&ev, 0, sizeof(ev));
  ev.window = window;
  ev.type = FC_EVENT_PLATFORM_VIEW_EVENT;
  ev.flags = (int32_t)view_id;
  NSString *combined =
      [NSString stringWithFormat:@"%@\t%@", kind != nil ? kind : @"",
                                 payload != nil ? payload : @""];
  ev.text = strdup(combined.UTF8String);
  fc_emit(&ev);
}

void fc_emit_pv_focus(uint64_t window, uint64_t view_id, BOOL focused) {
  FcEvent ev;
  memset(&ev, 0, sizeof(ev));
  ev.window = window;
  ev.type = FC_EVENT_PLATFORM_VIEW_FOCUS;
  ev.flags = (int32_t)view_id;
  ev.range_start = focused ? 1 : 0;
  fc_emit(&ev);
}

void fc_set_event_callback(FcEventCallback callback) {
  atomic_store(&gEventCallback, callback);
}

void fc_on_main_sync(dispatch_block_t block) {
  if (pthread_main_np()) {
    block();
  } else {
    dispatch_sync(dispatch_get_main_queue(), block);
  }
}

uint32_t fc_modifiers(NSEventModifierFlags flags) {
  uint32_t result = 0;
  if (flags & NSEventModifierFlagShift) result |= FC_MODIFIER_SHIFT;
  if (flags & NSEventModifierFlagControl) result |= FC_MODIFIER_CONTROL;
  if (flags & NSEventModifierFlagOption) result |= FC_MODIFIER_ALT;
  if (flags & NSEventModifierFlagCommand) result |= FC_MODIFIER_META;
  return result;
}

FCWindowHost *fc_lookup_host(uint64_t window_id) {
  return (FCWindowHost *)gWindows[@(window_id)];
}

NSColor *fc_color_from_argb(uint32_t argb) {
  CGFloat a = ((argb >> 24) & 0xFF) / 255.0;
  CGFloat r = ((argb >> 16) & 0xFF) / 255.0;
  CGFloat g = ((argb >> 8) & 0xFF) / 255.0;
  CGFloat b = (argb & 0xFF) / 255.0;
  return [NSColor colorWithSRGBRed:r green:g blue:b alpha:a];
}

NSDictionary *fc_parse_json_dict(const char *json) {
  if (json == NULL || json[0] == '\0') return @{};
  NSData *data = [NSData dataWithBytes:json length:strlen(json)];
  id parsed = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
  return [parsed isKindOfClass:[NSDictionary class]] ? (NSDictionary *)parsed
                                                     : @{};
}

#pragma mark - App Menu & Root Container

@interface FCRootView : NSView
@property(nonatomic, weak) NSView *backdropView;
@property(nonatomic, weak) NSView *metalView;
@property(nonatomic, weak) NSView *platformHostView;
@property(nonatomic, weak) NSView *overlayView;
- (void)layoutContent;
@end

@interface FCAppDelegate : NSObject <NSApplicationDelegate>
@end

static NSMenu *fc_build_main_menu(void) {
  NSMenu *mainMenu = [[NSMenu alloc] initWithTitle:@"Main Menu"];

  NSMenuItem *appItem = [[NSMenuItem alloc] initWithTitle:@"Flutter Core Workbench"
                                                    action:nil
                                             keyEquivalent:@""];
  [mainMenu addItem:appItem];
  NSMenu *appMenu = [[NSMenu alloc] initWithTitle:@"Flutter Core Workbench"];
  [appMenu addItemWithTitle:@"About Flutter Core Workbench"
                     action:@selector(orderFrontStandardAboutPanel:)
              keyEquivalent:@""];
  [appMenu addItem:[NSMenuItem separatorItem]];
  [appMenu addItemWithTitle:@"Hide Flutter Core Workbench"
                     action:@selector(hide:)
              keyEquivalent:@"h"];
  NSMenuItem *hideOthers = [appMenu
      addItemWithTitle:@"Hide Others"
                action:@selector(hideOtherApplications:)
         keyEquivalent:@"h"];
  hideOthers.keyEquivalentModifierMask =
      NSEventModifierFlagCommand | NSEventModifierFlagOption;
  [appMenu addItemWithTitle:@"Show All"
                     action:@selector(unhideAllApplications:)
              keyEquivalent:@""];
  [appMenu addItem:[NSMenuItem separatorItem]];
  [appMenu addItemWithTitle:@"Quit Flutter Core Workbench"
                     action:@selector(terminate:)
              keyEquivalent:@"q"];
  appItem.submenu = appMenu;

  NSMenuItem *editItem = [[NSMenuItem alloc] initWithTitle:@"Edit"
                                                    action:nil
                                             keyEquivalent:@""];
  [mainMenu addItem:editItem];
  NSMenu *editMenu = [[NSMenu alloc] initWithTitle:@"Edit"];
  [editMenu addItemWithTitle:@"Undo" action:@selector(undo:) keyEquivalent:@"z"];
  NSMenuItem *redo = [editMenu addItemWithTitle:@"Redo"
                                         action:@selector(redo:)
                                  keyEquivalent:@"z"];
  redo.keyEquivalentModifierMask =
      NSEventModifierFlagCommand | NSEventModifierFlagShift;
  [editMenu addItem:[NSMenuItem separatorItem]];
  [editMenu addItemWithTitle:@"Cut" action:@selector(cut:) keyEquivalent:@"x"];
  [editMenu addItemWithTitle:@"Copy" action:@selector(copy:) keyEquivalent:@"c"];
  [editMenu addItemWithTitle:@"Paste" action:@selector(paste:) keyEquivalent:@"v"];
  [editMenu addItemWithTitle:@"Select All"
                      action:@selector(selectAll:)
               keyEquivalent:@"a"];
  editItem.submenu = editMenu;

  NSMenuItem *windowItem = [[NSMenuItem alloc] initWithTitle:@"Window"
                                                      action:nil
                                               keyEquivalent:@""];
  [mainMenu addItem:windowItem];
  NSMenu *windowMenu = [[NSMenu alloc] initWithTitle:@"Window"];
  [windowMenu addItemWithTitle:@"Minimize"
                        action:@selector(performMiniaturize:)
                 keyEquivalent:@"m"];
  [windowMenu addItemWithTitle:@"Zoom"
                        action:@selector(performZoom:)
                 keyEquivalent:@""];
  [windowMenu addItem:[NSMenuItem separatorItem]];
  [windowMenu addItemWithTitle:@"Close"
                        action:@selector(performClose:)
                 keyEquivalent:@"w"];
  windowItem.submenu = windowMenu;
  [NSApp setWindowsMenu:windowMenu];

  return mainMenu;
}

@implementation FCAppDelegate

- (BOOL)applicationShouldTerminateAfterLastWindowClosed:
    (NSApplication *)sender {
  return YES;
}

- (void)applicationDidFinishLaunching:(NSNotification *)notification {
  const char *appName = getenv("FC_APP_NAME");
  if (appName == NULL || appName[0] == '\0') {
    appName = "Flutter Core Workbench";
  }
  [NSProcessInfo processInfo].processName =
      [NSString stringWithUTF8String:appName];
  if ([NSApp mainMenu] == nil) {
    [NSApp setMainMenu:fc_build_main_menu()];
  }
  [NSApp activateIgnoringOtherApps:YES];
}

@end

@implementation FCRootView

- (BOOL)isFlipped {
  return YES;
}

- (void)layoutContent {
  if (self.window == nil) return;
  const CGFloat inset =
      fmax(0, self.bounds.size.height -
                  self.window.contentLayoutRect.size.height);
  if (self.backdropView != nil) self.backdropView.frame = self.bounds;
  if (self.metalView != nil) {
    NSRect contentRect =
        NSMakeRect(0, inset, self.bounds.size.width,
                   fmax(0, self.bounds.size.height - inset));
    self.metalView.frame = contentRect;
    if (self.platformHostView != nil) {
      self.platformHostView.frame = contentRect;
    }
    if (self.overlayView != nil) {
      self.overlayView.frame = contentRect;
    }
  }
}

- (void)setFrameSize:(NSSize)newSize {
  [super setFrameSize:newSize];
  [self layoutContent];
}

- (void)viewDidMoveToWindow {
  [super viewDidMoveToWindow];
  [self layoutContent];
}

- (void)layout {
  [super layout];
  [self layoutContent];
}

@end

#pragma mark - Layer 0 Metal Canvas & NSTextInputClient (IME)

@interface FCView : NSView <NSTextInputClient>
@property(nonatomic, assign) uint64_t coreWindowId;
@property(nonatomic, strong) CAMetalLayer *metalLayer;
@property(nonatomic, strong) NSTrackingArea *trackingArea;
@property(nonatomic, assign) BOOL imeActive;
@property(nonatomic, assign) BOOL imeHandledKey;
@property(nonatomic, strong) NSMutableString *imeText;
@property(nonatomic, assign) NSRange imeSelectedRange;
@property(nonatomic, assign) NSRange imeMarkedRange;
@property(nonatomic, assign) NSRect imeCaretRect;
- (instancetype)initWithFrame:(NSRect)frame windowId:(uint64_t)windowId;
- (void)sendKeyEvent:(NSEvent *)event down:(BOOL)down;
- (void)renderNow;
- (void)updateDrawableSize;
@end

static void fc_notify_viewport(FCView *view) {
  if (view.window == nil) return;
  fc_emit_simple(view.coreWindowId, FC_EVENT_RESIZE, view.bounds.size.width,
                 view.bounds.size.height, 0, 0);
}

static void fc_notify_backing(FCView *view) {
  if (view.window == nil) return;
  fc_emit_simple(view.coreWindowId, FC_EVENT_DPR,
                 view.window.backingScaleFactor, 0, 0, 0);
}

static NSRange fc_clamp_range(NSRange range, NSUInteger length) {
  if (range.location == NSNotFound) return NSMakeRange(NSNotFound, 0);
  NSUInteger start = range.location > length ? length : range.location;
  NSUInteger maxLen = length - start;
  NSUInteger len = range.length > maxLen ? maxLen : range.length;
  return NSMakeRange(start, len);
}

@implementation FCView

- (BOOL)isFlipped {
  return YES;
}

- (BOOL)acceptsFirstResponder {
  return YES;
}

- (BOOL)acceptsFirstMouse:(NSEvent *)event {
  return YES;
}

- (CALayer *)makeBackingLayer {
  return [CAMetalLayer layer];
}

- (instancetype)initWithFrame:(NSRect)frame windowId:(uint64_t)windowId {
  self = [super initWithFrame:frame];
  if (self != nil) {
    self.wantsLayer = YES;
    self.layerContentsRedrawPolicy = NSViewLayerContentsRedrawOnSetNeedsDisplay;
    self.coreWindowId = windowId;
    self.metalLayer = (CAMetalLayer *)self.layer;
    self.metalLayer.device = MTLCreateSystemDefaultDevice();
    self.metalLayer.pixelFormat = MTLPixelFormatBGRA8Unorm;
    self.metalLayer.framebufferOnly = YES;
    self.metalLayer.opaque = NO;
    self.imeActive = NO;
    self.imeHandledKey = NO;
    self.imeText = [[NSMutableString alloc] init];
    self.imeSelectedRange = NSMakeRange(0, 0);
    self.imeMarkedRange = NSMakeRange(NSNotFound, 0);
    self.imeCaretRect = NSMakeRect(0, 0, 1, 18);
    self.trackingArea = [[NSTrackingArea alloc]
        initWithRect:NSZeroRect
             options:(NSTrackingMouseEnteredAndExited |
                      NSTrackingMouseMoved | NSTrackingActiveInKeyWindow |
                      NSTrackingInVisibleRect)
               owner:self
            userInfo:nil];
    [self addTrackingArea:self.trackingArea];
  }
  return self;
}

- (void)viewDidMoveToWindow {
  [super viewDidMoveToWindow];
  if (self.window != nil) {
    self.window.acceptsMouseMovedEvents = YES;
    [self updateDrawableSize];
    [self.window makeFirstResponder:self];
  }
}

- (void)viewDidChangeBackingProperties {
  [super viewDidChangeBackingProperties];
  [self updateDrawableSize];
  fc_notify_backing(self);
}

- (void)setFrameSize:(NSSize)newSize {
  [super setFrameSize:newSize];
  [self updateDrawableSize];
  fc_notify_viewport(self);
}

- (void)updateDrawableSize {
  if (self.metalLayer == nil) return;
  CGFloat scale = self.window != nil ? self.window.backingScaleFactor
                                     : NSScreen.mainScreen.backingScaleFactor;
  if (scale <= 0) scale = 1;
  self.metalLayer.contentsScale = scale;
  self.metalLayer.drawableSize = CGSizeMake(
      round(self.bounds.size.width * scale),
      round(self.bounds.size.height * scale));
}

- (void)sendKeyEvent:(NSEvent *)event down:(BOOL)down {
  FcEvent fcEvent;
  memset(&fcEvent, 0, sizeof(fcEvent));
  fcEvent.window = self.coreWindowId;
  fcEvent.type = down ? FC_EVENT_KEY_DOWN : FC_EVENT_KEY_UP;
  fcEvent.modifiers = fc_modifiers(event.modifierFlags);
  fcEvent.key_code = event.keyCode;
  NSString *characters = event.charactersIgnoringModifiers;
  if (characters.length > 0) {
    fcEvent.character = [characters characterAtIndex:0];
  }
  fcEvent.is_repeat = event.isARepeat ? 1 : 0;
  fc_emit(&fcEvent);
}

- (void)emitTextInputOp:(int32_t)op
                   text:(NSString *)text
       replacementRange:(NSRange)replacement
          selectedRange:(NSRange)sel {
  FcEvent fcEvent;
  memset(&fcEvent, 0, sizeof(fcEvent));
  fcEvent.window = self.coreWindowId;
  fcEvent.type = FC_EVENT_TEXT_INPUT;
  fcEvent.flags = op;
  fcEvent.range_start =
      replacement.location == NSNotFound ? -1 : (int32_t)replacement.location;
  fcEvent.range_length =
      replacement.location == NSNotFound ? 0 : (int32_t)replacement.length;
  fcEvent.sel_start = sel.location == NSNotFound ? -1 : (int32_t)sel.location;
  fcEvent.sel_length = sel.location == NSNotFound ? 0 : (int32_t)sel.length;
  if (text != nil) {
    fcEvent.text = strdup(text.UTF8String);
  }
  fc_emit(&fcEvent);
}

- (void)applyLocalReplacement:(NSString *)plain
             replacementRange:(NSRange)replacement
                         mark:(BOOL)mark
              markedSelection:(NSRange)markedSel {
  NSUInteger curLen = self.imeText.length;
  NSRange target;
  if (replacement.location != NSNotFound) {
    target = fc_clamp_range(replacement, curLen);
  } else if (self.imeMarkedRange.location != NSNotFound) {
    target = fc_clamp_range(self.imeMarkedRange, curLen);
  } else {
    target = fc_clamp_range(self.imeSelectedRange, curLen);
  }
  [self.imeText replaceCharactersInRange:target withString:plain];
  NSUInteger start = target.location;
  if (mark) {
    if (plain.length == 0) {
      self.imeMarkedRange = NSMakeRange(NSNotFound, 0);
      self.imeSelectedRange = NSMakeRange(start, 0);
    } else {
      self.imeMarkedRange = NSMakeRange(start, plain.length);
      NSUInteger relStart =
          markedSel.location == NSNotFound
              ? plain.length
              : (markedSel.location > plain.length ? plain.length
                                                   : markedSel.location);
      NSUInteger relLen = markedSel.length > (plain.length - relStart)
                              ? (plain.length - relStart)
                              : markedSel.length;
      self.imeSelectedRange = NSMakeRange(start + relStart, relLen);
    }
  } else {
    self.imeMarkedRange = NSMakeRange(NSNotFound, 0);
    self.imeSelectedRange = NSMakeRange(start + plain.length, 0);
  }
}

- (void)keyDown:(NSEvent *)event {
  if (self.imeActive) {
    self.imeHandledKey = NO;
    [self interpretKeyEvents:@[ event ]];
    if (self.imeHandledKey) return;
  }
  [self sendKeyEvent:event down:YES];
}

- (void)keyUp:(NSEvent *)event {
  [self sendKeyEvent:event down:NO];
}

- (void)cut:(id)sender {
  if (!self.imeActive) return;
  [self emitTextInputOp:FC_TEXT_OP_COMMAND
                   text:@"cut"
       replacementRange:NSMakeRange(NSNotFound, 0)
          selectedRange:NSMakeRange(NSNotFound, 0)];
}

- (void)copy:(id)sender {
  if (!self.imeActive) return;
  [self emitTextInputOp:FC_TEXT_OP_COMMAND
                   text:@"copy"
       replacementRange:NSMakeRange(NSNotFound, 0)
          selectedRange:NSMakeRange(NSNotFound, 0)];
}

- (void)paste:(id)sender {
  if (!self.imeActive) return;
  [self emitTextInputOp:FC_TEXT_OP_COMMAND
                   text:@"paste"
       replacementRange:NSMakeRange(NSNotFound, 0)
          selectedRange:NSMakeRange(NSNotFound, 0)];
}

- (void)selectAll:(id)sender {
  if (!self.imeActive) return;
  [self emitTextInputOp:FC_TEXT_OP_COMMAND
                   text:@"selectAll"
       replacementRange:NSMakeRange(NSNotFound, 0)
          selectedRange:NSMakeRange(NSNotFound, 0)];
}

#pragma mark - NSTextInputClient

- (void)insertText:(id)string replacementRange:(NSRange)replacementRange {
  NSString *plain = [string isKindOfClass:[NSAttributedString class]]
                        ? [(NSAttributedString *)string string]
                        : (NSString *)string;
  if (plain == nil) plain = @"";
  [self applyLocalReplacement:plain
             replacementRange:replacementRange
                         mark:NO
              markedSelection:NSMakeRange(0, 0)];
  [self emitTextInputOp:FC_TEXT_OP_INSERT
                   text:plain
       replacementRange:replacementRange
          selectedRange:NSMakeRange(NSNotFound, 0)];
  self.imeHandledKey = YES;
}

- (void)setMarkedText:(id)string
        selectedRange:(NSRange)selectedRange
     replacementRange:(NSRange)replacementRange {
  NSString *plain = [string isKindOfClass:[NSAttributedString class]]
                        ? [(NSAttributedString *)string string]
                        : (NSString *)string;
  if (plain == nil) plain = @"";
  [self applyLocalReplacement:plain
             replacementRange:replacementRange
                         mark:YES
              markedSelection:selectedRange];
  [self emitTextInputOp:FC_TEXT_OP_SET_MARKED
                   text:plain
       replacementRange:replacementRange
          selectedRange:selectedRange];
  self.imeHandledKey = YES;
}

- (void)unmarkText {
  self.imeMarkedRange = NSMakeRange(NSNotFound, 0);
  [self emitTextInputOp:FC_TEXT_OP_UNMARK
                   text:nil
       replacementRange:NSMakeRange(NSNotFound, 0)
          selectedRange:NSMakeRange(NSNotFound, 0)];
  self.imeHandledKey = YES;
}

- (NSRange)selectedRange {
  return fc_clamp_range(self.imeSelectedRange, self.imeText.length);
}

- (NSRange)markedRange {
  if (self.imeMarkedRange.location == NSNotFound) {
    return NSMakeRange(NSNotFound, 0);
  }
  return fc_clamp_range(self.imeMarkedRange, self.imeText.length);
}

- (BOOL)hasMarkedText {
  return self.imeMarkedRange.location != NSNotFound &&
         self.imeMarkedRange.length > 0;
}

- (nullable NSAttributedString *)
    attributedSubstringForProposedRange:(NSRange)range
                            actualRange:(nullable NSRangePointer)actualRange {
  NSRange clamped = fc_clamp_range(range, self.imeText.length);
  if (clamped.location == NSNotFound) return nil;
  if (actualRange != NULL) *actualRange = clamped;
  NSString *sub = [self.imeText substringWithRange:clamped];
  return [[NSAttributedString alloc] initWithString:sub];
}

- (NSArray<NSAttributedStringKey> *)validAttributesForMarkedText {
  return @[
    NSUnderlineStyleAttributeName,
    NSUnderlineColorAttributeName,
    NSMarkedClauseSegmentAttributeName,
  ];
}

- (NSRect)firstRectForCharacterRange:(NSRange)range
                         actualRange:(nullable NSRangePointer)actualRange {
  if (actualRange != NULL) *actualRange = range;
  NSRect local = self.imeCaretRect;
  if (local.size.height <= 0) {
    local = NSMakeRect(100, 100, 1, 18);
  }
  if (self.window == nil) return local;
  NSRect winRect = [self convertRect:local toView:nil];
  return [self.window convertRectToScreen:winRect];
}

- (NSUInteger)characterIndexForPoint:(NSPoint)point {
  return self.imeSelectedRange.location;
}

- (void)doCommandBySelector:(SEL)selector {
  NSString *cmd = nil;
  if (selector == @selector(deleteBackward:) ||
      selector == @selector(deleteBackwardByDecomposingPreviousCharacter:)) {
    cmd = @"deleteBackward";
  } else if (selector == @selector(deleteForward:)) {
    cmd = @"deleteForward";
  } else if (selector == @selector(deleteWordBackward:)) {
    cmd = @"deleteWordBackward";
  } else if (selector == @selector(deleteWordForward:)) {
    cmd = @"deleteWordForward";
  } else if (selector == @selector(deleteToBeginningOfLine:)) {
    cmd = @"deleteToBeginningOfLine";
  } else if (selector == @selector(deleteToEndOfLine:)) {
    cmd = @"deleteToEndOfLine";
  } else if (selector == @selector(moveLeft:) ||
             selector == @selector(moveBackward:)) {
    cmd = @"moveLeft";
  } else if (selector == @selector(moveRight:) ||
             selector == @selector(moveForward:)) {
    cmd = @"moveRight";
  } else if (selector == @selector(moveLeftAndModifySelection:) ||
             selector == @selector(moveBackwardAndModifySelection:)) {
    cmd = @"moveLeftAndModifySelection";
  } else if (selector == @selector(moveRightAndModifySelection:) ||
             selector == @selector(moveForwardAndModifySelection:)) {
    cmd = @"moveRightAndModifySelection";
  } else if (selector == @selector(moveWordLeft:) ||
             selector == @selector(moveWordBackward:)) {
    cmd = @"moveWordLeft";
  } else if (selector == @selector(moveWordRight:) ||
             selector == @selector(moveWordForward:)) {
    cmd = @"moveWordRight";
  } else if (selector == @selector(moveWordLeftAndModifySelection:) ||
             selector == @selector(moveWordBackwardAndModifySelection:)) {
    cmd = @"moveWordLeftAndModifySelection";
  } else if (selector == @selector(moveWordRightAndModifySelection:) ||
             selector == @selector(moveWordForwardAndModifySelection:)) {
    cmd = @"moveWordRightAndModifySelection";
  } else if (selector == @selector(moveToBeginningOfLine:) ||
             selector == @selector(moveToLeftEndOfLine:) ||
             selector == @selector(moveToBeginningOfParagraph:) ||
             selector == @selector(moveToBeginningOfDocument:)) {
    cmd = @"moveToBeginningOfLine";
  } else if (selector == @selector(moveToEndOfLine:) ||
             selector == @selector(moveToRightEndOfLine:) ||
             selector == @selector(moveToEndOfParagraph:) ||
             selector == @selector(moveToEndOfDocument:)) {
    cmd = @"moveToEndOfLine";
  } else if (selector == @selector(moveToBeginningOfLineAndModifySelection:) ||
             selector == @selector(moveToLeftEndOfLineAndModifySelection:) ||
             selector ==
                 @selector(moveToBeginningOfDocumentAndModifySelection:)) {
    cmd = @"moveToBeginningOfLineAndModifySelection";
  } else if (selector == @selector(moveToEndOfLineAndModifySelection:) ||
             selector == @selector(moveToRightEndOfLineAndModifySelection:) ||
             selector == @selector(moveToEndOfDocumentAndModifySelection:)) {
    cmd = @"moveToEndOfLineAndModifySelection";
  } else if (selector == @selector(selectAll:)) {
    cmd = @"selectAll";
  } else if (selector == @selector(insertNewline:) ||
             selector == @selector(insertNewlineIgnoringFieldEditor:)) {
    cmd = @"insertNewline";
  } else if (selector == @selector(cancelOperation:)) {
    cmd = @"cancelOperation";
  }
  if (cmd != nil) {
    [self emitTextInputOp:FC_TEXT_OP_COMMAND
                     text:cmd
         replacementRange:NSMakeRange(NSNotFound, 0)
            selectedRange:NSMakeRange(NSNotFound, 0)];
    self.imeHandledKey = YES;
  }
}

#pragma mark - Pointer & Scroll Events

- (void)sendPointerEvent:(NSEvent *)event type:(int32_t)type {
  NSPoint point = [self convertPoint:event.locationInWindow fromView:nil];
  FcEvent fcEvent;
  memset(&fcEvent, 0, sizeof(fcEvent));
  fcEvent.window = self.coreWindowId;
  fcEvent.type = type;
  fcEvent.x = point.x;
  fcEvent.y = point.y;
  fcEvent.modifiers = fc_modifiers(event.modifierFlags);
  fcEvent.flags = (int32_t)event.clickCount;
  fc_emit(&fcEvent);
}

- (void)mouseDown:(NSEvent *)event {
  [self.window makeFirstResponder:self];
  [self sendPointerEvent:event type:FC_EVENT_POINTER_DOWN];
}

- (void)rightMouseDown:(NSEvent *)event {
  [self.window makeFirstResponder:self];
  [self sendPointerEvent:event type:FC_EVENT_CONTEXT_MENU];
}

- (void)mouseUp:(NSEvent *)event {
  [self sendPointerEvent:event type:FC_EVENT_POINTER_UP];
}

- (void)mouseDragged:(NSEvent *)event {
  [self sendPointerEvent:event type:FC_EVENT_POINTER_MOVE];
}

- (void)mouseMoved:(NSEvent *)event {
  [self sendPointerEvent:event type:FC_EVENT_POINTER_MOVE];
}

- (void)mouseEntered:(NSEvent *)event {
  [self sendPointerEvent:event type:FC_EVENT_POINTER_MOVE];
}

- (void)mouseExited:(NSEvent *)event {
  FcEvent fcEvent;
  memset(&fcEvent, 0, sizeof(fcEvent));
  fcEvent.window = self.coreWindowId;
  fcEvent.type = FC_EVENT_POINTER_LEAVE;
  fc_emit(&fcEvent);
}

- (void)scrollWheel:(NSEvent *)event {
  NSPoint point = [self convertPoint:event.locationInWindow fromView:nil];
  FcEvent fcEvent;
  memset(&fcEvent, 0, sizeof(fcEvent));
  fcEvent.window = self.coreWindowId;
  fcEvent.type = FC_EVENT_SCROLL;
  fcEvent.x = point.x;
  fcEvent.y = point.y;
  fcEvent.delta_x = event.scrollingDeltaX;
  fcEvent.delta_y = event.scrollingDeltaY;
  fcEvent.modifiers = fc_modifiers(event.modifierFlags);
  fc_emit(&fcEvent);
}

- (void)renderNow {
  if (self.window == nil || self.metalLayer == nil) return;
  [self updateDrawableSize];
  FCWindowHost *host = fc_lookup_host(self.coreWindowId);
  if (host == nil) return;
  uint32_t count = 0;
  float *copy = NULL;
  pthread_mutex_lock(&host->_bufferLock);
  count = host->_instanceCount;
  if (count > 0) {
    copy = malloc((size_t)count * 40 * sizeof(float));
    if (copy == NULL) abort();
    memcpy(copy, host->_instances, (size_t)count * 40 * sizeof(float));
  }
  pthread_mutex_unlock(&host->_bufferLock);
  fc_render_metal_layer(self.metalLayer, self.bounds.size, copy, count);
  free(copy);
}

@end

@implementation FCWindow

- (BOOL)performKeyEquivalent:(NSEvent *)event {
  if ([super performKeyEquivalent:event]) return YES;
  // Let the system mainMenu dispatch standard macOS shortcuts (⌘A/C/V/X/Z,
  // ⌘Q/W/M/H, ⌘D, ⌘1-8) through the AppKit responder chain first!
  if ([NSApp mainMenu] != nil && [[NSApp mainMenu] performKeyEquivalent:event]) {
    return YES;
  }
  // If a native PlatformView (NSTextField, NSTextView, WKWebView) owns
  // firstResponder, do NOT steal remaining Command/Control keystrokes (like
  // ⌘←, ⌘→, ⌘⌫, ⌃A, ⌃E, ⌃⌘Space) from it!
  if (self.firstResponder != self.fcView) {
    return NO;
  }
  NSEventModifierFlags flags = event.modifierFlags;
  bool command = (flags & NSEventModifierFlagCommand) != 0;
  bool control = (flags & NSEventModifierFlagControl) != 0;
  if ((command || control) && self.fcView != nil) {
    if (self.fcView.imeActive) {
      [self.fcView keyDown:event];
      return YES;
    }
    [self.fcView sendKeyEvent:event down:YES];
    return YES;
  }
  return NO;
}

@end

@implementation FCWindowHost

- (instancetype)init {
  self = [super init];
  if (self != nil) {
    pthread_mutex_init(&_bufferLock, NULL);
  }
  return self;
}

- (void)dealloc {
  free(_instances);
  pthread_mutex_destroy(&_bufferLock);
}

- (void)windowWillClose:(NSNotification *)notification {
  fc_emit_simple(self.windowId, FC_EVENT_CLOSE, 0, 0, 0, 0);
}

@end

#pragma mark - Window Creation & Management C API

static uint64_t fc_make_window(const char *title, double width, double height,
                               double minimum_width, double minimum_height,
                               BOOL cascadeOffset) {
  __block uint64_t result = 0;
  uint64_t windowId = atomic_fetch_add(&gNextWindowId, 1);
  fc_on_main_sync(^{
    if (gWindows == nil) gWindows = [[NSMutableDictionary alloc] init];
    fc_platform_view_register_builtins();

    NSScreen *screen = NSScreen.mainScreen;
    NSRect visible =
        screen != nil ? screen.visibleFrame : NSMakeRect(0, 0, 1440, 900);
    double availableWidth = fmax(640, visible.size.width - 64);
    double availableHeight = fmax(480, visible.size.height - 112);
    double finalWidth = fmin(fmax(width, minimum_width), availableWidth);
    double finalHeight = fmin(fmax(height, minimum_height), availableHeight);
    if (finalWidth < minimum_width) finalWidth = availableWidth;
    if (finalHeight < minimum_height) finalHeight = availableHeight;

    NSRect requested = NSMakeRect(0, 0, finalWidth, finalHeight);
    NSWindowStyleMask style = NSWindowStyleMaskTitled |
                              NSWindowStyleMaskClosable |
                              NSWindowStyleMaskMiniaturizable |
                              NSWindowStyleMaskResizable |
                              NSWindowStyleMaskFullSizeContentView;
    FCWindow *window = [[FCWindow alloc] initWithContentRect:requested
                                                   styleMask:style
                                                     backing:NSBackingStoreBuffered
                                                       defer:NO];
    NSString *titleString =
        title != NULL ? [NSString stringWithUTF8String:title] : nil;
    window.title = titleString != nil ? titleString : @"Flutter Core";
    window.titleVisibility = NSWindowTitleVisible;
    window.titlebarAppearsTransparent = NO;
    window.titlebarSeparatorStyle = NSTitlebarSeparatorStyleNone;
    window.backgroundColor = [NSColor clearColor];
    window.opaque = NO;
    window.hasShadow = YES;
    window.movableByWindowBackground = NO;
    window.releasedWhenClosed = NO;
    window.tabbingMode = NSWindowTabbingModeDisallowed;
    window.collectionBehavior = NSWindowCollectionBehaviorFullScreenPrimary;
    window.contentMinSize = NSMakeSize(fmin(minimum_width, finalWidth),
                                       fmin(minimum_height, finalHeight));

    FCRootView *root = [[FCRootView alloc]
        initWithFrame:NSMakeRect(0, 0, finalWidth, finalHeight)];
    root.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;

    NSVisualEffectView *effect =
        [[NSVisualEffectView alloc] initWithFrame:root.bounds];
    effect.material = NSVisualEffectMaterialUnderWindowBackground;
    effect.blendingMode = NSVisualEffectBlendingModeBehindWindow;
    effect.state = NSVisualEffectStateActive;
    [root addSubview:effect];

    FCView *view = [[FCView alloc] initWithFrame:root.bounds windowId:windowId];
    [root addSubview:view];
    FCPlatformHostView *pvHost =
        [[FCPlatformHostView alloc] initWithFrame:root.bounds];
    [root addSubview:pvHost];
    FCOverlayView *overlay =
        [[FCOverlayView alloc] initWithFrame:root.bounds baseView:view];
    [root addSubview:overlay];

    root.backdropView = effect;
    root.metalView = view;
    root.platformHostView = pvHost;
    root.overlayView = overlay;

    window.contentView = root;
    window.fcView = view;
    [window layoutIfNeeded];
    const CGFloat titlebarInset =
        fmax(0, window.frame.size.height - window.contentLayoutRect.size.height);
    if (titlebarInset > 0) {
      NSRect frame = window.frame;
      frame.size.height += titlebarInset;
      [window setFrame:frame display:NO];
    }
    [root layoutContent];
    window.contentMinSize = NSMakeSize(
        fmin(minimum_width, finalWidth),
        fmin(minimum_height, finalHeight) + titlebarInset);

    FCWindowHost *host = [[FCWindowHost alloc] init];
    host.window = window;
    host.view = view;
    host.platformHostView = pvHost;
    host.overlayView = overlay;
    host.windowId = windowId;
    window.delegate = host;
    gWindows[@(windowId)] = host;

    [window center];
    if (cascadeOffset) {
      NSRect frame = window.frame;
      frame.origin.x += 96;
      frame.origin.y -= 48;
      [window setFrameOrigin:frame.origin];
    }
    [window makeKeyAndOrderFront:nil];
    [window makeFirstResponder:view];
    [NSApp activateIgnoringOtherApps:YES];
    result = windowId;
  });
  return result;
}

uint64_t fc_run_app(const char *title, double width, double height,
                    double minimum_width, double minimum_height) {
  return fc_make_window(title, width, height, minimum_width, minimum_height, NO);
}

uint64_t fc_create_window(const char *title, double width, double height,
                          double minimum_width, double minimum_height) {
  return fc_make_window(title, width, height, minimum_width, minimum_height, YES);
}

double fc_window_width(uint64_t window) {
  __block double result = 0;
  fc_on_main_sync(^{
    FCWindowHost *host = fc_lookup_host(window);
    if (host != nil) result = host.view.bounds.size.width;
  });
  return result;
}

double fc_window_height(uint64_t window) {
  __block double result = 0;
  fc_on_main_sync(^{
    FCWindowHost *host = fc_lookup_host(window);
    if (host != nil) result = host.view.bounds.size.height;
  });
  return result;
}

double fc_window_scale(uint64_t window) {
  __block double result = 1;
  fc_on_main_sync(^{
    FCWindowHost *host = fc_lookup_host(window);
    if (host != nil) {
      result = host.window.backingScaleFactor;
      if (result <= 0) result = 1;
    }
  });
  return result;
}

void fc_set_window_appearance(uint64_t window, int32_t dark) {
  fc_on_main_sync(^{
    FCWindowHost *host = fc_lookup_host(window);
    if (host == nil) return;
    host.window.appearance =
        [NSAppearance appearanceNamed:dark != 0 ? NSAppearanceNameDarkAqua
                                                : NSAppearanceNameAqua];
  });
}

void fc_window_minimize(uint64_t window) {
  fc_on_main_sync(^{
    FCWindowHost *host = fc_lookup_host(window);
    if (host != nil) [host.window miniaturize:nil];
  });
}

void fc_window_zoom(uint64_t window) {
  fc_on_main_sync(^{
    FCWindowHost *host = fc_lookup_host(window);
    if (host != nil) [host.window zoom:nil];
  });
}

void fc_window_toggle_fullscreen(uint64_t window) {
  fc_on_main_sync(^{
    FCWindowHost *host = fc_lookup_host(window);
    if (host != nil) [host.window toggleFullScreen:nil];
  });
}

void fc_window_center(uint64_t window) {
  fc_on_main_sync(^{
    FCWindowHost *host = fc_lookup_host(window);
    if (host != nil) [host.window center];
  });
}

void fc_window_set_title(uint64_t window, const char *title) {
  if (title == NULL) return;
  fc_on_main_sync(^{
    FCWindowHost *host = fc_lookup_host(window);
    if (host == nil) return;
    NSString *string = [NSString stringWithUTF8String:title];
    if (string != nil) host.window.title = string;
  });
}

void fc_window_set_content_size(uint64_t window, double width, double height) {
  fc_on_main_sync(^{
    FCWindowHost *host = fc_lookup_host(window);
    if (host == nil) return;
    NSWindow *target = host.window;
    NSRect oldFrame = target.frame;
    const CGFloat titlebarInset = fmax(
        0, oldFrame.size.height - target.contentLayoutRect.size.height);
    NSRect frame = oldFrame;
    frame.size.width = width;
    frame.size.height = height + titlebarInset;
    frame.origin.y += oldFrame.size.height - frame.size.height;
    [target setFrame:frame display:YES animate:YES];
  });
}

void fc_window_set_style(uint64_t window, int32_t style) {
  fc_on_main_sync(^{
    FCWindowHost *host = fc_lookup_host(window);
    if (host == nil) return;
    FCWindow *win = host.window;
    if (style == 1) {
      win.styleMask = win.styleMask & ~NSWindowStyleMaskFullSizeContentView;
      win.titlebarAppearsTransparent = NO;
      win.opaque = YES;
      win.backgroundColor = [NSColor windowBackgroundColor];
    } else {
      win.styleMask = win.styleMask | NSWindowStyleMaskFullSizeContentView;
      win.opaque = NO;
      win.backgroundColor = [NSColor clearColor];
      win.titlebarAppearsTransparent = NO;
    }
    if ([win.contentView isKindOfClass:[FCRootView class]]) {
      [(FCRootView *)win.contentView layoutContent];
    }
    [win invalidateShadow];
  });
}

void fc_window_set_always_on_top(uint64_t window, int32_t enabled) {
  fc_on_main_sync(^{
    FCWindowHost *host = fc_lookup_host(window);
    if (host != nil) {
      host.window.level =
          enabled != 0 ? NSFloatingWindowLevel : NSNormalWindowLevel;
    }
  });
}

void fc_window_close(uint64_t window) {
  fc_on_main_sync(^{
    FCWindowHost *host = fc_lookup_host(window);
    if (host != nil) [host.window close];
  });
}

void fc_window_raise(uint64_t window) {
  fc_on_main_sync(^{
    FCWindowHost *host = fc_lookup_host(window);
    if (host != nil) {
      [host.window makeKeyAndOrderFront:nil];
      [NSApp activateIgnoringOtherApps:YES];
    }
  });
}

#pragma mark - IME C API

void fc_text_input_set_active(uint64_t window, int32_t active) {
  dispatch_async(dispatch_get_main_queue(), ^{
    FCWindowHost *host = fc_lookup_host(window);
    if (host == nil || host.view == nil) return;
    BOOL next = active != 0;
    if (host.view.imeActive && !next) {
      [host.view.inputContext discardMarkedText];
      host.view.imeMarkedRange = NSMakeRange(NSNotFound, 0);
    }
    host.view.imeActive = next;
    if (next) {
      [host.window makeFirstResponder:host.view];
      [host.view.inputContext activate];
    }
  });
}

void fc_text_input_set_state(uint64_t window, const char *text,
                             int32_t sel_start, int32_t sel_length,
                             int32_t marked_start, int32_t marked_length) {
  NSString *str = text != NULL ? [NSString stringWithUTF8String:text] : @"";
  if (str == nil) str = @"";
  dispatch_async(dispatch_get_main_queue(), ^{
    FCWindowHost *host = fc_lookup_host(window);
    if (host == nil || host.view == nil) return;
    [host.view.imeText setString:str];
    NSUInteger len = host.view.imeText.length;
    host.view.imeSelectedRange = fc_clamp_range(
        NSMakeRange(sel_start < 0 ? 0 : (NSUInteger)sel_start,
                    sel_length < 0 ? 0 : (NSUInteger)sel_length),
        len);
    if (marked_start < 0 || marked_length <= 0) {
      if (host.view.imeMarkedRange.location != NSNotFound) {
        [host.view.inputContext discardMarkedText];
      }
      host.view.imeMarkedRange = NSMakeRange(NSNotFound, 0);
    } else {
      host.view.imeMarkedRange = fc_clamp_range(
          NSMakeRange((NSUInteger)marked_start, (NSUInteger)marked_length), len);
    }
  });
}

void fc_text_input_set_caret_rect(uint64_t window, double x, double y,
                                  double width, double height) {
  dispatch_async(dispatch_get_main_queue(), ^{
    FCWindowHost *host = fc_lookup_host(window);
    if (host == nil || host.view == nil) return;
    host.view.imeCaretRect =
        NSMakeRect(x, y, fmax(1.0, width), fmax(14.0, height));
  });
}

#pragma mark - Frame Scheduling & 3-Layer Sandwich Submission

static void fc_upload_base_buffer(FCWindowHost *host, const float *src,
                                  uint32_t count) {
  pthread_mutex_lock(&host->_bufferLock);
  if (count > host->_instanceCapacity) {
    uint32_t capacity =
        host->_instanceCapacity == 0 ? 256 : host->_instanceCapacity;
    while (capacity < count) capacity *= 2;
    float *grown =
        realloc(host->_instances, (size_t)capacity * 40 * sizeof(float));
    if (grown == NULL) {
      pthread_mutex_unlock(&host->_bufferLock);
      abort();
    }
    host->_instances = grown;
    host->_instanceCapacity = capacity;
  }
  if (count > 0) {
    memcpy(host->_instances, src, (size_t)count * 40 * sizeof(float));
  }
  host->_instanceCount = count;
  pthread_mutex_unlock(&host->_bufferLock);
}

void fc_request_frame(uint64_t window) {
  dispatch_async(dispatch_get_main_queue(), ^{
    FCWindowHost *host = fc_lookup_host(window);
    if (host == nil) return;
    fc_emit_simple(window, FC_EVENT_FRAME, 0, 0, 0, 0);
  });
}

int32_t fc_submit_frame(uint64_t window, const float *instances,
                        uint32_t instance_count) {
  __block int32_t status = 1;
  fc_on_main_sync(^{
    FCWindowHost *host = fc_lookup_host(window);
    if (host == nil) {
      status = 0;
      return;
    }

    BOOL hasPlatformViews = NO;
    for (uint32_t i = 0; i < instance_count; i += 1) {
      float mode = instances[i * 40];
      if (mode > 1.5f && mode < 2.5f) {
        hasPlatformViews = YES;
        break;
      }
    }

    if (!hasPlatformViews) {
      fc_platform_view_hide_all_for_window(window);
      if (host.overlayView != nil && !host.overlayView.isHidden) {
        host.overlayView.hidden = YES;
        host.overlayView.hitRects = @[];
      }
      fc_upload_base_buffer(host, instances, instance_count);
      [host.view renderNow];
      return;
    }

    // 3-layer sandwich split with transitive spatial overlap promotion
    float *baseBuf = malloc((size_t)instance_count * 40 * sizeof(float));
    float *overlayBuf = malloc((size_t)instance_count * 40 * sizeof(float));
    if (baseBuf == NULL || overlayBuf == NULL) abort();
    uint32_t baseCount = 0;
    uint32_t overlayCount = 0;

    NSMutableArray<NSValue *> *seenPvRects = [[NSMutableArray alloc] init];
    NSMutableArray<NSValue *> *overlayRects = [[NSMutableArray alloc] init];
    NSMutableArray<NSValue *> *hitRects = [[NSMutableArray alloc] init];

    fc_platform_view_begin_frame(window);
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    for (uint32_t i = 0; i < instance_count; i += 1) {
      const float *d = instances + i * 40;
      float mode = d[0];
      if (mode > 1.5f && mode < 2.5f) {
        NSRect visRect = NSZeroRect;
        BOOL visible = fc_platform_view_place(
            window, (uint64_t)llround((double)d[6]),
            NSMakeRect(d[1], d[2], d[3], d[4]), d[5], d[39] > 0.5f,
            NSMakeRect(d[34], d[35], d[36], d[37]), &visRect);
        if (visible) {
          [seenPvRects addObject:[NSValue valueWithRect:visRect]];
        }
      } else {
        NSRect r = NSMakeRect(d[1], d[2], d[3], d[4]);
        if (d[39] > 0.5f) {
          r = NSIntersectionRect(r, NSMakeRect(d[34], d[35], d[36], d[37]));
        }
        BOOL intersectsPv = NO;
        BOOL promote = NO;
        if (r.size.width >= 0.5 && r.size.height >= 0.5 &&
            seenPvRects.count > 0) {
          for (NSValue *pvVal in seenPvRects) {
            if (NSIntersectsRect(r, pvVal.rectValue)) {
              intersectsPv = YES;
              promote = YES;
              break;
            }
          }
          if (!promote && overlayRects.count > 0) {
            for (NSValue *ovVal in overlayRects) {
              if (NSIntersectsRect(r, ovVal.rectValue)) {
                promote = YES;
                break;
              }
            }
          }
        }
        if (promote) {
          memcpy(overlayBuf + (size_t)overlayCount * 40, d, 40 * sizeof(float));
          overlayCount += 1;
          [overlayRects addObject:[NSValue valueWithRect:r]];
          BOOL visible =
              d[0] < 0.5f ? (d[12] > 0.01f || d[16] > 0.01f || d[20] > 0.01f)
                          : (d[12] > 0.01f);
          if (visible && intersectsPv) {
            [hitRects addObject:[NSValue valueWithRect:r]];
          }
        } else {
          memcpy(baseBuf + (size_t)baseCount * 40, d, 40 * sizeof(float));
          baseCount += 1;
        }
      }
    }
    fc_platform_view_end_frame(window);
    [CATransaction commit];

    fc_upload_base_buffer(host, baseBuf, baseCount);
    [host.view renderNow];

    if (host.overlayView != nil) {
      if (overlayCount > 0) {
        host.overlayView.hidden = NO;
        host.overlayView.hitRects = hitRects;
        [host.overlayView renderInstances:overlayBuf count:overlayCount];
      } else {
        host.overlayView.hidden = YES;
        host.overlayView.hitRects = @[];
      }
    }

    free(baseBuf);
    free(overlayBuf);
  });
  return status;
}

#pragma mark - Host Entrypoint

struct FcDartArgs {
  FcDartEntry entry;
  int argc;
  char **argv;
};

static void *fc_run_dart(void *raw) {
  struct FcDartArgs *args = (struct FcDartArgs *)raw;
  int result = args->entry(args->argc, args->argv, *_NSGetEnviron());
  fprintf(stderr, "[flutter_core] Dart entry returned %d\n", result);
  return NULL;
}

int32_t fc_host_run(const char *runtime_path, const char *snapshot_path) {
  void *runtime = dlopen(runtime_path, RTLD_NOW | RTLD_LOCAL);
  if (runtime == NULL) {
    fprintf(stderr, "[flutter_core] Could not load Dart runtime: %s\n",
            dlerror());
    return 1;
  }
  void *initialize = dlsym(runtime, "Dart_Initialize");
  if (initialize == NULL) {
    fprintf(stderr,
            "[flutter_core] Dart runtime has no Dart_Initialize symbol.\n");
    return 1;
  }
  Dl_info info;
  if (dladdr(initialize, &info) == 0 || info.dli_fbase == NULL) {
    fprintf(stderr, "[flutter_core] Could not resolve the Dart runtime image.\n");
    return 1;
  }
  const struct mach_header_64 *header =
      (const struct mach_header_64 *)info.dli_fbase;
  uint64_t entryOffset = 0;
  const struct load_command *command =
      (const struct load_command *)((const char *)header + sizeof(*header));
  for (uint32_t index = 0; index < header->ncmds; index += 1) {
    if (command->cmd == LC_MAIN) {
      entryOffset = ((const struct entry_point_command *)command)->entryoff;
      break;
    }
    command = (const struct load_command *)((const char *)command +
                                            command->cmdsize);
  }
  if (entryOffset == 0) {
    fprintf(stderr, "[flutter_core] Dart runtime has no LC_MAIN entry.\n");
    return 1;
  }
  FcDartEntry entry = (FcDartEntry)((const char *)header + entryOffset);
  char *dartArgv[3];
  dartArgv[0] = strdup(runtime_path);
  dartArgv[1] = strdup(snapshot_path);
  dartArgv[2] = NULL;
  struct FcDartArgs args = {entry, 2, dartArgv};
  pthread_t dartThread;
  if (pthread_create(&dartThread, NULL, fc_run_dart, &args) != 0) {
    fprintf(stderr, "[flutter_core] Could not start the Dart runtime thread.\n");
    return 1;
  }

  @autoreleasepool {
    NSApplication *application = [NSApplication sharedApplication];
    [application setActivationPolicy:NSApplicationActivationPolicyRegular];
    if (gAppDelegate == nil) {
      gAppDelegate = [[FCAppDelegate alloc] init];
    }
    application.delegate = gAppDelegate;
    [application run];
  }
  return 0;
}
