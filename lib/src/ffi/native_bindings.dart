library;

import 'dart:convert';
import 'dart:ffi';
import 'dart:typed_data';

import '../ffi/native_memory.dart';
import '../platform/platform.dart'
    show NativeGlyphBitmap, NativeTextLayout, ShapedGlyph;

const int fcEventPointerDown = 1;
const int fcEventPointerUp = 2;
const int fcEventPointerMove = 3;
const int fcEventPointerLeave = 4;
const int fcEventScroll = 5;
const int fcEventKeyDown = 6;
const int fcEventKeyUp = 7;
const int fcEventResize = 8;
const int fcEventDpr = 9;
const int fcEventClose = 10;
const int fcEventFrame = 11;
const int fcEventNativeChange = 12;
const int fcEventMenuSelect = 13;
const int fcEventContextMenu = 14;
const int fcEventTextInput = 15;
const int fcEventPlatformViewEvent = 16;
const int fcEventPlatformViewFocus = 17;
const int fcEventAppMenuSelect = 18;

const int fcTextOpInsert = 1;
const int fcTextOpSetMarked = 2;
const int fcTextOpUnmark = 3;
const int fcTextOpCommand = 4;

const int fcModifierShift = 1;
const int fcModifierControl = 2;
const int fcModifierAlt = 4;
const int fcModifierMeta = 8;

const int fcCursorArrow = 0;
const int fcCursorPointingHand = 1;
const int fcCursorText = 2;
const int fcCursorResizeLeftRight = 3;

const int fcAtlasSize = 4096;

final class FcEvent extends Struct {
  @Uint64()
  external int window;

  @Int32()
  external int type;

  @Int32()
  external int flags;

  @Double()
  external double x;

  @Double()
  external double y;

  @Double()
  external double deltaX;

  @Double()
  external double deltaY;

  @Uint32()
  external int modifiers;

  @Uint32()
  external int keyCode;

  @Uint32()
  external int character;

  @Uint32()
  external int isRepeat;

  @Int32()
  external int rangeStart;

  @Int32()
  external int rangeLength;

  @Int32()
  external int selStart;

  @Int32()
  external int selLength;

  external Pointer<Uint8> text;
}

final class FcShapedGlyph extends Struct {
  @Uint32()
  external int fontId;

  @Uint32()
  external int glyphId;

  @Float()
  external double x;

  @Float()
  external double baselineY;
}

final class FcTextLayout extends Struct {
  @Uint32()
  external int glyphCount;

  @Uint32()
  external int reserved;

  external Pointer<FcShapedGlyph> glyphs;

  @Float()
  external double width;

  @Float()
  external double height;
}

final class FcGlyphBitmap extends Struct {
  @Int32()
  external int width;

  @Int32()
  external int height;

  @Float()
  external double left;

  @Float()
  external double top;

  external Pointer<Uint8> pixels;
}

typedef NativeEventCallback = Void Function(Pointer<FcEvent> event);
typedef DartEventCallback = void Function(Pointer<FcEvent> event);

