library;

import 'dart:ffi';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import '../core/geometry.dart';
import '../ffi/native_bindings.dart' show FcGlyphBitmap, FcShapedGlyph, FcTextLayout;
import '../ffi/native_memory.dart';
import '../platform/platform.dart';
import '../scene/scene.dart';

class HeadlessMenuRequest {
  HeadlessMenuRequest({
    required this.windowId,
    required this.position,
    required this.items,
    required this.onSelected,
  });

  final int windowId;
  final Offset position;
  final List<NativeMenuItem> items;
  final void Function(String id) onSelected;

  void select(String id) => onSelected(id);
}

class _NativeTextBridge {
  _NativeTextBridge._(DynamicLibrary lib)
    : _shapeText = lib
          .lookupFunction<
            Int32 Function(
              Pointer<Uint16>,
              Int32,
              Float,
              Float,
              Float,
              Float,
              Int32,
              Pointer<FcTextLayout>,
            ),
            int Function(
              Pointer<Uint16>,
              int,
              double,
              double,
              double,
              double,
              int,
              Pointer<FcTextLayout>,
            )
          >('fc_shape_text'),
      _freeTextLayout = lib
          .lookupFunction<
            Void Function(Pointer<FcTextLayout>),
            void Function(Pointer<FcTextLayout>)
          >('fc_free_text_layout'),
      _rasterizeGlyph = lib
          .lookupFunction<
            Int32 Function(
              Uint32,
              Uint32,
              Float,
              Float,
              Float,
              Pointer<FcGlyphBitmap>,
            ),
            int Function(int, int, double, double, double, Pointer<FcGlyphBitmap>)
          >('fc_rasterize_glyph'),
      _freePixels = lib
          .lookupFunction<
            Void Function(Pointer<Void>),
            void Function(Pointer<Void>)
          >('fc_free_pixels'),
      _shapeMaterialIcon = lib
          .lookupFunction<
            Int32 Function(Uint32, Float, Pointer<Uint32>, Pointer<Uint32>),
            int Function(int, double, Pointer<Uint32>, Pointer<Uint32>)
          >('fc_shape_material_icon');

  static _NativeTextBridge? _cached;
  static bool _attempted = false;

  static _NativeTextBridge? tryLoad() {
    if (_attempted) return _cached;
    _attempted = true;
    if (!Platform.isMacOS) return null;

    final List<String> candidates = <String>[
      if (Platform.environment['FC_NATIVE_LIB'] case final String envPath
          when envPath.isNotEmpty)
        envPath,
      '${Directory.current.path}/build/macos/libflutter_core_macos.dylib',
      '${Directory.current.parent.path}/build/macos/libflutter_core_macos.dylib',
    ];
    try {
      final File scriptFile = File.fromUri(Platform.script);
      candidates.add(
        '${scriptFile.parent.parent.path}/build/macos/libflutter_core_macos.dylib',
      );
    } catch (_) {}

    for (final String path in candidates) {
      if (!File(path).existsSync()) continue;
      try {
        _cached = _NativeTextBridge._(DynamicLibrary.open(path));
        return _cached;
      } catch (_) {}
    }
    try {
      _cached = _NativeTextBridge._(DynamicLibrary.process());
      return _cached;
    } catch (_) {
      return null;
    }
  }

  final int Function(
    Pointer<Uint16>,
    int,
    double,
    double,
    double,
    double,
    int,
    Pointer<FcTextLayout>,
  )
  _shapeText;
  final void Function(Pointer<FcTextLayout>) _freeTextLayout;
  final int Function(int, int, double, double, double, Pointer<FcGlyphBitmap>)
  _rasterizeGlyph;
  final void Function(Pointer<Void>) _freePixels;
  final int Function(int, double, Pointer<Uint32>, Pointer<Uint32>)
  _shapeMaterialIcon;

  NativeTextLayout shapeText(
    String text, {
    required double fontSize,
    required int fontWeight,
    double letterSpacing = 0,
    required double maxWidth,
    bool softWrap = true,
    bool monospace = false,
  }) {
    final Uint16List units = Uint16List.fromList(text.codeUnits);
    final Pointer<Uint16> textPtr = allocateUint16(
      units.isEmpty ? 1 : units.length,
    );
    if (units.isNotEmpty) {
      textPtr.asTypedList(units.length).setAll(0, units);
    }
    final Pointer<FcTextLayout> out = allocateStruct<FcTextLayout>(
      sizeOf<FcTextLayout>(),
    );
    try {
      final int status = _shapeText(
        textPtr,
        units.length,
        fontSize,
        monospace ? -fontWeight.toDouble() : fontWeight.toDouble(),
        letterSpacing,
        softWrap ? maxWidth : 1e9,
        softWrap ? 1 : 0,
        out,
      );
      if (status != 1) {
        return const NativeTextLayout(
          width: 0,
          height: 0,
          glyphs: <ShapedGlyph>[],
        );
      }
      final int count = out.ref.glyphCount;
      final List<ShapedGlyph> glyphs = <ShapedGlyph>[];
      if (count > 0) {
        final Pointer<FcShapedGlyph> ptr = out.ref.glyphs;
        for (int i = 0; i < count; i += 1) {
          final FcShapedGlyph g = ptr[i];
          glyphs.add(
            ShapedGlyph(
              fontId: g.fontId,
              glyphId: g.glyphId,
              x: g.x,
              baselineY: g.baselineY,
            ),
          );
        }
      }
      return NativeTextLayout(
        width: out.ref.width,
        height: out.ref.height,
        glyphs: glyphs,
      );
    } finally {
      _freeTextLayout(out);
      release(textPtr.cast<Void>());
      release(out.cast<Void>());
    }
  }

