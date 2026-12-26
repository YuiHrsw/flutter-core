library;

import 'geometry.dart';
import 'widget.dart';

enum SemanticsRole {
  region,
  button,
  iconButton,
  toggleButton,
  checkbox,
  radio,
  switchControl,
  slider,
  chip,
  textField,
  tab,
  menuItem,
  progress,
  shape,
  heading,
  text,
}

class SemanticsData {
  const SemanticsData({
    required this.role,
    this.label = '',
    this.value,
    this.checked,
    this.selected,
    this.expanded,
    this.enabled = true,
    this.focused = false,
    this.id,
  });

  final SemanticsRole role;
  final String label;
  final String? value;
  final bool? checked;
  final bool? selected;
  final bool? expanded;
  final bool enabled;
  final bool focused;
  final String? id;

  Map<String, Object?> toJson(Rect bounds) => <String, Object?>{
    if (id != null) 'id': id,
    'role': role.name,
    if (label.isNotEmpty) 'label': label,
    if (value != null) 'value': value,
    if (checked != null) 'checked': checked,
    if (selected != null) 'selected': selected,
    if (expanded != null) 'expanded': expanded,
    if (!enabled) 'enabled': false,
    if (focused) 'focused': true,
    'bounds': <String, num>{
      'x': double.parse(bounds.left.toStringAsFixed(1)),
      'y': double.parse(bounds.top.toStringAsFixed(1)),
      'w': double.parse(bounds.width.toStringAsFixed(1)),
      'h': double.parse(bounds.height.toStringAsFixed(1)),
    },
  };
}

/// Attaches structured, agent-readable semantics to a widget subtree.
class Semantics extends Widget {
  const Semantics({
    super.key,
    required this.role,
    this.label = '',
    this.value,
    this.checked,
    this.selected,
    this.expanded,
    this.enabled = true,
    this.focused = false,
    this.id,
    required this.child,
  });

  final SemanticsRole role;
  final String label;
  final String? value;
  final bool? checked;
  final bool? selected;
  final bool? expanded;
  final bool enabled;
  final bool focused;
  final String? id;
  final Widget child;

  SemanticsData get data => SemanticsData(
    role: role,
    label: label,
    value: value,
    checked: checked,
    selected: selected,
    expanded: expanded,
    enabled: enabled,
    focused: focused,
    id: id,
  );

  @override
  Node createNode() => SemanticsNode(this);
}

class SemanticsNode extends Node {
  SemanticsNode(Semantics widget) : super(widget);

  Semantics get _widget => widget as Semantics;
  Node? _child;

  SemanticsData get data => _widget.data;

  @override
  Iterable<Node> get children =>
      _child == null ? const <Node>[] : <Node>[_child!];

  @override
  void onMount() {
    _child = reconcile(null, _widget.child);
  }

  @override
  void update(covariant Semantics next) {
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
