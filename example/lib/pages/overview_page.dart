part of '../main.dart';

class _OverviewPage extends StatelessWidget {
  const _OverviewPage({
    required this.motionKind,
    required this.selectedShape,
    required this.toolbarIndex,
    required this.listIndex,
    required this.intensity,
    required this.onMotionChanged,
    required this.onShapeChanged,
    required this.onToolbarChanged,
    required this.onListChanged,
    required this.onOpen,
    required this.onAction,
  });

  final Signal<MotionSchemeKind> motionKind;
  final Signal<MaterialShapeType> selectedShape;
  final Signal<int> toolbarIndex;
  final Signal<int> listIndex;
  final Signal<double> intensity;
  final ValueChanged<MotionSchemeKind> onMotionChanged;
  final ValueChanged<MaterialShapeType> onShapeChanged;
  final ValueChanged<int> onToolbarChanged;
  final ValueChanged<int> onListChanged;
  final ValueChanged<GalleryPage> onOpen;
  final ValueChanged<String> onAction;

  static const List<MaterialShapeType> _heroCycle = <MaterialShapeType>[
    MaterialShapeType.cookie9Sided,
    MaterialShapeType.clover4Leaf,
    MaterialShapeType.sunny,
    MaterialShapeType.puffyDiamond,
    MaterialShapeType.heart,
    MaterialShapeType.flower,
  ];

  void _cycleHeroShape() {
    final int idx = _heroCycle.indexOf(selectedShape.value);
    onShapeChanged(_heroCycle[(idx + 1) % _heroCycle.length]);
  }