  NativeGlyphBitmap? rasterizeGlyph(
    int fontId,
    int glyphId,
    double scale, {
    double subpixelX = 0,
    double subpixelY = 0,
  }) {
    final Pointer<FcGlyphBitmap> out = allocateStruct<FcGlyphBitmap>(
      sizeOf<FcGlyphBitmap>(),
    );
    try {
      final int status = _rasterizeGlyph(
        fontId,
        glyphId,
        scale,
        subpixelX,
        subpixelY,
        out,
      );
      if (status != 1) return null;
      final int w = out.ref.width;
      final int h = out.ref.height;
      if (w == 0 || h == 0) return null;
      final Pointer<Uint8> px = out.ref.pixels;
      final Uint8List copy = Uint8List.fromList(px.asTypedList(w * h));
      _freePixels(px.cast<Void>());
      out.ref.pixels = nullptr;
      return NativeGlyphBitmap(
        width: w,
        height: h,
        left: out.ref.left,
        top: out.ref.top,
        pixels: copy,
      );
    } finally {
      release(out.cast<Void>());
    }
  }

  (int, int)? resolveMaterialIcon(int codepoint, double pointSize) {
    final Pointer<Uint32> out = allocateUint8(8).cast<Uint32>();
    try {
      final int status = _shapeMaterialIcon(codepoint, pointSize, out, out + 1);
      if (status != 1) return null;
      return (out[0], out[1]);
    } finally {
      release(out.cast<Void>());
    }
  }
}

class _HeadlessWindow {
  _HeadlessWindow({
    required this.id,
    required this.title,
    required this.size,
    required this.scale,
  });

  final int id;
  String title;
  Size size;
  double scale;
  bool dark = false;
  int style = 0;
  bool alwaysOnTop = false;
  Float32List? lastInstances;
  int lastInstanceCount = 0;
}

/// Headless [PlatformBackend] for deterministic automated testing, pixel-accurate
/// visual verification, and AI agent feedback loops without opening OS windows.
///
/// On macOS, automatically bridges text shaping and glyph/icon rasterization to
/// CoreText + CoreGraphics (`libflutter_core_macos.dylib`) so screenshots match
/// the real macOS app font rendering. Falls back to built-in bitmap glyphs when
/// the native library is unavailable.
class HeadlessBackend implements PlatformBackend {
  HeadlessBackend({
    this.defaultScale = 2.0,
    this.usesCommandAsPrimary = true,
    bool preferNativeFonts = true,
  }) : _nativeText = preferNativeFonts ? _NativeTextBridge.tryLoad() : null;

  final double defaultScale;
  final _NativeTextBridge? _nativeText;

  bool get usesNativeFonts => _nativeText != null;

  @override
  final bool usesCommandAsPrimary;

  @override
  String get name => _nativeText != null
      ? 'Headless · CoreText + Software'
      : 'Headless · Software';

  @override
  bool get isHeadless => true;

  void Function(PlatformEvent event)? _handler;
  final Map<int, _HeadlessWindow> _windows = <int, _HeadlessWindow>{};
  int _nextWindowId = 1;
  Uint8List? _atlas;
  int _atlasWidth = 0;
  int _atlasHeight = 0;
  final List<String> windowActionLog = <String>[];
  HeadlessMenuRequest? lastNativeMenu;
  final List<String> openedUrls = <String>[];
  String clipboardText = '';
  bool imeActive = false;
  String imeText = '';
  int imeSelStart = 0;
  int imeSelLength = 0;
  int imeMarkedStart = -1;
  int imeMarkedLength = 0;
  Rect imeCaretRect = const Rect.fromLTWH(0, 0, 0, 0);

