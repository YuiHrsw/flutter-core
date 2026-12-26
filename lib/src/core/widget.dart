library;

import 'signal.dart';
import 'geometry.dart';
import '../scene/scene.dart';

typedef VoidCallback = void Function();

typedef ValueChanged<T> = void Function(T value);

void Function(Node node)? onNodeNeedsBuild;
void Function(Node node)? onNodeUnmounted;

class Key {
  const Key(this.value);

  final String value;

  @override
  bool operator ==(Object other) => other is Key && other.value == value;

  @override
  int get hashCode => value.hashCode;
}

abstract class BuildContext {
  Size get size;

  T? findAncestorWidget<T extends Widget>();
}

abstract class Widget {
  const Widget({this.key});

  final Key? key;

  Node createNode();
}

abstract class Node implements BuildContext, SignalObserver {
  Node(this.widget);

  Widget widget;
  Node? parent;
  bool _mounted = false;
  bool _needsBuild = false;
  Size size = Size.zero;
  Offset offset = Offset.zero;
  Set<ReadableSignal<Object?>> _dependencies =
      <ReadableSignal<Object?>>{};
  Set<ReadableSignal<Object?>>? _capturedSignals;

  bool get mounted => _mounted;
  bool get needsBuild => _needsBuild;

  Iterable<Node> get children => const <Node>[];

  int get depth {
    int value = 0;
    Node? cursor = parent;
    while (cursor != null) {
      value += 1;
      cursor = cursor.parent;
    }
    return value;
  }

  Offset get globalOffset {
    Offset result = Offset.zero;
    Node? cursor = this;
    while (cursor != null) {
      result = result + cursor.offset;
      cursor = cursor.parent;
    }
    return result;
  }

  Rect get globalRect =>
      Rect.fromLTWH(globalOffset.dx, globalOffset.dy, size.width, size.height);

  int get flex => 0;

  void mount(Node? parent) {
    this.parent = parent;
    _mounted = true;
    onMount();
  }

  void onMount() {}

  void update(covariant Widget next) {
    if (next.runtimeType != widget.runtimeType ||
        next.key != widget.key) {
      throw StateError(
        'Node.update requires a matching widget type and key. '
        '${widget.runtimeType} cannot become ${next.runtimeType}.',
      );
    }
    widget = next;
  }

  Node? reconcile(Node? old, Widget? next) {
    if (next == null) {
      old?.unmount();
      return null;
    }
    if (old != null &&
        old.widget.runtimeType == next.runtimeType &&
        old.widget.key == next.key) {
      old.update(next);
      return old;
    }
    final Node fresh = next.createNode();
    fresh.mount(this);
    old?.unmount();
    return fresh;
  }

  List<Node> reconcileAll(List<Node> old, List<Widget> next) {
    final List<Node> remaining = List<Node>.of(old);
    final List<Node> result = <Node>[];
    for (int i = 0; i < next.length; i += 1) {
      final Widget candidate = next[i];
      Node? match;
      if (candidate.key != null) {
        for (final Node node in remaining) {
          if (node.widget.key == candidate.key &&
              node.widget.runtimeType == candidate.runtimeType) {
            match = node;
            break;
          }
        }
      } else if (i < old.length &&
          old[i].widget.key == null &&
          old[i].widget.runtimeType == candidate.runtimeType) {
        match = old[i];
      }
      if (match != null && remaining.remove(match)) {
        match.update(candidate);
        result.add(match);
      } else {
        final Node fresh = candidate.createNode();
        fresh.mount(this);
        result.add(fresh);
      }
    }
    for (final Node stale in remaining) {
      stale.unmount();
    }
    return result;
  }

  void onUnmount() {}

  void unmount() {
    if (!_mounted) return;
    for (final Node child in children.toList(growable: false)) {
      child.unmount();
    }
    for (final ReadableSignal<Object?> dependency in _dependencies) {
      dependency.detach(this);
    }
    _dependencies = <ReadableSignal<Object?>>{};
    onUnmount();
    _mounted = false;
    _needsBuild = false;
    parent = null;
    onNodeUnmounted?.call(this);
  }

  @override
  void trackSignal(ReadableSignal<Object?> signal) {
    final Set<ReadableSignal<Object?>>? captured = _capturedSignals;
    if (captured == null) {
      throw StateError(
        'Signals may only be read while a component is building. '
        'Read this signal inside Widget.build or State.build.',
      );
    }
    captured.add(signal);
  }

  @override
  void markNeedsBuild() {
    if (!_mounted || _needsBuild) return;
    _needsBuild = true;
    final void Function(Node node)? callback = onNodeNeedsBuild;
    if (callback == null) {
      throw StateError('No CoreBinding is attached to this Node tree.');
    }
    callback(this);
  }

  void rebuild() {
    throw UnsupportedError('$runtimeType cannot rebuild.');
  }