class NativeBindings {
  NativeBindings._() {
    final DynamicLibrary process = DynamicLibrary.process();
    setEventCallback = process
        .lookupFunction<
          Void Function(Pointer<NativeFunction<NativeEventCallback>>),
          void Function(Pointer<NativeFunction<NativeEventCallback>>)
        >('fc_set_event_callback');
    runApp = process
        .lookupFunction<
          Uint64 Function(Pointer<Utf8>, Double, Double, Double, Double),
          int Function(Pointer<Utf8>, double, double, double, double)
        >('fc_run_app');
    windowWidth = process.lookupFunction<Double Function(Uint64), double Function(int)>(
      'fc_window_width',
    );
    windowHeight = process.lookupFunction<Double Function(Uint64), double Function(int)>(
      'fc_window_height',
    );
    windowScale = process
        .lookupFunction<Double Function(Uint64), double Function(int)>(
          'fc_window_scale',
        );
    requestFrame = process
        .lookupFunction<Void Function(Uint64), void Function(int)>(
          'fc_request_frame',
        );
    submitFrame = process
        .lookupFunction<
          Int32 Function(Uint64, Pointer<Float>, Uint32),
          int Function(int, Pointer<Float>, int)
        >('fc_submit_frame');
    atlasUpload = process
        .lookupFunction<
          Void Function(Pointer<Uint8>, Uint32, Uint32),
          void Function(Pointer<Uint8>, int, int)
        >('fc_atlas_upload');
    setCursor = process
        .lookupFunction<Void Function(Uint64, Int32), void Function(int, int)>(
          'fc_set_cursor',
        );
    shapeText = process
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
        >('fc_shape_text');
    freeTextLayout = process
        .lookupFunction<
          Void Function(Pointer<FcTextLayout>),
          void Function(Pointer<FcTextLayout>)
        >('fc_free_text_layout');
    rasterizeGlyph = process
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
        >('fc_rasterize_glyph');
    freePixels = process
        .lookupFunction<Void Function(Pointer<Void>), void Function(Pointer<Void>)>(
          'fc_free_pixels',
        );
    shapeMaterialIconNative = process
        .lookupFunction<
          Int32 Function(Uint32, Float, Pointer<Uint32>, Pointer<Uint32>),
          int Function(int, double, Pointer<Uint32>, Pointer<Uint32>)
        >('fc_shape_material_icon');
    setWindowAppearance = process
        .lookupFunction<Void Function(Uint64, Int32), void Function(int, int)>(
          'fc_set_window_appearance',
        );
    minimizeWindow = process
        .lookupFunction<Void Function(Uint64), void Function(int)>(
          'fc_window_minimize',
        );
    zoomWindow = process
        .lookupFunction<Void Function(Uint64), void Function(int)>(
          'fc_window_zoom',
        );
    toggleFullscreen = process
        .lookupFunction<Void Function(Uint64), void Function(int)>(
          'fc_window_toggle_fullscreen',
        );
    centerWindow = process
        .lookupFunction<Void Function(Uint64), void Function(int)>(
          'fc_window_center',
        );
    setWindowTitle = process
        .lookupFunction<
          Void Function(Uint64, Pointer<Uint8>),
          void Function(int, Pointer<Uint8>)
        >('fc_window_set_title');
    setWindowContentSize = process
        .lookupFunction<
          Void Function(Uint64, Double, Double),
          void Function(int, double, double)
        >('fc_window_set_content_size');
    createWindow = process
        .lookupFunction<
          Uint64 Function(Pointer<Utf8>, Double, Double, Double, Double),
          int Function(Pointer<Utf8>, double, double, double, double)
        >('fc_create_window');
    closeWindow = process
        .lookupFunction<Void Function(Uint64), void Function(int)>(
          'fc_window_close',
        );
    raiseWindow = process
        .lookupFunction<Void Function(Uint64), void Function(int)>(
          'fc_window_raise',
        );
    setWindowStyle = process
        .lookupFunction<
          Void Function(Uint64, Int32),
          void Function(int, int)
        >('fc_window_set_style');
    setWindowAlwaysOnTop = process
        .lookupFunction<
          Void Function(Uint64, Int32),
          void Function(int, int)
        >('fc_window_set_always_on_top');
    showContextMenu = process
        .lookupFunction<
          Void Function(Uint64, Double, Double, Uint32, Pointer<Uint8>),
          void Function(int, double, double, int, Pointer<Uint8>)
        >('fc_show_context_menu');
    openUrl = process
        .lookupFunction<
          Int32 Function(Pointer<Uint8>),
          int Function(Pointer<Uint8>)
        >('fc_open_url');
    setClipboardText = process
        .lookupFunction<
          Void Function(Pointer<Uint8>),
          void Function(Pointer<Uint8>)
        >('fc_set_clipboard_text');
    getClipboardText = process
        .lookupFunction<
          Pointer<Uint8> Function(),
          Pointer<Uint8> Function()
        >('fc_get_clipboard_text');
    textInputSetActive = process
        .lookupFunction<
          Void Function(Uint64, Int32),
          void Function(int, int)
        >('fc_text_input_set_active');
    textInputSetState = process
        .lookupFunction<
          Void Function(Uint64, Pointer<Uint8>, Int32, Int32, Int32, Int32),
          void Function(int, Pointer<Uint8>, int, int, int, int)
        >('fc_text_input_set_state');
    textInputSetCaretRect = process
        .lookupFunction<
          Void Function(Uint64, Double, Double, Double, Double),
          void Function(int, double, double, double, double)
        >('fc_text_input_set_caret_rect');
    platformViewCreate = process
        .lookupFunction<
          Uint64 Function(Uint64, Pointer<Uint8>, Pointer<Uint8>),
          int Function(int, Pointer<Uint8>, Pointer<Uint8>)
        >('fc_platform_view_create');
    platformViewUpdate = process
        .lookupFunction<
          Void Function(Uint64, Pointer<Uint8>),
          void Function(int, Pointer<Uint8>)
        >('fc_platform_view_update');
    platformViewInvoke = process
        .lookupFunction<
          Void Function(Uint64, Pointer<Uint8>, Pointer<Uint8>),
          void Function(int, Pointer<Uint8>, Pointer<Uint8>)
        >('fc_platform_view_invoke');
    platformViewDestroy = process
        .lookupFunction<Void Function(Uint64), void Function(int)>(
          'fc_platform_view_destroy',
        );
    platformViewBlur = process
        .lookupFunction<Void Function(Uint64), void Function(int)>(
          'fc_platform_view_blur',
        );
    setAccentColor = process
        .lookupFunction<Void Function(Uint32), void Function(int)>(
          'fc_set_accent_color',
        );
    setAppMenu = process
        .lookupFunction<
          Void Function(Pointer<Uint8>),
          void Function(Pointer<Uint8>)
        >('fc_set_app_menu');
  }

