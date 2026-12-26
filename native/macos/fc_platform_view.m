#import "fc_macos_internal.h"

#include <stdatomic.h>

static NSMutableDictionary<NSString *, FCPlatformViewFactory> *gFactories = nil;
static NSMutableDictionary<NSNumber *, id> *gPlatformSlots = nil;
static _Atomic(uint64_t) gNextPlatformViewId = 1;

@implementation FCPlatformHostView

- (BOOL)isFlipped {
  return YES;
}

- (NSView *)hitTest:(NSPoint)point {
  NSPoint local = [self convertPoint:point fromView:self.superview];
  for (NSView *sub in self.subviews.reverseObjectEnumerator) {
    if (sub.isHidden) continue;
    NSView *hit = [sub hitTest:local];
    if (hit != nil) return hit;
  }
  return nil;
}

@end

@interface FCPlatformClipView : NSView
@end

@implementation FCPlatformClipView

- (BOOL)isFlipped {
  return YES;
}

- (instancetype)initWithFrame:(NSRect)frame {
  self = [super initWithFrame:frame];
  if (self != nil) {
    self.wantsLayer = YES;
    self.layer.masksToBounds = YES;
  }
  return self;
}

@end

@interface FCPlatformSlot : NSObject
@property(nonatomic, assign) uint64_t viewId;
@property(nonatomic, assign) uint64_t windowId;
@property(nonatomic, strong) FCPlatformClipView *clipView;
@property(nonatomic, strong) id<FCPlatformViewHandler> handler;
@property(nonatomic, assign) BOOL placedThisFrame;
@end

@implementation FCPlatformSlot
@end

#pragma mark - Built-in AppKit TextField PlatformView

@interface FCPlatformTextFieldContainer : NSView
@property(nonatomic, strong) NSTextField *field;
@end

@implementation FCPlatformTextFieldContainer

- (BOOL)isFlipped {
  return YES;
}

- (void)layout {
  [super layout];
  if (self.field == nil) return;
  NSSize fit = [self.field.cell
      cellSizeForBounds:NSMakeRect(0, 0, 10000, 10000)];
  CGFloat h = fmin(self.bounds.size.height, ceil(fit.height));
  CGFloat y = round((self.bounds.size.height - h) * 0.5);
  self.field.frame = NSMakeRect(0, y, self.bounds.size.width, h);
}

- (void)setFrameSize:(NSSize)newSize {
  [super setFrameSize:newSize];
  [self layout];
}

@end

@interface FCTextFieldHandler : NSObject <FCPlatformViewHandler, NSTextFieldDelegate>
@property(nonatomic, assign) uint64_t windowId;
@property(nonatomic, assign) uint64_t viewId;
@property(nonatomic, strong) FCPlatformTextFieldContainer *container;
@property(nonatomic, strong) NSTextField *field;
@end

@implementation FCTextFieldHandler

- (instancetype)initWithWindow:(uint64_t)windowId viewId:(uint64_t)viewId {
  self = [super init];
  if (self != nil) {
    self.windowId = windowId;
    self.viewId = viewId;
    FCPlatformTextFieldContainer *box =
        [[FCPlatformTextFieldContainer alloc] initWithFrame:NSZeroRect];
    NSTextField *field = [[NSTextField alloc] initWithFrame:NSZeroRect];
    field.bordered = NO;
    field.bezeled = NO;
    field.drawsBackground = NO;
    field.focusRingType = NSFocusRingTypeNone;
    field.usesSingleLineMode = YES;
    field.cell.scrollable = YES;
    field.cell.wraps = NO;
    field.font = [NSFont systemFontOfSize:12.5 weight:NSFontWeightRegular];
    field.delegate = self;
    [box addSubview:field];
    box.field = field;
    self.container = box;
    self.field = field;
  }
  return self;
}

- (NSView *)view {
  return self.container;
}

