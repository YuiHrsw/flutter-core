library;

import 'dart:math' as math;

import '../input/events.dart';
import '../input/text_input.dart';
import '../platform/platform.dart';
import '../scene/glyph_atlas.dart';
import '../scene/scene.dart';
import '../widgets/interactive.dart';
import '../widgets/shortcuts.dart';
import '../widgets/text.dart';
import 'geometry.dart';
import 'scheduler.dart';
import 'semantics.dart';
import 'signal.dart';
import 'widget.dart';
import 'window_options.dart';

class LayoutAuditIssue {
  const LayoutAuditIssue({
    required this.severity,
    required this.kind,
    required this.message,
    required this.bounds,
  });

  final String severity;
  final String kind;
  final String message;
  final Rect bounds;

  Map<String, Object?> toJson() => <String, Object?>{
    'severity': severity,
    'kind': kind,
    'message': message,
    'bounds': <String, num>{
      'x': double.parse(bounds.left.toStringAsFixed(1)),
      'y': double.parse(bounds.top.toStringAsFixed(1)),
      'w': double.parse(bounds.width.toStringAsFixed(1)),
      'h': double.parse(bounds.height.toStringAsFixed(1)),
    },
  };

  @override
  String toString() => '[$severity/$kind] $message (${bounds.left.round()},${bounds.top.round()} ${bounds.width.round()}x${bounds.height.round()})';
}

class _WindowSession {
  _WindowSession({
    required this.id,
    required this.viewport,
    required this.pixelRatio,
    required this.focusLabel,
  });

  final int id;
  final Signal<Size> viewport;
  final Signal<double> pixelRatio;
  final Signal<String> focusLabel;
  final SceneBuilder scene = SceneBuilder(maxInstances: 16384);
  Node? root;
  bool frameScheduled = false;
  PlatformCursor cursor = PlatformCursor.arrow;
  PointerNode? focused;
  PointerNode? hovered;
  PointerNode? captured;
  _CoreTextInputConnection? textInputConnection;
}

class _CoreTextInputConnection implements TextInputConnection {
  _CoreTextInputConnection(this._binding, this._session, this.client);

  final CoreBinding _binding;
  final _WindowSession _session;
  final TextInputClient client;
  bool _attached = true;
  Rect _lastCaretRect = const Rect.fromLTWH(0, 0, 0, 0);

  @override
  bool get attached =>
      _attached && identical(_session.textInputConnection, this);

  @override
  void setEditingState(TextEditingValue value) {
    if (!attached) return;
    final TextRange sel = value.selection.clamp(value.text.length);
    final TextRange comp = value.hasComposing
        ? value.composing.clamp(value.text.length)
        : TextRange.empty;
    _binding._native?.setTextInputState(
      _session.id,
      text: value.text,
      selStart: sel.min,
      selLength: sel.length,
      markedStart: comp.isValid ? comp.min : -1,
      markedLength: comp.isValid ? comp.length : 0,
    );
  }

  @override
  void setCaretRect(Rect rect) {
    if (!attached) return;
    if ((rect.left - _lastCaretRect.left).abs() < 0.5 &&
        (rect.top - _lastCaretRect.top).abs() < 0.5 &&
        (rect.width - _lastCaretRect.width).abs() < 0.5 &&
        (rect.height - _lastCaretRect.height).abs() < 0.5) {
      return;
    }
    _lastCaretRect = rect;
    _binding._native?.setTextInputCaretRect(_session.id, rect);
  }

  @override
  void close() {
    if (!_attached) return;
    _attached = false;
    if (identical(_session.textInputConnection, this)) {
      _session.textInputConnection = null;
      _binding._native?.setTextInputActive(_session.id, active: false);
    }
  }
}

class CoreBinding {
  CoreBinding._();

  static final CoreBinding instance = CoreBinding._();

  final Signal<Size> viewport = Signal<Size>(Size.zero);
  final Signal<double> pixelRatio = Signal<double>(1);
  final Signal<String> focusLabel = Signal<String>('');
  void Function(int windowId)? onWindowClosed;