  // Minimal 5x7 ASCII bitmap glyphs (rows packed in 5-bit ints) so headless
  // screenshots render legible text without needing CoreText/FreeType.
  static const Map<int, List<int>> _font5x7 = <int, List<int>>{
    0x20: <int>[0, 0, 0, 0, 0, 0, 0],
    0x21: <int>[4, 4, 4, 4, 4, 0, 4],
    0x23: <int>[10, 31, 10, 10, 31, 10, 0],
    0x25: <int>[25, 26, 4, 4, 11, 19, 0],
    0x26: <int>[12, 18, 12, 21, 18, 13, 0],
    0x28: <int>[4, 8, 8, 8, 8, 4, 0],
    0x29: <int>[4, 2, 2, 2, 2, 4, 0],
    0x2B: <int>[0, 4, 4, 31, 4, 4, 0],
    0x2C: <int>[0, 0, 0, 0, 4, 4, 8],
    0x2D: <int>[0, 0, 0, 14, 0, 0, 0],
    0x2E: <int>[0, 0, 0, 0, 0, 4, 0],
    0x2F: <int>[1, 2, 4, 8, 16, 0, 0],
    0x30: <int>[14, 17, 19, 21, 25, 14, 0],
    0x31: <int>[4, 12, 4, 4, 4, 14, 0],
    0x32: <int>[14, 17, 2, 4, 8, 31, 0],
    0x33: <int>[14, 17, 6, 1, 17, 14, 0],
    0x34: <int>[2, 6, 10, 18, 31, 2, 0],
    0x35: <int>[31, 16, 30, 1, 17, 14, 0],
    0x36: <int>[6, 8, 30, 17, 17, 14, 0],
    0x37: <int>[31, 1, 2, 4, 8, 8, 0],
    0x38: <int>[14, 17, 14, 17, 17, 14, 0],
    0x39: <int>[14, 17, 17, 15, 2, 12, 0],
    0x3A: <int>[0, 4, 0, 0, 4, 0, 0],
    0x41: <int>[14, 17, 17, 31, 17, 17, 0],
    0x42: <int>[30, 17, 30, 17, 17, 30, 0],
    0x43: <int>[14, 17, 16, 16, 17, 14, 0],
    0x44: <int>[28, 18, 17, 17, 18, 28, 0],
    0x45: <int>[31, 16, 30, 16, 16, 31, 0],
    0x46: <int>[31, 16, 30, 16, 16, 16, 0],
    0x47: <int>[14, 17, 16, 23, 17, 15, 0],
    0x48: <int>[17, 17, 31, 17, 17, 17, 0],
    0x49: <int>[14, 4, 4, 4, 4, 14, 0],
    0x4A: <int>[7, 2, 2, 2, 18, 12, 0],
    0x4B: <int>[17, 18, 28, 18, 17, 17, 0],
    0x4C: <int>[16, 16, 16, 16, 16, 31, 0],
    0x4D: <int>[17, 27, 21, 17, 17, 17, 0],
    0x4E: <int>[17, 25, 21, 19, 17, 17, 0],
    0x4F: <int>[14, 17, 17, 17, 17, 14, 0],
    0x50: <int>[30, 17, 17, 30, 16, 16, 0],
    0x51: <int>[14, 17, 17, 21, 18, 13, 0],
    0x52: <int>[30, 17, 17, 30, 18, 17, 0],
    0x53: <int>[15, 16, 14, 1, 17, 14, 0],
    0x54: <int>[31, 4, 4, 4, 4, 4, 0],
    0x55: <int>[17, 17, 17, 17, 17, 14, 0],
    0x56: <int>[17, 17, 17, 17, 10, 4, 0],
    0x57: <int>[17, 17, 17, 21, 27, 17, 0],
    0x58: <int>[17, 10, 4, 4, 10, 17, 0],
    0x59: <int>[17, 10, 4, 4, 4, 4, 0],
    0x5A: <int>[31, 2, 4, 8, 16, 31, 0],
    0x61: <int>[0, 0, 14, 1, 15, 17, 15],
    0x62: <int>[16, 16, 30, 17, 17, 30, 0],
    0x63: <int>[0, 0, 14, 16, 16, 14, 0],
    0x64: <int>[1, 1, 15, 17, 17, 15, 0],
    0x65: <int>[0, 0, 14, 17, 31, 16, 14],
    0x66: <int>[6, 8, 28, 8, 8, 8, 0],
    0x67: <int>[0, 0, 15, 17, 15, 1, 14],
    0x68: <int>[16, 16, 30, 17, 17, 17, 0],
    0x69: <int>[4, 0, 12, 4, 4, 14, 0],
    0x6A: <int>[2, 0, 6, 2, 2, 18, 12],
    0x6B: <int>[16, 16, 18, 28, 18, 17, 0],
    0x6C: <int>[12, 4, 4, 4, 4, 14, 0],
    0x6D: <int>[0, 0, 26, 21, 21, 17, 0],
    0x6E: <int>[0, 0, 30, 17, 17, 17, 0],
    0x6F: <int>[0, 0, 14, 17, 17, 14, 0],
    0x70: <int>[0, 0, 30, 17, 30, 16, 16],
    0x71: <int>[0, 0, 15, 17, 15, 1, 1],
    0x72: <int>[0, 0, 22, 24, 16, 16, 0],
    0x73: <int>[0, 0, 15, 16, 14, 1, 30],
    0x74: <int>[8, 8, 28, 8, 8, 6, 0],
    0x75: <int>[0, 0, 17, 17, 17, 15, 0],
    0x76: <int>[0, 0, 17, 17, 10, 4, 0],
    0x77: <int>[0, 0, 17, 17, 21, 10, 0],
    0x78: <int>[0, 0, 17, 10, 4, 10, 17],
    0x79: <int>[0, 0, 17, 17, 15, 1, 14],
    0x7A: <int>[0, 0, 31, 2, 4, 8, 31],
    0xB7: <int>[0, 0, 0, 4, 0, 0, 0],
    0xD7: <int>[0, 0, 17, 10, 4, 10, 17],
  };

