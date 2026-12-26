library;

import 'dart:math' as math;
import 'dart:typed_data';

import '../platform/platform.dart';
import 'scene.dart';

class GlyphPlacement {
  const GlyphPlacement({
    required this.u0,
    required this.v0,
    required this.u1,
    required this.v1,
    required this.left,
    required this.top,
    required this.width,
    required this.height,
  });

  static const GlyphPlacement empty = GlyphPlacement(
    u0: 0,
    v0: 0,
    u1: 0,
    v1: 0,
    left: 0,
    top: 0,
    width: 0,
    height: 0,
  );

  final double u0;
  final double v0;
  final double u1;
  final double v1;
  final double left;
  final double top;
  final double width;
  final double height;

  bool get isEmpty => width <= 0 || height <= 0;
}

/// Pure-Dart R8 alpha coverage atlas shared by text glyphs, Material icons,
/// `RoundedPolygon` shapes, `ShapeMorph` frames, and stroked paths.
class GlyphAtlas {
  GlyphAtlas({this.size = SceneBuilder.atlasSize, PlatformBackend? platform})
    : platform = platform ?? platformBackend,
      pixels = Uint8List(size * size);

  final int size;
  final PlatformBackend platform;
  final Uint8List pixels;
  final Map<(int, int, int, int, int), GlyphPlacement> _glyphs =
      <(int, int, int, int, int), GlyphPlacement>{};
  final Map<(int, int), (int, int)> _materialIcons =
      <(int, int), (int, int)>{};
  final Map<Object, GlyphPlacement> _masks = <Object, GlyphPlacement>{};

  int _shelfX = 0;
  int _shelfY = 0;
  int _shelfHeight = 0;
  bool _dirty = true;

  /// Called once before painting a new frame. Reclaims atlas space safely
  /// between frames (never mid-frame) when occupancy exceeds 85%.
  void beginFrame() {
    if (_shelfY < (size * 0.85)) return;
    pixels.fillRange(0, pixels.length, 0);
    _glyphs.clear();
    _masks.clear();
    _shelfX = 0;
    _shelfY = 0;
    _shelfHeight = 0;
    _dirty = true;
  }

  /// Clears transient/all atlas entries when shelf space runs low.
  void _resetIfFull(int width, int height) {
    if (_shelfY + height + 2 <= size) return;
    pixels.fillRange(0, pixels.length, 0);
    _glyphs.clear();
    _masks.clear();
    _shelfX = 0;
    _shelfY = 0;
    _shelfHeight = 0;
    _dirty = true;
  }

  GlyphPlacement resolve(
    int fontId,
    int glyphId,
    double scale, {
    double subpixelX = 0,
    double subpixelY = 0,
  }) {
    final int scaleKey = (scale * 1000).round();
    final int subpixelXKey = (subpixelX * 4).round().clamp(0, 3);
    final int subpixelYKey = (subpixelY * 4).round().clamp(0, 3);
    final (int, int, int, int, int) key = (
      fontId,
      glyphId,
      scaleKey,
      subpixelXKey,
      subpixelYKey,
    );
    final GlyphPlacement? cached = _glyphs[key];
    if (cached != null) return cached;

    final NativeGlyphBitmap? bitmap = platform.rasterizeGlyph(
      fontId,
      glyphId,
      scale,
      subpixelX: subpixelXKey / 4,
      subpixelY: subpixelYKey / 4,
    );
    if (bitmap == null) {
      _glyphs[key] = GlyphPlacement.empty;
      return GlyphPlacement.empty;
    }
    final GlyphPlacement placement = _placeRaw(
      bitmap.pixels,
      width: bitmap.width,
      height: bitmap.height,
      left: bitmap.left,
      top: -bitmap.top,
      scale: scale,
    );
    _glyphs[key] = placement;
    return placement;
  }

  GlyphPlacement resolveIcon(int codepoint, double pointSize, double scale) {
    final (int, int) key = (codepoint, (pointSize * 1000).round());
    final (int, int) glyph = _materialIcons.putIfAbsent(
      key,
      () => platform.resolveMaterialIcon(codepoint, pointSize),
    );
    return resolve(glyph.$1, glyph.$2, scale);
  }

  GlyphPlacement resolveMask(
    Object key,
    int pixelWidth,
    int pixelHeight,
    double scale,
    Uint8List Function() rasterize,
  ) {
    final GlyphPlacement? cached = _masks[key];
    if (cached != null) return cached;
    if (pixelWidth <= 0 || pixelHeight <= 0) {
      _masks[key] = GlyphPlacement.empty;
      return GlyphPlacement.empty;
    }
    final Uint8List maskPixels = rasterize();
    final GlyphPlacement placement = _placeRaw(
      maskPixels,
      width: pixelWidth,
      height: pixelHeight,
      left: 0,
      top: 0,
      scale: scale,
    );
    _masks[key] = placement;
    return placement;
  }

  /// Packs a transient single-frame mask (e.g. a live morph or animated wave)
  /// into a dedicated reusable slot or shelf, resetting cleanly if full.
  GlyphPlacement resolveDynamicMask(
    Object key,
    int pixelWidth,
    int pixelHeight,
    double scale,
    Uint8List Function() rasterize,
  ) {
    return resolveMask(key, pixelWidth, pixelHeight, scale, rasterize);
  }

  GlyphPlacement _placeRaw(
    Uint8List sourcePixels, {
    required int width,
    required int height,
    required double left,
    required double top,
    required double scale,
  }) {
    if (width + 2 > size || height + 2 > size) {
      throw StateError('A rasterized sprite is larger than the atlas.');
    }
    int x = _shelfX;
    if (x + width + 1 > size) {
      x = 0;
      _shelfY += _shelfHeight + 1;
      _shelfHeight = 0;
    }
    _resetIfFull(width, height);
    if (_shelfX + width + 1 > size) {
      _shelfX = 0;
      _shelfY += _shelfHeight + 1;
      _shelfHeight = 0;
    }
    x = _shelfX;
    final int y = _shelfY;
    for (int row = 0; row < height; row += 1) {
      pixels.setRange(
        (y + row) * size + x,
        (y + row) * size + x + width,
        sourcePixels,
        row * width,
      );
    }
    _shelfX = x + width + 1;
    _shelfHeight = math.max(_shelfHeight, height);
    _dirty = true;
    return GlyphPlacement(
      u0: x / size,
      v0: y / size,
      u1: (x + width) / size,
      v1: (y + height) / size,
      left: left,
      top: top,
      width: width / scale,
      height: height / scale,
    );
  }

  void uploadIfDirty() {
    if (!_dirty) return;
    platform.uploadAtlas(pixels, size, size);
    _dirty = false;
  }
}