- (void)applyProps:(NSDictionary *)props {
  NSString *text = props[@"text"];
  if ([text isKindOfClass:[NSString class]]) {
    BOOL isEditing = self.field.currentEditor != nil;
    BOOL hasMarked =
        isEditing &&
        [self.field.currentEditor isKindOfClass:[NSTextView class]] &&
        [(NSTextView *)self.field.currentEditor hasMarkedText];
    if (!hasMarked && ![self.field.stringValue isEqualToString:text]) {
      self.field.stringValue = text;
    }
  }
  NSString *placeholder = props[@"placeholder"];
  if ([placeholder isKindOfClass:[NSString class]]) {
    self.field.placeholderString = placeholder;
  }
  NSNumber *fontSize = props[@"fontSize"];
  if ([fontSize isKindOfClass:[NSNumber class]]) {
    self.field.font =
        [NSFont systemFontOfSize:fontSize.doubleValue weight:NSFontWeightRegular];
    [self.container layout];
  }
  NSNumber *colorNum = props[@"textColor"];
  if ([colorNum isKindOfClass:[NSNumber class]]) {
    self.field.textColor = fc_color_from_argb(colorNum.unsignedIntValue);
  }
  NSNumber *enabledNum = props[@"enabled"];
  if ([enabledNum isKindOfClass:[NSNumber class]]) {
    self.field.enabled = enabledNum.boolValue;
  }
}

- (void)invokeMethod:(NSString *)method payload:(NSString *)payload {
  if ([method isEqualToString:@"focus"]) {
    [self.field.window makeFirstResponder:self.field];
  } else if ([method isEqualToString:@"setText"]) {
    self.field.stringValue = payload != nil ? payload : @"";
  }
}

- (void)teardown {
  self.field.delegate = nil;
  if (self.field.window != nil && self.field.currentEditor != nil) {
    FCWindowHost *host = fc_lookup_host(self.windowId);
    if (host != nil) [host.window makeFirstResponder:(NSResponder *)host.view];
  }
}

- (void)controlTextDidBeginEditing:(NSNotification *)obj {
  NSColor *accent = fc_app_accent_color();
  if (accent != nil &&
      [self.field.currentEditor isKindOfClass:[NSTextView class]]) {
    NSTextView *editor = (NSTextView *)self.field.currentEditor;
    editor.insertionPointColor = accent;
    NSMutableDictionary *attrs = [@{
      NSBackgroundColorAttributeName : [accent colorWithAlphaComponent:0.24],
    } mutableCopy];
    if (self.field.textColor != nil) {
      attrs[NSForegroundColorAttributeName] = self.field.textColor;
    }
    editor.selectedTextAttributes = attrs;
  }
  fc_emit_pv_focus(self.windowId, self.viewId, YES);
}

- (void)controlTextDidEndEditing:(NSNotification *)obj {
  fc_emit_pv_focus(self.windowId, self.viewId, NO);
}

- (void)controlTextDidChange:(NSNotification *)obj {
  fc_emit_pv_event(self.windowId, self.viewId, @"change",
                   self.field.stringValue ?: @"");
}

- (BOOL)control:(NSControl *)control
               textView:(NSTextView *)textView
    doCommandBySelector:(SEL)commandSelector {
  if (commandSelector == @selector(insertNewline:)) {
    fc_emit_pv_event(self.windowId, self.viewId, @"submit",
                     self.field.stringValue ?: @"");
    return YES;
  }
  return NO;
}

@end

#pragma mark - Built-in AppKit Multi-line TextArea PlatformView (NSTextView)

@interface FCPlatformTextAreaContainer : NSView
@property(nonatomic, strong) NSScrollView *scrollView;
@property(nonatomic, strong) NSTextView *textView;
@property(nonatomic, strong) NSTextField *placeholderLabel;
@end

@implementation FCPlatformTextAreaContainer

- (BOOL)isFlipped {
  return YES;
}

