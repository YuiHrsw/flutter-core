library;

import '../core/geometry.dart';
import '../core/widget.dart';
import '../input/events.dart';
import '../platform/platform.dart';

typedef InteractiveWidgetBuilder =
    Widget Function(BuildContext context, InteractiveRegionState state);

class InteractiveRegionState {
  const InteractiveRegionState({
    required this.hovered,
    required this.pressed,
    required this.focused,
    required this.enabled,
  });

  final bool hovered;
  final bool pressed;
  final bool focused;
  final bool enabled;
}

class InteractiveRegion extends StatefulWidget {
  const InteractiveRegion({
    super.key,
    required this.builder,
    this.onTap,
    this.onSecondaryTap,
    this.onKeyDown,
    this.enabled = true,
    this.focusable = true,
    this.focusLabel = '',
    this.cursor = PlatformCursor.pointingHand,
  });

  final InteractiveWidgetBuilder builder;
  final VoidCallback? onTap;
  final void Function(PointerEvent event)? onSecondaryTap;
  final bool Function(KeyEvent event)? onKeyDown;
  final bool enabled;
  final bool focusable;
  final String focusLabel;
  final PlatformCursor cursor;

  @override
  State<StatefulWidget> createState() => _InteractiveRegionState();
}

class _InteractiveRegionState extends State<InteractiveRegion> {
  bool _hovered = false;
  bool _pressed = false;
  bool _focused = false;

  void _onHoverChanged(bool value) {
    if (_hovered == value) return;
    setState(() => _hovered = value);
  }

  void _onPointerDown(PointerEvent event) {
    if (!_pressed) setState(() => _pressed = true);
  }

  void _onPointerUp(PointerEvent event) {
    if (_pressed) setState(() => _pressed = false);
  }

  void _onFocusChanged(bool value) {
    if (_focused == value) return;
    setState(() => _focused = value);
  }

  void _activate() {
    if (!widget.enabled) return;
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    return PointerRegion(
      enabled: widget.enabled,
      focusable: widget.focusable,
      focusLabel: widget.focusLabel,
      cursor: widget.cursor,
      onTap: _activate,
      onActivate: _activate,
      onSecondaryTap: widget.onSecondaryTap,
      onKeyDown: widget.onKeyDown,
      onPointerDown: _onPointerDown,
      onPointerUp: _onPointerUp,
      onHoverChanged: _onHoverChanged,
      onFocusChanged: _onFocusChanged,
      child: widget.builder(
        context,
        InteractiveRegionState(
          hovered: _hovered,
          pressed: _pressed,
          focused: _focused,
          enabled: widget.enabled,
        ),
      ),
    );
  }
}

class PointerRegion extends Widget {
  const PointerRegion({
    super.key,
    required this.child,
    this.enabled = true,
    this.onTap,
    this.onActivate,
    this.onSecondaryTap,
    this.onKeyDown,
    this.onScroll,
    this.onPointerDown,
    this.onPointerUp,
    this.onPointerMove,
    this.onHoverChanged,
    this.onFocusChanged,
    this.focusable = true,
    this.focusLabel = '',
    this.cursor = PlatformCursor.pointingHand,
  });

  final Widget child;
  final bool enabled;
  final VoidCallback? onTap;
  final VoidCallback? onActivate;
  final void Function(PointerEvent event)? onSecondaryTap;
  final bool Function(KeyEvent event)? onKeyDown;
  final bool Function(ScrollEvent event)? onScroll;
  final void Function(PointerEvent event)? onPointerDown;
  final void Function(PointerEvent event)? onPointerUp;
  final void Function(PointerEvent event)? onPointerMove;
  final void Function(bool hovered)? onHoverChanged;
  final void Function(bool focused)? onFocusChanged;
  final bool focusable;
  final String focusLabel;
  final PlatformCursor cursor;

  @override
  Node createNode() => PointerNode(this);
}

class PointerNode extends Node {
  PointerNode(PointerRegion widget) : super(widget);

  PointerRegion get _widget => widget as PointerRegion;
  Node? _child;

  @override
  Iterable<Node> get children =>
      _child == null ? const <Node>[] : <Node>[_child!];

  bool get enabled => _widget.enabled;
  bool get focusable => _widget.focusable && _widget.enabled;
  String get focusLabel =>
      _widget.focusLabel.isEmpty ? 'control' : _widget.focusLabel;
  PlatformCursor get cursor => _widget.cursor;

  @override
  void onMount() {
    _child = reconcile(null, _widget.child);
  }

  @override
  void update(covariant PointerRegion next) {
    super.update(next);
    _child = reconcile(_child, next.child);
  }

  @override
  void layout(BoxConstraints constraints) {
    final Node? child = _child;
    if (child == null) {
      size = constraints.constrain(Size.zero);
      return;
    }
    child.layout(constraints);
    size = child.size;
  }

  void handleDown(PointerEvent event) {
    if (!enabled) return;
    _widget.onPointerDown?.call(event);
  }

  void handleUp(PointerEvent event, {required bool inside}) {
    if (!enabled) return;
    _widget.onPointerUp?.call(event);
    if (inside) _widget.onTap?.call();
  }

  void handleMove(PointerEvent event) {
    if (!enabled) return;
    _widget.onPointerMove?.call(event);
  }

  bool handleScroll(ScrollEvent event) {
    if (!enabled || _widget.onScroll == null) return false;
    return _widget.onScroll!(event);
  }

  bool handleSecondaryTap(PointerEvent event) {
    if (!enabled || _widget.onSecondaryTap == null) return false;
    _widget.onSecondaryTap!(event);
    return true;
  }

  bool handleKeyDown(KeyEvent event) {
    if (!enabled || _widget.onKeyDown == null) return false;
    return _widget.onKeyDown!(event);
  }

  void handleHover(bool value) {
    if (!enabled) return;
    _widget.onHoverChanged?.call(value);
  }

  void handleFocus(bool value) {
    _widget.onFocusChanged?.call(value);
  }

  void activate() {
    if (!enabled) return;
    final VoidCallback? callback = _widget.onActivate ?? _widget.onTap;
    callback?.call();
  }
}
