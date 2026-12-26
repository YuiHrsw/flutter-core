#ifndef FLUTTER_CORE_MACOS_INTERNAL_H
#define FLUTTER_CORE_MACOS_INTERNAL_H

#import <Cocoa/Cocoa.h>
#import <Metal/Metal.h>
#import <QuartzCore/QuartzCore.h>
#include <pthread.h>

#include "../abi.h"

@class FCView;
@class FCPlatformHostView;
@class FCOverlayView;

@interface FCWindow : NSWindow
@property(nonatomic, weak) FCView *fcView;
@end

@interface FCWindowHost : NSObject <NSWindowDelegate> {
@public
  pthread_mutex_t _bufferLock;
  float *_instances;
  uint32_t _instanceCount;
  uint32_t _instanceCapacity;
}
@property(nonatomic, strong) FCWindow *window;
@property(nonatomic, strong) FCView *view;
@property(nonatomic, strong) FCPlatformHostView *platformHostView;
@property(nonatomic, strong) FCOverlayView *overlayView;
@property(nonatomic, assign) uint64_t windowId;
@end

// Core event & utility helpers (implemented in fc_macos.m)
void fc_emit(FcEvent *event);
void fc_emit_simple(uint64_t window, int32_t type, double x, double y,
                    double dx, double dy);
void fc_emit_pv_event(uint64_t window, uint64_t view_id, NSString *kind,
                      NSString *payload);
void fc_emit_pv_focus(uint64_t window, uint64_t view_id, BOOL focused);
void fc_on_main_sync(dispatch_block_t block);
uint32_t fc_modifiers(NSEventModifierFlags flags);
FCWindowHost *fc_lookup_host(uint64_t window_id);
NSColor *fc_color_from_argb(uint32_t argb);
NSColor *fc_app_accent_color(void);
NSDictionary *fc_parse_json_dict(const char *json);

// Metal rendering & Layer 2 overlay (implemented in fc_metal.m)
void fc_gpu_init(void);
void fc_render_metal_layer(CAMetalLayer *layer, NSSize boundsSize,
                           const float *instances, uint32_t count);

@interface FCOverlayView : NSView
@property(nonatomic, weak) FCView *baseView;
@property(nonatomic, strong) CAMetalLayer *metalLayer;
@property(nonatomic, strong) NSArray<NSValue *> *hitRects;
@property(nonatomic, strong) NSTrackingArea *trackingArea;
- (instancetype)initWithFrame:(NSRect)frame baseView:(FCView *)baseView;
- (void)updateDrawableSize;
- (void)renderInstances:(const float *)instances count:(uint32_t)count;
@end

// PlatformView plugin protocol & Layer 1 host (implemented in fc_platform_view.m)
@protocol FCPlatformViewHandler <NSObject>
@property(nonatomic, readonly) NSView *view;
- (void)applyProps:(NSDictionary *)props;
@optional
- (void)invokeMethod:(NSString *)method payload:(NSString *)payload;
- (void)layoutInBounds:(NSRect)bounds;
- (void)teardown;
@end

typedef id<FCPlatformViewHandler> (^FCPlatformViewFactory)(
    uint64_t windowId, uint64_t viewId, NSDictionary *props);

@interface FCPlatformHostView : NSView
@end

void fc_platform_view_register(NSString *viewType,
                               FCPlatformViewFactory factory);
void fc_platform_view_register_builtins(void);
void fc_webview_register(void);

// Per-frame Layer 1 placement hooks invoked by fc_submit_frame
void fc_platform_view_hide_all_for_window(uint64_t window);
void fc_platform_view_begin_frame(uint64_t window);
BOOL fc_platform_view_place(uint64_t window, uint64_t viewId, NSRect rect,
                            CGFloat cornerRadius, BOOL hasClip, NSRect clipRect,
                            NSRect *outVisibleRect);
void fc_platform_view_end_frame(uint64_t window);
void fc_platform_view_refresh_accent(void);

#endif
