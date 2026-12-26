library;

import 'dart:math' as math;

import '../core/animation.dart';
import '../core/color.dart';
import '../core/geometry.dart';
import '../core/signal.dart';
import '../core/widget.dart';
import '../input/events.dart';
import '../platform/platform.dart';
import '../scene/scene.dart';
import 'basic.dart';
import 'interactive.dart';

/// Reactive scroll position controller shared by [CustomScrollView] and
/// external jump controls / telemetry panels.
class ScrollController {
  ScrollController({double initialOffset = 0})
    : _anim = AnimationController(initialValue: initialOffset);

  final AnimationController _anim;
  double _maxScrollExtent = 0;

  ReadableSignal<double> get offsetSignal => _anim.progress;
  double get offset => _anim.progress.value;
  double get maxScrollExtent => _maxScrollExtent;

  void _updateMaxExtent(double max) {
    _maxScrollExtent = math.max(0.0, max);
    if (_anim.value > _maxScrollExtent) {
      _anim.jumpTo(_maxScrollExtent);
    }
  }

  void jumpTo(double target) {
    _anim.jumpTo(target.clamp(0.0, math.max(target, _maxScrollExtent)));
  }

  void animateTo(
    double target, {
    SpringDescription spring = SpringDescription.standardDefaultSpatial,
  }) {
    final double clamped = target.clamp(0.0, _maxScrollExtent);
    _anim.animateWithSpring(clamped, spring: spring);
  }

  bool scrollBy(double delta) {
    if (_maxScrollExtent <= 0) return false;
    final double next = (offset + delta).clamp(0.0, _maxScrollExtent);
    if ((next - offset).abs() < 0.05) return false;
    _anim.jumpTo(next);
    return true;
  }

  void dispose() => _anim.dispose();
}

/// Base class for scrollable sliver sections inside a [CustomScrollView].
sealed class Sliver {
  const Sliver();
}

/// Collapsing / pinned Material 3 Expressive sliver app bar.
class SliverAppBar extends Sliver {
  const SliverAppBar({
    required this.expandedHeight,
    required this.collapsedHeight,
    this.pinned = true,
    required this.builder,
  });

  final double expandedHeight;
  final double collapsedHeight;
  final bool pinned;

  /// Builds the app bar for the current [shrinkProgress] (`0.0` = expanded,
  /// `1.0` = collapsed) and [currentHeight].
  final Widget Function(
    BuildContext context,
    double shrinkProgress,
    double currentHeight,
  )
  builder;
}

/// Sticky section header that pins right below any pinned [SliverAppBar] and
/// smoothly gets pushed off by the next sticky header as scrolling continues.
class SliverPersistentHeader extends Sliver {
  const SliverPersistentHeader({
    required this.height,
    this.pinned = true,
    required this.builder,
  });

  final double height;
  final bool pinned;
  final Widget Function(BuildContext context, bool isPinned) builder;
}

/// Adapts any regular box [Widget] (including nested horizontal or vertical
/// [SingleChildScrollView]s) into a [CustomScrollView].
class SliverToBoxAdapter extends Sliver {
  const SliverToBoxAdapter({
    required this.child,
    this.padding = EdgeInsets.zero,
  });

  final Widget child;
  final EdgeInsets padding;
}

/// Vertical list sliver inside a [CustomScrollView].
class SliverList extends Sliver {
  const SliverList({
    required this.itemCount,
    required this.itemBuilder,
    this.spacing = 6,
    this.padding = EdgeInsets.zero,
  });

  final int itemCount;
  final Widget Function(BuildContext context, int index) itemBuilder;
  final double spacing;
  final EdgeInsets padding;
}

/// Multi-column grid sliver inside a [CustomScrollView].
class SliverGrid extends Sliver {
  const SliverGrid({
    required this.crossAxisCount,
    required this.itemCount,
    required this.itemBuilder,
    this.mainAxisSpacing = 8,
    this.crossAxisSpacing = 8,
    this.itemHeight = 76,
    this.padding = EdgeInsets.zero,
  });

