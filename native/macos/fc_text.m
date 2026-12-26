#import <CoreFoundation/CoreFoundation.h>
#import <CoreGraphics/CoreGraphics.h>
#import <CoreText/CoreText.h>
#import <Foundation/Foundation.h>

#include <dlfcn.h>
#include <limits.h>
#include <mach-o/dyld.h>
#include <math.h>
#include <pthread.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

#include "../abi.h"

static pthread_mutex_t gFontLock = PTHREAD_MUTEX_INITIALIZER;
static NSMutableArray *gFonts = nil;
static NSMutableDictionary<NSString *, NSNumber *> *gFontIds = nil;
static dispatch_once_t gFontOnce;

static void fc_font_registry_init(void) {
  dispatch_once(&gFontOnce, ^{
    gFonts = [[NSMutableArray alloc] init];
    gFontIds = [[NSMutableDictionary alloc] init];
  });
}

static CGFloat fc_weight_value(float weight) {
  if (weight <= 100) return -0.8;
  if (weight <= 200) return -0.6;
  if (weight <= 300) return -0.4;
  if (weight <= 400) return 0.0;
  if (weight <= 500) return 0.23;
  if (weight <= 600) return 0.3;
  if (weight <= 700) return 0.4;
  if (weight <= 800) return 0.56;
  return 0.62;
}

static CTFontRef fc_create_base_font(float size, float weight) {
  const bool monospace = weight < 0.0f;
  const float absWeight = fabsf(weight);
  CTFontRef system = NULL;
  if (monospace) {
    system = CTFontCreateWithName(
        absWeight >= 600.0f ? CFSTR("Menlo-Bold") : CFSTR("Menlo-Regular"),
        size, NULL);
    if (system == NULL) {
      system = CTFontCreateUIFontForLanguage(kCTFontUIFontUserFixedPitch, size, NULL);
    }
    return system;
  }
  system = CTFontCreateUIFontForLanguage(kCTFontUIFontSystem, size, NULL);
  if (system == NULL) return NULL;
  NSDictionary *traits = @{
    (__bridge NSString *)kCTFontWeightTrait : @(fc_weight_value(absWeight)),
  };
  NSDictionary *attributes = @{
    (__bridge NSString *)kCTFontTraitsAttribute : traits,
  };
  CTFontDescriptorRef baseDescriptor = CTFontCopyFontDescriptor(system);
  CTFontDescriptorRef weighted = CTFontDescriptorCreateCopyWithAttributes(
      baseDescriptor, (__bridge CFDictionaryRef)attributes);
  CTFontRef font = CTFontCreateWithFontDescriptor(weighted, size, NULL);
  CFRelease(weighted);
  CFRelease(baseDescriptor);
  CFRelease(system);
  return font;
}

static uint32_t fc_register_font(CTFontRef font) {
  fc_font_registry_init();
  NSString *name =
      CFBridgingRelease(CTFontCopyPostScriptName(font));
  CGFloat size = CTFontGetSize(font);
  NSString *key = [NSString stringWithFormat:@"%@|%.3f", name, size];
  pthread_mutex_lock(&gFontLock);
  NSNumber *existing = gFontIds[key];
  if (existing != nil) {
    uint32_t result = existing.unsignedIntValue;
    pthread_mutex_unlock(&gFontLock);
    return result;
  }
  uint32_t identifier = (uint32_t)gFonts.count;
  [gFonts addObject:(__bridge id)font];
  gFontIds[key] = @(identifier);
  pthread_mutex_unlock(&gFontLock);
  return identifier;
}

