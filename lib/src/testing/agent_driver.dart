library;

import 'dart:convert';

import '../core/binding.dart';
import '../core/geometry.dart';
import '../core/scheduler.dart';
import '../core/semantics.dart';
import '../core/widget.dart';
import '../platform/platform.dart';
import 'headless_backend.dart';

/// High-level, Playwright-style programmatic driver for AI agents and
/// automated UI tests.
///
/// Boots any [Widget] app on [HeadlessBackend] with a deterministic virtual
/// clock, supports semantic queries (`tap`, `drag`, `typeText`), layout
/// auditing (`audit`), structured JSON UI snapshots (`semanticsJson`), and
/// offscreen PNG screenshot capture (`capturePng`).
class AgentDriver {
  AgentDriver._(this.backend);

  final HeadlessBackend backend;

  static AgentDriver launch(
    Widget app, {
    String title = 'Headless App',
    Size windowSize = const Size(1180, 700),
    Size minimumSize = const Size(960, 620),
    double pixelRatio = 2.0,
  }) {
    CoreBinding.instance.resetForTesting();
    final HeadlessBackend backend = HeadlessBackend(defaultScale: pixelRatio);
    registerPlatformBackend(backend);
    FrameScheduler.instance.enableManualClock();
    CoreBinding.instance.start(
      app,
      title: title,
      windowSize: windowSize,
      minimumSize: minimumSize,
    );
    CoreBinding.instance.pumpFrame();
    return AgentDriver._(backend);
  }

  int get windowId => CoreBinding.instance.primaryWindowId;

  /// Advances the deterministic virtual clock by [delta] and renders a frame.
  void pump([Duration delta = const Duration(milliseconds: 16)]) {
    if (delta > Duration.zero) {
      FrameScheduler.instance.advance(delta);
    }
    CoreBinding.instance.pumpFrame();
  }

  /// Advances frames in [step] increments until all finite animations settle
  /// or [maxDuration] elapses.
  int pumpAndSettle({
    Duration step = const Duration(milliseconds: 16),
    Duration maxDuration = const Duration(milliseconds: 1500),
  }) {
    int frames = 0;
    Duration elapsed = Duration.zero;
    while (elapsed < maxDuration) {
      pump(step);
      elapsed += step;
      frames += 1;
      if (!FrameScheduler.instance.hasActiveTickers) break;
    }
    return frames;
  }

  List<Map<String, Object?>> semantics() => CoreBinding.instance.dumpSemantics();

  String semanticsJson() =>
      const JsonEncoder.withIndent('  ').convert(semantics());

  List<LayoutAuditIssue> audit() => CoreBinding.instance.auditLayout();

  /// Finds the first semantic node matching [label] (and optional [role]).
  Map<String, Object?>? find(String label, {SemanticsRole? role}) {
    Map<String, Object?>? search(List<Map<String, Object?>> nodes) {
      for (final Map<String, Object?> node in nodes) {
        final bool labelMatch = node['label'] == label;
        final bool roleMatch = role == null || node['role'] == role.name;
        if (labelMatch && roleMatch) return node;
        final Object? children = node['children'];
        if (children is List<Map<String, Object?>>) {
          final Map<String, Object?>? nested = search(children);
          if (nested != null) return nested;
        }
      }
      return null;
    }

    return search(semantics());
  }

  Rect _boundsOf(Map<String, Object?> node) {
    final Map<String, num> b = node['bounds']! as Map<String, num>;
    return Rect.fromLTWH(
      b['x']!.toDouble(),
      b['y']!.toDouble(),
      b['w']!.toDouble(),
      b['h']!.toDouble(),
    );
  }

  /// Taps the center of the control matching [label].
  void tap(String label, {SemanticsRole? role}) {
    final Map<String, Object?>? node = find(label, role: role);
    if (node == null) {
      throw StateError(
        'AgentDriver.tap: no control found with label "$label"'
        '${role != null ? ' and role ${role.name}' : ''}.',
      );
    }
    tapAt(_boundsOf(node).center);
  }

