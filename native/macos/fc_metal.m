#import "fc_macos_internal.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static id<MTLDevice> gDevice = nil;
static id<MTLCommandQueue> gCommandQueue = nil;
static id<MTLRenderPipelineState> gPipeline = nil;
static id<MTLSamplerState> gSampler = nil;
static id<MTLTexture> gAtlasTexture = nil;
static bool gGPUReady = false;

static pthread_mutex_t gAtlasLock = PTHREAD_MUTEX_INITIALIZER;
static uint8_t *gAtlasCPU = NULL;
static bool gAtlasDirty = true;

static NSString *fc_shader_source(void) {
  return [[NSArray arrayWithObjects:
      @"#include <metal_stdlib>",
      @"using namespace metal;",
      @"",
      @"struct VOut {",
      @"  float4 position [[position]];",
      @"  float2 uv;",
      @"  float2 world;",
      @"  float instanceIndex [[center_no_perspective]];",
      @"};",
      @"",
      @"vertex VOut fc_vertex(uint vid [[vertex_id]],",
      @"                      uint iid [[instance_id]],",
      @"                      const device float *instances [[buffer(0)]],",
      @"                      constant float *uniforms [[buffer(1)]]) {",
      @"  const device float *d = instances + iid * 40;",
      @"  float2 cornerTable[6] = { float2(0.0, 0.0), float2(1.0, 0.0), float2(0.0, 1.0), float2(1.0, 0.0), float2(1.0, 1.0), float2(0.0, 1.0) };",
      @"  float2 corner = cornerTable[vid % 6];",
      @"  float inflate = d[0] < 0.5 ? max(d[29], 1.0) : 0.0;",
      @"  float x = d[1] - inflate;",
      @"  float y = d[2] - inflate;",
      @"  float w = d[3] + 2.0 * inflate;",
      @"  float h = d[4] + 2.0 * inflate;",
      @"  float2 world = float2(x + corner.x * w, y + corner.y * h);",
      @"  VOut out;",
      @"  out.position = float4(world.x / uniforms[0] * 2.0 - 1.0, 1.0 - world.y / uniforms[1] * 2.0, 0.0, 1.0);",
      @"  out.uv = mix(float2(d[30], d[31]), float2(d[32], d[33]), corner);",
      @"  out.world = world;",
      @"  out.instanceIndex = float(iid);",
      @"  return out;",
      @"}",
      @"",
      @"static float rounded_box(float2 p, float2 half_size, float4 radii) {",
      @"  float r;",
      @"  if (p.y < 0.0) {",
      @"    r = p.x < 0.0 ? radii.x : radii.y;",
      @"  } else {",
      @"    r = p.x < 0.0 ? radii.w : radii.z;",
      @"  }",
      @"  r = clamp(r, 0.0, min(half_size.x, half_size.y));",
      @"  float2 q = abs(p) - half_size + r;",
      @"  return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r;",
      @"}",
      @"",
      @"static float shadow_mask(float distance, float sigma) {",
      @"  float t = clamp(1.7 * distance / max(sigma, 0.25), -12.0, 12.0);",
      @"  return 1.0 / (1.0 + exp(t));",
      @"}",
      @"",
      @"fragment float4 fc_fragment(VOut in [[stage_in]],",
      @"                            const device float *instances [[buffer(0)]],",
      @"                            texture2d<float> atlas [[texture(0)]],",
      @"                            sampler atlasSampler [[sampler(0)]]) {",
      @"  uint iid = uint(round(in.instanceIndex));",
      @"  const device float *d = instances + iid * 40;",
      @"  float4 color = float4(0.0);",
      @"  if (d[0] < 0.5) {",
      @"    float2 origin = float2(d[1], d[2]);",
      @"    float2 half_size = float2(d[3], d[4]) * 0.5;",
      @"    float2 center = origin + half_size;",
      @"    float4 radii = min(float4(d[5], d[6], d[7], d[8]), float4(min(half_size.x, half_size.y)));",
      @"    float2 p = in.world - center;",
      @"    float base_distance = rounded_box(p, half_size, radii);",
      @"    float aa = max(max(abs(dfdx(in.world.x)), abs(dfdy(in.world.y))), 0.0001);",
      @"    float fill_mask = clamp(0.5 - base_distance / aa, 0.0, 1.0);",
      @"    float2 shadow_offset = float2(d[27], d[28]);",
      @"    float shadow_distance = rounded_box(p - shadow_offset, half_size, radii);",
      @"    float shadow_alpha = d[25] * shadow_mask(shadow_distance, max(d[26] * 0.5, 0.5));",
      @"    color = float4(d[22] * shadow_alpha, d[23] * shadow_alpha, d[24] * shadow_alpha, shadow_alpha);",
      @"    float t = d[4] > 0.0 ? clamp((in.world.y - origin.y) / d[4], 0.0, 1.0) : 0.0;",
      @"    float3 fill_rgb = mix(float3(d[9], d[10], d[11]), float3(d[13], d[14], d[15]), t);",
      @"    float fill_a = mix(d[12], d[16], t);",
      @"    float4 fill_pm = float4(fill_rgb * fill_a, fill_a);",
      @"    float border_width = min(d[21], min(half_size.x, half_size.y));",
      @"    float4 surface_pm = fill_pm;",
      @"    if (border_width > 0.0 && d[20] > 0.0) {",
      @"      float4 inner_radii = max(radii - float4(border_width), float4(0.0));",
      @"      float inner_distance = rounded_box(p, half_size - float2(border_width), inner_radii);",
      @"      float border_t = clamp(0.5 + inner_distance / aa, 0.0, 1.0);",
      @"      float border_a = d[20];",
      @"      float4 border_pm = float4(float3(d[17], d[18], d[19]) * border_a, border_a);",
      @"      float4 border_over_fill = border_pm + fill_pm * (1.0 - border_a);",
      @"      surface_pm = mix(fill_pm, border_over_fill, border_t);",
      @"    }",
      @"    surface_pm *= fill_mask;",
      @"    color = surface_pm + color * (1.0 - surface_pm.a);",
      @"  } else {",
      @"    float coverage = atlas.sample(atlasSampler, in.uv).r * d[12];",
      @"    color = float4(d[9] * coverage, d[10] * coverage, d[11] * coverage, coverage);",
      @"  }",
      @"  if (d[39] > 0.5) {",
      @"    float2 clip_center = float2(d[34], d[35]) + float2(d[36], d[37]) * 0.5;",
      @"    float2 clip_half = float2(d[36], d[37]) * 0.5;",
      @"    float clip_radius = clamp(d[38], 0.0, min(clip_half.x, clip_half.y));",
      @"    float clip_distance = rounded_box(in.world - clip_center, clip_half, float4(clip_radius));",
      @"    float clip_aa = max(max(abs(dfdx(in.world.x)), abs(dfdy(in.world.y))), 0.0001);",
      @"    color *= clamp(0.5 - clip_distance / clip_aa, 0.0, 1.0);",
      @"  }",
      @"  return color;",
      @"}",
      nil] componentsJoinedByString:@"\n"];
}

