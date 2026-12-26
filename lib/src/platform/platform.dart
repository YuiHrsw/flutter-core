library;

import 'dart:io';
import 'dart:typed_data';

import '../core/geometry.dart';
import 'macos_backend.dart';

enum PlatformEventType {
  pointerDown,
  pointerUp,
  pointerMove,
  pointerLeave,
  scroll,
  keyDown,
  keyUp,
  resize,
  dpr,
  close,
  frame,
  contextMenu,
  textInput,
  platformViewEvent,
  platformViewFocus,
  appMenuSelect,
}

enum TextInputOp {
  none,
  insert,
  setMarked,
  unmark,
  command,
}

enum PlatformCursor {
  arrow,
  pointingHand,
  text,
  resizeLeftRight,
}

const int kModifierShift = 1 << 0;
const int kModifierControl = 1 << 1;
const int kModifierAlt = 1 << 2;
const int kModifierMeta = 1 << 3;

final class PlatformEvent {
  const PlatformEvent({
    required this.window,
    required this.type,
    this.flags = 0,
    this.x = 0,
    this.y = 0,
    this.deltaX = 0,
    this.deltaY = 0,
    this.modifiers = 0,
    this.logicalKey = '',
    this.character = '',
    this.isRepeat = false,
    this.textInputOp = TextInputOp.none,
    this.rangeStart = -1,
    this.rangeLength = 0,
    this.selStart = -1,
    this.selLength = 0,
    this.text = '',
  });

  final int window;
  final PlatformEventType type;
  final int flags;
  final double x;
  final double y;
  final double deltaX;
  final double deltaY;
  final int modifiers;
  final String logicalKey;
  final String character;
  final bool isRepeat;
  final TextInputOp textInputOp;
  final int rangeStart;
  final int rangeLength;
  final int selStart;
  final int selLength;
  final String text;
}

final class ShapedGlyph {
  const ShapedGlyph({
    required this.fontId,
    required this.glyphId,
    required this.x,
    required this.baselineY,
  });

  final int fontId;
  final int glyphId;
  final double x;
  final double baselineY;
}

final class NativeTextLayout {
  const NativeTextLayout({
    required this.width,
    required this.height,
    required this.glyphs,
  });

  final double width;
  final double height;
  final List<ShapedGlyph> glyphs;
}

final class NativeGlyphBitmap {
  const NativeGlyphBitmap({
    required this.width,
    required this.height,
    required this.left,
    required this.top,
    required this.pixels,
  });

  final int width;
  final int height;
  final double left;
  final double top;
  final Uint8List pixels;
}

final class NativeMenuItem {
  const NativeMenuItem({
    required this.id,
    required this.title,
    this.enabled = true,
    this.checked = false,
    this.shortcut = '',
  }) : isSeparator = false;

  const NativeMenuItem.separator()
    : id = '',
      title = '',
      enabled = false,
      checked = false,
      shortcut = '',
      isSeparator = true;

  final String id;
  final String title;
  final bool enabled;
  final bool checked;
  final String shortcut;
  final bool isSeparator;
}

/// Top-level menu section in the OS system menu bar (`NSApp.mainMenu` on macOS).
final class NativeMenuSection {
  const NativeMenuSection({
    required this.title,
    required this.items,
    this.isWindowMenu = false,
  });

  final String title;
  final List<NativeMenuItem> items;
  final bool isWindowMenu;
}

/// Pure-Dart contract between the portable UI core and a platform backend
/// (macOS, Windows, Linux, or Headless test runner).
///
/// No `dart:ffi` pointers, OS virtual keycodes, or platform widget handles
/// leak across this boundary.
abstract class PlatformBackend {
  String get name;
  bool get isHeadless => false;
  bool get usesCommandAsPrimary => false;

  void setEventHandler(void Function(PlatformEvent event) handler);

  int runApp({
    required String title,
    required Size windowSize,
    required Size minimumSize,
  });

  int createWindow({
    required String title,
    required Size windowSize,
    required Size minimumSize,
  });

  Size windowSize(int window);
  double windowScale(int window);
  void closeWindow(int window);
  void raiseWindow(int window);
  void requestFrame(int window);

