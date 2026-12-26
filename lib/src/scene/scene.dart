library;

import 'dart:typed_data';

import '../core/color.dart';
import '../core/geometry.dart';

class ClipInfo {
  const ClipInfo(this.rect, this.radius);

  static const ClipInfo none = ClipInfo(null, 0);
  static const ClipInfo empty = ClipInfo(Rect.fromLTWH(0, 0, 0, 0), 0);

  final Rect? rect;
  final double radius;

  bool get isEmpty => rect != null && rect!.isEmpty;

  /// Intersects this clip region with [childRect] so nested clips (e.g. a
  /// rounded card inside a scrolling viewport) can never escape their parent.
  ClipInfo intersect(Rect childRect, double childRadius) {
    final Rect? parent = rect;
    if (parent == null) return ClipInfo(childRect, childRadius);
    if (parent.isEmpty || childRect.isEmpty) return ClipInfo.empty;
    final Rect overlap = parent.intersect(childRect);
    if (overlap.isEmpty) return ClipInfo.empty;
    // If a flat parent clip (such as a scroll viewport) trims any edge of the
    // child rect, use the stricter radius so clipped edges stay flush.
    final bool trimmedByParent =
        overlap.left > childRect.left + 0.5 ||
        overlap.top > childRect.top + 0.5 ||
        overlap.right < childRect.right - 0.5 ||
        overlap.bottom < childRect.bottom - 0.5;
    final double r = trimmedByParent
        ? (radius < childRadius ? radius : childRadius)
        : childRadius;
    return ClipInfo(overlap, r);
  }
}

/// Platform-neutral display list builder using a compact 40-float primitive
/// protocol with only two generic GPU modes:
///
/// - Mode 0: Rounded rectangle with optional linear vertical gradient, border,
///   and soft shadow.
/// - Mode 1: Alpha-coverage sprite sampled from the shared [GlyphAtlas]
///   (used for text glyphs, Material Symbols icons, exact [RoundedPolygon]
///   shapes, [ShapeMorph] frames, and anti-aliased stroked paths).
class SceneBuilder {
  SceneBuilder({this.maxInstances = 16384})
    : _floats = Float32List(maxInstances * floatStride);

  static const int floatStride = 40;
  static const int atlasSize = 4096;

  final int maxInstances;
  final Float32List _floats;
  int _instanceCount = 0;
  int _floatCount = 0;

  Float32List get buffer => _floats;
  int get instanceCount => _instanceCount;
  int get floatCount => _floatCount;

  void clear() {
    _instanceCount = 0;
    _floatCount = 0;
  }

  void addBox({
    required Rect rect,
    required Color fillTop,
    required Color fillBottom,
    BorderRadius radius = BorderRadius.zero,
    Color borderColor = Color.transparent,
    double borderWidth = 0,
    BoxShadow? shadow,
    ClipInfo clip = ClipInfo.none,
  }) {
    final Float32List f = _reserve();
    final int i = _floatCount;
    f[i] = 0;
    f[i + 1] = rect.left;
    f[i + 2] = rect.top;
    f[i + 3] = rect.width;
    f[i + 4] = rect.height;
    f[i + 5] = radius.topLeft.x;
    f[i + 6] = radius.topRight.x;
    f[i + 7] = radius.bottomRight.x;
    f[i + 8] = radius.bottomLeft.x;
    _writeColor(f, i + 9, fillTop);
    _writeColor(f, i + 13, fillBottom);
    _writeColor(f, i + 17, borderColor);
    f[i + 21] = borderWidth;
    if (shadow != null) {
      _writeColor(f, i + 22, shadow.color);
      f[i + 26] = shadow.blurRadius;
      f[i + 27] = shadow.offset.dx;
      f[i + 28] = shadow.offset.dy;
      f[i + 29] = shadow.extent + 1;
    } else {
      for (int slot = 22; slot < 30; slot += 1) {
        f[i + slot] = 0;
      }
    }
    _writeClip(f, i, clip);
    _floatCount += floatStride;
    _instanceCount += 1;
  }

  void addSprite({
    required Rect rect,
    required double u0,
    required double v0,
    required double u1,
    required double v1,
    required Color color,
    ClipInfo clip = ClipInfo.none,
  }) {
    final Float32List f = _reserve();
    final int i = _floatCount;
    f[i] = 1;
    f[i + 1] = rect.left;
    f[i + 2] = rect.top;
    f[i + 3] = rect.width;
    f[i + 4] = rect.height;
    f[i + 30] = u0;
    f[i + 31] = v0;
    f[i + 32] = u1;
    f[i + 33] = v1;
    _writeColor(f, i + 9, color);
    _writeClip(f, i, clip);
    _floatCount += floatStride;
    _instanceCount += 1;
  }

  /// Mode 2: Embedded native platform view slot (`NSTextField`, Liquid Glass
  /// button, `WKWebView`, Win32 `EDIT`, `WebView2`, etc.).
  ///
  /// Primitives emitted before the first slot render in Layer 0 (behind native
  /// views, allowing macOS Liquid Glass to refract them); primitives emitted
  /// after render in Layer 2 (transparent overlay above native views with
  /// automatic hit-rect interception).
  void addPlatformView({
    required int viewId,
    required Rect rect,
    double cornerRadius = 0,
    ClipInfo clip = ClipInfo.none,
  }) {
    final Float32List f = _reserve();
    final int i = _floatCount;
    for (int slot = 0; slot < floatStride; slot += 1) {
      f[i + slot] = 0;
    }
    f[i] = 2;
    f[i + 1] = rect.left;
    f[i + 2] = rect.top;
    f[i + 3] = rect.width;
    f[i + 4] = rect.height;
    f[i + 5] = cornerRadius;
    f[i + 6] = viewId.toDouble();
    _writeClip(f, i, clip);
    _floatCount += floatStride;
    _instanceCount += 1;
  }

  Float32List _reserve() {
    if (_instanceCount >= maxInstances) {
      throw StateError(
        'Scene contains more than $maxInstances primitives. '
        'Raise SceneBuilder.maxInstances.',
      );
    }
    return _floats;
  }

  void _writeClip(Float32List f, int i, ClipInfo clip) {
    final Rect? rect = clip.rect;
    if (rect == null) {
      f[i + 39] = 0;
      return;
    }
    f[i + 34] = rect.left;
    f[i + 35] = rect.top;
    f[i + 36] = rect.width;
    f[i + 37] = rect.height;
    f[i + 38] = clip.radius;
    f[i + 39] = 1;
  }

  void _writeColor(Float32List f, int i, Color color) {
    f[i] = color.r;
    f[i + 1] = color.g;
    f[i + 2] = color.b;
    f[i + 3] = color.a;
  }
}