void fc_gpu_init(void) {
  if (gGPUReady) return;
  gDevice = MTLCreateSystemDefaultDevice();
  if (gDevice == nil) {
    fprintf(stderr, "[flutter_core] Metal device is unavailable.\n");
    abort();
  }
  gCommandQueue = [gDevice newCommandQueue];
  NSError *error = nil;
  id<MTLLibrary> library = [gDevice newLibraryWithSource:fc_shader_source()
                                                 options:nil
                                                   error:&error];
  if (library == nil) {
    fprintf(stderr, "[flutter_core] Metal shader compilation failed: %s\n",
            error.localizedDescription.UTF8String);
    abort();
  }
  MTLRenderPipelineDescriptor *descriptor =
      [[MTLRenderPipelineDescriptor alloc] init];
  descriptor.vertexFunction = [library newFunctionWithName:@"fc_vertex"];
  descriptor.fragmentFunction = [library newFunctionWithName:@"fc_fragment"];
  descriptor.colorAttachments[0].pixelFormat = MTLPixelFormatBGRA8Unorm;
  MTLRenderPipelineColorAttachmentDescriptor *attachment =
      descriptor.colorAttachments[0];
  attachment.blendingEnabled = YES;
  attachment.sourceRGBBlendFactor = MTLBlendFactorOne;
  attachment.destinationRGBBlendFactor = MTLBlendFactorOneMinusSourceAlpha;
  attachment.rgbBlendOperation = MTLBlendOperationAdd;
  attachment.sourceAlphaBlendFactor = MTLBlendFactorOne;
  attachment.destinationAlphaBlendFactor = MTLBlendFactorOneMinusSourceAlpha;
  attachment.alphaBlendOperation = MTLBlendOperationAdd;
  error = nil;
  gPipeline = [gDevice newRenderPipelineStateWithDescriptor:descriptor
                                                     error:&error];
  if (gPipeline == nil) {
    fprintf(stderr, "[flutter_core] Metal pipeline creation failed: %s\n",
            error.localizedDescription.UTF8String);
    abort();
  }
  MTLSamplerDescriptor *samplerDescriptor = [[MTLSamplerDescriptor alloc] init];
  samplerDescriptor.minFilter = MTLSamplerMinMagFilterLinear;
  samplerDescriptor.magFilter = MTLSamplerMinMagFilterLinear;
  samplerDescriptor.sAddressMode = MTLSamplerAddressModeClampToEdge;
  samplerDescriptor.tAddressMode = MTLSamplerAddressModeClampToEdge;
  gSampler = [gDevice newSamplerStateWithDescriptor:samplerDescriptor];
  MTLTextureDescriptor *textureDescriptor = [MTLTextureDescriptor
      texture2DDescriptorWithPixelFormat:MTLPixelFormatR8Unorm
                                   width:FC_ATLAS_SIZE
                                  height:FC_ATLAS_SIZE
                               mipmapped:NO];
  textureDescriptor.usage = MTLTextureUsageShaderRead;
  textureDescriptor.storageMode = MTLStorageModeShared;
  gAtlasTexture = [gDevice newTextureWithDescriptor:textureDescriptor];
  gGPUReady = true;
}