int32_t fc_shape_text(const uint16_t *text, int32_t length, float font_size,
                      float weight, float letter_spacing, float max_width,
                      int32_t soft_wrap, FcTextLayout *out) {
  if (out == NULL) return 0;
  memset(out, 0, sizeof(*out));
  if (text == NULL || length < 0 || font_size <= 0 || max_width <= 0) return 0;

  NSString *string = [[NSString alloc] initWithCharacters:text
                                                   length:(NSUInteger)length];
  CTFontRef baseFont = fc_create_base_font(font_size, weight);
  if (baseFont == NULL) return 0;

  NSMutableDictionary *attributes = [[NSMutableDictionary alloc] init];
  attributes[(__bridge NSString *)kCTFontAttributeName] =
      (__bridge id)baseFont;
  if (letter_spacing != 0) {
    attributes[(__bridge NSString *)kCTKernAttributeName] = @(letter_spacing);
  }
  NSAttributedString *attributed =
      [[NSAttributedString alloc] initWithString:string attributes:attributes];
  CTTypesetterRef typesetter = CTTypesetterCreateWithAttributedString(
      (__bridge CFAttributedStringRef)attributed);
  CFRelease(baseFont);
  if (typesetter == NULL) return 0;

  const CGFloat widthLimit =
      soft_wrap != 0 ? (CGFloat)max_width : (CGFloat)CGFLOAT_MAX;
  const CFIndex totalLength = (CFIndex)length;
  CFIndex start = 0;
  double cursorY = 0;
  double maxLineWidth = 0;

  FcShapedGlyph *glyphs = NULL;
  size_t glyphCount = 0;
  size_t glyphCapacity = 0;

  while (start < totalLength) {
    CFIndex lineLength =
        CTTypesetterSuggestLineBreak(typesetter, start, widthLimit);
    if (lineLength <= 0) lineLength = 1;
    if (start + lineLength > totalLength) lineLength = totalLength - start;
    CTLineRef line = CTTypesetterCreateLine(
        typesetter, CFRangeMake(start, lineLength));
    if (line == NULL) break;
    CGFloat ascent = 0;
    CGFloat descent = 0;
    CGFloat leading = 0;
    double lineWidth =
        CTLineGetTypographicBounds(line, &ascent, &descent, &leading);
    if (lineWidth > maxLineWidth) maxLineWidth = lineWidth;
    double baselineY = cursorY + ascent;

    CFArrayRef runs = CTLineGetGlyphRuns(line);
    for (CFIndex runIndex = 0; runIndex < CFArrayGetCount(runs); runIndex += 1) {
      CTRunRef run = (CTRunRef)CFArrayGetValueAtIndex(runs, runIndex);
      CFIndex runCount = CTRunGetGlyphCount(run);
      if (runCount <= 0) continue;
      CFDictionaryRef runAttributes = CTRunGetAttributes(run);
      CTFontRef runFont = (CTFontRef)CFDictionaryGetValue(
          runAttributes, kCTFontAttributeName);
      uint32_t fontId = fc_register_font(runFont);
      CGGlyph *runGlyphs = calloc((size_t)runCount, sizeof(CGGlyph));
      CGPoint *runPositions = calloc((size_t)runCount, sizeof(CGPoint));
      CTRunGetGlyphs(run, CFRangeMake(0, 0), runGlyphs);
      CTRunGetPositions(run, CFRangeMake(0, 0), runPositions);
      if (glyphCount + (size_t)runCount > glyphCapacity) {
        size_t capacity = glyphCapacity == 0 ? 64 : glyphCapacity * 2;
        while (capacity < glyphCount + (size_t)runCount) capacity *= 2;
        FcShapedGlyph *grown = realloc(glyphs, capacity * sizeof(FcShapedGlyph));
        if (grown == NULL) {
          free(runGlyphs);
          free(runPositions);
          free(glyphs);
          CFRelease(line);
          CFRelease(typesetter);
          return 0;
        }
        glyphs = grown;
        glyphCapacity = capacity;
      }
      for (CFIndex glyphIndex = 0; glyphIndex < runCount; glyphIndex += 1) {
        FcShapedGlyph *slot = &glyphs[glyphCount++];
        slot->font_id = fontId;
        slot->glyph_id = runGlyphs[glyphIndex];
        slot->x = (float)runPositions[glyphIndex].x;
        slot->baseline_y = (float)(baselineY + runPositions[glyphIndex].y);
      }
      free(runGlyphs);
      free(runPositions);
    }

    cursorY += ascent + descent + leading;
    CFRelease(line);
    start += lineLength;
  }

  if (totalLength == 0) {
    CTFontRef emptyFont = fc_create_base_font(font_size, weight);
    if (emptyFont != NULL) {
      cursorY = CTFontGetAscent(emptyFont) + CTFontGetDescent(emptyFont) +
                CTFontGetLeading(emptyFont);
      CFRelease(emptyFont);
    }
  }

  CFRelease(typesetter);
  out->glyph_count = (uint32_t)glyphCount;
  out->glyphs = glyphs;
  out->width = (float)maxLineWidth;
  out->height = (float)cursorY;
  return 1;
}