  @override
  void setEventHandler(void Function(PlatformEvent event) handler) {
    _handler = handler;
  }

  void emit(PlatformEvent event) => _handler?.call(event);

  @override
  int runApp({
    required String title,
    required Size windowSize,
    required Size minimumSize,
  }) => createWindow(
    title: title,
    windowSize: windowSize,
    minimumSize: minimumSize,
  );

  @override
  int createWindow({
    required String title,
    required Size windowSize,
    required Size minimumSize,
  }) {
    final int id = _nextWindowId++;
    _windows[id] = _HeadlessWindow(
      id: id,
      title: title,
      size: windowSize,
      scale: defaultScale,
    );
    return id;
  }

  @override
  Size windowSize(int window) => _windows[window]?.size ?? Size.zero;

  @override
  double windowScale(int window) => _windows[window]?.scale ?? defaultScale;

  @override
  void closeWindow(int window) {
    _windows.remove(window);
    windowActionLog.add('close:$window');
    emit(PlatformEvent(window: window, type: PlatformEventType.close));
  }

  @override
  void raiseWindow(int window) => windowActionLog.add('raise:$window');

  @override
  void requestFrame(int window) {
    // Headless mode renders deterministically when driver calls pumpFrame().
  }

  @override
  bool submitFrame(int window, Float32List instances, int instanceCount) {
    final _HeadlessWindow? win = _windows[window];
    if (win == null) return false;
    final int floats = instanceCount * SceneBuilder.floatStride;
    win.lastInstances = Float32List.fromList(instances.sublist(0, floats));
    win.lastInstanceCount = instanceCount;
    return true;
  }

  @override
  void uploadAtlas(Uint8List pixels, int width, int height) {
    _atlas = Uint8List.fromList(pixels);
    _atlasWidth = width;
    _atlasHeight = height;
  }

  @override
  void setCursor(int window, PlatformCursor cursor) {}

  @override
  void setWindowAppearance(int window, {required bool dark}) {
    _windows[window]?.dark = dark;
  }

  @override
  void minimizeWindow(int window) => windowActionLog.add('minimize:$window');

  @override
  void zoomWindow(int window) => windowActionLog.add('zoom:$window');

  @override
  void toggleFullscreen(int window) =>
      windowActionLog.add('fullscreen:$window');

  @override
  void centerWindow(int window) => windowActionLog.add('center:$window');

  @override
  void setWindowTitle(int window, String title) {
    _windows[window]?.title = title;
    windowActionLog.add('title:$title');
  }

  @override
  void setWindowContentSize(int window, Size size) {
    final _HeadlessWindow? win = _windows[window];
    if (win == null) return;
    win.size = size;
    windowActionLog.add('resize:${size.width.round()}x${size.height.round()}');
    emit(
      PlatformEvent(
        window: window,
        type: PlatformEventType.resize,
        x: size.width,
        y: size.height,
      ),
    );
  }

  @override
  void setWindowStyle(int window, int style) {
    _windows[window]?.style = style;
    windowActionLog.add('style:$style');
  }

  @override
  void setWindowAlwaysOnTop(int window, {required bool enabled}) {
    _windows[window]?.alwaysOnTop = enabled;
    windowActionLog.add('top:$enabled');
  }

  @override
  void showNativeMenu(
    int window, {
    required Offset position,
    required List<NativeMenuItem> items,
    required void Function(String id) onSelected,
  }) {
    lastNativeMenu = HeadlessMenuRequest(
      windowId: window,
      position: position,
      items: List<NativeMenuItem>.unmodifiable(items),
      onSelected: onSelected,
    );
    windowActionLog.add('menu:${items.length}');
  }

  @override
  bool openUrl(String url) {
    openedUrls.add(url);
    windowActionLog.add('url:$url');
    return true;
  }

  @override
  void setClipboardText(String text) {
    clipboardText = text;
    windowActionLog.add('clipboard:${text.length}');
  }

  @override
  String getClipboardText() => clipboardText;

  @override
  void setTextInputActive(int window, {required bool active}) {
    imeActive = active;
    if (!active) {
      imeMarkedStart = -1;
      imeMarkedLength = 0;
    }
  }

  @override
  void setTextInputState(
    int window, {
    required String text,
    required int selStart,
    required int selLength,
    required int markedStart,
    required int markedLength,
  }) {
    imeText = text;
    imeSelStart = selStart;
    imeSelLength = selLength;
    imeMarkedStart = markedStart;
    imeMarkedLength = markedLength;
  }

  @override
  void setTextInputCaretRect(int window, Rect rect) {
    imeCaretRect = rect;
  }

  @override
  bool supportsPlatformView(String viewType) => false;

  @override
  int createPlatformView(
    int window,
    String viewType,
    Map<String, Object?> props,
  ) => 0;

