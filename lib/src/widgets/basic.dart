library;

import 'dart:math' as math;

import '../core/color.dart';
import '../core/geometry.dart';
import '../core/widget.dart';
import '../input/events.dart';
import '../platform/platform.dart';
import '../scene/scene.dart';
import 'interactive.dart';

enum FlexFit { loose, tight }

enum Clip { none, hardEdge }

class Builder extends StatelessWidget {
  const Builder({super.key, required this.builder});

  final Widget Function(BuildContext context) builder;

  @override
  Widget build(BuildContext context) => builder(context);
}

class SizedBox extends Widget {
  const SizedBox({super.key, this.width, this.height, this.child});

  const SizedBox.shrink({super.key}) : width = 0, height = 0, child = null;

  final double? width;
  final double? height;
  final Widget? child;

  @override
  Node createNode() => SizedBoxNode(this);
}

class SizedBoxNode extends Node {
  SizedBoxNode(SizedBox widget) : super(widget);

  SizedBox get _widget => widget as SizedBox;
  Node? _child;

  @override
  Iterable<Node> get children =>
      _child == null ? const <Node>[] : <Node>[_child!];

  @override
  void onMount() {
    _child = reconcile(null, _widget.child);
  }

  @override
  void update(covariant SizedBox next) {
    super.update(next);
    _child = reconcile(_child, next.child);
  }

  @override
  void layout(BoxConstraints constraints) {
    BoxConstraints childConstraints = constraints;
    final double? width = _widget.width;
    final double? height = _widget.height;
    if (width != null) childConstraints = childConstraints.tightenWidth(width);
    if (height != null) {
      childConstraints = childConstraints.tightenHeight(height);
    }
    final Node? child = _child;
    if (child != null) {
      child.layout(childConstraints);
      size = constraints.constrain(
        Size(width ?? child.size.width, height ?? child.size.height),
      );
    } else {
      size = constraints.constrain(Size(width ?? 0, height ?? 0));
    }
  }
}

class Padding extends Widget {
  const Padding({super.key, required this.padding, required this.child});

  final EdgeInsets padding;
  final Widget child;

  @override
  Node createNode() => PaddingNode(this);
}

class PaddingNode extends Node {
  PaddingNode(Padding widget) : super(widget);

  Padding get _widget => widget as Padding;
  Node? _child;

  @override
  Iterable<Node> get children =>
      _child == null ? const <Node>[] : <Node>[_child!];

  @override
  void onMount() {
    _child = reconcile(null, _widget.child);
  }

  @override
  void update(covariant Padding next) {
    super.update(next);
    _child = reconcile(_child, next.child);
  }

  @override
  void layout(BoxConstraints constraints) {
    final Node? child = _child;
    final EdgeInsets padding = _widget.padding;
    if (child != null) {
      child.layout(constraints.deflate(padding));
      child.offset = Offset(padding.left, padding.top);
      size = constraints.constrain(
        Size(
          child.size.width + padding.horizontal,
          child.size.height + padding.vertical,
        ),
      );
    } else {
      size = constraints.constrain(
        Size(padding.horizontal, padding.vertical),
      );
    }
  }
}

class Align extends Widget {
  const Align({
    super.key,
    required this.alignment,
    required this.child,
    this.widthFactor,
    this.heightFactor,
  });

  final Alignment alignment;
  final Widget child;
  final double? widthFactor;
  final double? heightFactor;

  @override
  Node createNode() => AlignNode(this);
}

class Center extends Align {
  const Center({super.key, required super.child}) : super(alignment: Alignment.center);
}

class AlignNode extends Node {
  AlignNode(Align widget) : super(widget);

  Align get _widget => widget as Align;
  Node? _child;

  @override
  Iterable<Node> get children =>
      _child == null ? const <Node>[] : <Node>[_child!];

  @override
  void onMount() {
    _child = reconcile(null, _widget.child);
  }

  @override
  void update(covariant Align next) {
    super.update(next);
    _child = reconcile(_child, next.child);
  }