  final int crossAxisCount;
  final int itemCount;
  final Widget Function(BuildContext context, int index) itemBuilder;
  final double mainAxisSpacing;
  final double crossAxisSpacing;
  final double itemHeight;
  final EdgeInsets padding;
}

/// Unified multi-sliver scrollable viewport supporting collapsing
/// [SliverAppBar]s, sticky [SliverPersistentHeader]s, [SliverGrid]s,
/// [SliverList]s, and nested horizontal/vertical scrollables with clean
/// scroll handoff and proper z-ordered clipping.
class CustomScrollView extends StatefulWidget {
  const CustomScrollView({
    super.key,
    required this.slivers,
    this.controller,
    this.showScrollbar = true,
    this.scrollbarColor,
    this.onScrollChanged,
  });

  final List<Sliver> slivers;
  final ScrollController? controller;
  final bool showScrollbar;
  final Color? scrollbarColor;
  final ValueChanged<double>? onScrollChanged;

  @override
  State<CustomScrollView> createState() => _CustomScrollViewState();
}

class _CustomScrollViewState extends State<CustomScrollView> {
  ScrollController? _ownedController;
  double _viewportHeight = 1;

  ScrollController get _controller =>
      widget.controller ?? (_ownedController ??= ScrollController());

  @override
  void dispose() {
    _ownedController?.dispose();
    super.dispose();
  }

  bool _onScroll(ScrollEvent event) {
    if (event.deltaY.abs() < 0.01) return false;
    final bool moved = _controller.scrollBy(-event.deltaY * 1.4);
    if (moved) {
      widget.onScrollChanged?.call(_controller.offset);
    }
    return moved;
  }