  PlatformBackend? _native;
  GlyphAtlas? _atlas;
  final Set<Node> _dirtyNodes = <Node>{};
  final Map<int, _WindowSession> _sessions = <int, _WindowSession>{};
  final Map<int, void Function(String kind, String payload)> _pvEventHandlers =
      <int, void Function(String kind, String payload)>{};
  final Map<int, void Function(bool focused)> _pvFocusHandlers =
      <int, void Function(bool focused)>{};
  int _windowId = 0;
  bool _started = false;
  Offset _lastPointerPosition = const Offset(360, 260);

  int get primaryWindowId => _windowId;
  bool get isStarted => _started;
  GlyphAtlas? get atlas => _atlas;
  Node? get primaryRoot => _sessions[_windowId]?.root;
  Offset get lastPointerPosition => _lastPointerPosition;

  void start(
    Widget app, {
    required String title,
    required Size windowSize,
    required Size minimumSize,
  }) {
    if (_started) {
      throw StateError('CoreBinding.start() may only be called once.');
    }
    _started = true;
    final PlatformBackend native = platformBackend;
    _native = native;
    final GlyphAtlas atlas = GlyphAtlas(platform: native);
    _atlas = atlas;
    activeGlyphAtlas = atlas;
    activeDevicePixelRatio = pixelRatio.value;
    TextLayoutCache.instance.clear();

    onNodeNeedsBuild = _markNodeDirty;
    onNodeUnmounted = _handleUnmounted;

    native.setEventHandler(_onPlatformEvent);

    final int windowId = native.runApp(
      title: title,
      windowSize: windowSize,
      minimumSize: minimumSize,
    );
    _windowId = windowId;
    final _WindowSession primary = _WindowSession(
      id: windowId,
      viewport: viewport,
      pixelRatio: pixelRatio,
      focusLabel: focusLabel,
    );
    _sessions[windowId] = primary;
    viewport.value = native.windowSize(windowId);
    pixelRatio.value = native.windowScale(windowId);
    primary.root = app.createNode();
    primary.root!.mount(null);
    _scheduleFrame();
  }

  /// Tears down all windows, caches, and timers so tests / headless drivers
  /// can spin up completely isolated app instances cleanly.
  void resetForTesting() {
    for (final _WindowSession session in _sessions.values.toList(growable: false)) {
      session.root?.unmount();
      session.root = null;
    }
    _sessions.clear();
    _dirtyNodes.clear();
    _pvEventHandlers.clear();
    _pvFocusHandlers.clear();
    FrameScheduler.instance.resetForTesting();
    TextLayoutCache.instance.clear();
    onWindowClosed = null;
    _native = null;
    _atlas = null;
    activeGlyphAtlas = null;
    _windowId = 0;
    _started = false;
  }

  int openWindow(
    Widget Function(int windowId) builder, {
    required String title,
    required Size windowSize,
    required Size minimumSize,
  }) {
    final PlatformBackend? native = _native;
    if (!_started || native == null) {
      throw StateError('CoreBinding.openWindow() requires a started app.');
    }
    final int windowId = native.createWindow(
      title: title,
      windowSize: windowSize,
      minimumSize: minimumSize,
    );
    if (windowId == 0) {
      throw StateError('The platform host could not create the window.');
    }
    final _WindowSession session = _WindowSession(
      id: windowId,
      viewport: Signal<Size>(Size.zero),
      pixelRatio: Signal<double>(1),
      focusLabel: Signal<String>(''),
    );
    _sessions[windowId] = session;
    session.viewport.value = native.windowSize(windowId);
    session.pixelRatio.value = native.windowScale(windowId);
    session.root = builder(windowId).createNode();
    session.root!.mount(null);
    _scheduleFrame();
    return windowId;
  }