  @override
  T? findAncestorWidget<T extends Widget>() {
    Node? cursor = parent;
    while (cursor != null) {
      if (cursor.widget is T) return cursor.widget as T;
      cursor = cursor.parent;
    }
    return null;
  }

  void layout(BoxConstraints constraints) {
    throw UnsupportedError('$runtimeType must implement layout.');
  }

  void paintBackground(SceneBuilder scene, Offset origin, ClipInfo clip) {}

  ClipInfo clipForChildren(Offset origin, ClipInfo clip) => clip;

  void paint(SceneBuilder scene, Offset origin, ClipInfo clip) {
    if (clip.isEmpty) return;
    paintBackground(scene, origin, clip);
    final ClipInfo childClip = clipForChildren(origin, clip);
    if (childClip.isEmpty) return;
    for (final Node child in children) {
      child.paint(scene, origin + child.offset, childClip);
    }
  }

  bool hitTest(Offset point, List<Node> result) {
    if (point.dx < 0 ||
        point.dy < 0 ||
        point.dx >= size.width ||
        point.dy >= size.height) {
      return false;
    }
    final List<Node> childList = children.toList(growable: false);
    for (int i = childList.length - 1; i >= 0; i -= 1) {
      final Node child = childList[i];
      if (child.hitTest(point - child.offset, result)) {
        result.add(this);
        return true;
      }
    }
    result.add(this);
    return true;
  }
}

abstract class StatelessWidget extends Widget {
  const StatelessWidget({super.key});

  Widget build(BuildContext context);

  @override
  Node createNode() => StatelessNode(this);
}

class StatelessNode extends ComponentNode {
  StatelessNode(StatelessWidget widget) : super(widget);

  StatelessWidget get _widget => widget as StatelessWidget;

  @override
  Widget buildWidget(BuildContext context) => _widget.build(context);

  @override
  void update(covariant StatelessWidget next) {
    super.update(next);
    rebuild();
  }
}

abstract class StatefulWidget extends Widget {
  const StatefulWidget({super.key});

  State<StatefulWidget> createState();

  @override
  Node createNode() => StatefulNode(this);
}

abstract class State<T extends StatefulWidget> {
  late T _widget;
  Node? _node;

  T get widget => _widget;
  BuildContext get context => _node!;
  bool get mounted => _node?.mounted ?? false;

  void initState() {}

  void didUpdateWidget(covariant T oldWidget) {}

  void dispose() {}

  Widget build(BuildContext context);

  void setState(VoidCallback callback) {
    if (!mounted) {
      throw StateError(
        'setState() called on a State object that is no longer mounted.',
      );
    }
    callback();
    _node!.markNeedsBuild();
  }

  void _adoptWidget(StatefulWidget next) {
    _widget = next as T;
  }
}

class StatefulNode extends ComponentNode {
  StatefulNode(StatefulWidget widget) : super(widget);

  late State<StatefulWidget> state;

  StatefulWidget get _widget => widget as StatefulWidget;

  @override
  void onMount() {
    final StatefulWidget current = _widget;
    state = current.createState();
    state._node = this;
    state._adoptWidget(current);
    state.initState();
    rebuild();
  }

  @override
  void update(covariant StatefulWidget next) {
    final StatefulWidget oldWidget = _widget;
    super.update(next);
    state._adoptWidget(next);
    state.didUpdateWidget(oldWidget);
    rebuild();
  }

  @override
  Widget buildWidget(BuildContext context) => state.build(context);

  @override
  void onUnmount() {
    state.dispose();
  }
}

abstract class ComponentNode extends Node {
  ComponentNode(super.widget);

  Node? _child;

  @override
  Iterable<Node> get children =>
      _child == null ? const <Node>[] : <Node>[_child!];

  Widget buildWidget(BuildContext context);

  @override
  void onMount() {
    rebuild();
  }

  @override
  void rebuild() {
    if (!_mounted) {
      throw StateError('$runtimeType cannot rebuild while unmounted.');
    }
    final Set<ReadableSignal<Object?>> oldDependencies = _dependencies;
    final Set<ReadableSignal<Object?>> captured =
        <ReadableSignal<Object?>>{};
    final SignalObserver? previousObserver = activeSignalObserver;
    activeSignalObserver = this;
    _capturedSignals = captured;
    late final Widget built;
    try {
      built = buildWidget(this);
    } finally {
      activeSignalObserver = previousObserver;
      _capturedSignals = null;
    }
    _child = reconcile(_child, built);
    for (final ReadableSignal<Object?> dependency in captured) {
      if (!oldDependencies.contains(dependency)) {
        dependency.attach(this);
      }
    }
    for (final ReadableSignal<Object?> dependency in oldDependencies) {
      if (!captured.contains(dependency)) {
        dependency.detach(this);
      }
    }
    _dependencies = captured;
    _needsBuild = false;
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