  void tapAt(Offset position) {
    backend.emit(
      PlatformEvent(
        window: windowId,
        type: PlatformEventType.pointerMove,
        x: position.dx,
        y: position.dy,
      ),
    );
    backend.emit(
      PlatformEvent(
        window: windowId,
        type: PlatformEventType.pointerDown,
        x: position.dx,
        y: position.dy,
      ),
    );
    pump(const Duration(milliseconds: 16));
    backend.emit(
      PlatformEvent(
        window: windowId,
        type: PlatformEventType.pointerUp,
        x: position.dx,
        y: position.dy,
      ),
    );
    pump(const Duration(milliseconds: 16));
  }

  void dragHorizontal(String label, {required double toFraction}) {
    final Map<String, Object?>? node = find(label);
    if (node == null) {
      throw StateError('AgentDriver.dragHorizontal: "$label" not found.');
    }
    final Rect r = _boundsOf(node);
    final double y = r.center.dy;
    final double startX = r.left + r.width * 0.5;
    final double endX = r.left + r.width * toFraction.clamp(0.0, 1.0);
    backend.emit(
      PlatformEvent(
        window: windowId,
        type: PlatformEventType.pointerDown,
        x: startX,
        y: y,
      ),
    );
    pump(const Duration(milliseconds: 16));
    backend.emit(
      PlatformEvent(
        window: windowId,
        type: PlatformEventType.pointerMove,
        x: endX,
        y: y,
      ),
    );
    pump(const Duration(milliseconds: 16));
    backend.emit(
      PlatformEvent(
        window: windowId,
        type: PlatformEventType.pointerUp,
        x: endX,
        y: y,
      ),
    );
    pump(const Duration(milliseconds: 16));
  }

  void pressKey(String logicalKey, {String character = '', int modifiers = 0}) {
    backend.emit(
      PlatformEvent(
        window: windowId,
        type: PlatformEventType.keyDown,
        logicalKey: logicalKey,
        character: character,
        modifiers: modifiers,
      ),
    );
    pump(const Duration(milliseconds: 16));
  }

  void typeText(String text) {
    if (backend.imeActive) {
      commitImeText(text);
      return;
    }
    for (int i = 0; i < text.length; i += 1) {
      final String ch = text[i];
      pressKey(ch.toLowerCase(), character: ch);
    }
  }

  /// Simulates live OS IME composing text (e.g. Pinyin `"ni'hao"`).
  void setImeMarkedText(String marked, {int? selStart, int selLength = 0}) {
    backend.emit(
      PlatformEvent(
        window: windowId,
        type: PlatformEventType.textInput,
        textInputOp: TextInputOp.setMarked,
        text: marked,
        selStart: selStart ?? marked.length,
        selLength: selLength,
      ),
    );
    pump(const Duration(milliseconds: 16));
  }

  /// Simulates committing final IME text (e.g. `"你好"` or emoji `"✨"`).
  void commitImeText(String text) {
    backend.emit(
      PlatformEvent(
        window: windowId,
        type: PlatformEventType.textInput,
        textInputOp: TextInputOp.insert,
        text: text,
      ),
    );
    pump(const Duration(milliseconds: 16));
  }

  /// Simulates an OS text editing command (`copy`, `paste`, `selectAll`, etc.).
  void sendTextCommand(String command) {
    backend.emit(
      PlatformEvent(
        window: windowId,
        type: PlatformEventType.textInput,
        textInputOp: TextInputOp.command,
        text: command,
      ),
    );
    pump(const Duration(milliseconds: 16));
  }

  void resize(Size size) {
    backend.setWindowContentSize(windowId, size);
    pump(const Duration(milliseconds: 16));
  }

  void capturePng(String outputPath) {
    CoreBinding.instance.pumpFrame();
    backend.capturePng(windowId, outputPath);
  }

  void dispose() {
    CoreBinding.instance.resetForTesting();
    FrameScheduler.instance.disableManualClock();
  }
}