void fc_free_text_layout(FcTextLayout *layout) {
  if (layout == NULL) return;
  free(layout->glyphs);
  memset(layout, 0, sizeof(*layout));
}

void fc_free_pixels(void *pixels) {
  free(pixels);
}

static bool fc_ensure_material_symbols_font(void) {
  static dispatch_once_t once;
  static bool loaded = false;
  dispatch_once(&once, ^{
    NSMutableArray<NSString *> *candidates = [[NSMutableArray alloc] init];
    Dl_info dlInfo;
    if (dladdr((const void *)fc_ensure_material_symbols_font, &dlInfo) != 0 &&
        dlInfo.dli_fname != NULL) {
      NSString *libPath = [NSString stringWithUTF8String:dlInfo.dli_fname];
      NSString *libDir = [libPath stringByDeletingLastPathComponent];
      [candidates addObject:[libDir stringByAppendingPathComponent:
                                        @"MaterialSymbolsRounded.ttf"]];
      NSString *repoRoot =
          [[libDir stringByDeletingLastPathComponent] stringByDeletingLastPathComponent];
      [candidates addObject:[repoRoot stringByAppendingPathComponent:
                                          @"assets/fonts/MaterialSymbolsRounded.ttf"]];
    }
    char executablePath[PATH_MAX];
    uint32_t pathSize = (uint32_t)sizeof(executablePath);
    if (_NSGetExecutablePath(executablePath, &pathSize) == 0) {
      NSString *executable = [NSString stringWithUTF8String:executablePath];
      [candidates addObject:[[executable stringByDeletingLastPathComponent]
                                stringByAppendingPathComponent:
                                    @"MaterialSymbolsRounded.ttf"]];
    }
    [candidates addObject:@"assets/fonts/MaterialSymbolsRounded.ttf"];
    [candidates addObject:@"build/macos/MaterialSymbolsRounded.ttf"];

    NSFileManager *fm = [NSFileManager defaultManager];
    NSString *fontPath = nil;
    for (NSString *candidate in candidates) {
      if ([fm fileExistsAtPath:candidate]) {
        fontPath = candidate;
        break;
      }
    }
    if (fontPath == nil) {
      fprintf(stderr,
              "[flutter_core] Unable to locate MaterialSymbolsRounded.ttf.\n");
      return;
    }
    CFURLRef url = CFBridgingRetain([NSURL fileURLWithPath:fontPath]);
    CFErrorRef error = NULL;
    bool success = CTFontManagerRegisterFontsForURL(
                       url, kCTFontManagerScopeProcess, &error) != false;
    if (!success) {
      // If already registered in this process, treat as loaded.
      CFIndex code = error != NULL ? CFErrorGetCode(error) : 0;
      if (code == kCTFontManagerErrorAlreadyRegistered) {
        loaded = true;
      } else {
        NSString *message =
            error != NULL
                ? CFBridgingRelease(CFErrorCopyDescription(error))
                : @"unknown error";
        fprintf(stderr,
                "[flutter_core] Unable to register Material Symbols font at "
                "%s: %s\n",
                fontPath.UTF8String, message.UTF8String);
      }
    } else {
      loaded = true;
    }
    if (error != NULL) CFRelease(error);
    if (url != NULL) CFRelease(url);
  });
  return loaded;
}

static CTFontRef fc_create_material_symbols_font(float point_size) {
  NSDictionary *variations = @{
    @(0x46494C4C): @1.0,  // FILL
    @(0x47524144): @0.0,  // GRAD
    @(0x6F70737A): @24.0, // opsz
    @(0x77676874): @500.0, // wght
  };
  NSDictionary *attributes = @{
    (__bridge NSString *)kCTFontVariationAttribute : variations,
  };
  CTFontDescriptorRef base = CTFontDescriptorCreateWithNameAndSize(
      CFSTR("Material Symbols Rounded"), point_size);
  CTFontDescriptorRef varied = CTFontDescriptorCreateCopyWithAttributes(
      base, (__bridge CFDictionaryRef)attributes);
  CTFontRef font = CTFontCreateWithFontDescriptor(varied, point_size, NULL);
  CFRelease(varied);
  CFRelease(base);
  return font;
}