  void closeWindow(int windowId) => _native?.closeWindow(windowId);
  void focusWindow(int windowId) => _native?.raiseWindow(windowId);

  void _markNodeDirty(Node node) {
    _dirtyNodes.add(node);
    _scheduleFrame();
  }

  void _handleUnmounted(Node node) {
    for (final _WindowSession session in _sessions.values) {
      if (identical(session.focused, node)) {
        session.focused = null;
        session.focusLabel.value = '';
      }
      if (identical(session.hovered, node)) session.hovered = null;
      if (identical(session.captured, node)) session.captured = null;
    }
    if (node.needsBuild) _dirtyNodes.remove(node);
  }

  void setNativeAppearance({required bool dark}) {
    final PlatformBackend? native = _native;
    if (native == null) return;
    for (final _WindowSession session in _sessions.values) {
      native.setWindowAppearance(session.id, dark: dark);
    }
  }

  void setWindowStyle(WindowChromeStyle style, {int? windowId}) {
    _native?.setWindowStyle(windowId ?? _windowId, style.index);
  }

  void setWindowAlwaysOnTop(bool enabled, {int? windowId}) {
    _native?.setWindowAlwaysOnTop(windowId ?? _windowId, enabled: enabled);
  }

  void minimizeWindow() => _native?.minimizeWindow(_windowId);
  void zoomWindow() => _native?.zoomWindow(_windowId);
  void toggleFullScreen() => _native?.toggleFullscreen(_windowId);
  void centerWindow() => _native?.centerWindow(_windowId);
  void setWindowTitle(String title) => _native?.setWindowTitle(_windowId, title);
  void setWindowContentSize(Size size) =>
      _native?.setWindowContentSize(_windowId, size);

  void showNativeMenu({
    Offset? position,
    required List<NativeMenuItem> items,
    required void Function(String id) onSelected,
    int? windowId,
  }) {
    _native?.showNativeMenu(
      windowId ?? _windowId,
      position: position ?? _lastPointerPosition,
      items: items,
      onSelected: (String id) {
        onSelected(id);
        _scheduleFrame();
      },
    );
  }

  bool openUrl(String url) => _native?.openUrl(url) ?? false;

  void copyToClipboard(String text) => _native?.setClipboardText(text);

  String readClipboard() => _native?.getClipboardText() ?? '';

  /// Attaches a self-drawn [TextInputClient] to the native OS IME context
  /// (e.g. macOS `NSTextInputClient`) for [windowId].
  TextInputConnection attachTextInput(
    TextInputClient client,
    TextEditingValue initialValue, {
    int? windowId,
  }) {
    final _WindowSession? session = _sessions[windowId ?? _windowId];
    if (session == null) {
      throw StateError('No active window session for text input.');
    }
    session.textInputConnection?.close();
    final _CoreTextInputConnection conn = _CoreTextInputConnection(
      this,
      session,
      client,
    );
    session.textInputConnection = conn;
    _native?.setTextInputActive(session.id, active: true);
    conn.setEditingState(initialValue);
    return conn;
  }

  bool supportsPlatformView(String viewType) =>
      _native?.supportsPlatformView(viewType) ?? false;

  int createPlatformView(
    String viewType,
    Map<String, Object?> props, {
    void Function(String kind, String payload)? onEvent,
    void Function(bool focused)? onFocusChanged,
    int? windowId,
  }) {
    final PlatformBackend? native = _native;
    if (native == null) return 0;
    final int id = native.createPlatformView(
      windowId ?? _windowId,
      viewType,
      props,
    );
    if (id != 0) {
      if (onEvent != null) _pvEventHandlers[id] = onEvent;
      if (onFocusChanged != null) _pvFocusHandlers[id] = onFocusChanged;
    }
    return id;
  }

  void updatePlatformView(int viewId, Map<String, Object?> props) =>
      _native?.updatePlatformView(viewId, props);

  void invokePlatformView(int viewId, String method, [String payload = '']) =>
      _native?.invokePlatformView(viewId, method, payload);

