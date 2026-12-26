library;

import 'dart:convert';
import 'dart:ffi';
import 'dart:typed_data';

import '../core/geometry.dart';
import '../ffi/native_bindings.dart';
import '../ffi/native_memory.dart';
import 'platform.dart';

/// macOS AppKit + Metal + CoreText backend.
///
/// Encapsulates all FFI pointers, Carbon virtual keycode translation, and
/// native staging buffers behind the pure-Dart [PlatformBackend] contract.
class MacOSPlatformBackend implements PlatformBackend {
  MacOSPlatformBackend() : _native = NativeBindings.instance;

  final NativeBindings _native;
  NativeCallable<NativeEventCallback>? _eventCallable;
  void Function(PlatformEvent event)? _handler;

  Pointer<Float>? _instanceBuffer;
  int _instanceFloatCapacity = 0;
  Pointer<Uint8>? _atlasBuffer;
  int _atlasByteCapacity = 0;

  int _nextMenuRequestId = 1;
  int _activeMenuRequestId = 0;
  List<NativeMenuItem> _activeMenuItems = const <NativeMenuItem>[];
  void Function(String id)? _activeMenuCallback;
  void Function(String id)? _appMenuCallback;

  @override
  String get name => 'macOS · AppKit + Metal';

  @override
  bool get isHeadless => false;

  @override
  bool get usesCommandAsPrimary => true;

  @override
  void setEventHandler(void Function(PlatformEvent event) handler) {
    _handler = handler;
    _eventCallable?.close();
    _eventCallable = NativeCallable<NativeEventCallback>.listener(_onRawEvent);
    _native.setEventCallback(_eventCallable!.nativeFunction);
  }

  void _onRawEvent(Pointer<FcEvent> pointer) {
    final FcEvent raw = pointer.ref;
    final int window = raw.window;
    final int type = raw.type;
    final int flags = raw.flags;
    final double x = raw.x;
    final double y = raw.y;
    final double deltaX = raw.deltaX;
    final double deltaY = raw.deltaY;
    final int modifiers = raw.modifiers;
    final int keyCode = raw.keyCode;
    final int character = raw.character;
    final bool isRepeat = raw.isRepeat != 0;
    final int rangeStart = raw.rangeStart;
    final int rangeLength = raw.rangeLength;
    final int selStart = raw.selStart;
    final int selLength = raw.selLength;
    final Pointer<Uint8> rawText = raw.text;
    String decodedText = '';
    if (rawText != nullptr) {
      decodedText = _decodeCString(rawText);
      release(rawText.cast<Void>());
    }
    release(pointer.cast<Void>());

    if (type == fcEventMenuSelect) {
      if (keyCode == _activeMenuRequestId &&
          flags >= 0 &&
          flags < _activeMenuItems.length) {
        final NativeMenuItem selected = _activeMenuItems[flags];
        final void Function(String id)? cb = _activeMenuCallback;
        _activeMenuCallback = null;
        _activeMenuItems = const <NativeMenuItem>[];
        if (!selected.isSeparator && cb != null) {
          cb(selected.id);
        }
      }
      return;
    }

    if (type == fcEventAppMenuSelect) {
      _appMenuCallback?.call(decodedText);
      return;
    }

    final PlatformEventType? eventType = _mapEventType(type);
    if (eventType == null) return;
    final String logicalKey =
        (eventType == PlatformEventType.keyDown ||
            eventType == PlatformEventType.keyUp)
        ? _mapMacOSKeyCode(character, keyCode)
        : '';
    final String charStr =
        (eventType == PlatformEventType.keyDown &&
            character >= 0x20 &&
            character != 0x7F &&
            (modifiers & (kModifierMeta | kModifierControl)) == 0)
        ? String.fromCharCode(character)
        : '';
    final TextInputOp textOp = eventType == PlatformEventType.textInput
        ? switch (flags) {
            fcTextOpInsert => TextInputOp.insert,
            fcTextOpSetMarked => TextInputOp.setMarked,
            fcTextOpUnmark => TextInputOp.unmark,
            fcTextOpCommand => TextInputOp.command,
            _ => TextInputOp.none,
          }
        : TextInputOp.none;
    _handler?.call(
      PlatformEvent(
        window: window,
        type: eventType,
        flags: flags,
        x: x,
        y: y,
        deltaX: deltaX,
        deltaY: deltaY,
        modifiers: modifiers,
        logicalKey: logicalKey,
        character: charStr,
        isRepeat: isRepeat,
        textInputOp: textOp,
        rangeStart: rangeStart,
        rangeLength: rangeLength,
        selStart: selStart,
        selLength: selLength,
        text: decodedText,
      ),
    );
  }