int32_t fc_shape_material_icon(uint32_t codepoint, float point_size,
                               uint32_t *font_id, uint32_t *glyph_id) {
  if (codepoint == 0 || point_size <= 0 || font_id == NULL ||
      glyph_id == NULL) {
    return 0;
  }
  if (!fc_ensure_material_symbols_font()) return 0;
  CTFontRef font = fc_create_material_symbols_font(point_size);
  if (font == NULL) return 0;
  UniChar character = (UniChar)codepoint;
  CGGlyph glyph = 0;
  if (codepoint > 0xFFFF ||
      !CTFontGetGlyphsForCharacters(font, &character, &glyph, 1) ||
      glyph == 0) {
    CFRelease(font);
    return 0;
  }
  *font_id = fc_register_font(font);
  *glyph_id = glyph;
  CFRelease(font);
  return 1;
}

int32_t fc_rasterize_glyph(uint32_t font_id, uint32_t glyph_id, float scale,
                           float subpixel_x, float subpixel_y,
                           FcGlyphBitmap *out) {
  if (out == NULL || scale <= 0) return 0;
  memset(out, 0, sizeof(*out));
  fc_font_registry_init();
  pthread_mutex_lock(&gFontLock);
  if (font_id >= gFonts.count) {
    pthread_mutex_unlock(&gFontLock);
    return 0;
  }
  CTFontRef logicalFont = (__bridge CTFontRef)gFonts[font_id];
  CTFontRef pixelFont = CTFontCreateCopyWithAttributes(
      logicalFont, CTFontGetSize(logicalFont) * scale, NULL, NULL);
  pthread_mutex_unlock(&gFontLock);
  if (pixelFont == NULL) return 0;

  CGGlyph glyph = (CGGlyph)glyph_id;
  CGRect box;
  CTFontGetBoundingRectsForGlyphs(pixelFont, kCTFontOrientationHorizontal,
                                  &glyph, &box, 1);
  if (CGRectIsNull(box) || CGRectIsEmpty(box)) {
    CFRelease(pixelFont);
    return 1;
  }
  box = CGRectOffset(box, subpixel_x, subpixel_y);

  const int left = (int)floor(box.origin.x) - 1;
  const int top = (int)ceil(box.origin.y + box.size.height) + 1;
  const int right = (int)ceil(box.origin.x + box.size.width) + 1;
  const int bottom = (int)floor(box.origin.y) - 1;
  const int width = right - left;
  const int height = top - bottom;
  if (width <= 0 || height <= 0) {
    CFRelease(pixelFont);
    return 1;
  }
  uint8_t *pixels = calloc((size_t)width * (size_t)height, 1);
  if (pixels == NULL) {
    CFRelease(pixelFont);
    return 0;
  }
  CGColorSpaceRef colorSpace = CGColorSpaceCreateDeviceGray();
  CGContextRef context = CGBitmapContextCreate(
      pixels, (size_t)width, (size_t)height, 8, (size_t)width, colorSpace,
      (CGBitmapInfo)kCGImageAlphaOnly);
  CGColorSpaceRelease(colorSpace);
  if (context == NULL) {
    free(pixels);
    CFRelease(pixelFont);
    return 0;
  }
  CGContextSetShouldAntialias(context, true);
  CGContextSetAllowsAntialiasing(context, true);
  CGContextSetShouldSmoothFonts(context, true);
  CGContextSetShouldSubpixelPositionFonts(context, true);
  CGContextSetAllowsFontSubpixelPositioning(context, true);
  CGContextSetShouldSubpixelQuantizeFonts(context, false);
  CGContextTranslateCTM(context, (CGFloat)-left + subpixel_x,
                        (CGFloat)-bottom + subpixel_y);
  CGPoint position = CGPointZero;
  CTFontDrawGlyphs(pixelFont, &glyph, &position, 1, context);
  CGContextRelease(context);
  CFRelease(pixelFont);

  out->width = width;
  out->height = height;
  out->left = (float)left / scale;
  out->top = (float)top / scale;
  out->pixels = pixels;
  return 1;
}