  void disposePlatformView(int viewId) {
    _pvEventHandlers.remove(viewId);
    _pvFocusHandlers.remove(viewId);
    _native?.disposePlatformView(viewId);
  }

  void blurPlatformViews({int? windowId}) =>
      _native?.blurPlatformViews(windowId ?? _windowId);

  /// Syncs the host application's native accent color (`null` resets to OS default).
  void setAccentColor(int? argb) => _native?.setAccentColor(argb ?? 0);

  /// Configures the OS system menu bar (`NSApp.mainMenu` on macOS).
  void setAppMenu(
    List<NativeMenuSection> sections, {
    required void Function(String id) onSelected,
  }) {
    _native?.setAppMenu(
      sections,
      onSelected: (String id) {
        onSelected(id);
        _scheduleFrame();
      },
    );
  }

  void _scheduleFrame() {
    final PlatformBackend? native = _native;
    if (!_started || native == null) return;
    for (final _WindowSession session in _sessions.values) {
      if (session.frameScheduled) continue;
      session.frameScheduled = true;
      native.requestFrame(session.id);
    }
  }

  /// Synchronously draws a frame for [windowId] (used by headless drivers).
  void pumpFrame({int? windowId}) {
    final _WindowSession? session = _sessions[windowId ?? _windowId];
    if (session == null) return;
    session.frameScheduled = false;
    _drawFrame(session);
  }

  void dispatchEvent(PlatformEvent event) => _onPlatformEvent(event);

  void _onPlatformEvent(PlatformEvent event) {
    final _WindowSession? session = _sessions[event.window];
    if (session == null) return;
    switch (event.type) {
      case PlatformEventType.frame:
        session.frameScheduled = false;
        _drawFrame(session);
      case PlatformEventType.pointerDown:
        _lastPointerPosition = Offset(event.x, event.y);
        _handlePointerDown(session, _lastPointerPosition, event.modifiers);
      case PlatformEventType.pointerUp:
        _lastPointerPosition = Offset(event.x, event.y);
        _handlePointerUp(session, _lastPointerPosition, event.modifiers);
      case PlatformEventType.pointerMove:
        _lastPointerPosition = Offset(event.x, event.y);
        _handlePointerMove(session, _lastPointerPosition, event.modifiers);
      case PlatformEventType.contextMenu:
        _lastPointerPosition = Offset(event.x, event.y);
        _handleContextMenu(session, _lastPointerPosition, event.modifiers);
      case PlatformEventType.pointerLeave:
        _handlePointerLeave(session);
      case PlatformEventType.scroll:
        _handleScroll(
          session,
          ScrollEvent(
            position: Offset(event.x, event.y),
            deltaX: event.deltaX,
            deltaY: event.deltaY,
            modifiers: event.modifiers,
          ),
        );
      case PlatformEventType.resize:
        session.viewport.value = Size(event.x, event.y);
        _scheduleFrame();
      case PlatformEventType.dpr:
        session.pixelRatio.value = event.x;
        _scheduleFrame();
      case PlatformEventType.keyDown:
        _handleKeyDown(
          session,
          KeyEvent(
            key: event.logicalKey,
            character: event.character,
            modifiers: event.modifiers,
            isRepeat: event.isRepeat,
          ),
        );
      case PlatformEventType.keyUp:
        break;
      case PlatformEventType.textInput:
        _handleTextInput(session, event);
      case PlatformEventType.platformViewEvent:
        final int tab = event.text.indexOf('\t');
        final String kind = tab >= 0 ? event.text.substring(0, tab) : event.text;
        final String payload = tab >= 0 ? event.text.substring(tab + 1) : '';
        _pvEventHandlers[event.flags]?.call(kind, payload);
        _scheduleFrame();
      case PlatformEventType.platformViewFocus:
        final bool focused = event.rangeStart != 0;
        if (focused) {
          _clearFocus(session);
        }
        _pvFocusHandlers[event.flags]?.call(focused);
        _scheduleFrame();
      case PlatformEventType.appMenuSelect:
        break;
      case PlatformEventType.close:
        if (session.id != _windowId) {
          _disposeSession(session);
          onWindowClosed?.call(session.id);
        }
    }
  }

