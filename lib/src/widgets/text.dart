library;

import 'dart:math' as math;

import '../core/color.dart';
import '../core/geometry.dart';
import '../core/widget.dart';
import '../platform/platform.dart';
import '../scene/glyph_atlas.dart';
import '../scene/scene.dart';

GlyphAtlas? activeGlyphAtlas;
double activeDevicePixelRatio = 1;

class TextStyle {
  const TextStyle({
    this.color = const Color(0xFF111827),
    this.fontSize = 14,
    this.fontWeight = 400,
    this.letterSpacing = 0,
    this.monospace = false,
  });

  final Color color;
  final double fontSize;
  final int fontWeight;
  final double letterSpacing;
  final bool monospace;

  TextStyle copyWith({
    Color? color,
    double? fontSize,
    int? fontWeight,
    double? letterSpacing,
    bool? monospace,
  }) => TextStyle(
    color: color ?? this.color,
    fontSize: fontSize ?? this.fontSize,
    fontWeight: fontWeight ?? this.fontWeight,
    letterSpacing: letterSpacing ?? this.letterSpacing,
    monospace: monospace ?? this.monospace,
  );
}

class Text extends Widget {
  const Text(this.data, {super.key, this.style = const TextStyle(), this.softWrap = true});

  final String data;
  final TextStyle style;
  final bool softWrap;

  @override
  Node createNode() => TextNode(this);
}

class TextLayoutCache {
  TextLayoutCache._();

  static final TextLayoutCache instance = TextLayoutCache._();
  final Map<String, NativeTextLayout> _entries = <String, NativeTextLayout>{};

  void clear() => _entries.clear();

  NativeTextLayout shape({
    required String text,
    required TextStyle style,
    required double maxWidth,
    required bool softWrap,
  }) {
    final String widthKey = softWrap && maxWidth.isFinite
        ? maxWidth.toStringAsFixed(2)
        : 'unbounded';
    final String key =
        '$text|${style.fontSize}|${style.fontWeight}|${style.letterSpacing}|${style.monospace}|$widthKey|$softWrap';
    final NativeTextLayout? cached = _entries.remove(key);
    if (cached != null) {
      _entries[key] = cached;
      return cached;
    }
    final NativeTextLayout layout = platformBackend.shapeText(
      text,
      fontSize: style.fontSize,
      fontWeight: style.fontWeight,
      letterSpacing: style.letterSpacing,
      maxWidth: maxWidth,
      softWrap: softWrap,
      monospace: style.monospace,
    );
    _entries[key] = layout;
    if (_entries.length > 800) {
      _entries.remove(_entries.keys.first);
    }
    return layout;
  }
}

class TextNode extends Node {
  TextNode(Text widget) : super(widget);

  Text get _widget => widget as Text;
  NativeTextLayout? _layout;
  String? _layoutKey;

  @override
  void layout(BoxConstraints constraints) {
    final Text w = _widget;
    final double maxWidth = w.softWrap && constraints.hasBoundedWidth
        ? constraints.maxWidth
        : 1e9;
    final String key =
        '${w.data}|${w.style.fontSize}|${w.style.fontWeight}|${w.style.letterSpacing}|${w.style.monospace}|$maxWidth|${w.softWrap}';
    if (_layoutKey != key || _layout == null) {
      _layout = TextLayoutCache.instance.shape(
        text: w.data,
        style: w.style,
        maxWidth: maxWidth,
        softWrap: w.softWrap,
      );
      _layoutKey = key;
    }
    final NativeTextLayout layout = _layout!;
    size = constraints.constrain(Size(layout.width, layout.height));
  }

  @override
  void paint(SceneBuilder scene, Offset origin, ClipInfo clip) {
    final NativeTextLayout? layout = _layout;
    final GlyphAtlas? atlas = activeGlyphAtlas;
    if (layout == null || atlas == null || layout.glyphs.isEmpty) return;
    final double dpr = activeDevicePixelRatio;
    final TextStyle style = _widget.style;
    for (final ShapedGlyph glyph in layout.glyphs) {
      final double deviceX = (origin.dx + glyph.x) * dpr;
      final double deviceBaseline = (origin.dy + glyph.baselineY) * dpr;
      int pixelX = deviceX.floor();
      int pixelBaseline = deviceBaseline.floor();
      int subpixelX = ((deviceX - pixelX) * 4).round();
      int subpixelY = ((deviceBaseline - pixelBaseline) * 4).round();
      if (subpixelX == 4) {
        pixelX += 1;
        subpixelX = 0;
      }
      if (subpixelY == 4) {
        pixelBaseline += 1;
        subpixelY = 0;
      }
      final GlyphPlacement placement = atlas.resolve(
        glyph.fontId,
        glyph.glyphId,
        dpr,
        subpixelX: subpixelX / 4,
        subpixelY: subpixelY / 4,
      );
      if (placement.isEmpty) continue;
      final double x = pixelX / dpr + placement.left;
      final double y = pixelBaseline / dpr + placement.top;
      scene.addSprite(
        rect: Rect.fromLTWH(
          x,
          y,
          math.max(0, placement.width),
          math.max(0, placement.height),
        ),
        u0: placement.u0,
        v0: placement.v0,
        u1: placement.u1,
        v1: placement.v1,
        color: style.color,
        clip: clip,
      );
    }
  }
}