  static PlatformEventType? _mapEventType(int type) => switch (type) {
    fcEventPointerDown => PlatformEventType.pointerDown,
    fcEventPointerUp => PlatformEventType.pointerUp,
    fcEventPointerMove => PlatformEventType.pointerMove,
    fcEventPointerLeave => PlatformEventType.pointerLeave,
    fcEventScroll => PlatformEventType.scroll,
    fcEventKeyDown => PlatformEventType.keyDown,
    fcEventKeyUp => PlatformEventType.keyUp,
    fcEventResize => PlatformEventType.resize,
    fcEventDpr => PlatformEventType.dpr,
    fcEventClose => PlatformEventType.close,
    fcEventFrame => PlatformEventType.frame,
    fcEventContextMenu => PlatformEventType.contextMenu,
    fcEventTextInput => PlatformEventType.textInput,
    fcEventPlatformViewEvent => PlatformEventType.platformViewEvent,
    fcEventPlatformViewFocus => PlatformEventType.platformViewFocus,
    _ => null,
  };

  /// Translates macOS Carbon `kVK_*` virtual keycodes to platform-neutral
  /// logical key names.
  static String _mapMacOSKeyCode(int character, int keyCode) {
    switch (keyCode) {
      case 48:
        return 'tab';
      case 36:
      case 76:
        return 'enter';
      case 49:
        return 'space';
      case 53:
        return 'escape';
      case 51:
        return 'backspace';
      case 117:
        return 'delete';
      case 123:
        return 'left';
      case 124:
        return 'right';
      case 125:
        return 'down';
      case 126:
        return 'up';
      case 115:
        return 'home';
      case 119:
        return 'end';
      case 116:
        return 'pageup';
      case 121:
        return 'pagedown';
    }
    if (character == 0) return 'key$keyCode';
    return String.fromCharCode(character).toLowerCase();
  }

  Pointer<Uint8> _allocCString(String value) {
    final List<int> bytes = utf8.encode(value);
    final Pointer<Uint8> ptr = allocateUint8(bytes.length + 1);
    ptr.asTypedList(bytes.length).setAll(0, bytes);
    ptr[bytes.length] = 0;
    return ptr;
  }

  static String _decodeCString(Pointer<Uint8> ptr) {
    if (ptr == nullptr) return '';
    int len = 0;
    while (ptr[len] != 0) {
      len += 1;
    }
    if (len == 0) return '';
    return utf8.decode(ptr.asTypedList(len), allowMalformed: true);
  }

  @override
  int runApp({
    required String title,
    required Size windowSize,
    required Size minimumSize,
  }) {
    final Pointer<Uint8> ptr = _allocCString(title);
    try {
      return _native.runApp(
        ptr.cast<Utf8>(),
        windowSize.width,
        windowSize.height,
        minimumSize.width,
        minimumSize.height,
      );
    } finally {
      release(ptr.cast<Void>());
    }
  }

  @override
  int createWindow({
    required String title,
    required Size windowSize,
    required Size minimumSize,
  }) {
    final Pointer<Uint8> ptr = _allocCString(title);
    try {
      return _native.createWindow(
        ptr.cast<Utf8>(),
        windowSize.width,
        windowSize.height,
        minimumSize.width,
        minimumSize.height,
      );
    } finally {
      release(ptr.cast<Void>());
    }
  }

  @override
  Size windowSize(int window) =>
      Size(_native.windowWidth(window), _native.windowHeight(window));

  @override
  double windowScale(int window) => _native.windowScale(window);

  @override
  void closeWindow(int window) => _native.closeWindow(window);

  @override
  void raiseWindow(int window) => _native.raiseWindow(window);

  @override
  void requestFrame(int window) => _native.requestFrame(window);

  @override
  bool submitFrame(int window, Float32List instances, int instanceCount) {
    final int floatCount = instanceCount * 40;
    if (floatCount > _instanceFloatCapacity) {
      if (_instanceBuffer != null) release(_instanceBuffer!.cast<Void>());
      _instanceFloatCapacity = floatCount < 4096 ? 4096 : floatCount * 2;
      _instanceBuffer = allocateFloat(_instanceFloatCapacity);
    }
    final Pointer<Float> buffer = _instanceBuffer ?? allocateFloat(40);
    if (floatCount > 0) {
      buffer.asTypedList(floatCount).setRange(0, floatCount, instances);
    }
    return _native.submitFrame(window, buffer, instanceCount) == 1;
  }