  void _disposeSession(_WindowSession session) {
    session.textInputConnection?.close();
    _sessions.remove(session.id);
    session.root?.unmount();
    session.root = null;
  }

  void _handleTextInput(_WindowSession session, PlatformEvent event) {
    final _CoreTextInputConnection? conn = session.textInputConnection;
    if (conn == null || !conn.attached) return;
    final TextInputClient client = conn.client;
    final TextEditingValue current = client.currentTextEditingValue;
    switch (event.textInputOp) {
      case TextInputOp.insert:
        final TextEditingValue next = current.insertText(
          event.text,
          replaceStart: event.rangeStart,
          replaceLength: event.rangeLength,
        );
        client.updateEditingValue(next);
        conn.setEditingState(next);
      case TextInputOp.setMarked:
        final TextEditingValue next = current.setMarkedText(
          event.text,
          selStart: event.selStart,
          selLength: event.selLength,
          replaceStart: event.rangeStart,
          replaceLength: event.rangeLength,
        );
        client.updateEditingValue(next);
        conn.setEditingState(next);
      case TextInputOp.unmark:
        final TextEditingValue next = current.unmarkText();
        client.updateEditingValue(next);
        conn.setEditingState(next);
      case TextInputOp.command:
        if (event.text == 'insertNewline' || event.text == 'cancelOperation') {
          client.onTextInputAction(event.text);
          return;
        }
        final TextEditingValue next = current.applyCommand(
          event.text,
          readClipboard: readClipboard,
          writeClipboard: copyToClipboard,
        );
        if (next != current) {
          client.updateEditingValue(next);
          conn.setEditingState(next);
        }
      case TextInputOp.none:
        break;
    }
  }

  PointerNode? _targetAt(_WindowSession session, Offset position) {
    final Node? root = session.root;
    if (root == null) return null;
    final List<Node> path = <Node>[];
    if (!root.hitTest(position, path)) return null;
    for (final Node node in path) {
      if (node is PointerNode && node.enabled) return node;
    }
    return null;
  }

  void _handleScroll(_WindowSession session, ScrollEvent event) {
    final Node? root = session.root;
    if (root == null) return;
    final List<Node> path = <Node>[];
    if (!root.hitTest(event.position, path)) return;
    for (final Node node in path) {
      if (node is PointerNode && node.handleScroll(event)) {
        return;
      }
    }
  }

  void _handleContextMenu(
    _WindowSession session,
    Offset position,
    int modifiers,
  ) {
    final Node? root = session.root;
    if (root == null) return;
    final List<Node> path = <Node>[];
    if (!root.hitTest(position, path)) return;
    for (final Node node in path) {
      if (node is PointerNode &&
          node.handleSecondaryTap(
            PointerEvent(
              position: position,
              localPosition: position - node.globalOffset,
              modifiers: modifiers,
            ),
          )) {
        return;
      }
    }
  }

  void _handlePointerDown(
    _WindowSession session,
    Offset position,
    int modifiers,
  ) {
    final Node? root = session.root;
    if (root == null) {
      _clearFocus(session);
      return;
    }
    final List<Node> path = <Node>[];
    if (!root.hitTest(position, path)) {
      _clearFocus(session);
      return;
    }
    PointerNode? target;
    PointerNode? focusTarget;
    for (final Node node in path) {
      if (node is PointerNode && node.enabled) {
        target ??= node;
        if (focusTarget == null && node.focusable) {
          focusTarget = node;
        }
      }
    }
    if (target == null) {
      _clearFocus(session);
      return;
    }
    if (focusTarget != null) {
      _requestFocus(session, focusTarget);
    } else {
      _clearFocus(session);
    }
    _native?.blurPlatformViews(session.id);
    session.captured = target;
    target.handleDown(
      PointerEvent(
        position: position,
        localPosition: position - target.globalOffset,
        modifiers: modifiers,
      ),
    );
  }