  @override
  void updatePlatformView(int viewId, Map<String, Object?> props) {}

  @override
  void invokePlatformView(int viewId, String method, [String payload = '']) {}

  @override
  void disposePlatformView(int viewId) {}

  @override
  void blurPlatformViews(int window) {}

  int accentColorArgb = 0;
  List<NativeMenuSection> lastAppMenu = const <NativeMenuSection>[];
  void Function(String id)? _appMenuCallback;

  @override
  void setAccentColor(int argb) {
    accentColorArgb = argb;
  }

  @override
  void setAppMenu(
    List<NativeMenuSection> sections, {
    required void Function(String id) onSelected,
  }) {
    lastAppMenu = List<NativeMenuSection>.unmodifiable(sections);
    _appMenuCallback = onSelected;
  }

  void triggerAppMenu(String id) => _appMenuCallback?.call(id);

  @override
  NativeTextLayout shapeText(
    String text, {
    required double fontSize,
    required int fontWeight,
    double letterSpacing = 0,
    required double maxWidth,
    bool softWrap = true,
    bool monospace = false,
  }) {
    final _NativeTextBridge? native = _nativeText;
    if (native != null) {
      return native.shapeText(
        text,
        fontSize: fontSize,
        fontWeight: fontWeight,
        letterSpacing: letterSpacing,
        maxWidth: maxWidth,
        softWrap: softWrap,
        monospace: monospace,
      );
    }
    final int fontId = (fontSize * 10).round() * 10 + (fontWeight ~/ 100);
    final double advance = fontSize * 0.56 + letterSpacing;
    final double lineHeight = fontSize * 1.28;
    final double ascent = fontSize * 0.92;
    if (text.isEmpty) {
      return NativeTextLayout(
        width: 0,
        height: lineHeight,
        glyphs: const <ShapedGlyph>[],
      );
    }

    final List<ShapedGlyph> glyphs = <ShapedGlyph>[];
    double x = 0;
    double y = ascent;
    double maxLineW = 0;
    final List<String> paragraphs = text.split('\n');
    for (int p = 0; p < paragraphs.length; p += 1) {
      if (p > 0) {
        maxLineW = math.max(maxLineW, x);
        x = 0;
        y += lineHeight;
      }
      final String line = paragraphs[p];
      for (int i = 0; i < line.length; i += 1) {
        final int cp = line.codeUnitAt(i);
        final double w = cp > 0x2E80 ? fontSize * 0.95 : advance;
        if (softWrap && x > 0 && x + w > maxWidth) {
          maxLineW = math.max(maxLineW, x);
          x = 0;
          y += lineHeight;
        }
        glyphs.add(ShapedGlyph(fontId: fontId, glyphId: cp, x: x, baselineY: y));
        x += w;
      }
      maxLineW = math.max(maxLineW, x);
    }
    final double totalH = (y - ascent) + lineHeight;
    return NativeTextLayout(width: maxLineW, height: totalH, glyphs: glyphs);
  }

  @override
  NativeGlyphBitmap? rasterizeGlyph(
    int fontId,
    int glyphId,
    double scale, {
    double subpixelX = 0,
    double subpixelY = 0,
  }) {
    final _NativeTextBridge? native = _nativeText;
    if (native != null && fontId >= 0) {
      return native.rasterizeGlyph(
        fontId,
        glyphId,
        scale,
        subpixelX: subpixelX,
        subpixelY: subpixelY,
      );
    }
    // Icon font marker: fontId < 0
    if (fontId < 0) {
      final double pt = (-fontId) / 10.0;
      final int side = math.max(4, (pt * scale * 0.72).round());
      final Uint8List px = Uint8List(side * side);
      final double cx = (side - 1) * 0.5;
      final double cy = (side - 1) * 0.5;
      final double r = side * 0.42;
      for (int y = 0; y < side; y += 1) {
        for (int x = 0; x < side; x += 1) {
          final double d = math.sqrt((x - cx) * (x - cx) + (y - cy) * (y - cy));
          // Simple clean geometric ring/glyph indicator for headless preview
          final double alpha = (r + 0.6 - d).clamp(0.0, 1.0);
          final double hole = (r * 0.42 - d).clamp(0.0, 1.0);
          final double v = (alpha - hole * 0.65).clamp(0.0, 1.0);
          px[y * side + x] = (v * 255).round();
        }
      }
      return NativeGlyphBitmap(
        width: side,
        height: side,
        left: 0,
        top: side / scale,
        pixels: px,
      );
    }

    if (glyphId == 0x20) return null;
    final double fontSize = (fontId ~/ 10) / 10.0;
    final List<int> rows = _font5x7[glyphId] ??
        _font5x7[String.fromCharCode(glyphId).toUpperCase().codeUnitAt(0)] ??
        const <int>[14, 17, 17, 17, 17, 14, 0];
    final int cellW = math.max(1, (fontSize * 0.105 * scale).round());
    final int cellH = math.max(1, (fontSize * 0.125 * scale).round());
    final int w = 5 * cellW;
    final int h = 7 * cellH;
    final Uint8List px = Uint8List(w * h);
    for (int gy = 0; gy < 7; gy += 1) {
      final int bits = rows[gy];
      for (int gx = 0; gx < 5; gx += 1) {
        if ((bits & (1 << (4 - gx))) == 0) continue;
        for (int dy = 0; dy < cellH; dy += 1) {
          for (int dx = 0; dx < cellW; dx += 1) {
            px[(gy * cellH + dy) * w + (gx * cellW + dx)] = 235;
          }
        }
      }
    }
    return NativeGlyphBitmap(
      width: w,
      height: h,
      left: 0,
      top: (h * 0.85) / scale,
      pixels: px,
    );
  }