  @override
  void layout(BoxConstraints constraints) {
    final Node? child = _child;
    final BoxConstraints childConstraints = constraints.loosen();
    child?.layout(childConstraints);
    final double width;
    if (_widget.widthFactor != null) {
      width = (child?.size.width ?? 0) * _widget.widthFactor!;
    } else if (constraints.hasBoundedWidth) {
      width = constraints.maxWidth;
    } else {
      width = child?.size.width ?? 0;
    }
    final double height;
    if (_widget.heightFactor != null) {
      height = (child?.size.height ?? 0) * _widget.heightFactor!;
    } else if (constraints.hasBoundedHeight) {
      height = constraints.maxHeight;
    } else {
      height = child?.size.height ?? 0;
    }
    size = constraints.constrain(Size(width, height));
    if (child != null) {
      child.offset = _widget.alignment.align(size, child.size);
    }
  }
}

abstract class Flex extends Widget {
  const Flex({
    super.key,
    required this.direction,
    this.mainAxisAlignment = MainAxisAlignment.start,
    this.crossAxisAlignment = CrossAxisAlignment.center,
    this.mainAxisSize = MainAxisSize.max,
    this.spacing = 0,
    required this.children,
  });

  final Axis direction;
  final MainAxisAlignment mainAxisAlignment;
  final CrossAxisAlignment crossAxisAlignment;
  final MainAxisSize mainAxisSize;
  final double spacing;
  final List<Widget> children;

  @override
  Node createNode() => FlexNode(this);
}

class Row extends Flex {
  const Row({
    super.key,
    super.mainAxisAlignment,
    super.crossAxisAlignment,
    super.mainAxisSize,
    super.spacing,
    required super.children,
  }) : super(direction: Axis.horizontal);
}

class Column extends Flex {
  const Column({
    super.key,
    super.mainAxisAlignment,
    super.crossAxisAlignment,
    super.mainAxisSize,
    super.spacing,
    required super.children,
  }) : super(direction: Axis.vertical);
}

class Flexible extends Widget {
  const Flexible({
    super.key,
    this.flex = 1,
    this.fit = FlexFit.loose,
    required this.child,
  });

  final int flex;
  final FlexFit fit;
  final Widget child;

  @override
  Node createNode() => FlexChildNode(this);
}

class Expanded extends Flexible {
  const Expanded({super.key, super.flex, required super.child})
    : super(fit: FlexFit.tight);
}

class Spacer extends Widget {
  const Spacer({super.key, this.flex = 1});

  final int flex;

  @override
  Node createNode() => SpacerNode(this);
}

class SpacerNode extends Node {
  SpacerNode(Spacer widget) : super(widget);

  Spacer get _widget => widget as Spacer;

  @override
  int get flex => _widget.flex;

  @override
  void layout(BoxConstraints constraints) {
    size = constraints.constrain(Size.zero);
  }
}

class FlexChildNode extends Node {
  FlexChildNode(Flexible widget) : super(widget);

  Flexible get _widget => widget as Flexible;
  Node? _child;

  @override
  int get flex => _widget.flex;

  FlexFit get fit => _widget.fit;

  @override
  Iterable<Node> get children =>
      _child == null ? const <Node>[] : <Node>[_child!];

  @override
  void onMount() {
    _child = reconcile(null, _widget.child);
  }