  void _handlePointerMove(
    _WindowSession session,
    Offset position,
    int modifiers,
  ) {
    final PointerNode? target = _targetAt(session, position);
    _updateHover(session, target);
    final PointerNode? captured = session.captured;
    if (captured != null) {
      captured.handleMove(
        PointerEvent(
          position: position,
          localPosition: position - captured.globalOffset,
          modifiers: modifiers,
        ),
      );
    }
  }

  void _handlePointerUp(
    _WindowSession session,
    Offset position,
    int modifiers,
  ) {
    final PointerNode? captured = session.captured;
    session.captured = null;
    if (captured != null) {
      final bool inside = captured.globalRect.contains(position);
      captured.handleUp(
        PointerEvent(
          position: position,
          localPosition: position - captured.globalOffset,
          modifiers: modifiers,
        ),
        inside: inside,
      );
    }
    _updateHover(session, _targetAt(session, position));
  }

  void _handlePointerLeave(_WindowSession session) {
    if (session.captured == null) {
      _updateHover(session, null);
    }
  }

  void _updateHover(_WindowSession session, PointerNode? target) {
    if (identical(session.hovered, target)) return;
    session.hovered?.handleHover(false);
    session.hovered = target;
    target?.handleHover(true);
    _setCursor(session, target?.cursor ?? PlatformCursor.arrow);
  }

  void _setCursor(_WindowSession session, PlatformCursor cursor) {
    if (session.cursor == cursor) return;
    session.cursor = cursor;
    _native?.setCursor(session.id, cursor);
  }

  void _requestFocus(_WindowSession session, PointerNode? node) {
    if (node != null && (!node.mounted || !node.focusable)) node = null;
    if (identical(session.focused, node)) return;
    final PointerNode? previous = session.focused;
    session.focused = node;
    previous?.handleFocus(false);
    node?.handleFocus(true);
    session.focusLabel.value = node?.focusLabel ?? '';
    _scheduleFrame();
  }

  void _clearFocus(_WindowSession session) => _requestFocus(session, null);

  List<PointerNode> _focusOrder(_WindowSession session) {
    final List<PointerNode> result = <PointerNode>[];
    void visit(Node node) {
      if (node is PointerNode && node.focusable) result.add(node);
      for (final Node child in node.children) {
        visit(child);
      }
    }

    final Node? root = session.root;
    if (root != null) visit(root);
    return result;
  }

  void _cycleFocus(_WindowSession session, bool backwards) {
    final List<PointerNode> order = _focusOrder(session);
    if (order.isEmpty) return;
    final int current = session.focused == null
        ? -1
        : order.indexOf(session.focused!);
    final int next;
    if (current == -1) {
      next = backwards ? order.length - 1 : 0;
    } else {
      next = (current + (backwards ? -1 : 1)) % order.length;
    }
    _requestFocus(session, order[next]);
  }

  VoidCallback? _shortcutCallback(_WindowSession session, KeyEvent event) {
    Node? cursor = session.focused;
    if (cursor != null) {
      while (cursor != null) {
        if (cursor is ShortcutsNode) {
          final VoidCallback? callback = cursor.lookup(event);
          if (callback != null) return callback;
        }
        cursor = cursor.parent;
      }
      return null;
    }
    VoidCallback? search(Node node) {
      if (node is ShortcutsNode) {
        final VoidCallback? callback = node.lookup(event);
        if (callback != null) return callback;
      }
      for (final Node child in node.children) {
        final VoidCallback? found = search(child);
        if (found != null) return found;
      }
      return null;
    }

    final Node? root = session.root;
    return root == null ? null : search(root);
  }