void fc_atlas_upload(const uint8_t *pixels, uint32_t width, uint32_t height) {
  if (pixels == NULL || width != FC_ATLAS_SIZE || height != FC_ATLAS_SIZE) {
    fprintf(stderr, "[flutter_core] Invalid atlas upload (%ux%u).\n", width,
            height);
    abort();
  }
  pthread_mutex_lock(&gAtlasLock);
  if (gAtlasCPU == NULL) {
    gAtlasCPU = calloc((size_t)FC_ATLAS_SIZE * FC_ATLAS_SIZE, 1);
    if (gAtlasCPU == NULL) abort();
  }
  memcpy(gAtlasCPU, pixels, (size_t)FC_ATLAS_SIZE * FC_ATLAS_SIZE);
  gAtlasDirty = true;
  pthread_mutex_unlock(&gAtlasLock);
}

void fc_render_metal_layer(CAMetalLayer *layer, NSSize boundsSize,
                           const float *instances, uint32_t count) {
  if (layer == nil || boundsSize.width <= 0 || boundsSize.height <= 0) return;
  fc_gpu_init();
  id<CAMetalDrawable> drawable = [layer nextDrawable];
  if (drawable == nil) return;
  id<MTLBuffer> instanceBuffer = nil;
  if (count > 0 && instances != NULL) {
    instanceBuffer = [gDevice
        newBufferWithBytes:instances
                    length:(NSUInteger)count * 40 * sizeof(float)
                   options:MTLResourceStorageModeShared];
  }

  pthread_mutex_lock(&gAtlasLock);
  if (gAtlasDirty && gAtlasCPU != NULL) {
    [gAtlasTexture replaceRegion:MTLRegionMake2D(0, 0, FC_ATLAS_SIZE, FC_ATLAS_SIZE)
                     mipmapLevel:0
                       withBytes:gAtlasCPU
                     bytesPerRow:FC_ATLAS_SIZE];
    gAtlasDirty = false;
  }
  pthread_mutex_unlock(&gAtlasLock);

  MTLRenderPassDescriptor *pass = [MTLRenderPassDescriptor renderPassDescriptor];
  pass.colorAttachments[0].texture = drawable.texture;
  pass.colorAttachments[0].loadAction = MTLLoadActionClear;
  pass.colorAttachments[0].storeAction = MTLStoreActionStore;
  pass.colorAttachments[0].clearColor = MTLClearColorMake(0.0, 0.0, 0.0, 0.0);
  id<MTLCommandBuffer> commandBuffer = [gCommandQueue commandBuffer];
  id<MTLRenderCommandEncoder> encoder =
      [commandBuffer renderCommandEncoderWithDescriptor:pass];
  if (count > 0 && instanceBuffer != nil) {
    [encoder setRenderPipelineState:gPipeline];
    [encoder setVertexBuffer:instanceBuffer offset:0 atIndex:0];
    [encoder setFragmentBuffer:instanceBuffer offset:0 atIndex:0];
    float uniforms[4] = {(float)boundsSize.width, (float)boundsSize.height,
                         (float)layer.contentsScale, 0};
    [encoder setVertexBytes:uniforms length:sizeof(uniforms) atIndex:1];
    [encoder setFragmentTexture:gAtlasTexture atIndex:0];
    [encoder setFragmentSamplerState:gSampler atIndex:0];
    [encoder drawPrimitives:MTLPrimitiveTypeTriangle
                vertexStart:0
                vertexCount:6
              instanceCount:count];
  }
  [encoder endEncoding];
  [commandBuffer presentDrawable:drawable];
  [commandBuffer commit];
}