  static final NativeBindings instance = NativeBindings._();

  late final void Function(
    Pointer<NativeFunction<NativeEventCallback>> callback,
  )
  setEventCallback;
  late final int Function(
    Pointer<Utf8> title,
    double width,
    double height,
    double minWidth,
    double minHeight,
  )
  runApp;
  late final double Function(int window) windowWidth;
  late final double Function(int window) windowHeight;
  late final double Function(int window) windowScale;
  late final void Function(int window) requestFrame;
  late final int Function(int window, Pointer<Float> instances, int count)
  submitFrame;
  late final void Function(Pointer<Uint8> pixels, int width, int height)
  atlasUpload;
  late final void Function(int window, int cursor) setCursor;
  late final int Function(
    Pointer<Uint16> text,
    int length,
    double fontSize,
    double weight,
    double letterSpacing,
    double maxWidth,
    int softWrap,
    Pointer<FcTextLayout> output,
  )
  shapeText;
  late final void Function(Pointer<FcTextLayout> layout) freeTextLayout;
  late final int Function(
    int fontId,
    int glyphId,
    double scale,
    double subpixelX,
    double subpixelY,
    Pointer<FcGlyphBitmap> output,
  )
  rasterizeGlyph;
  late final void Function(Pointer<Void> pixels) freePixels;
  late final int Function(
    int codepoint,
    double pointSize,
    Pointer<Uint32> fontId,
    Pointer<Uint32> glyphId,
  )
  shapeMaterialIconNative;
  late final void Function(int window, int dark) setWindowAppearance;
  late final void Function(int window) minimizeWindow;
  late final void Function(int window) zoomWindow;
  late final void Function(int window) toggleFullscreen;
  late final void Function(int window) centerWindow;
  late final void Function(int window, Pointer<Uint8> title) setWindowTitle;
  late final void Function(int window, double width, double height)
  setWindowContentSize;
  late final int Function(
    Pointer<Utf8> title,
    double width,
    double height,
    double minWidth,
    double minHeight,
  )
  createWindow;
  late final void Function(int window) closeWindow;
  late final void Function(int window) raiseWindow;
  late final void Function(int window, int style) setWindowStyle;
  late final void Function(int window, int enabled) setWindowAlwaysOnTop;
  late final void Function(
    int window,
    double x,
    double y,
    int requestId,
    Pointer<Uint8> itemsSpec,
  )
  showContextMenu;
  late final int Function(Pointer<Uint8> url) openUrl;
  late final void Function(Pointer<Uint8> text) setClipboardText;
  late final Pointer<Uint8> Function() getClipboardText;
  late final void Function(int window, int active) textInputSetActive;
  late final void Function(
    int window,
    Pointer<Uint8> text,
    int selStart,
    int selLength,
    int markedStart,
    int markedLength,
  )
  textInputSetState;
  late final void Function(
    int window,
    double x,
    double y,
    double width,
    double height,
  )
  textInputSetCaretRect;
  late final int Function(
    int window,
    Pointer<Uint8> viewType,
    Pointer<Uint8> propsJson,
  )
  platformViewCreate;
  late final void Function(int viewId, Pointer<Uint8> propsJson)
  platformViewUpdate;
  late final void Function(
    int viewId,
    Pointer<Uint8> method,
    Pointer<Uint8> payload,
  )
  platformViewInvoke;
  late final void Function(int viewId) platformViewDestroy;
  late final void Function(int window) platformViewBlur;
  late final void Function(int argb) setAccentColor;
  late final void Function(Pointer<Uint8> menuJson) setAppMenu;