  void _handleKeyDown(_WindowSession session, KeyEvent event) {
    if (event.key == 'tab' && !event.primaryPressed) {
      _cycleFocus(session, event.shiftPressed);
      return;
    }
    final VoidCallback? shortcut = _shortcutCallback(session, event);
    if (shortcut != null) {
      shortcut();
      return;
    }
    final PointerNode? focused = session.focused;
    if (focused != null && focused.handleKeyDown(event)) {
      return;
    }
    if (event.key == 'escape') {
      _clearFocus(session);
      return;
    }
    if (focused != null &&
        focused.enabled &&
        !event.primaryPressed &&
        !event.controlPressed &&
        !event.altPressed &&
        (event.key == 'space' || event.key == 'enter') &&
        !event.isRepeat) {
      focused.activate();
    }
  }

  void _drawFrame(_WindowSession session) {
    final PlatformBackend? native = _native;
    final GlyphAtlas? atlas = _atlas;
    if (native == null || atlas == null) return;

    while (_dirtyNodes.isNotEmpty) {
      final List<Node> batch = _dirtyNodes.toList(growable: false)
        ..sort((Node a, Node b) => a.depth.compareTo(b.depth));
      _dirtyNodes.clear();
      for (final Node node in batch) {
        if (!node.mounted || !node.needsBuild) continue;
        if (node is! ComponentNode) {
          throw StateError('Only component nodes can be marked for rebuild.');
        }
        node.rebuild();
      }
    }

    final Node? root = session.root;
    if (root == null) return;
    root.layout(BoxConstraints.tight(session.viewport.value));
    atlas.beginFrame();
    activeGlyphAtlas = atlas;
    activeDevicePixelRatio = session.pixelRatio.value;
    session.scene.clear();
    root.paint(session.scene, Offset.zero, ClipInfo.none);
    atlas.uploadIfDirty();
    final bool ok = native.submitFrame(
      session.id,
      session.scene.buffer,
      session.scene.instanceCount,
    );
    if (!ok) {
      throw StateError('The platform renderer rejected the frame.');
    }
  }

  /// Exports an agent-friendly structured semantic tree snapshot with exact
  /// global screen bounds for every annotated/interactive/text node.
  List<Map<String, Object?>> dumpSemantics({int? windowId}) {
    final _WindowSession? session = _sessions[windowId ?? _windowId];
    final Node? root = session?.root;
    if (root == null) return const <Map<String, Object?>>[];

    final List<Map<String, Object?>> out = <Map<String, Object?>>[];
    void visit(Node node) {
      if (node is SemanticsNode) {
        final Map<String, Object?> entry = node.data.toJson(node.globalRect);
        final List<Map<String, Object?>> childEntries = <Map<String, Object?>>[];
        void visitSub(Node n) {
          if (n is SemanticsNode) {
            final Map<String, Object?> sub = n.data.toJson(n.globalRect);
            childEntries.add(sub);
          } else {
            for (final Node c in n.children) {
              visitSub(c);
            }
          }
        }
        for (final Node c in node.children) {
          visitSub(c);
        }
        if (childEntries.isNotEmpty) {
          entry['children'] = childEntries;
        }
        out.add(entry);
        return;
      }
      if (node is PointerNode && node.enabled && node.focusLabel != 'control') {
        out.add(
          SemanticsData(
            role: SemanticsRole.button,
            label: node.focusLabel,
            enabled: node.enabled,
            focused: identical(session?.focused, node),
          ).toJson(node.globalRect),
        );
      }
      for (final Node child in node.children) {
        visit(child);
      }
    }

    visit(root);
    return out;
  }