// Layer 2: Transparent Overlay CAMetalLayer stacked above Layer 1 PlatformViews.
@implementation FCOverlayView

- (BOOL)isFlipped {
  return YES;
}

- (CALayer *)makeBackingLayer {
  return [CAMetalLayer layer];
}

- (instancetype)initWithFrame:(NSRect)frame baseView:(FCView *)baseView {
  self = [super initWithFrame:frame];
  if (self != nil) {
    self.wantsLayer = YES;
    self.layerContentsRedrawPolicy = NSViewLayerContentsRedrawOnSetNeedsDisplay;
    self.baseView = baseView;
    self.metalLayer = (CAMetalLayer *)self.layer;
    self.metalLayer.device = MTLCreateSystemDefaultDevice();
    self.metalLayer.pixelFormat = MTLPixelFormatBGRA8Unorm;
    self.metalLayer.framebufferOnly = YES;
    self.metalLayer.opaque = NO;
    self.hitRects = @[];
    self.hidden = YES;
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

- (void)setFrameSize:(NSSize)newSize {
  [super setFrameSize:newSize];
  [self updateDrawableSize];
}

- (void)viewDidChangeBackingProperties {
  [super viewDidChangeBackingProperties];
  [self updateDrawableSize];
}

- (NSView *)hitTest:(NSPoint)point {
  if (self.isHidden || self.hitRects.count == 0) return nil;
  NSPoint local = [self convertPoint:point fromView:self.superview];
  for (NSValue *val in self.hitRects) {
    if (NSPointInRect(local, val.rectValue)) {
      return self;
    }
  }
  return nil;
}

- (void)mouseDown:(NSEvent *)event {
  [(NSView *)self.baseView mouseDown:event];
}

- (void)mouseUp:(NSEvent *)event {
  [(NSView *)self.baseView mouseUp:event];
}

- (void)mouseDragged:(NSEvent *)event {
  [(NSView *)self.baseView mouseDragged:event];
}

- (void)mouseMoved:(NSEvent *)event {
  [(NSView *)self.baseView mouseMoved:event];
}

- (void)rightMouseDown:(NSEvent *)event {
  [(NSView *)self.baseView rightMouseDown:event];
}

- (void)scrollWheel:(NSEvent *)event {
  [(NSView *)self.baseView scrollWheel:event];
}

- (void)renderInstances:(const float *)instances count:(uint32_t)count {
  [self updateDrawableSize];
  fc_render_metal_layer(self.metalLayer, self.bounds.size, instances, count);
}

@end
