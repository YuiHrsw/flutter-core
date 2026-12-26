part of '../main.dart';

class _SliversPage extends StatefulWidget {
  const _SliversPage({required this.onAction});

  final ValueChanged<String> onAction;

  @override
  State<_SliversPage> createState() => _SliversPageState();
}

class _SliversPageState extends State<_SliversPage> {
  final ScrollController _controller = ScrollController();
  double _horizOffset = 0;
  double _innerVertOffset = 0;
  int _selectedFeedItem = 0;

  static const List<MaterialShapeType> _horizShapes = <MaterialShapeType>[
    MaterialShapeType.cookie9Sided,
    MaterialShapeType.clover4Leaf,
    MaterialShapeType.puffyDiamond,
    MaterialShapeType.heart,
    MaterialShapeType.flower,
    MaterialShapeType.softBurst,
    MaterialShapeType.slanted,
    MaterialShapeType.pixelCircle,
    MaterialShapeType.bun,
    MaterialShapeType.gem,
  ];

  static const List<MaterialShapeType> _gridShapes = <MaterialShapeType>[
    MaterialShapeType.arch,
    MaterialShapeType.arrow,
    MaterialShapeType.fan,
    MaterialShapeType.diamond,
    MaterialShapeType.clamShell,
    MaterialShapeType.sunny,
    MaterialShapeType.cookie6Sided,
    MaterialShapeType.clover8Leaf,
    MaterialShapeType.ghostish,
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _stickyBar(BuildContext context, String index, String title, String tag) {
    final MaterialThemeData theme = MaterialTheme.of(context);
    final M3ColorScheme scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      color: scheme.surfaceContainerHigh,
      borderColor: scheme.outlineVariant.withAlpha(0.55),
      borderWidth: 0,
      child: Column(
        children: <Widget>[
          Expanded(
            child: Row(
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  borderRadius: BorderRadius.circular(6),
                  color: scheme.primaryContainer,
                  child: Text(
                    index,
                    style: theme.textTheme.labelSmallEmphasized.copyWith(
                      fontSize: 9.5,
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: theme.textTheme.labelLargeEmphasized.copyWith(
                    fontSize: 12,
                    color: scheme.onSurface,
                  ),
                ),
                const Spacer(),
                Text(
                  tag,
                  style: theme.textTheme.labelSmall.copyWith(
                    fontSize: 9.8,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const Divider(),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final MaterialThemeData theme = MaterialTheme.of(context);
    final M3ColorScheme scheme = theme.colorScheme;
    final double scrollY = _controller.offsetSignal.value;
    final double collapseFrac = (scrollY / 66.0).clamp(0.0, 1.0);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // Main Sliver Viewport
        Expanded(
          child: Container(
            borderRadius: BorderRadius.circular(20),
            color: scheme.surfaceContainerLow,
            borderColor: scheme.outlineVariant.withAlpha(0.5),
            borderWidth: 1,
            clipBehavior: Clip.hardEdge,
            child: CustomScrollView(
              controller: _controller,
              slivers: <Sliver>[
                SliverAppBar(
                  expandedHeight: 112,
                  collapsedHeight: 46,
                  pinned: true,
                  builder: (
                    BuildContext context,
                    double shrink,
                    double currentH,
                  ) {
                    final Color bg = Color.mix(
                      scheme.primaryContainer,
                      scheme.surfaceContainerHighest,
                      shrink,
                    );
                    final Color fg = Color.mix(
                      scheme.onPrimaryContainer,
                      scheme.onSurface,
                      shrink,
                    );
                    final double shapeSize = 40 - 16 * shrink;
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      color: bg,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              MaterialShape.preset(
                                MaterialShapeType.cookie9Sided,
                                size: shapeSize,
                                color: scheme.primary,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Slivers & Nested Multi-Scroll',
                                  softWrap: false,
                                  style: theme.textTheme.titleMediumEmphasized
                                      .copyWith(
                                        color: fg,
                                        fontSize: 18 - 4 * shrink,
                                      ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                borderRadius: BorderRadius.circular(99),
                                color: scheme.surface.withAlpha(0.75),
                                child: Text(
                                  '${scrollY.round()} px',
                                  style: theme.textTheme.labelSmallEmphasized
                                      .copyWith(
                                        fontSize: 10,
                                        color: scheme.primary,
                                      ),
                                ),
                              ),
                            ],
                          ),
                          if (shrink < 0.55) ...<Widget>[
                            const SizedBox(height: 6),
                            Text(
                              'Collapsing pinned SliverAppBar · sticky section headers · horizontal strip & nested vertical scroll handoff.',
                              softWrap: false,
                              style: theme.textTheme.bodySmall.copyWith(
                                fontSize: 11.2,
                                color: fg.withAlpha((1.0 - shrink * 1.6).clamp(0.0, 0.85)),
                              ),
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                ),

                // Section 1: Nested Horizontal Scroll
                SliverPersistentHeader(
                  height: 34,
                  pinned: true,
                  builder: (BuildContext context, bool pinned) => _stickyBar(
                    context,
                    '01',
                    'Nested horizontal scroll',
                    'Axis.horizontal',
                  ),
                ),
                SliverToBoxAdapter(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                  child: SizedBox(
                    height: 92,
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      onScrollChanged: (double x) =>
                          setState(() => _horizOffset = x),
                      child: Row(
                        children: <Widget>[
                          for (int i = 0; i < _horizShapes.length; i += 1) ...<Widget>[
                            if (i > 0) const SizedBox(width: 8),
                            InteractiveRegion(
                              focusLabel: 'Horiz ${_horizShapes[i].name}',
                              onTap: () => widget.onAction(_horizShapes[i].name),
                              builder: (
                                BuildContext context,
                                InteractiveRegionState st,
                              ) {
                                return Container(
                                  width: 96,
                                  height: 80,
                                  padding: const EdgeInsets.all(8),
                                  borderRadius: BorderRadius.circular(14),
                                  color: st.hovered
                                      ? scheme.secondaryContainer
                                      : scheme.surfaceContainerHigh,
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: <Widget>[
                                      MaterialShape.preset(
                                        _horizShapes[i],
                                        size: 34,
                                        color: i.isEven
                                            ? scheme.primary
                                            : scheme.tertiary,
                                      ),
                                      const SizedBox(height: 5),
                                      Text(
                                        _horizShapes[i].name,
                                        softWrap: false,
                                        style: theme.textTheme.labelSmall
                                            .copyWith(fontSize: 9.8),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),

                // Section 2: Nested Vertical Scroll Pane (Scroll Handoff!)
                SliverPersistentHeader(
                  height: 34,
                  pinned: true,
                  builder: (BuildContext context, bool pinned) => _stickyBar(
                    context,
                    '02',
                    'Nested vertical scroll pane',
                    'Boundary handoff',
                  ),
                ),
                SliverToBoxAdapter(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                  child: Container(
                    height: 158,
                    borderRadius: BorderRadius.circular(14),
                    color: scheme.surface,
                    borderColor: scheme.outlineVariant.withAlpha(0.6),
                    borderWidth: 1,
                    clipBehavior: Clip.hardEdge,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(8),
                      onScrollChanged: (double y) =>
                          setState(() => _innerVertOffset = y),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          for (int i = 0; i < 10; i += 1) ...<Widget>[
                            if (i > 0) const SizedBox(height: 4),
                            Container(
                              height: 30,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                              ),
                              borderRadius: BorderRadius.circular(8),
                              color: i.isEven
                                  ? scheme.surfaceContainerLow
                                  : scheme.surfaceContainer,
                              child: Row(
                                children: <Widget>[
                                  Container(
                                    width: 6,
                                    height: 6,
                                    borderRadius: BorderRadius.circular(3),
                                    color: scheme.primary,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Inner scroll row #${i + 1} — reaches edge then scrolls outer CustomScrollView',
                                      softWrap: false,
                                      style: theme.textTheme.bodySmall.copyWith(
                                        fontSize: 11.2,
                                        color: scheme.onSurface,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),

                // Section 3: SliverGrid
                SliverPersistentHeader(
                  height: 34,
                  pinned: true,
                  builder: (BuildContext context, bool pinned) => _stickyBar(
                    context,
                    '03',
                    'SliverGrid · 3 columns',
                    '9 items',
                  ),
                ),
                SliverGrid(
                  crossAxisCount: 3,
                  itemCount: _gridShapes.length,
                  itemHeight: 74,
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                  itemBuilder: (BuildContext context, int i) {
                    final MaterialShapeType s = _gridShapes[i];
                    return Container(
                      padding: const EdgeInsets.all(10),
                      borderRadius: BorderRadius.circular(14),
                      color: scheme.surfaceContainerHigh,
                      child: Row(
                        children: <Widget>[
                          MaterialShape.preset(s, size: 34, color: scheme.primary),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  s.name,
                                  softWrap: false,
                                  style: theme.textTheme.labelMediumEmphasized
                                      .copyWith(fontSize: 11.5),
                                ),
                                Text(
                                  'Grid #${i + 1}',
                                  style: theme.textTheme.labelSmall.copyWith(
                                    fontSize: 9.8,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),

                // Section 4: SliverList
                SliverPersistentHeader(
                  height: 34,
                  pinned: true,
                  builder: (BuildContext context, bool pinned) => _stickyBar(
                    context,
                    '04',
                    'SliverList · segmented items',
                    '10 items',
                  ),
                ),
                SliverList(
                  itemCount: 10,
                  spacing: 4,
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 16),
                  itemBuilder: (BuildContext context, int i) {
                    final bool sel = _selectedFeedItem == i;
                    return InteractiveRegion(
                      focusLabel: 'Feed item ${i + 1}',
                      onTap: () {
                        setState(() => _selectedFeedItem = i);
                        widget.onAction('Feed #${i + 1}');
                      },
                      builder: (BuildContext context, InteractiveRegionState st) {
                        return Container(
                          height: 36,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          borderRadius: BorderRadius.circular(sel ? 18 : 10),
                          color: sel
                              ? scheme.secondaryContainer
                              : (st.hovered
                                    ? scheme.surfaceContainerHighest
                                    : scheme.surfaceContainerHigh),
                          child: Row(
                            children: <Widget>[
                              Icon(
                                sel ? Icons.check : Icons.layers,
                                size: 14,
                                color: sel
                                    ? scheme.onSecondaryContainer
                                    : scheme.primary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'SliverList item #${i + 1}',
                                  style: theme.textTheme.labelLargeEmphasized
                                      .copyWith(
                                        fontSize: 12,
                                        color: sel
                                            ? scheme.onSecondaryContainer
                                            : scheme.onSurface,
                                      ),
                                ),
                              ),
                              Text(
                                sel ? 'Selected' : 'Tap',
                                style: theme.textTheme.labelSmall.copyWith(
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 14),
        // Right Inspector: Jump controls & live scroll telemetry
        SizedBox(
          width: 214,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Card(
                radius: 18,
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Icon(Icons.bolt, size: 15, color: scheme.primary),
                        const SizedBox(width: 6),
                        Text(
                          'Scroll jump',
                          style: theme.textTheme.titleSmallEmphasized,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: <Widget>[
                        FilledTonalButton(
                          _t('顶部', 'Top'),
                          size: ButtonSize.xs,
                          onPressed: () => _controller.animateTo(0),
                        ),
                        FilledTonalButton(
                          _t('嵌套区', 'Nested'),
                          size: ButtonSize.xs,
                          onPressed: () => _controller.animateTo(180),
                        ),
                        FilledTonalButton(
                          _t('网格', 'Grid'),
                          size: ButtonSize.xs,
                          onPressed: () => _controller.animateTo(380),
                        ),
                        FilledTonalButton(
                          _t('列表', 'List'),
                          size: ButtonSize.xs,
                          onPressed: () => _controller.animateTo(680),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Card(
                variant: CardVariant.outlined,
                radius: 18,
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      _t('实时滚动遥测', 'Live telemetry'),
                      style: theme.textTheme.titleSmallEmphasized,
                    ),
                    const SizedBox(height: 8),
                    _MetricRow(label: _t('外层 Y', 'Outer Y'), value: '${scrollY.round()} px'),
                    _MetricRow(
                      label: _t('折叠率', 'Collapse'),
                      value: '${(collapseFrac * 100).round()}%',
                    ),
                    _MetricRow(
                      label: _t('横向 X', 'Horiz X'),
                      value: '${_horizOffset.round()} px',
                    ),
                    _MetricRow(
                      label: _t('内层 Y', 'Inner Y'),
                      value: '${_innerVertOffset.round()} px',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: SingleChildScrollView(
                  child: _CodeSnippetCard(
                    title: 'Slivers',
                    showLanguageBadge: false,
                    code: '''CustomScrollView(
  controller: ctrl,
  slivers: [
    SliverAppBar(
      expandedHeight: 116,
      collapsedHeight: 46,
      pinned: true,
      builder: header,
    ),
    SliverPersistentHeader(
      height: 34,
      pinned: true,
      builder: sticky,
    ),
    SliverGrid(
      crossAxisCount: 3,
      children: cards,
    ),
  ],
)''',
                    onAction: widget.onAction,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