  @override
  Widget build(BuildContext context) {
    final double scrollOffset = _controller.offsetSignal.value;

    // Build materialized sliver widgets with live collapse/pin state.
    final List<_SliverRenderEntry> entries = <_SliverRenderEntry>[];
    for (int i = 0; i < widget.slivers.length; i += 1) {
      final Sliver sliver = widget.slivers[i];
      switch (sliver) {
        case SliverAppBar():
          final double maxShrink =
              math.max(1.0, sliver.expandedHeight - sliver.collapsedHeight);
          final double shrink = (scrollOffset / maxShrink).clamp(0.0, 1.0);
          final double currentH =
              sliver.expandedHeight - (sliver.expandedHeight - sliver.collapsedHeight) * shrink;
          entries.add(
            _SliverRenderEntry(
              kind: _SliverKind.appBar,
              pinned: sliver.pinned,
              expandedHeight: sliver.expandedHeight,
              collapsedHeight: sliver.collapsedHeight,
              currentHeight: currentH,
              child: sliver.builder(context, shrink, currentH),
            ),
          );
        case SliverPersistentHeader():
          entries.add(
            _SliverRenderEntry(
              kind: _SliverKind.stickyHeader,
              pinned: sliver.pinned,
              expandedHeight: sliver.height,
              collapsedHeight: sliver.height,
              currentHeight: sliver.height,
              child: sliver.builder(context, scrollOffset > 0),
            ),
          );
        case SliverToBoxAdapter():
          entries.add(
            _SliverRenderEntry(
              kind: _SliverKind.box,
              pinned: false,
              child: Padding(padding: sliver.padding, child: sliver.child),
            ),
          );
        case SliverList():
          entries.add(
            _SliverRenderEntry(
              kind: _SliverKind.box,
              pinned: false,
              child: Padding(
                padding: sliver.padding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    for (int k = 0; k < sliver.itemCount; k += 1) ...<Widget>[
                      if (k > 0) SizedBox(height: sliver.spacing),
                      sliver.itemBuilder(context, k),
                    ],
                  ],
                ),
              ),
            ),
          );
        case SliverGrid():
          final int cols = math.max(1, sliver.crossAxisCount);
          final int rowCount = (sliver.itemCount + cols - 1) ~/ cols;
          entries.add(
            _SliverRenderEntry(
              kind: _SliverKind.box,
              pinned: false,
              child: Padding(
                padding: sliver.padding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    for (int r = 0; r < rowCount; r += 1) ...<Widget>[
                      if (r > 0) SizedBox(height: sliver.mainAxisSpacing),
                      SizedBox(
                        height: sliver.itemHeight,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            for (int c = 0; c < cols; c += 1) ...<Widget>[
                              if (c > 0) SizedBox(width: sliver.crossAxisSpacing),
                              Expanded(
                                child: r * cols + c < sliver.itemCount
                                    ? sliver.itemBuilder(context, r * cols + c)
                                    : const SizedBox.shrink(),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
      }
    }

    final double maxScroll = _controller.maxScrollExtent;
    final Widget viewport = _SliverViewport(
      scrollOffset: scrollOffset,
      entries: entries,
      onMetrics: (double max, double viewH) {
        _controller._updateMaxExtent(max);
        _viewportHeight = math.max(1, viewH);
      },
    );

    Widget body = viewport;
    if (widget.showScrollbar && maxScroll > 4) {
      final Color thumbColor =
          widget.scrollbarColor ?? ScrollbarTheme.colorOf(context);
      final double total = _viewportHeight + maxScroll;
      final double thumbH = (_viewportHeight * (_viewportHeight / total)).clamp(
        24.0,
        _viewportHeight * 0.85,
      );
      final double travel = math.max(0, _viewportHeight - thumbH - 8);
      final double thumbY =
          4 + (maxScroll > 0 ? (scrollOffset.clamp(0.0, maxScroll) / maxScroll) * travel : 0);
      body = Stack(
        children: <Widget>[
          viewport,
          Positioned(
            right: 2,
            top: thumbY,
            width: 4,
            height: thumbH,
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
      child: body,
    );
  }
}

enum _SliverKind { appBar, stickyHeader, box }

class _SliverRenderEntry {
  const _SliverRenderEntry({
    required this.kind,
    required this.pinned,
    required this.child,
    this.expandedHeight = 0,
    this.collapsedHeight = 0,
    this.currentHeight = 0,
  });

  final _SliverKind kind;
  final bool pinned;
  final Widget child;
  final double expandedHeight;
  final double collapsedHeight;
  final double currentHeight;
}

class _SliverViewport extends Widget {
  const _SliverViewport({
    required this.scrollOffset,
    required this.entries,
    required this.onMetrics,
  });

  final double scrollOffset;
  final List<_SliverRenderEntry> entries;
  final void Function(double maxScroll, double viewportHeight) onMetrics;

  @override
  Node createNode() => _SliverViewportNode(this);
}

class _SliverViewportNode extends Node {
  _SliverViewportNode(_SliverViewport widget) : super(widget);

  _SliverViewport get _widget => widget as _SliverViewport;
  List<Node> _children = <Node>[];
  List<int> _paintOrder = <int>[];

  @override
  Iterable<Node> get children => _paintOrder.map((int i) => _children[i]);

  @override
  void onMount() {
    _children = reconcileAll(
      const <Node>[],
      _widget.entries.map((_SliverRenderEntry e) => e.child).toList(),
    );
    _paintOrder = List<int>.generate(_children.length, (int i) => i);
  }

  @override
  void update(covariant _SliverViewport next) {
    super.update(next);
    _children = reconcileAll(
      _children,
      next.entries.map((_SliverRenderEntry e) => e.child).toList(),
    );
  }

  @override
  void layout(BoxConstraints constraints) {
    final double viewW = constraints.hasBoundedWidth
        ? constraints.maxWidth
        : 800;
    final double viewH = constraints.hasBoundedHeight
        ? constraints.maxHeight
        : 600;
    size = constraints.constrain(Size(viewW, viewH));

    final List<_SliverRenderEntry> entries = _widget.entries;
    final List<double> naturalTops = List<double>.filled(entries.length, 0);
    double cursorY = 0;

    // 1. Lay out each sliver in document order and record its natural document Y.
    for (int i = 0; i < entries.length; i += 1) {
      final _SliverRenderEntry e = entries[i];
      final Node child = _children[i];
      naturalTops[i] = cursorY;
      if (e.kind == _SliverKind.appBar) {
        child.layout(
          BoxConstraints(
            minWidth: size.width,
            maxWidth: size.width,
            minHeight: e.currentHeight,
            maxHeight: e.currentHeight,
          ),
        );
        cursorY += e.expandedHeight;
      } else if (e.kind == _SliverKind.stickyHeader) {
        child.layout(
          BoxConstraints(
            minWidth: size.width,
            maxWidth: size.width,
            minHeight: e.currentHeight,
            maxHeight: e.currentHeight,
          ),
        );
        cursorY += e.currentHeight;
      } else {
        child.layout(
          BoxConstraints(
            minWidth: size.width,
            maxWidth: size.width,
            minHeight: 0,
            maxHeight: double.infinity,
          ),
        );
        cursorY += child.size.height;
      }
    }

    final double maxScroll = math.max(0.0, cursorY - size.height);
    _widget.onMetrics(maxScroll, size.height);
    final double scroll = _widget.scrollOffset.clamp(0.0, maxScroll);

    // 2. Position slivers with pinning & sticky push-off physics!
    double pinnedTopOffset = 0.0;
    final List<int> boxIndices = <int>[];
    final List<int> stickyIndices = <int>[];
    final List<int> appBarIndices = <int>[];

    // First compute pinned AppBar bottom offset.
    for (int i = 0; i < entries.length; i += 1) {
      final _SliverRenderEntry e = entries[i];
      if (e.kind == _SliverKind.appBar) {
        final double y = e.pinned ? 0.0 : naturalTops[i] - scroll;
        _children[i].offset = Offset(0, y);
        if (e.pinned) pinnedTopOffset = math.max(pinnedTopOffset, e.currentHeight);
        appBarIndices.add(i);
      }
    }

    // Collect sticky header indices so each knows where the next sticky starts.
    final List<int> allSticky = <int>[
      for (int i = 0; i < entries.length; i += 1)
        if (entries[i].kind == _SliverKind.stickyHeader) i,
    ];

    for (int i = 0; i < entries.length; i += 1) {
      final _SliverRenderEntry e = entries[i];
      if (e.kind == _SliverKind.appBar) continue;
      if (e.kind == _SliverKind.stickyHeader) {
        double y = naturalTops[i] - scroll;
        if (e.pinned && y < pinnedTopOffset) {
          y = pinnedTopOffset;
          // Push this sticky header smoothly up when the next sticky arrives!
          final int posInList = allSticky.indexOf(i);
          if (posInList >= 0 && posInList + 1 < allSticky.length) {
            final int nextIdx = allSticky[posInList + 1];
            final double nextY = naturalTops[nextIdx] - scroll;
            if (nextY < pinnedTopOffset + e.currentHeight) {
              y = nextY - e.currentHeight;
            }
          }
        }
        _children[i].offset = Offset(0, y);
        stickyIndices.add(i);
      } else {
        _children[i].offset = Offset(0, naturalTops[i] - scroll);
        boxIndices.add(i);
      }
    }

    // Z-order: normal scrolling slivers at bottom, sticky headers above them,
    // pinned AppBar on very top! (Hit testing automatically visits reverse order.)
    _paintOrder = <int>[...boxIndices, ...stickyIndices, ...appBarIndices];
  }

  @override
  ClipInfo clipForChildren(Offset origin, ClipInfo clip) => clip.intersect(
    Rect.fromLTWH(origin.dx, origin.dy, size.width, size.height),
    0,
  );
}