  @override
  (int, int) resolveMaterialIcon(int codepoint, double pointSize) {
    final _NativeTextBridge? native = _nativeText;
    if (native != null) {
      final (int, int)? resolved = native.resolveMaterialIcon(
        codepoint,
        pointSize,
      );
      if (resolved != null) return resolved;
    }
    return (-(pointSize * 10).round(), codepoint);
  }

  /// Software-composites the latest submitted frame of [windowId] into RGBA
  /// bytes and encodes it as a standard PNG file at [outputPath].
  void capturePng(int windowId, String outputPath) {
    final _HeadlessWindow? win = _windows[windowId];
    if (win == null || win.lastInstances == null) {
      throw StateError('No rendered frame available for window $windowId.');
    }
    final double scale = win.scale;
    final int w = math.max(1, (win.size.width * scale).round());
    final int h = math.max(1, (win.size.height * scale).round());
    final Float32List fbR = Float32List(w * h);
    final Float32List fbG = Float32List(w * h);
    final Float32List fbB = Float32List(w * h);
    final Float32List fbA = Float32List(w * h);

    // Base opaque canvas color (simulating macOS desktop backdrop)
    final double bg = win.dark ? 0.09 : 0.96;
    fbR.fillRange(0, w * h, bg);
    fbG.fillRange(0, w * h, bg);
    fbB.fillRange(0, w * h, bg + (win.dark ? 0.02 : 0.02));
    fbA.fillRange(0, w * h, 1.0);

    final Float32List inst = win.lastInstances!;
    final int count = win.lastInstanceCount;
    for (int idx = 0; idx < count; idx += 1) {
      final int o = idx * SceneBuilder.floatStride;
      final double mode = inst[o];
      if (mode < 0.5) {
        _drawBox(inst, o, scale, w, h, fbR, fbG, fbB, fbA);
      } else if (mode < 1.5) {
        _drawSprite(inst, o, scale, w, h, fbR, fbG, fbB, fbA);
      }
    }

    final Uint8List rgba = Uint8List(w * h * 4);
    for (int i = 0; i < w * h; i += 1) {
      rgba[i * 4] = (fbR[i].clamp(0.0, 1.0) * 255).round();
      rgba[i * 4 + 1] = (fbG[i].clamp(0.0, 1.0) * 255).round();
      rgba[i * 4 + 2] = (fbB[i].clamp(0.0, 1.0) * 255).round();
      rgba[i * 4 + 3] = 255;
    }
    File(outputPath).writeAsBytesSync(_encodePng(rgba, w, h));
  }

  static double _roundedBoxSdf(
    double px,
    double py,
    double hx,
    double hy,
    double rTL,
    double rTR,
    double rBR,
    double rBL,
  ) {
    double r;
    if (py < 0) {
      r = px < 0 ? rTL : rTR;
    } else {
      r = px < 0 ? rBL : rBR;
    }
    r = r.clamp(0.0, math.min(hx, hy));
    final double qx = px.abs() - hx + r;
    final double qy = py.abs() - hy + r;
    final double outside = math.sqrt(
      math.max(qx, 0.0) * math.max(qx, 0.0) +
          math.max(qy, 0.0) * math.max(qy, 0.0),
    );
    return math.min(math.max(qx, qy), 0.0) + outside - r;
  }

  static double _clipMask(Float32List d, int o, double wx, double wy, double invScale) {
    if (d[o + 39] <= 0.5) return 1.0;
    final double hx = d[o + 36] * 0.5;
    final double hy = d[o + 37] * 0.5;
    final double cx = d[o + 34] + hx;
    final double cy = d[o + 35] + hy;
    final double r = d[o + 38];
    final double dist = _roundedBoxSdf(wx - cx, wy - cy, hx, hy, r, r, r, r);
    return (0.5 - dist / invScale).clamp(0.0, 1.0);
  }