- (void)layout {
  [super layout];
  if (self.scrollView != nil) {
    self.scrollView.frame = self.bounds;
  }
  if (self.textView != nil) {
    NSSize contentSize = self.scrollView.contentSize;
    if (contentSize.width > 0) {
      self.textView.minSize = NSMakeSize(0, contentSize.height);
      self.textView.maxSize = NSMakeSize(contentSize.width, CGFLOAT_MAX);
      self.textView.textContainer.containerSize =
          NSMakeSize(contentSize.width, CGFLOAT_MAX);
      NSRect tf = self.textView.frame;
      tf.size.width = contentSize.width;
      if (tf.size.height < contentSize.height) {
        tf.size.height = contentSize.height;
      }
      self.textView.frame = tf;
    }
  }
  if (self.placeholderLabel != nil) {
    self.placeholderLabel.frame =
        NSMakeRect(0, 2, self.bounds.size.width,
                   fmin(self.bounds.size.height, 20));
  }
}

- (void)setFrameSize:(NSSize)newSize {
  [super setFrameSize:newSize];
  [self layout];
}

@end

@interface FCTextAreaHandler : NSObject <FCPlatformViewHandler, NSTextViewDelegate>
@property(nonatomic, assign) uint64_t windowId;
@property(nonatomic, assign) uint64_t viewId;
@property(nonatomic, strong) FCPlatformTextAreaContainer *container;
@property(nonatomic, strong) NSTextView *textView;
@property(nonatomic, strong) NSTextField *placeholderLabel;
@end

@implementation FCTextAreaHandler

- (instancetype)initWithWindow:(uint64_t)windowId viewId:(uint64_t)viewId {
  self = [super init];
  if (self != nil) {
    self.windowId = windowId;
    self.viewId = viewId;

    FCPlatformTextAreaContainer *box =
        [[FCPlatformTextAreaContainer alloc] initWithFrame:NSZeroRect];
    NSScrollView *scroll = [[NSScrollView alloc] initWithFrame:NSZeroRect];
    scroll.drawsBackground = NO;
    scroll.borderType = NSNoBorder;
    scroll.hasVerticalScroller = YES;
    scroll.hasHorizontalScroller = NO;
    scroll.autohidesScrollers = YES;

    NSTextView *tv = [[NSTextView alloc] initWithFrame:NSZeroRect];
    tv.drawsBackground = NO;
    tv.richText = NO;
    tv.importsGraphics = NO;
    tv.allowsUndo = YES;
    tv.automaticQuoteSubstitutionEnabled = NO;
    tv.automaticDashSubstitutionEnabled = NO;
    tv.verticallyResizable = YES;
    tv.horizontallyResizable = NO;
    tv.textContainerInset = NSMakeSize(0, 2);
    tv.textContainer.lineFragmentPadding = 0;
    tv.textContainer.widthTracksTextView = YES;
    tv.font = [NSFont systemFontOfSize:12.5 weight:NSFontWeightRegular];
    tv.delegate = self;
    scroll.documentView = tv;

    NSTextField *ph = [NSTextField labelWithString:@""];
    ph.editable = NO;
    ph.selectable = NO;
    ph.drawsBackground = NO;
    ph.bordered = NO;
    ph.font = tv.font;
    ph.textColor = [NSColor placeholderTextColor];

    [box addSubview:scroll];
    [box addSubview:ph];
    box.scrollView = scroll;
    box.textView = tv;
    box.placeholderLabel = ph;

    self.container = box;
    self.textView = tv;
    self.placeholderLabel = ph;
  }
  return self;
}

- (NSView *)view {
  return self.container;
}

