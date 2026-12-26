#import "fc_macos_internal.h"

#include <string.h>

@interface FCMenuTarget : NSObject
@property(nonatomic, assign) uint64_t windowId;
@property(nonatomic, assign) uint32_t requestId;
- (void)onMenuItemSelected:(NSMenuItem *)sender;
@end

@implementation FCMenuTarget

- (void)onMenuItemSelected:(NSMenuItem *)sender {
  FcEvent event;
  memset(&event, 0, sizeof(event));
  event.window = self.windowId;
  event.type = FC_EVENT_MENU_SELECT;
  event.flags = (int32_t)sender.tag;
  event.key_code = self.requestId;
  fc_emit(&event);
}

@end

static FCMenuTarget *gActiveMenuTarget = nil;

void fc_show_context_menu(uint64_t window, double x, double y,
                          uint32_t request_id, const char *items_spec) {
  if (items_spec == NULL) return;
  NSString *spec = [NSString stringWithUTF8String:items_spec];
  if (spec == nil || spec.length == 0) return;
  dispatch_async(dispatch_get_main_queue(), ^{
    FCWindowHost *host = fc_lookup_host(window);
    if (host == nil || host.view == nil) return;

    NSMenu *menu = [[NSMenu alloc] initWithTitle:@""];
    menu.autoenablesItems = NO;

    FCMenuTarget *target = [[FCMenuTarget alloc] init];
    target.windowId = window;
    target.requestId = request_id;
    gActiveMenuTarget = target;

    NSArray<NSString *> *lines = [spec componentsSeparatedByString:@"\n"];
    NSInteger itemIndex = 0;
    for (NSString *line in lines) {
      if (line.length == 0) continue;
      NSArray<NSString *> *parts = [line componentsSeparatedByString:@"\t"];
      NSString *kind = parts.count > 0 ? parts[0] : @"item";
      if ([kind isEqualToString:@"sep"]) {
        [menu addItem:[NSMenuItem separatorItem]];
        itemIndex += 1;
        continue;
      }
      NSString *title = parts.count > 1 ? parts[1] : @"";
      BOOL enabled = parts.count > 2 ? [parts[2] isEqualToString:@"1"] : YES;
      BOOL checked = parts.count > 3 ? [parts[3] isEqualToString:@"1"] : NO;
      NSString *shortcut = parts.count > 4 ? parts[4] : @"";

      NSString *keyEquiv = @"";
      NSEventModifierFlags mask = 0;
      if (shortcut.length > 0) {
        NSString *s = shortcut;
        if ([s containsString:@"⌘"]) {
          mask |= NSEventModifierFlagCommand;
          s = [s stringByReplacingOccurrencesOfString:@"⌘" withString:@""];
        }
        if ([s containsString:@"⇧"]) {
          mask |= NSEventModifierFlagShift;
          s = [s stringByReplacingOccurrencesOfString:@"⇧" withString:@""];
        }
        if ([s containsString:@"⌥"]) {
          mask |= NSEventModifierFlagOption;
          s = [s stringByReplacingOccurrencesOfString:@"⌥" withString:@""];
        }
        if ([s containsString:@"⌃"]) {
          mask |= NSEventModifierFlagControl;
          s = [s stringByReplacingOccurrencesOfString:@"⌃" withString:@""];
        }
        keyEquiv = s.lowercaseString;
      }

      NSMenuItem *item =
          [[NSMenuItem alloc] initWithTitle:title
                                     action:@selector(onMenuItemSelected:)
                              keyEquivalent:keyEquiv];
      if (mask != 0) item.keyEquivalentModifierMask = mask;
      item.target = target;
      item.tag = itemIndex;
      item.enabled = enabled;
      item.state = checked ? NSControlStateValueOn : NSControlStateValueOff;
      [menu addItem:item];
      itemIndex += 1;
    }

    [menu popUpMenuPositioningItem:nil
                        atLocation:NSMakePoint(x, y)
                            inView:(NSView *)host.view];
  });
}

int32_t fc_open_url(const char *url) {
  if (url == NULL) return 0;
  NSString *raw = [NSString stringWithUTF8String:url];
  if (raw == nil) return 0;
  NSURL *parsed = [NSURL URLWithString:raw];
  if (parsed == nil) return 0;
  NSString *scheme = parsed.scheme.lowercaseString;
  if (![scheme isEqualToString:@"https"] && ![scheme isEqualToString:@"http"]) {
    return 0;
  }
  __block BOOL ok = NO;
  fc_on_main_sync(^{
    ok = [[NSWorkspace sharedWorkspace] openURL:parsed];
  });
  return ok ? 1 : 0;
}