  static void _drawBox(
    Float32List d,
    int o,
    double scale,
    int fbW,
    int fbH,
    Float32List fbR,
    Float32List fbG,
    Float32List fbB,
    Float32List fbA,
  ) {
    final double inflate = math.max(d[o + 29], 1.0);
    final double x = d[o + 1];
    final double y = d[o + 2];
    final double bw = d[o + 3];
    final double bh = d[o + 4];
    final double hx = bw * 0.5;
    final double hy = bh * 0.5;
    final double cx = x + hx;
    final double cy = y + hy;
    final double maxR = math.min(hx, hy);
    final double rTL = d[o + 5].clamp(0.0, maxR);
    final double rTR = d[o + 6].clamp(0.0, maxR);
    final double rBR = d[o + 7].clamp(0.0, maxR);
    final double rBL = d[o + 8].clamp(0.0, maxR);
    final double borderW = math.min(d[o + 21], math.min(hx, hy));
    final bool hasShadow = d[o + 25] > 0.001;
    final double sigma = math.max(d[o + 26] * 0.5, 0.5);
    final double shOffX = d[o + 27];
    final double shOffY = d[o + 28];

    final int minX = math.max(0, ((x - inflate) * scale).floor());
    final int minY = math.max(0, ((y - inflate) * scale).floor());
    final int maxX = math.min(fbW - 1, ((x + bw + inflate) * scale).ceil());
    final int maxY = math.min(fbH - 1, ((y + bh + inflate) * scale).ceil());
    final double invScale = 1.0 / scale;

    for (int py = minY; py <= maxY; py += 1) {
      final double wy = (py + 0.5) * invScale;
      final double t = bh > 0 ? ((wy - y) / bh).clamp(0.0, 1.0) : 0.0;
      final double fr = d[o + 9] + (d[o + 13] - d[o + 9]) * t;
      final double fg = d[o + 10] + (d[o + 14] - d[o + 10]) * t;
      final double fb = d[o + 11] + (d[o + 15] - d[o + 11]) * t;
      final double faBase = d[o + 12] + (d[o + 16] - d[o + 12]) * t;

      for (int px = minX; px <= maxX; px += 1) {
        final double wx = (px + 0.5) * invScale;
        final double clip = _clipMask(d, o, wx, wy, invScale);
        if (clip <= 0.0) continue;

        final double dist = _roundedBoxSdf(
          wx - cx,
          wy - cy,
          hx,
          hy,
          rTL,
          rTR,
          rBR,
          rBL,
        );
        final double fillMask = (0.5 - dist / invScale).clamp(0.0, 1.0);
        double sr = 0, sg = 0, sb = 0, sa = 0;

        if (hasShadow) {
          final double sd = _roundedBoxSdf(
            wx - cx - shOffX,
            wy - cy - shOffY,
            hx,
            hy,
            rTL,
            rTR,
            rBR,
            rBL,
          );
          final double st = (1.7 * sd / sigma).clamp(-12.0, 12.0);
          final double sha = d[o + 25] / (1.0 + math.exp(st));
          sr = d[o + 22] * sha;
          sg = d[o + 23] * sha;
          sb = d[o + 24] * sha;
          sa = sha;
        }

        double surfR = fr * faBase;
        double surfG = fg * faBase;
        double surfB = fb * faBase;
        double surfA = faBase;

        if (borderW > 0 && d[o + 20] > 0) {
          final double id = _roundedBoxSdf(
            wx - cx,
            wy - cy,
            hx - borderW,
            hy - borderW,
            math.max(0.0, rTL - borderW),
            math.max(0.0, rTR - borderW),
            math.max(0.0, rBR - borderW),
            math.max(0.0, rBL - borderW),
          );
          final double borderT = (0.5 + id / invScale).clamp(0.0, 1.0);
          final double ba = d[o + 20];
          final double invBa = 1.0 - ba;
          final double bofR = d[o + 17] * ba + surfR * invBa;
          final double bofG = d[o + 18] * ba + surfG * invBa;
          final double bofB = d[o + 19] * ba + surfB * invBa;
          final double bofA = ba + surfA * invBa;
          surfR = surfR + (bofR - surfR) * borderT;
          surfG = surfG + (bofG - surfG) * borderT;
          surfB = surfB + (bofB - surfB) * borderT;
          surfA = surfA + (bofA - surfA) * borderT;
        }

        surfR *= fillMask;
        surfG *= fillMask;
        surfB *= fillMask;
        surfA *= fillMask;

        if (surfA > 0) {
          final double invS = 1.0 - surfA;
          sr = surfR + sr * invS;
          sg = surfG + sg * invS;
          sb = surfB + sb * invS;
          sa = surfA + sa * invS;
        }

        sa *= clip;
        if (sa <= 0.0) continue;
        sr *= clip;
        sg *= clip;
        sb *= clip;
        final int p = py * fbW + px;
        final double invSa = 1.0 - sa;
        fbR[p] = sr + fbR[p] * invSa;
        fbG[p] = sg + fbG[p] * invSa;
        fbB[p] = sb + fbB[p] * invSa;
        fbA[p] = sa + fbA[p] * invSa;
      }
    }
  }