  @override
  Widget build(BuildContext context) {
    final MaterialThemeData theme = MaterialTheme.of(context);
    final M3ColorScheme scheme = theme.colorScheme;
    final MotionSchemeKind kind = motionKind.value;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // Hero Card inspired by m3.material.io/blog/building-with-m3-expressive
          Card(
            radius: 26,
            padding: const EdgeInsets.fromLTRB(22, 18, 22, 18),
            color: scheme.primaryContainer,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3,
                            ),
                            borderRadius: BorderRadius.circular(99),
                            color: scheme.primary,
                            child: Text(
                              'MATERIAL 3 EXPRESSIVE',
                              style: theme.textTheme.labelSmallEmphasized
                                  .copyWith(
                                    color: scheme.onPrimary,
                                    fontSize: 9.2,
                                    letterSpacing: 0.9,
                                  ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Portable Dart Core · Headless + Metal',
                            style: theme.textTheme.labelSmall.copyWith(
                              color: scheme.onPrimaryContainer.withAlpha(0.75),
                              fontSize: 10.5,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _t(
                          '表现力动效、有机异形几何，\n紧凑优雅的桌面体验。',
                          'Expressive motion, organic shapes,\ncrisp desktop density.',
                        ),
                        style: theme.textTheme.headlineSmallEmphasized.copyWith(
                          color: scheme.onPrimaryContainer,
                          fontSize: 22,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _t(
                          '基于纯 Dart 三次贝塞尔 RoundedPolygon、可重定向弹簧物理、波浪进度条与平台无关宿主抽象。',
                          'True RoundedPolygon cubic geometry, retargetable M3E spring physics, wavy progress and portable platform backends.',
                        ),
                        style: theme.textTheme.bodySmall.copyWith(
                          color: scheme.onPrimaryContainer.withAlpha(0.84),
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: <Widget>[
                          FilledButton(
                            _t('浏览组件', 'Explore components'),
                            icon: Icons.tune,
                            onPressed: () => onOpen(GalleryPage.components),
                          ),
                          FilledTonalButton(
                            _t('35 种图形', '35 shapes'),
                            icon: Icons.sparkles,
                            onPressed: () => onOpen(GalleryPage.shapes),
                          ),
                          ConnectedButtonGroup(
                            segments: <String>[
                              _t('表现力', 'Expressive'),
                              _t('标准', 'Standard'),
                            ],
                            selectedIndex:
                                kind == MotionSchemeKind.expressive ? 0 : 1,
                            segmentWidth: 92,
                            height: 34,
                            onChanged: (int i) => onMotionChanged(
                              i == 0
                                  ? MotionSchemeKind.expressive
                                  : MotionSchemeKind.standard,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 20),
                InteractiveRegion(
                  focusLabel: 'Morph hero shape',
                  onTap: _cycleHeroShape,
                  builder: (BuildContext context, InteractiveRegionState st) {
                    return Container(
                      width: 146,
                      height: 146,
                      alignment: Alignment.center,
                      borderRadius: BorderRadius.circular(24),
                      color: scheme.surface.withAlpha(st.hovered ? 0.52 : 0.36),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          AnimatedMaterialShape(
                            shape: selectedShape.value,
                            size: 92,
                            color: scheme.primary,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _t('点击形变', 'Tap to morph'),
                            style: theme.textTheme.labelSmall.copyWith(
                              color: scheme.onPrimaryContainer.withAlpha(0.8),
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          // 3 compact live interactive showcase cards
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Card(
                  radius: 20,
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Text(
                            _t('悬浮工具栏', 'Floating toolbar'),
                            style: theme.textTheme.titleSmallEmphasized,
                          ),
                          const Spacer(),
                          const _Badge(label: 'M3E'),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _t('胶囊式容器、选中态反馈与配对悬浮按钮。', 'Pill container with active selection and paired FAB.'),
                        style: theme.textTheme.bodySmall.copyWith(fontSize: 11),
                      ),
                      const SizedBox(height: 12),
                      Center(
                        child: FloatingToolbar(
                          actions: const <(IconData, String)>[
                            (Icons.edit, 'Edit'),
                            (Icons.star, 'Star'),
                            (Icons.share, 'Share'),
                            (Icons.bookmark, 'Save'),
                          ],
                          selectedIndex: toolbarIndex.value,
                          onSelected: onToolbarChanged,
                          fabIcon: Icons.plus,
                          fabLabel: 'Quick create',
                          onFabPressed: () => onAction('Toolbar FAB'),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: <Widget>[
                          LoadingIndicator(size: 38),
                          const SizedBox(width: 10),
                          WavyCircularProgressIndicator(
                            value: intensity.value,
                            size: 38,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: WavyLinearProgressIndicator(
                              value: intensity.value,
                              width: 140,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Card(
                  radius: 20,
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Text(
                            'Segmented list',
                            style: theme.textTheme.titleSmallEmphasized,
                          ),
                          const Spacer(),
                          const _Badge(label: 'MORPH'),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Outer 14dp corners, 4dp seams, selected item morphs to pill.',
                        style: theme.textTheme.bodySmall.copyWith(fontSize: 11),
                      ),
                      const SizedBox(height: 10),
                      SegmentedList(
                        items: const <(IconData, String, String)>[
                          (Icons.bolt, 'Spring physics', 'Retargetable 6-token scheme'),
                          (Icons.sparkles, '35 cubic shapes', 'Exact RoundedPolygon paths'),
                          (Icons.window, 'Native desktop', 'Portable backend + headless'),
                        ],
                        selectedIndex: listIndex.value,
                        onSelected: onListChanged,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Card(
                  variant: CardVariant.outlined,
                  radius: 20,
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Text(
                            _t('框架架构', 'Architecture'),
                            style: theme.textTheme.titleSmallEmphasized,
                          ),
                          const Spacer(),
                          const _Badge(label: 'AGENT'),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _t('纯 Dart 便携核心 + 原生混合合成 + 无头验证。', 'Portable Dart core with built-in headless testing.'),
                        style: theme.textTheme.bodySmall.copyWith(fontSize: 11),
                      ),
                      const SizedBox(height: 10),
                      _QuickFeatureRow(
                        icon: Icons.layers,
                        title: _t('三层混合合成', '3-Layer Hybrid Host'),
                        subtitle: _t('Metal 自绘 + 原生视图 + 覆盖层', 'Zero FFI in core & scene'),
                      ),
                      const SizedBox(height: 6),
                      _QuickFeatureRow(
                        icon: Icons.bolt,
                        title: _t('无头截图验证', 'Headless + CoreText PNG'),
                        subtitle: _t('确定性虚拟时钟与真实字体', 'Deterministic virtual clock'),
                      ),
                      const SizedBox(height: 6),
                      _QuickFeatureRow(
                        icon: Icons.info,
                        title: _t('语义树与布局审计', 'Semantics & Audit'),
                        subtitle: _t('JSON 语义树 + 溢出检查', 'JSON tree + overflow linter'),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: <Widget>[
                          OutlinedButton(
                            _t('色彩', 'Color'),
                            size: ButtonSize.xs,
                            onPressed: () => onOpen(GalleryPage.color),
                          ),
                          const SizedBox(width: 6),
                          OutlinedButton(
                            _t('原生', 'Native'),
                            size: ButtonSize.xs,
                            onPressed: () => onOpen(GalleryPage.native),
                          ),
                          const SizedBox(width: 6),
                          OutlinedButton(
                            _t('窗口', 'Window'),
                            size: ButtonSize.xs,
                            onPressed: () => onOpen(GalleryPage.window),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Official M3 Expressive links + Quick start code snippet
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                flex: 5,
                child: Card(
                  variant: CardVariant.outlined,
                  radius: 18,
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Icon(Icons.link, size: 15, color: scheme.primary),
                          const SizedBox(width: 6),
                          Text(
                            _t('Material 3 官方文档', 'Material 3 references'),
                            style: theme.textTheme.titleSmallEmphasized,
                          ),
                          const Spacer(),
                          const _Badge(label: 'M3.MATERIAL.IO'),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _t('官方设计规范、表现力动效文档与组件令牌参考。', 'Official design guidelines, expressive motion specs and component tokens.'),
                        style: theme.textTheme.bodySmall.copyWith(fontSize: 11),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: <Widget>[
                          _LinkChip(
                            label: _t('M3 Expressive 博客', 'M3 Expressive blog'),
                            url:
                                'https://m3.material.io/blog/building-with-m3-expressive',
                            onOpened: onAction,
                          ),
                          _LinkChip(
                            label: _t('组件目录', 'Components catalog'),
                            url: 'https://m3.material.io/components',
                            onOpened: onAction,
                          ),
                          _LinkChip(
                            label: _t('图形库规范', 'Shape library'),
                            url: 'https://m3.material.io/styles/shape/overview',
                            onOpened: onAction,
                          ),
                          _LinkChip(
                            label: _t('弹簧动效物理', 'Motion physics'),
                            url:
                                'https://m3.material.io/styles/motion/overview/how-it-works',
                            onOpened: onAction,
                          ),
                          _LinkChip(
                            label: _t('色彩系统', 'Color system'),
                            url: 'https://m3.material.io/styles/color/roles',
                            onOpened: onAction,
                          ),
                          _LinkChip(
                            label: _t('排版字号', 'Typography scale'),
                            url:
                                'https://m3.material.io/styles/typography/type-scale-tokens',
                            onOpened: onAction,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 7,
                child: _CodeSnippetCard(
                  title: 'Quick start · M3 Expressive theme',
                  code: '''MaterialTheme(
  data: MaterialThemeData(
    colorScheme: M3ColorScheme.fromSeed(seedColor: const Color(0xFF6750A4)),
    motionScheme: MotionScheme.expressive,
  ),
  child: AnimatedMaterialShape(
    shape: MaterialShapeType.cookie9Sided,
    size: 96,
    color: scheme.primary,
  ),
)''',
                  docLabel: 'Getting started',
                  docUrl: 'https://m3.material.io/get-started',
                  onAction: onAction,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickFeatureRow extends StatelessWidget {
  const _QuickFeatureRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final MaterialThemeData theme = MaterialTheme.of(context);
    final M3ColorScheme scheme = theme.colorScheme;
    return Row(
      children: <Widget>[
        Container(
          width: 26,
          height: 26,
          alignment: Alignment.center,
          borderRadius: BorderRadius.circular(8),
          color: scheme.secondaryContainer,
          child: Icon(icon, size: 14, color: scheme.onSecondaryContainer),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                title,
                style: theme.textTheme.labelLargeEmphasized.copyWith(
                  fontSize: 11.8,
                ),
              ),
              Text(
                subtitle,
                style: theme.textTheme.bodySmall.copyWith(fontSize: 10.4),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