  @override
  void uploadAtlas(Uint8List pixels, int width, int height) {
    final int byteCount = width * height;
    if (byteCount > _atlasByteCapacity || _atlasBuffer == null) {
      if (_atlasBuffer != null) release(_atlasBuffer!.cast<Void>());
      _atlasBuffer = allocateUint8(byteCount);
      _atlasByteCapacity = byteCount;
    }
    _atlasBuffer!.asTypedList(byteCount).setAll(0, pixels);
    _native.atlasUpload(_atlasBuffer!, width, height);
  }

  @override
  void setCursor(int window, PlatformCursor cursor) {
    final int code = switch (cursor) {
      PlatformCursor.arrow => fcCursorArrow,
      PlatformCursor.pointingHand => fcCursorPointingHand,
      PlatformCursor.text => fcCursorText,
      PlatformCursor.resizeLeftRight => fcCursorResizeLeftRight,
    };
    _native.setCursor(window, code);
  }

  @override
  void setWindowAppearance(int window, {required bool dark}) =>
      _native.setWindowAppearance(window, dark ? 1 : 0);

  @override
  void minimizeWindow(int window) => _native.minimizeWindow(window);

  @override
  void zoomWindow(int window) => _native.zoomWindow(window);

  @override
  void toggleFullscreen(int window) => _native.toggleFullscreen(window);

  @override
  void centerWindow(int window) => _native.centerWindow(window);

  @override
  void setWindowTitle(int window, String title) {
    final Pointer<Uint8> ptr = _allocCString(title);
    try {
      _native.setWindowTitle(window, ptr);
    } finally {
      release(ptr.cast<Void>());
    }
  }

  @override
  void setWindowContentSize(int window, Size size) =>
      _native.setWindowContentSize(window, size.width, size.height);

  @override
  void setWindowStyle(int window, int style) =>
      _native.setWindowStyle(window, style);

  @override
  void setWindowAlwaysOnTop(int window, {required bool enabled}) =>
      _native.setWindowAlwaysOnTop(window, enabled ? 1 : 0);

  @override
  void showNativeMenu(
    int window, {
    required Offset position,
    required List<NativeMenuItem> items,
    required void Function(String id) onSelected,
  }) {
    final int requestId = _nextMenuRequestId++;
    _activeMenuRequestId = requestId;
    _activeMenuItems = List<NativeMenuItem>.unmodifiable(items);
    _activeMenuCallback = onSelected;

    final StringBuffer spec = StringBuffer();
    for (int i = 0; i < items.length; i += 1) {
      if (i > 0) spec.write('\n');
      final NativeMenuItem item = items[i];
      if (item.isSeparator) {
        spec.write('sep');
      } else {
        final String safeTitle = item.title
            .replaceAll('\t', ' ')
            .replaceAll('\n', ' ');
        final String safeShortcut = item.shortcut
            .replaceAll('\t', '')
            .replaceAll('\n', '');
        spec.write(
          'item\t$safeTitle\t${item.enabled ? '1' : '0'}\t'
          '${item.checked ? '1' : '0'}\t$safeShortcut',
        );
      }
    }
    final Pointer<Uint8> ptr = _allocCString(spec.toString());
    try {
      _native.showContextMenu(window, position.dx, position.dy, requestId, ptr);
    } finally {
      release(ptr.cast<Void>());
    }
  }

  @override
  bool openUrl(String url) {
    final Pointer<Uint8> ptr = _allocCString(url);
    try {
      return _native.openUrl(ptr) == 1;
    } finally {
      release(ptr.cast<Void>());
    }
  }

  @override
  void setClipboardText(String text) {
    final Pointer<Uint8> ptr = _allocCString(text);
    try {
      _native.setClipboardText(ptr);
    } finally {
      release(ptr.cast<Void>());
    }
  }

  @override
  String getClipboardText() {
    final Pointer<Uint8> ptr = _native.getClipboardText();
    if (ptr == nullptr) return '';
    try {
      return _decodeCString(ptr);
    } finally {
      release(ptr.cast<Void>());
    }
  }