  void _drawSprite(
    Float32List d,
    int o,
    double scale,
    int fbW,
    int fbH,
    Float32List fbR,
    Float32List fbG,
    Float32List fbB,
    Float32List fbA,
  ) {
    final Uint8List? atlas = _atlas;
    if (atlas == null || _atlasWidth <= 0 || _atlasHeight <= 0) return;
    final double x = d[o + 1];
    final double y = d[o + 2];
    final double bw = d[o + 3];
    final double bh = d[o + 4];
    if (bw <= 0 || bh <= 0) return;

    final double u0 = d[o + 30];
    final double v0 = d[o + 31];
    final double u1 = d[o + 32];
    final double v1 = d[o + 33];
    final double cr = d[o + 9];
    final double cg = d[o + 10];
    final double cb = d[o + 11];
    final double ca = d[o + 12];

    final int minX = math.max(0, (x * scale - 0.5).ceil());
    final int minY = math.max(0, (y * scale - 0.5).ceil());
    final int maxX = math.min(fbW - 1, ((x + bw) * scale - 0.5).floor());
    final int maxY = math.min(fbH - 1, ((y + bh) * scale - 0.5).floor());
    final double invScale = 1.0 / scale;

    for (int py = minY; py <= maxY; py += 1) {
      final double wy = (py + 0.5) * invScale;
      final double ty = ((wy - y) / bh).clamp(0.0, 1.0);
      final double v = (v0 + (v1 - v0) * ty) * _atlasHeight - 0.5;
      final int ay0 = v.floor().clamp(0, _atlasHeight - 1);
      final int ay1 = math.min(_atlasHeight - 1, ay0 + 1);
      final double fy = (v - ay0).clamp(0.0, 1.0);

      for (int px = minX; px <= maxX; px += 1) {
        final double wx = (px + 0.5) * invScale;
        final double clip = _clipMask(d, o, wx, wy, invScale);
        if (clip <= 0.0) continue;

        final double tx = ((wx - x) / bw).clamp(0.0, 1.0);
        final double u = (u0 + (u1 - u0) * tx) * _atlasWidth - 0.5;
        final int ax0 = u.floor().clamp(0, _atlasWidth - 1);
        final int ax1 = math.min(_atlasWidth - 1, ax0 + 1);
        final double fx = (u - ax0).clamp(0.0, 1.0);

        final double c00 = atlas[ay0 * _atlasWidth + ax0] / 255.0;
        final double c10 = atlas[ay0 * _atlasWidth + ax1] / 255.0;
        final double c01 = atlas[ay1 * _atlasWidth + ax0] / 255.0;
        final double c11 = atlas[ay1 * _atlasWidth + ax1] / 255.0;
        final double top = c00 + (c10 - c00) * fx;
        final double bot = c01 + (c11 - c01) * fx;
        final double cov = (top + (bot - top) * fy) * ca * clip;
        if (cov <= 0.0) continue;

        final int p = py * fbW + px;
        final double inv = 1.0 - cov;
        fbR[p] = cr * cov + fbR[p] * inv;
        fbG[p] = cg * cov + fbG[p] * inv;
        fbB[p] = cb * cov + fbB[p] * inv;
        fbA[p] = cov + fbA[p] * inv;
      }
    }
  }

  static Uint8List _encodePng(Uint8List rgba, int width, int height) {
    final BytesBuilder raw = BytesBuilder(copy: false);
    final int rowBytes = width * 4;
    for (int y = 0; y < height; y += 1) {
      raw.addByte(0); // filter type: None
      raw.add(Uint8List.sublistView(rgba, y * rowBytes, (y + 1) * rowBytes));
    }
    final List<int> compressed = zlib.encode(raw.takeBytes());

    final BytesBuilder out = BytesBuilder(copy: false);
    out.add(const <int>[137, 80, 78, 71, 13, 10, 26, 10]);

    final ByteData ihdr = ByteData(13);
    ihdr.setUint32(0, width, Endian.big);
    ihdr.setUint32(4, height, Endian.big);
    ihdr.setUint8(8, 8); // bit depth
    ihdr.setUint8(9, 6); // RGBA
    ihdr.setUint8(10, 0);
    ihdr.setUint8(11, 0);
    ihdr.setUint8(12, 0);
    _writeChunk(out, 'IHDR', ihdr.buffer.asUint8List());
    _writeChunk(out, 'IDAT', compressed);
    _writeChunk(out, 'IEND', const <int>[]);
    return out.toBytes();
  }

  static void _writeChunk(BytesBuilder out, String type, List<int> data) {
    final ByteData len = ByteData(4)..setUint32(0, data.length, Endian.big);
    out.add(len.buffer.asUint8List());
    final List<int> typeBytes = type.codeUnits;
    out.add(typeBytes);
    out.add(data);
    final int crc = _crc32(typeBytes, data);
    final ByteData crcData = ByteData(4)..setUint32(0, crc, Endian.big);
    out.add(crcData.buffer.asUint8List());
  }

  static int _crc32(List<int> a, List<int> b) {
    int c = 0xFFFFFFFF;
    for (final int byte in a) {
      c = _crcStep(c, byte);
    }
    for (final int byte in b) {
      c = _crcStep(c, byte);
    }
    return c ^ 0xFFFFFFFF;
  }

  static int _crcStep(int c, int byte) {
    c ^= byte;
    for (int k = 0; k < 8; k += 1) {
      c = (c & 1) != 0 ? (0xEDB88320 ^ (c >>> 1)) : (c >>> 1);
    }
    return c;
  }
}