- (void)applyProps:(NSDictionary *)props {
  NSString *text = props[@"text"];
  if ([text isKindOfClass:[NSString class]]) {
    if (!self.textView.hasMarkedText &&
        ![self.textView.string isEqualToString:text]) {
      self.textView.string = text;
    }
    self.placeholderLabel.hidden = self.textView.string.length > 0;
  }
  NSString *placeholder = props[@"placeholder"];
  if ([placeholder isKindOfClass:[NSString class]]) {
    self.placeholderLabel.stringValue = placeholder;
  }
  NSNumber *fontSize = props[@"fontSize"];
  if ([fontSize isKindOfClass:[NSNumber class]]) {
    NSFont *f =
        [NSFont systemFontOfSize:fontSize.doubleValue weight:NSFontWeightRegular];
    self.textView.font = f;
    self.placeholderLabel.font = f;
  }
  NSNumber *colorNum = props[@"textColor"];
  if ([colorNum isKindOfClass:[NSNumber class]]) {
    NSColor *c = fc_color_from_argb(colorNum.unsignedIntValue);
    self.textView.textColor = c;
    self.placeholderLabel.textColor = [c colorWithAlphaComponent:0.48];
  }
  NSNumber *enabledNum = props[@"enabled"];
  if ([enabledNum isKindOfClass:[NSNumber class]]) {
    self.textView.editable = enabledNum.boolValue;
  }
}

- (void)invokeMethod:(NSString *)method payload:(NSString *)payload {
  if ([method isEqualToString:@"focus"]) {
    [self.textView.window makeFirstResponder:self.textView];
  } else if ([method isEqualToString:@"setText"]) {
    self.textView.string = payload != nil ? payload : @"";
    self.placeholderLabel.hidden = self.textView.string.length > 0;
  }
}

- (void)layoutInBounds:(NSRect)bounds {
  [self.container layout];
}

- (void)teardown {
  self.textView.delegate = nil;
  if (self.textView.window != nil &&
      self.textView.window.firstResponder == self.textView) {
    FCWindowHost *host = fc_lookup_host(self.windowId);
    if (host != nil) [host.window makeFirstResponder:(NSResponder *)host.view];
  }
}

- (void)textDidBeginEditing:(NSNotification *)notification {
  NSColor *accent = fc_app_accent_color();
  if (accent != nil) {
    self.textView.insertionPointColor = accent;
    NSMutableDictionary *attrs = [@{
      NSBackgroundColorAttributeName : [accent colorWithAlphaComponent:0.24],
    } mutableCopy];
    if (self.textView.textColor != nil) {
      attrs[NSForegroundColorAttributeName] = self.textView.textColor;
    }
    self.textView.selectedTextAttributes = attrs;
  }
  fc_emit_pv_focus(self.windowId, self.viewId, YES);
}

- (void)textDidEndEditing:(NSNotification *)notification {
  // Collapse selection on blur so no low-contrast inactive gray highlight box
  // lingers after focus leaves the multi-line text area.
  NSRange sel = self.textView.selectedRange;
  if (sel.length > 0) {
    NSUInteger end = NSMaxRange(sel);
    if (end > self.textView.string.length) end = self.textView.string.length;
    [self.textView setSelectedRange:NSMakeRange(end, 0)];
  }
  fc_emit_pv_focus(self.windowId, self.viewId, NO);
}

- (void)textDidChange:(NSNotification *)notification {
  self.placeholderLabel.hidden = self.textView.string.length > 0;
  fc_emit_pv_event(self.windowId, self.viewId, @"change",
                   self.textView.string ?: @"");
}

@end

#pragma mark - Built-in Liquid Glass Button PlatformView

@interface FCGlassButtonHandler : NSObject <FCPlatformViewHandler>
@property(nonatomic, assign) uint64_t windowId;
@property(nonatomic, assign) uint64_t viewId;
@property(nonatomic, strong) NSView *container;
@property(nonatomic, strong) NSButton *button;
@end

@implementation FCGlassButtonHandler