void fc_set_clipboard_text(const char *text) {
  if (text == NULL) return;
  NSString *value = [NSString stringWithUTF8String:text];
  if (value == nil) return;
  fc_on_main_sync(^{
    NSPasteboard *pb = [NSPasteboard generalPasteboard];
    [pb clearContents];
    [pb setString:value forType:NSPasteboardTypeString];
  });
}

char *fc_get_clipboard_text(void) {
  __block char *result = NULL;
  fc_on_main_sync(^{
    NSPasteboard *pb = [NSPasteboard generalPasteboard];
    NSString *value = [pb stringForType:NSPasteboardTypeString];
    if (value != nil) {
      result = strdup(value.UTF8String);
    }
  });
  return result;
}

static NSColor *gAppAccentColor = nil;

NSColor *fc_app_accent_color(void) {
  return gAppAccentColor;
}

@interface FCAppMenuTarget : NSObject
- (void)onAppMenuItem:(NSMenuItem *)sender;
@end

@implementation FCAppMenuTarget

- (void)onAppMenuItem:(NSMenuItem *)sender {
  NSString *itemId =
      [sender.representedObject isKindOfClass:[NSString class]]
          ? (NSString *)sender.representedObject
          : @"";
  FcEvent event;
  memset(&event, 0, sizeof(event));
  event.window = 0;
  event.type = FC_EVENT_APP_MENU_SELECT;
  event.text = strdup(itemId.UTF8String);
  fc_emit(&event);
}

@end

static FCAppMenuTarget *gAppMenuTarget = nil;

static void fc_parse_shortcut(NSString *shortcut, NSString **outKey,
                              NSEventModifierFlags *outMask) {
  NSString *keyEquiv = @"";
  NSEventModifierFlags mask = 0;
  if ([shortcut isKindOfClass:[NSString class]] && shortcut.length > 0) {
    NSString *s = shortcut;
    if ([s containsString:@"⌘"]) {
      mask |= NSEventModifierFlagCommand;
      s = [s stringByReplacingOccurrencesOfString:@"⌘" withString:@""];
    }
    if ([s containsString:@"⇧"]) {
      mask |= NSEventModifierFlagShift;
      s = [s stringByReplacingOccurrencesOfString:@"⇧" withString:@""];
    }
    if ([s containsString:@"⌥"]) {
      mask |= NSEventModifierFlagOption;
      s = [s stringByReplacingOccurrencesOfString:@"⌥" withString:@""];
    }
    if ([s containsString:@"⌃"]) {
      mask |= NSEventModifierFlagControl;
      s = [s stringByReplacingOccurrencesOfString:@"⌃" withString:@""];
    }
    keyEquiv = s.lowercaseString;
  }
  *outKey = keyEquiv;
  *outMask = mask;
}

static SEL fc_os_menu_selector(NSString *itemId) {
  if ([itemId isEqualToString:@"os:about"]) return @selector(orderFrontStandardAboutPanel:);
  if ([itemId isEqualToString:@"os:hide"]) return @selector(hide:);
  if ([itemId isEqualToString:@"os:hideOthers"]) return @selector(hideOtherApplications:);
  if ([itemId isEqualToString:@"os:showAll"]) return @selector(unhideAllApplications:);
  if ([itemId isEqualToString:@"os:quit"]) return @selector(terminate:);
  if ([itemId isEqualToString:@"os:undo"]) return @selector(undo:);
  if ([itemId isEqualToString:@"os:redo"]) return @selector(redo:);
  if ([itemId isEqualToString:@"os:cut"]) return @selector(cut:);
  if ([itemId isEqualToString:@"os:copy"]) return @selector(copy:);
  if ([itemId isEqualToString:@"os:paste"]) return @selector(paste:);
  if ([itemId isEqualToString:@"os:selectAll"]) return @selector(selectAll:);
  if ([itemId isEqualToString:@"os:minimize"]) return @selector(performMiniaturize:);
  if ([itemId isEqualToString:@"os:zoom"]) return @selector(performZoom:);
  if ([itemId isEqualToString:@"os:close"]) return @selector(performClose:);
  return NULL;
}