  @override
  void setTextInputActive(int window, {required bool active}) =>
      _native.textInputSetActive(window, active ? 1 : 0);

  @override
  void setTextInputState(
    int window, {
    required String text,
    required int selStart,
    required int selLength,
    required int markedStart,
    required int markedLength,
  }) {
    final Pointer<Uint8> ptr = _allocCString(text);
    try {
      _native.textInputSetState(
        window,
        ptr,
        selStart,
        selLength,
        markedStart,
        markedLength,
      );
    } finally {
      release(ptr.cast<Void>());
    }
  }

  @override
  void setTextInputCaretRect(int window, Rect rect) =>
      _native.textInputSetCaretRect(
        window,
        rect.left,
        rect.top,
        rect.width,
        rect.height,
      );

  @override
  bool supportsPlatformView(String viewType) =>
      viewType == 'text_field' ||
      viewType == 'text_area' ||
      viewType == 'glass_button' ||
      viewType == 'webview';

  @override
  int createPlatformView(
    int window,
    String viewType,
    Map<String, Object?> props,
  ) {
    final Pointer<Uint8> typePtr = _allocCString(viewType);
    final Pointer<Uint8> jsonPtr = _allocCString(jsonEncode(props));
    try {
      return _native.platformViewCreate(window, typePtr, jsonPtr);
    } finally {
      release(typePtr.cast<Void>());
      release(jsonPtr.cast<Void>());
    }
  }

  @override
  void updatePlatformView(int viewId, Map<String, Object?> props) {
    final Pointer<Uint8> jsonPtr = _allocCString(jsonEncode(props));
    try {
      _native.platformViewUpdate(viewId, jsonPtr);
    } finally {
      release(jsonPtr.cast<Void>());
    }
  }

  @override
  void invokePlatformView(int viewId, String method, [String payload = '']) {
    final Pointer<Uint8> methodPtr = _allocCString(method);
    final Pointer<Uint8> payloadPtr = _allocCString(payload);
    try {
      _native.platformViewInvoke(viewId, methodPtr, payloadPtr);
    } finally {
      release(methodPtr.cast<Void>());
      release(payloadPtr.cast<Void>());
    }
  }

  @override
  void disposePlatformView(int viewId) => _native.platformViewDestroy(viewId);

  @override
  void blurPlatformViews(int window) => _native.platformViewBlur(window);

  @override
  void setAccentColor(int argb) => _native.setAccentColor(argb);

  @override
  void setAppMenu(
    List<NativeMenuSection> sections, {
    required void Function(String id) onSelected,
  }) {
    _appMenuCallback = onSelected;
    final List<Map<String, Object?>> payload = <Map<String, Object?>>[
      for (final NativeMenuSection sec in sections)
        <String, Object?>{
          'title': sec.title,
          'isWindowMenu': sec.isWindowMenu,
          'items': <Map<String, Object?>>[
            for (final NativeMenuItem item in sec.items)
              if (item.isSeparator)
                const <String, Object?>{'separator': true}
              else
                <String, Object?>{
                  'id': item.id,
                  'title': item.title,
                  'enabled': item.enabled,
                  'checked': item.checked,
                  'shortcut': item.shortcut,
                },
          ],
        },
    ];
    final Pointer<Uint8> ptr = _allocCString(jsonEncode(payload));
    try {
      _native.setAppMenu(ptr);
    } finally {
      release(ptr.cast<Void>());
    }
  }

  @override
  NativeTextLayout shapeText(
    String text, {
    required double fontSize,
    required int fontWeight,
    double letterSpacing = 0,
    required double maxWidth,
    bool softWrap = true,
    bool monospace = false,
  }) => _native.shape(
    text,
    fontSize: fontSize,
    fontWeight: fontWeight,
    letterSpacing: letterSpacing,
    maxWidth: maxWidth,
    softWrap: softWrap,
    monospace: monospace,
  );

  @override
  NativeGlyphBitmap? rasterizeGlyph(
    int fontId,
    int glyphId,
    double scale, {
    double subpixelX = 0,
    double subpixelY = 0,
  }) => _native.rasterize(
    fontId,
    glyphId,
    scale,
    subpixelX: subpixelX,
    subpixelY: subpixelY,
  );

  @override
  (int, int) resolveMaterialIcon(int codepoint, double pointSize) =>
      _native.materialIcon(codepoint, pointSize);
}