- (instancetype)initWithWindow:(uint64_t)windowId viewId:(uint64_t)viewId {
  self = [super init];
  if (self != nil) {
    self.windowId = windowId;
    self.viewId = viewId;

    NSButton *btn = [[NSButton alloc] initWithFrame:NSZeroRect];
    btn.bordered = NO;
    btn.bezelStyle = NSBezelStyleInline;
    btn.buttonType = NSButtonTypeMomentaryPushIn;
    btn.alignment = NSTextAlignmentCenter;
    btn.imageHugsTitle = YES;
    btn.target = self;
    btn.action = @selector(onClicked:);
    btn.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
    btn.font = [NSFont systemFontOfSize:12.5 weight:NSFontWeightMedium];

    Class glassClass = NSClassFromString(@"NSGlassEffectView");
    NSView *container = nil;
    if (glassClass != nil) {
      // macOS 26+ real Liquid Glass
      container = [[glassClass alloc] initWithFrame:NSZeroRect];
      SEL setContentSel = NSSelectorFromString(@"setContentView:");
      if ([container respondsToSelector:setContentSel]) {
        void (*fn)(id, SEL, NSView *) =
            (void (*)(id, SEL, NSView *))[container
                methodForSelector:setContentSel];
        fn(container, setContentSel, btn);
      } else {
        [container addSubview:btn];
      }
    } else {
      // macOS 13–15 within-window vibrancy glass blurring Layer 0 Metal
      NSVisualEffectView *vev =
          [[NSVisualEffectView alloc] initWithFrame:NSZeroRect];
      vev.material = NSVisualEffectMaterialPopover;
      vev.blendingMode = NSVisualEffectBlendingModeWithinWindow;
      vev.state = NSVisualEffectStateActive;
      vev.wantsLayer = YES;
      vev.layer.masksToBounds = YES;
      vev.layer.borderWidth = 1.0;
      vev.layer.borderColor =
          [[NSColor whiteColor] colorWithAlphaComponent:0.42].CGColor;
      [vev addSubview:btn];
      container = vev;
    }

    self.container = container;
    self.button = btn;
  }
  return self;
}

- (NSView *)view {
  return self.container;
}