void fc_set_app_menu(const char *menu_json) {
  if (menu_json == NULL || menu_json[0] == '\0') return;
  NSData *data = [NSData dataWithBytes:menu_json length:strlen(menu_json)];
  id parsed = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
  if (![parsed isKindOfClass:[NSArray class]]) return;
  NSArray *sections = (NSArray *)parsed;

  dispatch_async(dispatch_get_main_queue(), ^{
    if (gAppMenuTarget == nil) {
      gAppMenuTarget = [[FCAppMenuTarget alloc] init];
    }
    NSMenu *mainMenu = [[NSMenu alloc] initWithTitle:@"Main Menu"];
    NSMenu *windowsMenu = nil;

    for (NSDictionary *sec in sections) {
      if (![sec isKindOfClass:[NSDictionary class]]) continue;
      NSString *secTitle =
          [sec[@"title"] isKindOfClass:[NSString class]] ? sec[@"title"] : @"";
      NSArray *items =
          [sec[@"items"] isKindOfClass:[NSArray class]] ? sec[@"items"] : @[];

      NSMenuItem *topItem = [[NSMenuItem alloc] initWithTitle:secTitle
                                                       action:nil
                                                keyEquivalent:@""];
      NSMenu *submenu = [[NSMenu alloc] initWithTitle:secTitle];
      BOOL hasOsResponderItems = NO;
      for (NSDictionary *it in items) {
        if ([it isKindOfClass:[NSDictionary class]] &&
            [it[@"id"] isKindOfClass:[NSString class]] &&
            [(NSString *)it[@"id"] hasPrefix:@"os:"]) {
          hasOsResponderItems = YES;
          break;
        }
      }
      submenu.autoenablesItems = hasOsResponderItems;

      for (NSDictionary *it in items) {
        if (![it isKindOfClass:[NSDictionary class]]) continue;
        if ([it[@"separator"] boolValue]) {
          [submenu addItem:[NSMenuItem separatorItem]];
          continue;
        }
        NSString *itemId =
            [it[@"id"] isKindOfClass:[NSString class]] ? it[@"id"] : @"";
        NSString *title =
            [it[@"title"] isKindOfClass:[NSString class]] ? it[@"title"] : @"";
        BOOL enabled = it[@"enabled"] != nil ? [it[@"enabled"] boolValue] : YES;
        BOOL checked = [it[@"checked"] boolValue];
        NSString *shortcut =
            [it[@"shortcut"] isKindOfClass:[NSString class]] ? it[@"shortcut"]
                                                             : @"";
        NSString *keyEquiv = @"";
        NSEventModifierFlags mask = 0;
        fc_parse_shortcut(shortcut, &keyEquiv, &mask);

        SEL osSel = fc_os_menu_selector(itemId);
        NSMenuItem *menuItem = [[NSMenuItem alloc]
            initWithTitle:title
                   action:osSel != NULL ? osSel : @selector(onAppMenuItem:)
            keyEquivalent:keyEquiv];
        if (mask != 0) menuItem.keyEquivalentModifierMask = mask;
        if (osSel == NULL) {
          menuItem.target = gAppMenuTarget;
          menuItem.representedObject = itemId;
          menuItem.enabled = enabled;
        } else {
          // Standard responder chain items (Cut/Copy/Paste/Quit/Minimize)
          menuItem.enabled = enabled;
        }
        menuItem.state = checked ? NSControlStateValueOn : NSControlStateValueOff;
        [submenu addItem:menuItem];
      }

      topItem.submenu = submenu;
      [mainMenu addItem:topItem];
      if ([sec[@"isWindowMenu"] boolValue]) {
        windowsMenu = submenu;
      }
    }

    [NSApp setMainMenu:mainMenu];
    if (windowsMenu != nil) {
      [NSApp setWindowsMenu:windowsMenu];
    }
  });
}

void fc_set_accent_color(uint32_t argb) {
  fc_on_main_sync(^{
    // Clean any previously persisted per-app AppleAccentColor overrides so
    // macOS NSMenu always respects the user's real System Settings accent
    // instead of getting stuck on a stale launch-time color.
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    if ([defaults objectForKey:@"AppleAccentColor"] != nil) {
      [defaults removeObjectForKey:@"AppleAccentColor"];
    }
    if ([defaults objectForKey:@"AppleHighlightColor"] != nil) {
      [defaults removeObjectForKey:@"AppleHighlightColor"];
    }
    gAppAccentColor = argb == 0 ? nil : fc_color_from_argb(argb);
    fc_platform_view_refresh_accent();
  });
}

void fc_set_cursor(uint64_t window, int32_t cursor) {
  dispatch_async(dispatch_get_main_queue(), ^{
    if (fc_lookup_host(window) == nil) return;
    NSCursor *nativeCursor = [NSCursor arrowCursor];
    switch (cursor) {
      case FC_CURSOR_POINTING_HAND:
        nativeCursor = [NSCursor pointingHandCursor];
        break;
      case FC_CURSOR_TEXT:
        nativeCursor = [NSCursor IBeamCursor];
        break;
      case FC_CURSOR_RESIZE_LEFT_RIGHT:
        nativeCursor = [NSCursor resizeLeftRightCursor];
        break;
      default:
        nativeCursor = [NSCursor arrowCursor];
        break;
    }
    [nativeCursor set];
  });
}