  /// Submits the current frame's primitive buffer (40 floats per instance).
  bool submitFrame(int window, Float32List instances, int instanceCount);

  /// Uploads the shared 8-bit alpha coverage atlas (`width × height` bytes).
  void uploadAtlas(Uint8List pixels, int width, int height);

  void setCursor(int window, PlatformCursor cursor);
  void setWindowAppearance(int window, {required bool dark});
  void minimizeWindow(int window);
  void zoomWindow(int window);
  void toggleFullscreen(int window);
  void centerWindow(int window);
  void setWindowTitle(int window, String title);
  void setWindowContentSize(int window, Size size);
  void setWindowStyle(int window, int style);
  void setWindowAlwaysOnTop(int window, {required bool enabled});

  /// Shows a native platform popup/context menu anchored at logical [position].
  void showNativeMenu(
    int window, {
    required Offset position,
    required List<NativeMenuItem> items,
    required void Function(String id) onSelected,
  });

  /// Opens an `http://` or `https://` URL in the system default browser.
  bool openUrl(String url);

  /// Writes plain UTF-8 text to the system clipboard.
  void setClipboardText(String text);

  /// Reads plain UTF-8 text from the system clipboard.
  String getClipboardText();

  /// Activates or deactivates the native OS IME context for [window].
  void setTextInputActive(int window, {required bool active});

  /// Pushes the authoritative UTF-16 editing state snapshot to the host IME
  /// cache so synchronous OS queries never block on Dart.
  void setTextInputState(
    int window, {
    required String text,
    required int selStart,
    required int selLength,
    required int markedStart,
    required int markedLength,
  });

  /// Updates the caret/composing rectangle in logical window coordinates so
  /// the OS positions its IME candidate window directly underneath the cursor.
  void setTextInputCaretRect(int window, Rect rect);

  /// Returns whether this platform backend provides a native embedded view
  /// for [viewType] (`'text_field'`, `'glass_button'`, `'webview'`, etc.).
  bool supportsPlatformView(String viewType);

  /// Creates an embedded native platform view inside [window].
  int createPlatformView(
    int window,
    String viewType,
    Map<String, Object?> props,
  );

  /// Updates properties on an existing native platform view.
  void updatePlatformView(int viewId, Map<String, Object?> props);

  /// Invokes an imperative command (`loadUrl`, `loadHtml`, `goBack`, `evalJs`,
  /// `focus`, etc.) on an existing native platform view.
  void invokePlatformView(int viewId, String method, [String payload = '']);

  /// Disposes an embedded native platform view and frees its OS resources.
  void disposePlatformView(int viewId);

  /// Returns native OS keyboard focus from any embedded PlatformView back to
  /// the main self-drawn canvas in [window].
  void blurPlatformViews(int window);

  /// Sets the application-wide native accent color (ARGB; `0` resets to OS
  /// system default). On macOS, updates native text carets/selections and app
  /// accent preference.
  void setAccentColor(int argb);

  /// Updates the OS system menu bar (`NSApp.mainMenu` on macOS).
  void setAppMenu(
    List<NativeMenuSection> sections, {
    required void Function(String id) onSelected,
  });

  NativeTextLayout shapeText(
    String text, {
    required double fontSize,
    required int fontWeight,
    double letterSpacing = 0,
    required double maxWidth,
    bool softWrap = true,
    bool monospace = false,
  });

  NativeGlyphBitmap? rasterizeGlyph(
    int fontId,
    int glyphId,
    double scale, {
    double subpixelX = 0,
    double subpixelY = 0,
  });

  (int, int) resolveMaterialIcon(int codepoint, double pointSize);
}

PlatformBackend? _platform;

PlatformBackend get platformBackend => _platform ??= _defaultBackend();

void registerPlatformBackend(PlatformBackend backend) {
  _platform = backend;
}

PlatformBackend _defaultBackend() {
  if (Platform.isMacOS) return MacOSPlatformBackend();
  throw UnsupportedError(
    'No flutter-core platform backend is registered for this OS. '
    'Call registerPlatformBackend() before runApp().',
  );
}