- (void)applyProps:(NSDictionary *)props {
  NSString *title = props[@"title"];
  if ([title isKindOfClass:[NSString class]]) {
    self.button.title = title;
  }
  NSString *currentTitle = self.button.title ?: @"";
  NSString *symbol = props[@"symbol"];
  if ([symbol isKindOfClass:[NSString class]]) {
    if (symbol.length > 0) {
      NSImage *img = [NSImage imageWithSystemSymbolName:symbol
                               accessibilityDescription:currentTitle];
      if (img != nil) {
        NSImageSymbolConfiguration *cfg = [NSImageSymbolConfiguration
            configurationWithPointSize:currentTitle.length > 0 ? 13.0 : 15.0
                                weight:NSFontWeightMedium];
        self.button.image = [img imageWithSymbolConfiguration:cfg];
        self.button.imagePosition =
            currentTitle.length > 0 ? NSImageLeading : NSImageOnly;
      }
    } else {
      self.button.image = nil;
      self.button.imagePosition = NSNoImage;
    }
  }
  NSNumber *radiusNum = props[@"cornerRadius"];
  CGFloat radius =
      [radiusNum isKindOfClass:[NSNumber class]] ? radiusNum.doubleValue : 18.0;
  SEL setRadiusSel = NSSelectorFromString(@"setCornerRadius:");
  if ([self.container respondsToSelector:setRadiusSel]) {
    void (*fn)(id, SEL, CGFloat) =
        (void (*)(id, SEL, CGFloat))[self.container
            methodForSelector:setRadiusSel];
    fn(self.container, setRadiusSel, radius);
  } else {
    self.container.layer.cornerRadius = radius;
  }

  // Liquid Glass style: "regular" (0), "clear" (1), "tinted" (0+tint),
  // "prominent" (0+vivid tint)
  NSString *styleStr = props[@"glassStyle"];
  NSInteger glassStyleVal =
      ([styleStr isKindOfClass:[NSString class]] &&
       [styleStr isEqualToString:@"clear"])
          ? 1
          : 0;
  SEL setStyleSel = NSSelectorFromString(@"setStyle:");
  if ([self.container respondsToSelector:setStyleSel]) {
    void (*fn)(id, SEL, NSInteger) =
        (void (*)(id, SEL, NSInteger))[self.container
            methodForSelector:setStyleSel];
    fn(self.container, setStyleSel, glassStyleVal);
  } else if ([self.container isKindOfClass:[NSVisualEffectView class]]) {
    NSVisualEffectView *vev = (NSVisualEffectView *)self.container;
    vev.material = glassStyleVal == 1 ? NSVisualEffectMaterialHUDWindow
                                      : NSVisualEffectMaterialPopover;
  }

  NSNumber *tintNum = props[@"tint"];
  SEL setTintSel = NSSelectorFromString(@"setTintColor:");
  if ([tintNum isKindOfClass:[NSNumber class]]) {
    NSColor *tint =
        tintNum.unsignedIntValue != 0 ? fc_color_from_argb(tintNum.unsignedIntValue) : nil;
    if ([self.container respondsToSelector:setTintSel]) {
      void (*fn)(id, SEL, NSColor *) =
          (void (*)(id, SEL, NSColor *))[self.container
              methodForSelector:setTintSel];
      fn(self.container, setTintSel, tint);
    } else {
      self.container.layer.backgroundColor =
          tint != nil ? [tint colorWithAlphaComponent:0.28].CGColor : nil;
      self.container.layer.borderColor =
          tint != nil
              ? [tint colorWithAlphaComponent:0.45].CGColor
              : [[NSColor whiteColor] colorWithAlphaComponent:0.42].CGColor;
    }
  }

  NSNumber *fgNum = props[@"foregroundColor"];
  if ([fgNum isKindOfClass:[NSNumber class]]) {
    NSColor *fg = fc_color_from_argb(fgNum.unsignedIntValue);
    self.button.contentTintColor = fg;
    if (currentTitle.length > 0) {
      NSMutableParagraphStyle *ps = [[NSMutableParagraphStyle alloc] init];
      ps.alignment = NSTextAlignmentCenter;
      NSDictionary *attrs = @{
        NSForegroundColorAttributeName : fg,
        NSFontAttributeName :
            [NSFont systemFontOfSize:12.5 weight:NSFontWeightMedium],
        NSParagraphStyleAttributeName : ps,
      };
      self.button.attributedTitle =
          [[NSAttributedString alloc] initWithString:currentTitle
                                          attributes:attrs];
    } else {
      self.button.attributedTitle = [[NSAttributedString alloc] initWithString:@""];
    }
  }
}

- (void)layoutInBounds:(NSRect)bounds {
  if (self.button.superview != nil) {
    self.button.frame = self.button.superview.bounds;
  }
}

- (void)onClicked:(id)sender {
  fc_emit_pv_event(self.windowId, self.viewId, @"click", @"");
}

@end

#pragma mark - Registry & Lifecycle C API

void fc_platform_view_register(NSString *viewType,
                               FCPlatformViewFactory factory) {
  if (gFactories == nil) {
    gFactories = [[NSMutableDictionary alloc] init];
  }
  gFactories[viewType] = [factory copy];
}

void fc_platform_view_register_builtins(void) {
  static dispatch_once_t once;
  dispatch_once(&once, ^{
    fc_platform_view_register(
        @"text_field",
        ^id<FCPlatformViewHandler>(uint64_t windowId, uint64_t viewId,
                                   NSDictionary *props) {
          return [[FCTextFieldHandler alloc] initWithWindow:windowId
                                                     viewId:viewId];
        });
    fc_platform_view_register(
        @"text_area",
        ^id<FCPlatformViewHandler>(uint64_t windowId, uint64_t viewId,
                                   NSDictionary *props) {
          return [[FCTextAreaHandler alloc] initWithWindow:windowId
                                                    viewId:viewId];
        });
    fc_platform_view_register(
        @"glass_button",
        ^id<FCPlatformViewHandler>(uint64_t windowId, uint64_t viewId,
                                   NSDictionary *props) {
          return [[FCGlassButtonHandler alloc] initWithWindow:windowId
                                                       viewId:viewId];
        });
    fc_webview_register();
  });
}