  NativeTextLayout shape(
    String text, {
    required double fontSize,
    required int fontWeight,
    double letterSpacing = 0,
    required double maxWidth,
    bool softWrap = true,
    bool monospace = false,
  }) {
    final Uint16List units = Uint16List.fromList(text.codeUnits);
    final Pointer<Uint16> textPointer = allocateUint16(
      units.isEmpty ? 1 : units.length,
    );
    if (units.isNotEmpty) {
      textPointer.asTypedList(units.length).setAll(0, units);
    }
    final Pointer<FcTextLayout> output = allocateStruct<FcTextLayout>(
      sizeOf<FcTextLayout>(),
    );
    try {
      final int status = shapeText(
        textPointer,
        units.length,
        fontSize,
        monospace ? -fontWeight.toDouble() : fontWeight.toDouble(),
        letterSpacing,
        softWrap ? maxWidth : 1e9,
        softWrap ? 1 : 0,
        output,
      );
      if (status != 1) {
        throw StateError('CoreText failed to shape "$text".');
      }
      final int count = output.ref.glyphCount;
      final List<ShapedGlyph> glyphs = <ShapedGlyph>[];
      if (count > 0) {
        final Pointer<FcShapedGlyph> nativeGlyphs = output.ref.glyphs;
        for (int index = 0; index < count; index += 1) {
          final FcShapedGlyph glyph = nativeGlyphs[index];
          glyphs.add(
            ShapedGlyph(
              fontId: glyph.fontId,
              glyphId: glyph.glyphId,
              x: glyph.x,
              baselineY: glyph.baselineY,
            ),
          );
        }
      }
      return NativeTextLayout(
        width: output.ref.width,
        height: output.ref.height,
        glyphs: glyphs,
      );
    } finally {
      freeTextLayout(output);
      release(textPointer.cast<Void>());
      release(output.cast<Void>());
    }
  }

  NativeGlyphBitmap? rasterize(
    int fontId,
    int glyphId,
    double scale, {
    double subpixelX = 0,
    double subpixelY = 0,
  }) {
    final Pointer<FcGlyphBitmap> output = allocateStruct<FcGlyphBitmap>(
      sizeOf<FcGlyphBitmap>(),
    );
    try {
      final int status = rasterizeGlyph(
        fontId,
        glyphId,
        scale,
        subpixelX,
        subpixelY,
        output,
      );
      if (status != 1) {
        throw StateError('CoreGraphics failed to rasterize glyph $glyphId.');
      }
      final int width = output.ref.width;
      final int height = output.ref.height;
      if (width == 0 || height == 0) return null;
      final Pointer<Uint8> pixels = output.ref.pixels;
      final Uint8List copy = Uint8List.fromList(
        pixels.asTypedList(width * height),
      );
      freePixels(pixels.cast<Void>());
      output.ref.pixels = nullptr;
      return NativeGlyphBitmap(
        width: width,
        height: height,
        left: output.ref.left,
        top: output.ref.top,
        pixels: copy,
      );
    } finally {
      release(output.cast<Void>());
    }
  }

  Pointer<Uint8> copyCString(String value) {
    final List<int> bytes = utf8.encode(value);
    final Pointer<Uint8> pointer = allocateUint8(bytes.length + 1);
    pointer.asTypedList(bytes.length).setAll(0, bytes);
    pointer[bytes.length] = 0;
    return pointer;
  }

  (int, int) materialIcon(int codepoint, double pointSize) {
    final Pointer<Uint32> output = allocateUint8(8).cast<Uint32>();
    try {
      final int status = shapeMaterialIconNative(
        codepoint,
        pointSize,
        output,
        output + 1,
      );
      if (status != 1) {
        throw StateError(
          'Material Symbols glyph U+${codepoint.toRadixString(16)} at '
          '${pointSize}pt could not be shaped. '
          'Check that tool/build_macos.sh copied '
          'MaterialSymbolsRounded.ttf next to flutter_core_host.',
        );
      }
      return (output[0], output[1]);
    } finally {
      release(output.cast<Void>());
    }
  }
}

final class Utf8 extends Opaque {}