  @override
  void update(covariant Flexible next) {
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

class FlexNode extends Node {
  FlexNode(Flex widget) : super(widget);

  Flex get _widget => widget as Flex;
  List<Node> _children = <Node>[];

  @override
  Iterable<Node> get children => _children;

  @override
  void onMount() {
    _children = reconcileAll(const <Node>[], _widget.children);
  }

  @override
  void update(covariant Flex next) {
    super.update(next);
    _children = reconcileAll(_children, next.children);
  }

  @override
  void layout(BoxConstraints constraints) {
    final bool horizontal = _widget.direction == Axis.horizontal;
    final bool stretch =
        _widget.crossAxisAlignment == CrossAxisAlignment.stretch;
    final double? maxMain = horizontal
        ? (constraints.hasBoundedWidth ? constraints.maxWidth : null)
        : (constraints.hasBoundedHeight ? constraints.maxHeight : null);
    final double? maxCross = horizontal
        ? (constraints.hasBoundedHeight ? constraints.maxHeight : null)
        : (constraints.hasBoundedWidth ? constraints.maxWidth : null);

    final List<Node> flexChildren = <Node>[];
    int totalFlex = 0;
    double fixedMain = 0;
    double cross = 0;
    for (final Node child in _children) {
      if (child.flex > 0) {
        flexChildren.add(child);
        totalFlex += child.flex;
        continue;
      }
      final BoxConstraints childConstraints = horizontal
          ? BoxConstraints(
              maxHeight: stretch && maxCross != null
                  ? maxCross
                  : (maxCross ?? double.infinity),
              minHeight: stretch && maxCross != null ? maxCross : 0,
            )
          : BoxConstraints(
              maxWidth: stretch && maxCross != null
                  ? maxCross
                  : (maxCross ?? double.infinity),
              minWidth: stretch && maxCross != null ? maxCross : 0,
            );
      child.layout(childConstraints);
      fixedMain += horizontal ? child.size.width : child.size.height;
      cross = math.max(cross, horizontal ? child.size.height : child.size.width);
    }

    final int count = _children.length;
    final double gaps = count > 1 ? _widget.spacing * (count - 1) : 0;
    double remaining = maxMain != null ? maxMain - fixedMain - gaps : 0;
    if (remaining < 0) remaining = 0;
    if (totalFlex > 0) {
      if (maxMain == null) {
        throw StateError(
          'Flex children with a flex factor require a bounded main axis.',
        );
      }
      for (final Node child in flexChildren) {
        final double share = remaining * child.flex / totalFlex;
        final bool tight =
            child is SpacerNode ||
            (child is FlexChildNode && child.fit == FlexFit.tight);
        final BoxConstraints childConstraints;
        if (horizontal) {
          childConstraints = BoxConstraints(
            minWidth: tight ? share : 0,
            maxWidth: share,
            minHeight: stretch && maxCross != null ? maxCross : 0,
            maxHeight: stretch && maxCross != null
                ? maxCross
                : (maxCross ?? double.infinity),
          );
        } else {
          childConstraints = BoxConstraints(
            minHeight: tight ? share : 0,
            maxHeight: share,
            minWidth: stretch && maxCross != null ? maxCross : 0,
            maxWidth: stretch && maxCross != null
                ? maxCross
                : (maxCross ?? double.infinity),
          );
        }
        child.layout(childConstraints);
        fixedMain += horizontal ? child.size.width : child.size.height;
        cross = math.max(
          cross,
          horizontal ? child.size.height : child.size.width,
        );
      }
    }

    final double totalMain = fixedMain + gaps;
    double finalMain;
    if (_widget.mainAxisSize == MainAxisSize.max && maxMain != null) {
      finalMain = maxMain;
    } else {
      finalMain = totalMain;
    }
    final double finalCross;
    if (stretch && maxCross != null) {
      finalCross = maxCross;
    } else {
      finalCross = cross;
    }
    size = horizontal
        ? constraints.constrain(Size(finalMain, finalCross))
        : constraints.constrain(Size(finalCross, finalMain));

    final double actualMain = horizontal ? size.width : size.height;
    final double actualCross = horizontal ? size.height : size.width;
    final double free = math.max(0, actualMain - totalMain);
    double leading = 0;
    double extraGap = 0;
    switch (_widget.mainAxisAlignment) {
      case MainAxisAlignment.start:
        break;
      case MainAxisAlignment.center:
        leading = free / 2;
      case MainAxisAlignment.end:
        leading = free;
      case MainAxisAlignment.spaceBetween:
        if (count > 1) extraGap = free / (count - 1);
    }

    double cursor = leading;
    for (int i = 0; i < _children.length; i += 1) {
      final Node child = _children[i];
      final double childMain = horizontal ? child.size.width : child.size.height;
      final double childCross =
          horizontal ? child.size.height : child.size.width;
      double crossOffset;
      switch (_widget.crossAxisAlignment) {
        case CrossAxisAlignment.start:
          crossOffset = 0;
        case CrossAxisAlignment.center:
          crossOffset = (actualCross - childCross) / 2;
        case CrossAxisAlignment.end:
          crossOffset = actualCross - childCross;
        case CrossAxisAlignment.stretch:
          crossOffset = 0;
      }
      child.offset = horizontal
          ? Offset(cursor, crossOffset)
          : Offset(crossOffset, cursor);
      cursor += childMain + _widget.spacing + extraGap;
    }
  }
}

class Stack extends Widget {
  const Stack({
    super.key,
    this.alignment = Alignment.topLeft,
    required this.children,
  });

  final Alignment alignment;
  final List<Widget> children;

  @override
  Node createNode() => StackNode(this);
}

class Positioned extends Widget {
  const Positioned({
    super.key,
    this.left,
    this.top,
    this.right,
    this.bottom,
    this.width,
    this.height,
    required this.child,
  });

  final double? left;
  final double? top;
  final double? right;
  final double? bottom;
  final double? width;
  final double? height;
  final Widget child;

  @override
  Node createNode() => PositionedNode(this);
}

class PositionedNode extends Node {
  PositionedNode(Positioned widget) : super(widget);

  Positioned get positioned => widget as Positioned;
  Node? _child;

  @override
  Iterable<Node> get children =>
      _child == null ? const <Node>[] : <Node>[_child!];

  @override
  void onMount() {
    _child = reconcile(null, positioned.child);
  }

  @override
  void update(covariant Positioned next) {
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

class StackNode extends Node {
  StackNode(Stack widget) : super(widget);

  Stack get _widget => widget as Stack;
  List<Node> _children = <Node>[];

  @override
  Iterable<Node> get children => _children;

  @override
  void onMount() {
    _children = reconcileAll(const <Node>[], _widget.children);
  }

  @override
  void update(covariant Stack next) {
    super.update(next);
    _children = reconcileAll(_children, next.children);
  }

  @override
  void layout(BoxConstraints constraints) {
    final BoxConstraints loose = constraints.loosen();
    double maxWidth = 0;
    double maxHeight = 0;
    for (final Node child in _children) {
      if (child is PositionedNode) continue;
      child.layout(loose);
      maxWidth = math.max(maxWidth, child.size.width);
      maxHeight = math.max(maxHeight, child.size.height);
    }
    size = constraints.constrain(
      Size(
        constraints.hasBoundedWidth ? constraints.maxWidth : maxWidth,
        constraints.hasBoundedHeight ? constraints.maxHeight : maxHeight,
      ),
    );
    for (final Node child in _children) {
      if (child is! PositionedNode) {
        child.offset = _widget.alignment.align(size, child.size);
        continue;
      }
      final Positioned p = child.positioned;
      double? childWidth;
      if (p.width != null) {
        childWidth = p.width;
      } else if (p.left != null && p.right != null) {
        childWidth = math.max(0, size.width - p.left! - p.right!);
      }
      double? childHeight;
      if (p.height != null) {
        childHeight = p.height;
      } else if (p.top != null && p.bottom != null) {
        childHeight = math.max(0, size.height - p.top! - p.bottom!);
      }
      child.layout(
        BoxConstraints(
          minWidth: childWidth ?? 0,
          maxWidth: childWidth ?? double.infinity,
          minHeight: childHeight ?? 0,
          maxHeight: childHeight ?? double.infinity,
        ),
      );
      final double x =
          p.left ??
          (p.right != null ? size.width - p.right! - child.size.width : 0);
      final double y =
          p.top ??
          (p.bottom != null ? size.height - p.bottom! - child.size.height : 0);
      child.offset = Offset(x, y);
    }
  }
}

class Container extends Widget {
  const Container({
    super.key,
    this.width,
    this.height,
    this.padding,
    this.alignment,
    this.color,
    this.gradient,
    this.borderRadius,
    this.borderColor = Color.transparent,
    this.borderWidth = 0,
    this.shadow,
    this.clipBehavior = Clip.none,
    this.child,
  });

  final double? width;
  final double? height;
  final EdgeInsets? padding;
  final Alignment? alignment;
  final Color? color;
  final Gradient? gradient;
  final BorderRadius? borderRadius;
  final Color borderColor;
  final double borderWidth;
  final BoxShadow? shadow;
  final Clip clipBehavior;
  final Widget? child;

  @override
  Node createNode() => ContainerNode(this);
}

class ContainerNode extends Node {
  ContainerNode(Container widget) : super(widget);

  Container get _widget => widget as Container;
  Node? _child;

  @override
  Iterable<Node> get children =>
      _child == null ? const <Node>[] : <Node>[_child!];

  @override
  void onMount() {
    _child = reconcile(null, _widget.child);
  }

  @override
  void update(covariant Container next) {
    super.update(next);
    _child = reconcile(_child, next.child);
  }

  @override
  void layout(BoxConstraints constraints) {
    final Container w = _widget;
    BoxConstraints outer = constraints;
    if (w.width != null) outer = outer.tightenWidth(w.width!);
    if (w.height != null) outer = outer.tightenHeight(w.height!);
    final EdgeInsets padding = w.padding ?? EdgeInsets.zero;
    final Node? child = _child;
    if (child != null) {
      final BoxConstraints inner = outer.deflate(padding);
      child.layout(w.alignment != null ? inner.loosen() : inner);
      final double naturalWidth = child.size.width + padding.horizontal;
      final double naturalHeight = child.size.height + padding.vertical;
      final double ownWidth;
      final double ownHeight;
      if (w.alignment != null) {
        ownWidth = outer.hasBoundedWidth ? outer.maxWidth : naturalWidth;
        ownHeight = outer.hasBoundedHeight ? outer.maxHeight : naturalHeight;
      } else {
        ownWidth = w.width ?? naturalWidth;
        ownHeight = w.height ?? naturalHeight;
      }
      size = outer.constrain(Size(ownWidth, ownHeight));
      Offset childOffset = Offset(padding.left, padding.top);
      if (w.alignment != null) {
        final Size available = Size(
          math.max(0, size.width - padding.horizontal),
          math.max(0, size.height - padding.vertical),
        );
        childOffset = childOffset + w.alignment!.align(available, child.size);
      }
      child.offset = childOffset;
    } else {
      final double ownWidth =
          w.width ?? (outer.hasBoundedWidth ? outer.maxWidth : 0);
      final double ownHeight =
          w.height ?? (outer.hasBoundedHeight ? outer.maxHeight : 0);
      size = outer.constrain(Size(ownWidth, ownHeight));
    }
  }

  @override
  void paintBackground(SceneBuilder scene, Offset origin, ClipInfo clip) {
    final Container w = _widget;
    final Color? top = w.gradient?.from ?? w.color;
    final bool hasShadow = w.shadow != null;
    final bool hasBorder = w.borderWidth > 0;
    if (top == null && !hasShadow && !hasBorder) return;
    final Rect rect = Rect.fromLTWH(
      origin.dx,
      origin.dy,
      size.width,
      size.height,
    );
    if (rect.width <= 0 || rect.height <= 0) return;
    scene.addBox(
      rect: rect,
      fillTop: top ?? Color.transparent,
      fillBottom: w.gradient?.to ?? top ?? Color.transparent,
      radius: w.borderRadius ?? BorderRadius.zero,
      borderColor: w.borderColor,
      borderWidth: w.borderWidth,
      shadow: w.shadow,
      clip: clip,
    );
  }

  @override
  ClipInfo clipForChildren(Offset origin, ClipInfo clip) {
    final Container w = _widget;
    if (w.clipBehavior == Clip.none) return clip;
    return clip.intersect(
      Rect.fromLTWH(origin.dx, origin.dy, size.width, size.height),
      w.borderRadius?.topLeft.x ?? 0,
    );
  }
}

class ClipRRect extends Widget {
  const ClipRRect({
    super.key,
    required this.borderRadius,
    required this.child,
  });

  final BorderRadius borderRadius;
  final Widget child;

  @override
  Node createNode() => ClipRRectNode(this);
}

class ClipRRectNode extends Node {
  ClipRRectNode(ClipRRect widget) : super(widget);

  ClipRRect get _widget => widget as ClipRRect;
  Node? _child;

  @override
  Iterable<Node> get children =>
      _child == null ? const <Node>[] : <Node>[_child!];

  @override
  void onMount() {
    _child = reconcile(null, _widget.child);
  }

  @override
  void update(covariant ClipRRect next) {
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

  @override
  ClipInfo clipForChildren(Offset origin, ClipInfo clip) => clip.intersect(
    Rect.fromLTWH(origin.dx, origin.dy, size.width, size.height),
    _widget.borderRadius.topLeft.x,
  );
}

/// Arranges children horizontally across multiple runs when available width
/// is exceeded, ideal for responsive desktop toolbars, chips, and galleries.
class Wrap extends Widget {
  const Wrap({
    super.key,
    this.spacing = 8,
    this.runSpacing = 8,
    this.crossAxisAlignment = CrossAxisAlignment.center,
    required this.children,
  });

  final double spacing;
  final double runSpacing;
  final CrossAxisAlignment crossAxisAlignment;
  final List<Widget> children;

  @override
  Node createNode() => WrapNode(this);
}

class WrapNode extends Node {
  WrapNode(Wrap widget) : super(widget);

  Wrap get _widget => widget as Wrap;
  List<Node> _children = <Node>[];

  @override
  Iterable<Node> get children => _children;

  @override
  void onMount() {
    _children = reconcileAll(const <Node>[], _widget.children);
  }

  @override
  void update(covariant Wrap next) {
    super.update(next);
    _children = reconcileAll(_children, next.children);
  }

  @override
  void layout(BoxConstraints constraints) {
    final double maxW = constraints.hasBoundedWidth
        ? constraints.maxWidth
        : double.infinity;
    final BoxConstraints childConstraints = BoxConstraints(maxWidth: maxW);

    final List<List<Node>> runs = <List<Node>>[];
    final List<double> runHeights = <double>[];
    List<Node> currentRun = <Node>[];
    double runW = 0;
    double runH = 0;
    double maxRunW = 0;

    for (final Node child in _children) {
      child.layout(childConstraints);
      final double cw = child.size.width;
      final double ch = child.size.height;
      final double needed = currentRun.isEmpty ? cw : _widget.spacing + cw;
      if (currentRun.isNotEmpty && runW + needed > maxW + 0.5) {
        runs.add(currentRun);
        runHeights.add(runH);
        maxRunW = math.max(maxRunW, runW);
        currentRun = <Node>[child];
        runW = cw;
        runH = ch;
      } else {
        currentRun.add(child);
        runW += needed;
        runH = math.max(runH, ch);
      }
    }
    if (currentRun.isNotEmpty) {
      runs.add(currentRun);
      runHeights.add(runH);
      maxRunW = math.max(maxRunW, runW);
    }

    double y = 0;
    for (int r = 0; r < runs.length; r += 1) {
      if (r > 0) y += _widget.runSpacing;
      final List<Node> run = runs[r];
      final double rh = runHeights[r];
      double x = 0;
      for (int i = 0; i < run.length; i += 1) {
        if (i > 0) x += _widget.spacing;
        final Node child = run[i];
        final double dy = switch (_widget.crossAxisAlignment) {
          CrossAxisAlignment.start || CrossAxisAlignment.stretch => 0,
          CrossAxisAlignment.center => (rh - child.size.height) * 0.5,
          CrossAxisAlignment.end => rh - child.size.height,
        };
        child.offset = Offset(x, y + dy);
        x += child.size.width;
      }
      y += rh;
    }

    size = constraints.constrain(
      Size(constraints.hasBoundedWidth ? maxW : maxRunW, y),
    );
  }
}

class ScrollbarTheme extends Widget {
  const ScrollbarTheme({
    super.key,
    required this.thumbColor,
    required this.child,
  });

  final Color thumbColor;
  final Widget child;

  static Color colorOf(BuildContext context) =>
      context.findAncestorWidget<ScrollbarTheme>()?.thumbColor ??
      const Color(0x4D787880);

  @override
  Node createNode() => _ScrollbarThemeNode(this);
}

class _ScrollbarThemeNode extends Node {
  _ScrollbarThemeNode(ScrollbarTheme widget) : super(widget);

  ScrollbarTheme get _widget => widget as ScrollbarTheme;
  Node? _child;

  @override
  Iterable<Node> get children =>
      _child == null ? const <Node>[] : <Node>[_child!];

  @override
  void onMount() {
    _child = reconcile(null, _widget.child);
  }

  @override
  void update(covariant ScrollbarTheme next) {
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

/// Vertically or horizontally scrollable viewport driven by trackpad / wheel
/// events, supporting nested scroll handoff when reaching its scroll extents.
class SingleChildScrollView extends StatefulWidget {
  const SingleChildScrollView({
    super.key,
    this.scrollDirection = Axis.vertical,
    this.padding = EdgeInsets.zero,
    this.showScrollbar = true,
    this.scrollbarColor,
    this.onScrollChanged,
    required this.child,
  });

  final Axis scrollDirection;
  final EdgeInsets padding;
  final bool showScrollbar;
  final Color? scrollbarColor;
  final ValueChanged<double>? onScrollChanged;
  final Widget child;

  @override
  State<SingleChildScrollView> createState() => _SingleChildScrollViewState();
}

class _SingleChildScrollViewState extends State<SingleChildScrollView> {
  double _scrollOffset = 0;
  double _maxScroll = 0;
  double _viewportExtent = 1;

  bool _onScroll(ScrollEvent event) {
    if (_maxScroll <= 0) return false;
    final bool vertical = widget.scrollDirection == Axis.vertical;
    final double delta = vertical
        ? event.deltaY
        : (event.deltaX.abs() > 0.01 ? event.deltaX : event.deltaY);
    if (delta.abs() < 0.01) return false;
    final double next = (_scrollOffset - delta * 1.4).clamp(0.0, _maxScroll);
    if ((next - _scrollOffset).abs() < 0.05) {
      // At scroll boundary: return false so outer scrollables receive the event.
      return false;
    }
    setState(() => _scrollOffset = next);
    widget.onScrollChanged?.call(next);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final bool vertical = widget.scrollDirection == Axis.vertical;
    final Widget viewport = _ScrollViewport(
      scrollDirection: widget.scrollDirection,
      offset: _scrollOffset,
      padding: widget.padding,
      onMetricsChanged: (double max, double view) {
        _maxScroll = max;
        _viewportExtent = math.max(1, view);
        if (_scrollOffset > max) _scrollOffset = max;
      },
      child: widget.child,
    );

    Widget content = viewport;
    if (widget.showScrollbar && _maxScroll > 4) {
      final Color thumbColor =
          widget.scrollbarColor ?? ScrollbarTheme.colorOf(context);
      final double total = _viewportExtent + _maxScroll;
      final double frac = (_viewportExtent / total).clamp(0.12, 0.9);
      final double thumbLen = _viewportExtent * frac;
      final double trackTravel = math.max(0, _viewportExtent - thumbLen - 8);
      final double pos =
          4 + (_maxScroll > 0 ? (_scrollOffset / _maxScroll) * trackTravel : 0);
      content = Stack(
        children: <Widget>[
          viewport,
          if (vertical)
            Positioned(
              right: 2,
              top: pos,
              width: 4,
              height: thumbLen,
              child: Container(
                borderRadius: BorderRadius.circular(2),
                color: thumbColor,
              ),
            )
          else
            Positioned(
              left: pos,
              bottom: 2,
              width: thumbLen,
              height: 4,
              child: Container(
                borderRadius: BorderRadius.circular(2),
                color: thumbColor,
              ),
            ),
        ],
      );
    }

    return PointerRegion(
      focusable: false,
      cursor: PlatformCursor.arrow,
      onScroll: _onScroll,
      child: content,
    );
  }
}

class _ScrollViewport extends Widget {
  const _ScrollViewport({
    required this.scrollDirection,
    required this.offset,
    required this.padding,
    required this.onMetricsChanged,
    required this.child,
  });

  final Axis scrollDirection;
  final double offset;
  final EdgeInsets padding;
  final void Function(double maxScroll, double viewportExtent) onMetricsChanged;
  final Widget child;

  @override
  Node createNode() => _ScrollViewportNode(this);
}

class _ScrollViewportNode extends Node {
  _ScrollViewportNode(_ScrollViewport widget) : super(widget);

  _ScrollViewport get _widget => widget as _ScrollViewport;
  Node? _child;

  @override
  Iterable<Node> get children =>
      _child == null ? const <Node>[] : <Node>[_child!];

  @override
  void onMount() {
    _child = reconcile(null, _widget.child);
  }

  @override
  void update(covariant _ScrollViewport next) {
    super.update(next);
    _child = reconcile(_child, next.child);
  }

  @override
  void layout(BoxConstraints constraints) {
    final Node? child = _child;
    final EdgeInsets pad = _widget.padding;
    final bool vertical = _widget.scrollDirection == Axis.vertical;
    if (child == null) {
      final double viewW = constraints.hasBoundedWidth
          ? constraints.maxWidth
          : 0;
      final double viewH = constraints.hasBoundedHeight
          ? constraints.maxHeight
          : 0;
      size = constraints.constrain(Size(viewW, viewH));
      _widget.onMetricsChanged(0, vertical ? size.height : size.width);
      return;
    }
    if (vertical) {
      final double viewW = constraints.hasBoundedWidth
          ? constraints.maxWidth
          : 800;
      final double viewH = constraints.hasBoundedHeight
          ? constraints.maxHeight
          : 600;
      size = constraints.constrain(Size(viewW, viewH));
      child.layout(
        BoxConstraints(
          minWidth: math.max(0, size.width - pad.horizontal),
          maxWidth: math.max(0, size.width - pad.horizontal),
          minHeight: 0,
          maxHeight: double.infinity,
        ),
      );
      final double contentH = child.size.height + pad.vertical;
      final double maxScroll = math.max(0, contentH - size.height);
      _widget.onMetricsChanged(maxScroll, size.height);
      final double clamped = _widget.offset.clamp(0.0, maxScroll);
      child.offset = Offset(pad.left, pad.top - clamped);
    } else {
      final double viewW = constraints.hasBoundedWidth
          ? constraints.maxWidth
          : 800;
      final double maxChildH = constraints.hasBoundedHeight
          ? math.max(0, constraints.maxHeight - pad.vertical)
          : double.infinity;
      child.layout(
        BoxConstraints(
          minWidth: 0,
          maxWidth: double.infinity,
          minHeight: 0,
          maxHeight: maxChildH,
        ),
      );
      final double naturalH = child.size.height + pad.vertical;
      size = constraints.constrain(Size(viewW, naturalH));
      final double contentW = child.size.width + pad.horizontal;
      final double maxScroll = math.max(0, contentW - size.width);
      _widget.onMetricsChanged(maxScroll, size.width);
      final double clamped = _widget.offset.clamp(0.0, maxScroll);
      child.offset = Offset(pad.left - clamped, pad.top);
    }
  }

  @override
  ClipInfo clipForChildren(Offset origin, ClipInfo clip) => clip.intersect(
    Rect.fromLTWH(origin.dx, origin.dy, size.width, size.height),
    0,
  );
}