uint64_t fc_platform_view_create(uint64_t window, const char *view_type,
                                 const char *props_json) {
  if (view_type == NULL) return 0;
  NSString *type = [NSString stringWithUTF8String:view_type];
  NSDictionary *props = fc_parse_json_dict(props_json);
  uint64_t viewId = atomic_fetch_add(&gNextPlatformViewId, 1);
  __block uint64_t result = 0;
  fc_on_main_sync(^{
    fc_platform_view_register_builtins();
    FCWindowHost *host = fc_lookup_host(window);
    FCPlatformViewFactory factory = gFactories[type];
    if (host == nil || host.platformHostView == nil || factory == nil) return;

    id<FCPlatformViewHandler> handler = factory(window, viewId, props);
    if (handler == nil || handler.view == nil) return;

    FCPlatformClipView *clipView =
        [[FCPlatformClipView alloc] initWithFrame:NSZeroRect];
    clipView.hidden = YES;
    [clipView addSubview:handler.view];
    [host.platformHostView addSubview:clipView];

    FCPlatformSlot *slot = [[FCPlatformSlot alloc] init];
    slot.viewId = viewId;
    slot.windowId = window;
    slot.clipView = clipView;
    slot.handler = handler;

    if (gPlatformSlots == nil) {
      gPlatformSlots = [[NSMutableDictionary alloc] init];
    }
    gPlatformSlots[@(viewId)] = slot;
    [handler applyProps:props];
    result = viewId;
  });
  return result;
}

void fc_platform_view_update(uint64_t view_id, const char *props_json) {
  NSDictionary *props = fc_parse_json_dict(props_json);
  dispatch_async(dispatch_get_main_queue(), ^{
    FCPlatformSlot *slot = gPlatformSlots[@(view_id)];
    if (slot != nil) [slot.handler applyProps:props];
  });
}

void fc_platform_view_invoke(uint64_t view_id, const char *method,
                             const char *payload) {
  if (method == NULL) return;
  NSString *m = [NSString stringWithUTF8String:method];
  NSString *p = payload != NULL ? [NSString stringWithUTF8String:payload] : @"";
  dispatch_async(dispatch_get_main_queue(), ^{
    FCPlatformSlot *slot = gPlatformSlots[@(view_id)];
    if (slot != nil &&
        [slot.handler respondsToSelector:@selector(invokeMethod:payload:)]) {
      [slot.handler invokeMethod:m payload:p];
    }
  });
}

void fc_platform_view_destroy(uint64_t view_id) {
  dispatch_async(dispatch_get_main_queue(), ^{
    FCPlatformSlot *slot = gPlatformSlots[@(view_id)];
    if (slot == nil) return;
    if ([slot.handler respondsToSelector:@selector(teardown)]) {
      [slot.handler teardown];
    }
    [slot.clipView removeFromSuperview];
    [gPlatformSlots removeObjectForKey:@(view_id)];
  });
}

void fc_platform_view_blur(uint64_t window) {
  dispatch_async(dispatch_get_main_queue(), ^{
    FCWindowHost *host = fc_lookup_host(window);
    if (host != nil && host.window != nil && host.view != nil) {
      if (host.window.firstResponder != (NSResponder *)host.view) {
        [host.window makeFirstResponder:(NSResponder *)host.view];
      }
    }
  });
}

#pragma mark - Per-Frame Placement Helpers

