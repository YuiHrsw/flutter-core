library;

import '../core/geometry.dart';
import '../core/widget.dart';
import '../input/events.dart';

class Shortcuts extends Widget {
  const Shortcuts({super.key, required this.bindings, required this.child});

  final Map<SingleActivator, VoidCallback> bindings;
  final Widget child;

  @override
  Node createNode() => ShortcutsNode(this);
}

class ShortcutsNode extends Node {
  ShortcutsNode(Shortcuts widget) : super(widget);

  Shortcuts get _widget => widget as Shortcuts;
  Node? _child;

  @override
  Iterable<Node> get children =>
      _child == null ? const <Node>[] : <Node>[_child!];

  VoidCallback? lookup(KeyEvent event) {
    for (final MapEntry<SingleActivator, VoidCallback> entry
        in _widget.bindings.entries) {
      if (entry.key.matches(event)) return entry.value;
    }
    return null;
  }

  @override
  void onMount() {
    _child = reconcile(null, _widget.child);
  }

  @override
  void update(covariant Shortcuts next) {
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
}