  /// Runs automated layout health diagnostics on the live tree:
  /// - Viewport overflow checks
  /// - Zero-size interactive targets
  /// - Unintended interactive sibling overlaps
  List<LayoutAuditIssue> auditLayout({int? windowId}) {
    final _WindowSession? session = _sessions[windowId ?? _windowId];
    final Node? root = session?.root;
    if (session == null || root == null) return const <LayoutAuditIssue>[];

    final Size vp = session.viewport.value;
    final List<LayoutAuditIssue> issues = <LayoutAuditIssue>[];
    final List<(PointerNode, Rect)> interactiveLeafs = <(PointerNode, Rect)>[];

    void visit(Node node, Rect? clipRect) {
      final Rect rect = node.globalRect;
      final bool isClipped = clipRect != null;
      final Rect visibleRect =
          clipRect != null ? rect.intersect(clipRect) : rect;

      if (node is PointerNode && node.enabled) {
        if (rect.width <= 0 || rect.height <= 0) {
          issues.add(
            LayoutAuditIssue(
              severity: 'error',
              kind: 'zero_size_target',
              message: 'Interactive "${node.focusLabel}" has zero size.',
              bounds: rect,
            ),
          );
        } else if (!visibleRect.isEmpty) {
          // Only check visible leaf interactive targets.
          bool hasNestedPointer = false;
          void findNested(Node n) {
            for (final Node c in n.children) {
              if (c is PointerNode && c.enabled) {
                hasNestedPointer = true;
                return;
              }
              findNested(c);
            }
          }
          findNested(node);
          if (!hasNestedPointer) {
            interactiveLeafs.add((node, visibleRect));
          }
        }
      }

      if (!isClipped &&
          rect.width > 0 &&
          rect.height > 0 &&
          (rect.right > vp.width + 1.5 || rect.bottom > vp.height + 1.5)) {
        issues.add(
          LayoutAuditIssue(
            severity: 'warning',
            kind: 'viewport_overflow',
            message:
                '${node.widget.runtimeType} overflows viewport (${vp.width.round()}x${vp.height.round()}).',
            bounds: rect,
          ),
        );
      }

      final ClipInfo parentClip =
          clipRect != null ? ClipInfo(clipRect, 0) : ClipInfo.none;
      final ClipInfo nextClip = node.clipForChildren(node.globalOffset, parentClip);
      final Rect? childClip = nextClip.rect;
      if (childClip != null && childClip.isEmpty) return;
      for (final Node child in node.children) {
        visit(child, childClip);
      }
    }

    visit(root, null);

    // Check pairwise overlap among visible non-overlay interactive targets
    for (int i = 0; i < interactiveLeafs.length; i += 1) {
      final (PointerNode a, Rect ra) = interactiveLeafs[i];
      for (int j = i + 1; j < interactiveLeafs.length; j += 1) {
        final (PointerNode b, Rect rb) = interactiveLeafs[j];
        final double ox = math.min(ra.right, rb.right) - math.max(ra.left, rb.left);
        final double oy = math.min(ra.bottom, rb.bottom) - math.max(ra.top, rb.top);
        if (ox > 4 && oy > 4) {
          // Skip if one is inside an Overlay layer above the base tree.
          if (_hasOverlayAncestor(a) != _hasOverlayAncestor(b)) continue;
          issues.add(
            LayoutAuditIssue(
              severity: 'warning',
              kind: 'interactive_overlap',
              message:
                  'Interactive "${a.focusLabel}" overlaps "${b.focusLabel}" by ${ox.round()}x${oy.round()}px.',
              bounds: Rect.fromLTWH(
                math.max(ra.left, rb.left),
                math.max(ra.top, rb.top),
                ox,
                oy,
              ),
            ),
          );
        }
      }
    }

    return issues;
  }

  bool _hasOverlayAncestor(Node node) {
    Node? cursor = node.parent;
    while (cursor != null) {
      if (cursor.widget.runtimeType.toString().contains('Overlay')) return true;
      cursor = cursor.parent;
    }
    return false;
  }
}

void runApp(
  Widget app, {
  String title = 'Flutter Core',
  Size windowSize = const Size(1180, 700),
  Size minimumSize = const Size(960, 620),
}) {
  CoreBinding.instance.start(
    app,
    title: title,
    windowSize: windowSize,
    minimumSize: minimumSize,
  );
}