void fc_platform_view_hide_all_for_window(uint64_t window) {
  if (gPlatformSlots.count == 0) return;
  [CATransaction begin];
  [CATransaction setDisableActions:YES];
  for (FCPlatformSlot *slot in gPlatformSlots.allValues) {
    if (slot.windowId == window && !slot.clipView.isHidden) {
      slot.clipView.hidden = YES;
    }
  }
  [CATransaction commit];
}

void fc_platform_view_begin_frame(uint64_t window) {
  for (FCPlatformSlot *slot in gPlatformSlots.allValues) {
    if (slot.windowId == window) slot.placedThisFrame = NO;
  }
}

BOOL fc_platform_view_place(uint64_t window, uint64_t viewId, NSRect rect,
                            CGFloat cornerRadius, BOOL hasClip, NSRect clipRect,
                            NSRect *outVisibleRect) {
  FCPlatformSlot *slot = gPlatformSlots[@(viewId)];
  if (slot == nil || slot.windowId != window) return NO;
  slot.placedThisFrame = YES;
  NSRect visRect = hasClip ? NSIntersectionRect(rect, clipRect) : rect;
  if (visRect.size.width < 1.0 || visRect.size.height < 1.0) {
    slot.clipView.hidden = YES;
    return NO;
  }
  slot.clipView.hidden = NO;
  slot.clipView.frame = visRect;
  slot.clipView.layer.cornerRadius = cornerRadius;
  NSRect innerFrame = NSMakeRect(rect.origin.x - visRect.origin.x,
                                 rect.origin.y - visRect.origin.y,
                                 rect.size.width, rect.size.height);
  slot.handler.view.frame = innerFrame;
  if ([slot.handler respondsToSelector:@selector(layoutInBounds:)]) {
    [slot.handler layoutInBounds:innerFrame];
  }
  if (outVisibleRect != NULL) *outVisibleRect = visRect;
  return YES;
}

void fc_platform_view_end_frame(uint64_t window) {
  for (FCPlatformSlot *slot in gPlatformSlots.allValues) {
    if (slot.windowId == window && !slot.placedThisFrame) {
      slot.clipView.hidden = YES;
    }
  }
}

void fc_platform_view_refresh_accent(void) {
  NSColor *accent = fc_app_accent_color();
  NSColor *caretColor = accent != nil ? accent : [NSColor controlAccentColor];
  for (FCPlatformSlot *slot in gPlatformSlots.allValues) {
    if ([slot.handler isKindOfClass:[FCTextFieldHandler class]]) {
      FCTextFieldHandler *tf = (FCTextFieldHandler *)slot.handler;
      if ([tf.field.currentEditor isKindOfClass:[NSTextView class]]) {
        NSTextView *ed = (NSTextView *)tf.field.currentEditor;
        ed.insertionPointColor = caretColor;
        NSMutableDictionary *attrs = [@{
          NSBackgroundColorAttributeName : accent != nil
              ? [accent colorWithAlphaComponent:0.24]
              : [NSColor selectedTextBackgroundColor],
        } mutableCopy];
        if (tf.field.textColor != nil) {
          attrs[NSForegroundColorAttributeName] = tf.field.textColor;
        }
        ed.selectedTextAttributes = attrs;
      }
    } else if ([slot.handler isKindOfClass:[FCTextAreaHandler class]]) {
      FCTextAreaHandler *ta = (FCTextAreaHandler *)slot.handler;
      ta.textView.insertionPointColor = caretColor;
      NSMutableDictionary *attrs = [@{
        NSBackgroundColorAttributeName : accent != nil
            ? [accent colorWithAlphaComponent:0.24]
            : [NSColor selectedTextBackgroundColor],
      } mutableCopy];
      if (ta.textView.textColor != nil) {
        attrs[NSForegroundColorAttributeName] = ta.textView.textColor;
      }
      ta.textView.selectedTextAttributes = attrs;
    }
  }
}
