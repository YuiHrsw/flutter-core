part of '../main.dart';

enum ComponentId {
  overview,
  appBars,
  badges,
  commonButtons,
  buttonGroups,
  extendedFabs,
  fabs,
  fabMenu,
  iconButtons,
  splitButton,
  cards,
  carousel,
  checkbox,
  chips,
  datePickers,
  timePickers,
  dialogs,
  divider,
  lists,
  loadingIndicator,
  progressIndicators,
  menus,
  navigationBar,
  navigationDrawer,
  navigationRail,
  tabs,
  radioButton,
  search,
  sheets,
  sliders,
  snackbar,
  switchControl,
  textFields,
  toolbars,
  tooltips,
}

class _ComponentEntry {
  const _ComponentEntry({
    required this.id,
    required this.title,
    required this.summary,
    this.group,
  });

  final ComponentId id;
  final String title;
  final String summary;
  final String? group;
}

const List<_ComponentEntry> _allComponents = <_ComponentEntry>[
  _ComponentEntry(
    id: ComponentId.appBars,
    title: 'App bars',
    summary: 'Display navigation, titles and top-level actions.',
  ),
  _ComponentEntry(
    id: ComponentId.badges,
    title: 'Badges',
    summary: 'Show dynamic status dots and counts on icons.',
  ),
  _ComponentEntry(
    id: ComponentId.commonButtons,
    title: 'Common buttons',
    summary: 'Prompt primary and secondary actions across 5 size scales.',
    group: 'Buttons',
  ),
  _ComponentEntry(
    id: ComponentId.buttonGroups,
    title: 'Button groups',
    summary: 'Organize related actions with expressive spring squeeze.',
    group: 'Buttons',
  ),
  _ComponentEntry(
    id: ComponentId.extendedFabs,
    title: 'Extended FABs',
    summary: 'Icon + label floating actions for primary workflows.',
    group: 'Buttons',
  ),
  _ComponentEntry(
    id: ComponentId.fabs,
    title: 'Floating action buttons',
    summary: 'Prominent circular-square triggers for the key screen action.',
    group: 'Buttons',
  ),
  _ComponentEntry(
    id: ComponentId.fabMenu,
    title: 'FAB menu',
    summary: 'Morphs a FAB into a close trigger revealing pill actions.',
    group: 'Buttons',
  ),
  _ComponentEntry(
    id: ComponentId.iconButtons,
    title: 'Icon buttons',
    summary: 'Compact actions with toggle shape morphing.',
    group: 'Buttons',
  ),
  _ComponentEntry(
    id: ComponentId.splitButton,
    title: 'Split button',
    summary: 'Primary action paired with a morphing dropdown menu.',
    group: 'Buttons',
  ),
  _ComponentEntry(
    id: ComponentId.cards,
    title: 'Cards',
    summary: 'Elevated, filled and outlined surfaces for grouped content.',
  ),
  _ComponentEntry(
    id: ComponentId.carousel,
    title: 'Carousel',
    summary: 'Multi-browse expressive cards that expand on selection.',
  ),
  _ComponentEntry(
    id: ComponentId.checkbox,
    title: 'Checkbox',
    summary: 'Select one or more items from a set.',
  ),
  _ComponentEntry(
    id: ComponentId.chips,
    title: 'Chips',
    summary: 'Compact assist, filter and selection pills.',
  ),
  _ComponentEntry(
    id: ComponentId.datePickers,
    title: 'Date pickers',
    summary: 'Select a date from a structured calendar grid.',
    group: 'Date & time pickers',
  ),
  _ComponentEntry(
    id: ComponentId.timePickers,
    title: 'Time pickers',
    summary: 'Choose an exact hour, minute and AM/PM period.',
    group: 'Date & time pickers',
  ),
  _ComponentEntry(
    id: ComponentId.dialogs,
    title: 'Dialogs',
    summary: 'Provide critical prompts and confirmation choices.',
  ),
  _ComponentEntry(
    id: ComponentId.divider,
    title: 'Divider',
    summary: 'Thin hairlines grouping content in lists and panes.',
  ),
  _ComponentEntry(
    id: ComponentId.lists,
    title: 'Lists',
    summary: 'Standard and M3E segmented lists with pill selection.',
  ),
  _ComponentEntry(
    id: ComponentId.loadingIndicator,
    title: 'Loading indicator',
    summary: 'Animated 7-shape RoundedPolygon morphing wait state.',
    group: 'Loading & progress',
  ),
  _ComponentEntry(
    id: ComponentId.progressIndicators,
    title: 'Progress indicators',
    summary: 'Wavy linear, wavy circular and determinate tracks.',
    group: 'Loading & progress',
  ),
  _ComponentEntry(
    id: ComponentId.menus,
    title: 'Menus',
    summary: 'Display a temporary surface of selectable choices.',
  ),
  _ComponentEntry(
    id: ComponentId.navigationBar,
    title: 'Navigation bar',
    summary: 'Switch between 3–5 top-level destinations.',
    group: 'Navigation',
  ),
  _ComponentEntry(
    id: ComponentId.navigationDrawer,
    title: 'Navigation drawer',
    summary: 'Persistent or modal side list with active pill states.',
    group: 'Navigation',
  ),
  _ComponentEntry(
    id: ComponentId.navigationRail,
    title: 'Navigation rail',
    summary: 'Compact vertical navigation for desktop viewports.',
    group: 'Navigation',
  ),
  _ComponentEntry(
    id: ComponentId.tabs,
    title: 'Tabs',
    summary: 'Organize sibling views under a shared section.',
    group: 'Navigation',
  ),
  _ComponentEntry(
    id: ComponentId.radioButton,
    title: 'Radio button',
    summary: 'Choose exactly one option from a mutually exclusive set.',
  ),
  _ComponentEntry(
    id: ComponentId.search,
    title: 'Search',
    summary: 'Pure-Dart interactive pill search bar with instant filter.',
  ),
  _ComponentEntry(
    id: ComponentId.sheets,
    title: 'Sheets',
    summary: 'Anchored bottom and side surfaces with drag handles.',
  ),
  _ComponentEntry(
    id: ComponentId.sliders,
    title: 'Sliders',
    summary: 'M3E vertical pill handle, track gap and floating value badge.',
  ),
  _ComponentEntry(
    id: ComponentId.snackbar,
    title: 'Snackbar',
    summary: 'Brief feedback banner with optional undo action.',
  ),
  _ComponentEntry(
    id: ComponentId.switchControl,
    title: 'Switch',
    summary: 'Toggle settings with bouncy spring thumb morph.',
  ),
  _ComponentEntry(
    id: ComponentId.textFields,
    title: 'Text fields',
    summary: 'Interactive filled and outlined pure-Dart text inputs.',
  ),
  _ComponentEntry(
    id: ComponentId.toolbars,
    title: 'Toolbars',
    summary: 'Floating pill toolbars paired with contextual FABs.',
  ),
  _ComponentEntry(
    id: ComponentId.tooltips,
    title: 'Tooltips',
    summary: 'Plain and rich contextual hints on hover or focus.',
  ),
];

class _NavTreeEntry {
  const _NavTreeEntry.leaf(this.id, this.label)
    : groupName = null,
      children = null;
  const _NavTreeEntry.group(String name, this.children)
    : id = null,
      label = name,
      groupName = name;

  final ComponentId? id;
  final String label;
  final String? groupName;
  final List<(ComponentId, String)>? children;
}

const List<_NavTreeEntry> _navTree = <_NavTreeEntry>[
  _NavTreeEntry.leaf(ComponentId.overview, 'Components overview'),
  _NavTreeEntry.leaf(ComponentId.appBars, 'App bars'),
  _NavTreeEntry.leaf(ComponentId.badges, 'Badges'),
  _NavTreeEntry.group('Buttons', <(ComponentId, String)>[
    (ComponentId.commonButtons, 'Common buttons'),
    (ComponentId.buttonGroups, 'Button groups'),
    (ComponentId.extendedFabs, 'Extended FABs'),
    (ComponentId.fabs, 'FABs'),
    (ComponentId.fabMenu, 'FAB menu'),
    (ComponentId.iconButtons, 'Icon buttons'),
    (ComponentId.splitButton, 'Split button'),
  ]),
  _NavTreeEntry.leaf(ComponentId.cards, 'Cards'),
  _NavTreeEntry.leaf(ComponentId.carousel, 'Carousel'),
  _NavTreeEntry.leaf(ComponentId.checkbox, 'Checkbox'),
  _NavTreeEntry.leaf(ComponentId.chips, 'Chips'),
  _NavTreeEntry.group('Date & time pickers', <(ComponentId, String)>[
    (ComponentId.datePickers, 'Date pickers'),
    (ComponentId.timePickers, 'Time pickers'),
  ]),
  _NavTreeEntry.leaf(ComponentId.dialogs, 'Dialogs'),
  _NavTreeEntry.leaf(ComponentId.divider, 'Divider'),
  _NavTreeEntry.leaf(ComponentId.lists, 'Lists'),
  _NavTreeEntry.group('Loading & progress', <(ComponentId, String)>[
    (ComponentId.loadingIndicator, 'Loading indicator'),
    (ComponentId.progressIndicators, 'Progress indicators'),
  ]),
  _NavTreeEntry.leaf(ComponentId.menus, 'Menus'),
  _NavTreeEntry.group('Navigation', <(ComponentId, String)>[
    (ComponentId.navigationBar, 'Navigation bar'),
    (ComponentId.navigationDrawer, 'Navigation drawer'),
    (ComponentId.navigationRail, 'Navigation rail'),
    (ComponentId.tabs, 'Tabs'),
  ]),
  _NavTreeEntry.leaf(ComponentId.radioButton, 'Radio button'),
  _NavTreeEntry.leaf(ComponentId.search, 'Search'),
  _NavTreeEntry.leaf(ComponentId.sheets, 'Sheets'),
  _NavTreeEntry.leaf(ComponentId.sliders, 'Sliders'),
  _NavTreeEntry.leaf(ComponentId.snackbar, 'Snackbar'),
  _NavTreeEntry.leaf(ComponentId.switchControl, 'Switch'),
  _NavTreeEntry.leaf(ComponentId.textFields, 'Text fields'),
  _NavTreeEntry.leaf(ComponentId.toolbars, 'Toolbars'),
  _NavTreeEntry.leaf(ComponentId.tooltips, 'Tooltips'),
];

class _ControlsPage extends StatefulWidget {
  const _ControlsPage({
    required this.dark,
    required this.vibrancy,
    required this.query,
    required this.lastAction,
    required this.palette,
    required this.checkA,
    required this.checkB,
    required this.radioValue,
    required this.intensity,
    required this.groupIndex,
    required this.connectedIndex,
    required this.toolbarIndex,
    required this.listIndex,
    required this.onPaletteChanged,
    required this.onDarkChanged,
    required this.onVibrancyChanged,
    required this.onGroupChanged,
    required this.onConnectedChanged,
    required this.onToolbarChanged,
    required this.onListChanged,
    required this.onAction,
  });

  final bool dark;
  final bool vibrancy;
  final Signal<String> query;
  final Signal<String> lastAction;
  final Signal<M3Palette> palette;
  final Signal<bool> checkA;
  final Signal<bool> checkB;
  final Signal<int> radioValue;
  final Signal<double> intensity;
  final Signal<int> groupIndex;
  final Signal<int> connectedIndex;
  final Signal<int> toolbarIndex;
  final Signal<int> listIndex;
  final ValueChanged<M3Palette> onPaletteChanged;
  final ValueChanged<bool> onDarkChanged;
  final ValueChanged<bool> onVibrancyChanged;
  final ValueChanged<int> onGroupChanged;
  final ValueChanged<int> onConnectedChanged;
  final ValueChanged<int> onToolbarChanged;
  final ValueChanged<int> onListChanged;
  final ValueChanged<String> onAction;

  @override
  State<_ControlsPage> createState() => _ControlsPageState();
}

class _ControlsPageState extends State<_ControlsPage> {
  ComponentId _selected = ComponentId.overview;
  final Set<String> _expandedGroups = <String>{'Buttons', 'Loading & progress'};

  // Local interactive state for component playgrounds
  int _tabIndex = 0;
  int _navBarIndex = 0;
  int _drawerIndex = 0;
  int _selectedDay = 27;
  int _hour = 10;
  int _minute = 30;
  bool _isPm = false;
  bool _iconToggle = true;
  bool _snackbarVisible = true;
  String _filledField = 'Material 3 Expressive';
  String _outlinedField = 'flutter-core';
  String _multilineField =
      '支持原生多行换行、中文输入法、垂直滚动与系统右键菜单。\nPress Enter to insert new lines cleanly.';
  String _inlineSearch = '';

  void _selectComponent(ComponentId id) {
    setState(() {
      _selected = id;
      for (final _NavTreeEntry entry in _navTree) {
        if (entry.children != null &&
            entry.children!.any(((ComponentId, String) c) => c.$1 == id)) {
          _expandedGroups.add(entry.groupName!);
        }
      }
    });
  }

  void _toggleGroup(String name) {
    setState(() {
      if (!_expandedGroups.remove(name)) {
        _expandedGroups.add(name);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final MaterialThemeData theme = MaterialTheme.of(context);
    final M3ColorScheme scheme = theme.colorScheme;
    final String rawQuery = widget.query.value.trim().toLowerCase();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // Official m3.material.io-style 2-level secondary component sidebar
        Container(
          width: 192,
          padding: const EdgeInsets.all(8),
          borderRadius: BorderRadius.circular(18),
          color: scheme.surfaceContainerLow,
          borderColor: scheme.outlineVariant.withAlpha(0.45),
          borderWidth: 1,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                for (final _NavTreeEntry entry in _navTree)
                  ..._buildNavEntry(context, entry, rawQuery),
              ],
            ),
          ),
        ),
        const SizedBox(width: 14),
        // Right content area: Overview 3-column grid or dedicated component detail
        Expanded(
          child: SingleChildScrollView(
            child: _selected == ComponentId.overview
                ? _buildOverviewGrid(context, rawQuery)
                : _buildDetailView(context, _selected),
          ),
        ),
      ],
    );
  }

  List<Widget> _buildNavEntry(
    BuildContext context,
    _NavTreeEntry entry,
    String query,
  ) {
    final MaterialThemeData theme = MaterialTheme.of(context);
    final M3ColorScheme scheme = theme.colorScheme;

    if (entry.id != null) {
      if (query.isNotEmpty &&
          entry.id != ComponentId.overview &&
          !entry.label.toLowerCase().contains(query)) {
        return const <Widget>[];
      }
      final bool active = _selected == entry.id;
      return <Widget>[
        _SecondaryNavItem(
          label: entry.label,
          selected: active,
          indent: 0,
          onTap: () => _selectComponent(entry.id!),
        ),
        const SizedBox(height: 2),
      ];
    }

    final List<(ComponentId, String)> children = entry.children!;
    final List<(ComponentId, String)> filtered = query.isEmpty
        ? children
        : children
            .where(
              ((ComponentId, String) c) =>
                  c.$2.toLowerCase().contains(query) ||
                  entry.label.toLowerCase().contains(query),
            )
            .toList(growable: false);
    if (filtered.isEmpty) return const <Widget>[];

    final bool expanded =
        query.isNotEmpty || _expandedGroups.contains(entry.groupName);
    final bool hasSelectedChild =
        children.any(((ComponentId, String) c) => c.$1 == _selected);

    return <Widget>[
      Semantics(
        role: SemanticsRole.button,
        label: entry.label,
        expanded: expanded,
        child: InteractiveRegion(
          focusLabel: entry.label,
          onTap: () => _toggleGroup(entry.groupName!),
          builder: (BuildContext context, InteractiveRegionState st) {
            return Container(
              height: 30,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              borderRadius: BorderRadius.circular(15),
              color: st.hovered
                  ? scheme.onSurface.withAlpha(0.06)
                  : Color.transparent,
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      entry.label,
                      softWrap: false,
                      style: theme.textTheme.labelMedium.copyWith(
                        fontSize: 11.5,
                        fontWeight: hasSelectedChild ? 700 : 500,
                        color: hasSelectedChild
                            ? scheme.primary
                            : scheme.onSurface,
                      ),
                    ),
                  ),
                  Icon(
                    expanded ? Icons.expandLess : Icons.expandMore,
                    size: 14,
                    color: scheme.onSurfaceVariant,
                  ),
                ],
              ),
            );
          },
        ),
      ),
      if (expanded)
        for (final (ComponentId cid, String clabel) in filtered) ...<Widget>[
          const SizedBox(height: 2),
          _SecondaryNavItem(
            label: clabel,
            selected: _selected == cid,
            indent: 14,
            onTap: () => _selectComponent(cid),
          ),
        ],
      const SizedBox(height: 2),
    ];
  }

  Widget _buildOverviewGrid(BuildContext context, String query) {
    final MaterialThemeData theme = MaterialTheme.of(context);
    final M3ColorScheme scheme = theme.colorScheme;
    final List<_ComponentEntry> visible = query.isEmpty
        ? _allComponents
        : _allComponents
            .where(
              (_ComponentEntry e) =>
                  e.title.toLowerCase().contains(query) ||
                  e.summary.toLowerCase().contains(query) ||
                  (e.group?.toLowerCase().contains(query) ?? false),
            )
            .toList(growable: false);

    if (visible.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.only(top: 40),
          child: Text(
            'No Material 3 components match "$query".',
            style: theme.textTheme.bodyMedium.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    final List<Widget> rows = <Widget>[];
    for (int i = 0; i < visible.length; i += 3) {
      if (i > 0) rows.add(const SizedBox(height: 12));
      rows.add(
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            for (int col = 0; col < 3; col += 1) ...<Widget>[
              if (col > 0) const SizedBox(width: 12),
              Expanded(
                child: i + col < visible.length
                    ? _OverviewComponentCard(
                        entry: visible[i + col],
                        preview: _miniPreview(context, visible[i + col].id),
                        onTap: () => _selectComponent(visible[i + col].id),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Text(
              _t('全部 Material 3 组件', 'All Material 3 components'),
              style: theme.textTheme.titleMediumEmphasized.copyWith(
                fontSize: 15,
              ),
            ),
            const Spacer(),
            _Badge(label: '${visible.length} ${_t('个组件', 'COMPONENTS')}'),
          ],
        ),
        const SizedBox(height: 10),
        ...rows,
      ],
    );
  }

  Widget _miniPreview(BuildContext context, ComponentId id) {
    final M3ColorScheme scheme = MaterialTheme.of(context).colorScheme;
    return switch (id) {
      ComponentId.appBars => SizedBox(
        width: 210,
        child: M3AppBar(
          title: 'Inbox',
          actions: <Widget>[
            IconButton(Icons.search, size: 26, onPressed: () {}),
          ],
        ),
      ),
      ComponentId.badges => Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(Icons.notifications, size: 20, color: scheme.onSurface),
          const SizedBox(width: 4),
          const M3Badge(),
          const SizedBox(width: 16),
          Icon(Icons.email, size: 20, color: scheme.onSurface),
          const SizedBox(width: 4),
          const M3Badge(label: '12'),
        ],
      ),
      ComponentId.commonButtons => Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          FilledButton('Edit', icon: Icons.edit, size: ButtonSize.sm, onPressed: () {}),
          const SizedBox(width: 6),
          OutlinedButton('Next', size: ButtonSize.sm, onPressed: () {}),
        ],
      ),
      ComponentId.buttonGroups => ConnectedButtonGroup(
        segments: const <String>['Day', 'Week', 'Mo'],
        selectedIndex: 1,
        segmentWidth: 52,
        height: 30,
        onChanged: (_) {},
      ),
      ComponentId.extendedFabs => ExtendedFloatingActionButton(
        icon: Icons.plus,
        label: 'New task',
        onPressed: () {},
      ),
      ComponentId.fabs => Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          FloatingActionButton(
            icon: Icons.edit,
            size: 38,
            variant: FabVariant.surface,
            onPressed: () {},
          ),
          const SizedBox(width: 8),
          FloatingActionButton(
            icon: Icons.edit,
            size: 46,
            variant: FabVariant.primary,
            onPressed: () {},
          ),
          const SizedBox(width: 8),
          FloatingActionButton(
            icon: Icons.edit,
            size: 38,
            variant: FabVariant.tonal,
            onPressed: () {},
          ),
        ],
      ),
      ComponentId.fabMenu => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            borderRadius: BorderRadius.circular(14),
            color: scheme.tertiaryContainer,
            child: Text(
              'First action',
              style: TextStyle(fontSize: 10.5, color: scheme.onTertiaryContainer, fontWeight: 600),
            ),
          ),
          const SizedBox(height: 5),
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            borderRadius: BorderRadius.circular(15),
            color: scheme.primary,
            child: Icon(Icons.close, size: 15, color: scheme.onPrimary),
          ),
        ],
      ),
      ComponentId.iconButtons => Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          IconButton(Icons.settings, outlined: true, size: 34, onPressed: () {}),
          const SizedBox(width: 6),
          IconButton(Icons.edit, tonal: true, size: 34, onPressed: () {}),
          const SizedBox(width: 6),
          IconButton(Icons.arrowForward, filled: true, size: 34, onPressed: () {}),
        ],
      ),
      ComponentId.splitButton => Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            height: 32,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            alignment: Alignment.center,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(16),
              bottomLeft: Radius.circular(16),
              topRight: Radius.circular(4),
              bottomRight: Radius.circular(4),
            ),
            color: scheme.primary,
            child: Text(
              'Export',
              style: TextStyle(fontSize: 11.5, color: scheme.onPrimary, fontWeight: 600),
            ),
          ),
          const SizedBox(width: 2),
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(4),
              bottomLeft: Radius.circular(4),
              topRight: Radius.circular(16),
              bottomRight: Radius.circular(16),
            ),
            color: scheme.primary,
            child: Icon(Icons.expandMore, size: 16, color: scheme.onPrimary),
          ),
        ],
      ),
      ComponentId.cards => Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 64,
            height: 46,
            borderRadius: BorderRadius.circular(12),
            color: scheme.surfaceContainerLow,
            shadow: BoxShadow(color: scheme.shadow.withAlpha(0.18), blurRadius: 6, offset: const Offset(0, 2)),
          ),
          const SizedBox(width: 8),
          Container(
            width: 64,
            height: 46,
            borderRadius: BorderRadius.circular(12),
            color: scheme.surfaceContainerHighest,
          ),
          const SizedBox(width: 8),
          Container(
            width: 64,
            height: 46,
            borderRadius: BorderRadius.circular(12),
            color: scheme.surface,
            borderColor: scheme.outlineVariant,
            borderWidth: 1,
          ),
        ],
      ),
      ComponentId.carousel => SizedBox(
        width: 196,
        height: 60,
        child: Row(
          children: <Widget>[
            Expanded(
              flex: 5,
              child: Container(
                borderRadius: BorderRadius.circular(14),
                color: scheme.primary,
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              flex: 3,
              child: Container(
                borderRadius: BorderRadius.circular(14),
                color: scheme.secondaryContainer,
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              flex: 2,
              child: Container(
                borderRadius: BorderRadius.circular(14),
                color: scheme.tertiaryContainer,
              ),
            ),
          ],
        ),
      ),
      ComponentId.checkbox => Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Checkbox(value: true, onChanged: (_) {}),
          const SizedBox(width: 8),
          Checkbox(value: false, onChanged: (_) {}),
        ],
      ),
      ComponentId.chips => Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          FilterChip('Selected', selected: true, onSelected: (_) {}),
          const SizedBox(width: 6),
          FilterChip('Filter', selected: false, onSelected: (_) {}),
        ],
      ),
      ComponentId.datePickers => Container(
        width: 150,
        padding: const EdgeInsets.all(8),
        borderRadius: BorderRadius.circular(12),
        color: scheme.surface,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Text('Dec 27', style: TextStyle(fontSize: 12, fontWeight: 700, color: scheme.onSurface)),
            Container(
              width: 24,
              height: 24,
              alignment: Alignment.center,
              borderRadius: BorderRadius.circular(12),
              color: scheme.primary,
              child: Text('27', style: TextStyle(fontSize: 10, color: scheme.onPrimary, fontWeight: 700)),
            ),
          ],
        ),
      ),
      ComponentId.timePickers => Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 40,
            height: 34,
            alignment: Alignment.center,
            borderRadius: BorderRadius.circular(8),
            color: scheme.primaryContainer,
            child: Text('10', style: TextStyle(fontSize: 16, fontWeight: 700, color: scheme.onPrimaryContainer)),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(':', style: TextStyle(fontSize: 16, fontWeight: 700, color: scheme.onSurface)),
          ),
          Container(
            width: 40,
            height: 34,
            alignment: Alignment.center,
            borderRadius: BorderRadius.circular(8),
            color: scheme.surface,
            child: Text('30', style: TextStyle(fontSize: 16, fontWeight: 700, color: scheme.onSurface)),
          ),
        ],
      ),
      ComponentId.dialogs => Container(
        width: 158,
        padding: const EdgeInsets.all(10),
        borderRadius: BorderRadius.circular(14),
        color: scheme.surface,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('Discard draft?', style: TextStyle(fontSize: 11.5, fontWeight: 700, color: scheme.onSurface)),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: <Widget>[
                Text('Cancel', style: TextStyle(fontSize: 10, color: scheme.primary, fontWeight: 600)),
                const SizedBox(width: 8),
                Text('Discard', style: TextStyle(fontSize: 10, color: scheme.primary, fontWeight: 700)),
              ],
            ),
          ],
        ),
      ),
      ComponentId.divider => SizedBox(
        width: 170,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Divider(),
            const SizedBox(height: 14),
            const Divider(indent: 24, endIndent: 24),
          ],
        ),
      ),
      ComponentId.lists => SizedBox(
        width: 184,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              height: 22,
              borderRadius: BorderRadius.circular(11),
              color: scheme.secondaryContainer,
            ),
            const SizedBox(height: 3),
            Container(
              height: 22,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(4),
                topRight: Radius.circular(4),
                bottomLeft: Radius.circular(10),
                bottomRight: Radius.circular(10),
              ),
              color: scheme.surface,
            ),
          ],
        ),
      ),
      ComponentId.loadingIndicator => Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          LoadingIndicator(size: 40),
          const SizedBox(width: 12),
          LoadingIndicator(size: 34, contained: false),
        ],
      ),
      ComponentId.progressIndicators => Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          WavyLinearProgressIndicator(value: 0.68, width: 120, animateWave: false),
          const SizedBox(width: 10),
          WavyCircularProgressIndicator(value: 0.68, size: 34),
        ],
      ),
      ComponentId.menus => Container(
        width: 130,
        padding: const EdgeInsets.all(6),
        borderRadius: BorderRadius.circular(10),
        color: scheme.surface,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Container(
              height: 20,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              alignment: Alignment.centerLeft,
              borderRadius: BorderRadius.circular(6),
              color: scheme.secondaryContainer,
              child: Text('Duplicate', style: TextStyle(fontSize: 10, color: scheme.onSecondaryContainer)),
            ),
            const SizedBox(height: 3),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Text('Archive', style: TextStyle(fontSize: 10, color: scheme.onSurface)),
            ),
          ],
        ),
      ),
      ComponentId.navigationBar => SizedBox(
        width: 196,
        child: M3NavigationBar(
          destinations: const <(IconData, String)>[
            (Icons.dashboard, 'Home'),
            (Icons.star, 'Saved'),
            (Icons.settings, 'Prefs'),
          ],
          selectedIndex: 0,
          onSelected: (_) {},
        ),
      ),
      ComponentId.navigationDrawer => Container(
        width: 150,
        padding: const EdgeInsets.all(6),
        borderRadius: BorderRadius.circular(12),
        color: scheme.surface,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              height: 22,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              alignment: Alignment.centerLeft,
              borderRadius: BorderRadius.circular(11),
              color: scheme.secondaryContainer,
              child: Text('Inbox', style: TextStyle(fontSize: 10, fontWeight: 700, color: scheme.onSecondaryContainer)),
            ),
            const SizedBox(height: 3),
            Container(
              height: 20,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              alignment: Alignment.centerLeft,
              child: Text('Sent', style: TextStyle(fontSize: 10, color: scheme.onSurfaceVariant)),
            ),
          ],
        ),
      ),
      ComponentId.navigationRail => Container(
        width: 46,
        height: 76,
        padding: const EdgeInsets.symmetric(vertical: 8),
        borderRadius: BorderRadius.circular(12),
        color: scheme.surface,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Container(
              width: 30,
              height: 18,
              alignment: Alignment.center,
              borderRadius: BorderRadius.circular(9),
              color: scheme.secondaryContainer,
              child: Icon(Icons.dashboard, size: 12, color: scheme.onSecondaryContainer),
            ),
            Icon(Icons.tune, size: 12, color: scheme.onSurfaceVariant),
            Icon(Icons.palette, size: 12, color: scheme.onSurfaceVariant),
          ],
        ),
      ),
      ComponentId.tabs => SizedBox(
        width: 190,
        child: M3TabBar(
          tabs: const <(IconData?, String)>[
            (null, 'Files'),
            (null, 'Shared'),
            (null, 'Star'),
          ],
          selectedIndex: 0,
          onSelected: (_) {},
        ),
      ),
      ComponentId.radioButton => Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          RadioButton(selected: true, onSelected: () {}),
          const SizedBox(width: 8),
          RadioButton(selected: false, onSelected: () {}),
        ],
      ),
      ComponentId.search => SearchField(
        value: '',
        placeholder: _t('搜索', 'Search'),
        width: 174,
        height: 30,
        useNative: false,
        onChanged: (_) {},
      ),
      ComponentId.sheets => Container(
        width: 168,
        height: 58,
        padding: const EdgeInsets.only(top: 8),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(16),
          topRight: Radius.circular(16),
        ),
        color: scheme.surface,
        child: Column(
          children: <Widget>[
            Container(
              width: 28,
              height: 3.5,
              borderRadius: BorderRadius.circular(2),
              color: scheme.outlineVariant,
            ),
            const SizedBox(height: 10),
            Text('Bottom sheet', style: TextStyle(fontSize: 11, color: scheme.onSurface)),
          ],
        ),
      ),
      ComponentId.sliders => Slider(
        value: 0.64,
        width: 170,
        showValueBadge: false,
        onChanged: (_) {},
      ),
      ComponentId.snackbar => M3Snackbar(message: 'Saved', actionLabel: 'Undo'),
      ComponentId.switchControl => Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Switch(value: true, onChanged: (_) {}),
          const SizedBox(width: 8),
          Switch(value: false, onChanged: (_) {}),
        ],
      ),
      ComponentId.textFields => M3TextField(
        label: _t('标签', 'Label'),
        value: _t('输入文本', 'Input text'),
        width: 170,
        useNative: false,
        onChanged: (_) {},
      ),
      ComponentId.toolbars => FloatingToolbar(
        actions: const <(IconData, String)>[
          (Icons.edit, 'Edit'),
          (Icons.star, 'Star'),
          (Icons.share, 'Share'),
        ],
        selectedIndex: 0,
        onSelected: (_) {},
      ),
      ComponentId.tooltips => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        borderRadius: BorderRadius.circular(8),
        color: scheme.inverseSurface,
        child: Text(
          'Plain tooltip',
          style: TextStyle(fontSize: 11, color: scheme.inverseOnSurface),
        ),
      ),
      ComponentId.overview => const SizedBox.shrink(),
    };
  }

  Widget _buildDetailView(BuildContext context, ComponentId id) {
    final MaterialThemeData theme = MaterialTheme.of(context);
    final M3ColorScheme scheme = theme.colorScheme;
    final _ComponentEntry entry = _allComponents.firstWhere(
      (_ComponentEntry e) => e.id == id,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            TextButton(
              _t('全部组件', 'All components'),
              icon: Icons.arrowBack,
              size: ButtonSize.xs,
              onPressed: () => _selectComponent(ComponentId.overview),
            ),
            const Spacer(),
            _Badge(label: '${_t('最近', 'Last')} · ${widget.lastAction.value}'),
          ],
        ),
        const SizedBox(height: 6),
        Card(
          radius: 22,
          padding: const EdgeInsets.all(16),
          color: scheme.primaryContainer.withAlpha(0.55),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      entry.title,
                      style: theme.textTheme.headlineSmallEmphasized.copyWith(
                        fontSize: 20,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      entry.summary,
                      style: theme.textTheme.bodySmall.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              _LinkChip(
                label: 'M3 Spec',
                url: _componentSpecUrl(id),
                onOpened: widget.onAction,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _buildComponentPlayground(context, id),
        const SizedBox(height: 12),
        _CodeSnippetCard(
          title: '${entry.title} · Usage',
          code: _componentCodeSnippet(id),
          docLabel: 'Docs',
          docUrl: _componentSpecUrl(id),
          onAction: widget.onAction,
        ),
      ],
    );
  }

  String _componentSpecUrl(ComponentId id) {
    const String base = 'https://m3.material.io/components';
    return switch (id) {
      ComponentId.overview => base,
      ComponentId.appBars => '$base/top-app-bar/overview',
      ComponentId.badges => '$base/badges/overview',
      ComponentId.commonButtons => '$base/buttons/overview',
      ComponentId.buttonGroups => '$base/button-groups/overview',
      ComponentId.extendedFabs => '$base/extended-fab/overview',
      ComponentId.fabs => '$base/floating-action-button/overview',
      ComponentId.fabMenu => '$base/floating-action-button/overview',
      ComponentId.iconButtons => '$base/icon-buttons/overview',
      ComponentId.splitButton => '$base/split-button/overview',
      ComponentId.cards => '$base/cards/overview',
      ComponentId.carousel => '$base/carousel/overview',
      ComponentId.checkbox => '$base/checkbox/overview',
      ComponentId.chips => '$base/chips/overview',
      ComponentId.datePickers => '$base/date-pickers/overview',
      ComponentId.timePickers => '$base/time-pickers/overview',
      ComponentId.dialogs => '$base/dialogs/overview',
      ComponentId.divider => '$base/divider/overview',
      ComponentId.lists => '$base/lists/overview',
      ComponentId.loadingIndicator => '$base/loading-indicator/overview',
      ComponentId.progressIndicators => '$base/progress-indicators/overview',
      ComponentId.menus => '$base/menus/overview',
      ComponentId.navigationBar => '$base/navigation-bar/overview',
      ComponentId.navigationDrawer => '$base/navigation-drawer/overview',
      ComponentId.navigationRail => '$base/navigation-rail/overview',
      ComponentId.tabs => '$base/tabs/overview',
      ComponentId.radioButton => '$base/radio-button/overview',
      ComponentId.search => '$base/search/overview',
      ComponentId.sheets => '$base/bottom-sheets/overview',
      ComponentId.sliders => '$base/sliders/overview',
      ComponentId.snackbar => '$base/snackbar/overview',
      ComponentId.switchControl => '$base/switch/overview',
      ComponentId.textFields => '$base/text-fields/overview',
      ComponentId.toolbars => '$base/toolbars/overview',
      ComponentId.tooltips => '$base/tooltips/overview',
    };
  }

  String _componentCodeSnippet(ComponentId id) {
    return switch (id) {
      ComponentId.appBars => '''M3AppBar(
  title: 'Workspace',
  onLeadingPressed: () => navigateBack(),
  actions: [IconButton(Icons.search, onPressed: openSearch)],
)''',
      ComponentId.badges => '''Row(children: [
  Icon(Icons.notifications, size: 22, color: scheme.onSurface),
  const M3Badge(count: 12),
])''',
      ComponentId.commonButtons => '''Row(children: [
  FilledButton('Publish', icon: Icons.plus, onPressed: publish),
  FilledTonalButton('Preview', onPressed: preview),
  OutlinedButton('Cancel', onPressed: cancel),
])''',
      ComponentId.buttonGroups => '''ConnectedButtonGroup(
  segments: const ['Day', 'Week', 'Month'],
  selectedIndex: index,
  onChanged: (i) => setState(() => index = i),
)''',
      ComponentId.extendedFabs => '''ExtendedFab(
  label: 'New task',
  icon: Icons.plus,
  onPressed: createTask,
)''',
      ComponentId.fabs => '''ExpressiveFab(
  icon: Icons.edit,
  label: 'Compose',
  size: FabSize.medium,
  onPressed: compose,
)''',
      ComponentId.fabMenu => '''ExpressiveFabMenu(
  expanded: expanded,
  onToggle: () => setState(() => expanded = !expanded),
  items: const [
    (Icons.edit, 'New doc'),
    (Icons.folder, 'New folder'),
  ],
  onItemSelected: handleItem,
)''',
      ComponentId.iconButtons => '''IconButton(
  Icons.favorite,
  selected: liked,
  variant: IconButtonVariant.tonal,
  onPressed: () => setState(() => liked = !liked),
)''',
      ComponentId.splitButton => '''SplitButton(
  label: 'Export PNG',
  icon: Icons.download,
  menuExpanded: open,
  onPrimaryPressed: exportNow,
  onMenuToggle: () => setState(() => open = !open),
  menuItems: const ['Export PNG', 'Export SVG', 'Copy tokens'],
  onMenuSelected: handleExport,
)''',
      ComponentId.cards => '''Card(
  variant: CardVariant.filled,
  radius: 20,
  padding: const EdgeInsets.all(16),
  child: Text('Expressive surface container'),
)''',
      ComponentId.carousel => '''M3Carousel(
  selectedIndex: selected,
  onSelected: (i) => setState(() => selected = i),
  items: const [
    M3CarouselItem(title: 'Cookie', subtitle: '9-sided', shape: MaterialShapeType.cookie9Sided),
    M3CarouselItem(title: 'Sunny', subtitle: 'Scallop', shape: MaterialShapeType.sunny),
  ],
)''',
      ComponentId.checkbox => '''Checkbox(
  value: checked,
  onChanged: (v) => setState(() => checked = v),
)''',
      ComponentId.chips => '''FilterChip(
  label: 'Expressive',
  selected: active,
  onSelected: (v) => setState(() => active = v),
)''',
      ComponentId.datePickers => '''M3DatePicker(
  selectedDay: day,
  onDaySelected: (d) => setState(() => day = d),
)''',
      ComponentId.timePickers => '''M3TimePicker(
  hour: hour,
  minute: minute,
  isPm: isPm,
  onChanged: (h, m, pm) => updateTime(h, m, pm),
)''',
      ComponentId.dialogs => '''M3DialogCard(
  title: 'Discard draft?',
  body: 'Unsaved edits will be lost.',
  confirmLabel: 'Discard',
  onConfirm: discard,
  onCancel: close,
)''',
      ComponentId.divider => '''const M3Divider(thickness: 1, indent: 12, endIndent: 12)''',
      ComponentId.lists => '''SegmentedListItem(
  title: 'Motion physics',
  subtitle: 'Expressive spring tokens',
  leading: Icon(Icons.sparkles, size: 18, color: scheme.primary),
  position: SegmentedItemPosition.top,
  selected: true,
  onTap: openMotion,
)''',
      ComponentId.loadingIndicator => '''LoadingIndicator(size: 48, contained: true)''',
      ComponentId.progressIndicators => '''Column(children: [
  WavyLinearProgressIndicator(value: 0.68, width: 220),
  LinearProgressIndicator(value: 0.68, width: 220),
  WavyCircularProgressIndicator(value: 0.68, size: 42),
  CircularProgressIndicator(value: 0.68, size: 42),
])''',
      ComponentId.menus => '''// Use M3MenuCard for in-canvas menus, or CoreBinding.instance.showNativeMenu
// for native OS context menus (NSMenu on macOS).
M3MenuCard(
  items: const ['Duplicate', 'Archive', 'Delete'],
  onSelected: handleAction,
)''',
      ComponentId.navigationBar => '''M3NavigationBar(
  destinations: const [
    (Icons.dashboard, 'Home'),
    (Icons.star, 'Saved'),
    (Icons.settings, 'Settings'),
  ],
  selectedIndex: tab,
  onSelected: (i) => setState(() => tab = i),
)''',
      ComponentId.navigationDrawer => '''// M3 Navigation Drawer uses pill-shaped secondaryContainer indicators
Container(
  borderRadius: BorderRadius.circular(18),
  color: scheme.secondaryContainer,
  child: Text('Inbox', style: theme.textTheme.labelLargeEmphasized),
)''',
      ComponentId.navigationRail => '''// Compact vertical Navigation Rail with pill active indicator
Column(children: [
  IconButton(Icons.dashboard, selected: true, onPressed: openHome),
  IconButton(Icons.palette, selected: false, onPressed: openColor),
])''',
      ComponentId.tabs => '''M3TabBar(
  tabs: const [(null, 'Overview'), (null, 'Specs'), (null, 'Tokens')],
  selectedIndex: tab,
  onSelected: (i) => setState(() => tab = i),
)''',
      ComponentId.radioButton => '''RadioButton(
  selected: choice == 0,
  onSelected: () => setState(() => choice = 0),
)''',
      ComponentId.search => '''SearchField(
  value: query,
  placeholder: 'Search components',
  onChanged: (v) => setState(() => query = v),
)''',
      ComponentId.sheets => '''// M3 Sheet container with 24pt top radius and drag handle
Container(
  borderRadius: const BorderRadius.only(
    topLeft: Radius.circular(24),
    topRight: Radius.circular(24),
  ),
  color: scheme.surfaceContainerLow,
  child: sheetBody,
)''',
      ComponentId.sliders => '''Slider(
  value: intensity,
  width: 240,
  onChanged: (v) => setState(() => intensity = v),
)''',
      ComponentId.snackbar => '''M3Snackbar(
  message: 'Palette synced to all windows',
  actionLabel: 'Undo',
  onAction: undo,
)''',
      ComponentId.switchControl => '''Switch(
  value: enabled,
  onChanged: (v) => setState(() => enabled = v),
)''',
      ComponentId.textFields => '''// Single-line hybrid field + multi-line scrollable text area
Column(children: [
  M3TextField(
    label: 'Project name',
    value: name,
    onChanged: (v) => setState(() => name = v),
  ),
  M3TextArea(
    label: 'Notes',
    value: notes,
    maxLines: 4,
    onChanged: (v) => setState(() => notes = v),
  ),
])''',
      ComponentId.toolbars => '''FloatingToolbar(
  actions: const [
    (Icons.edit, 'Edit'),
    (Icons.star, 'Star'),
    (Icons.share, 'Share'),
  ],
  selectedIndex: index,
  onSelected: (i) => setState(() => index = i),
  fabIcon: Icons.plus,
  onFabPressed: createNew,
)''',
      ComponentId.tooltips => '''Container(
  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
  borderRadius: BorderRadius.circular(8),
  color: scheme.inverseSurface,
  child: Text('Plain tooltip', style: TextStyle(color: scheme.inverseOnSurface)),
)''',
      ComponentId.overview => '',
    };
  }

  Widget _buildComponentPlayground(BuildContext context, ComponentId id) {
    final MaterialThemeData theme = MaterialTheme.of(context);
    final M3ColorScheme scheme = theme.colorScheme;
    final TextStyle label = theme.textTheme.bodySmall.copyWith(
      color: scheme.onSurface,
      fontSize: 12,
    );

    Widget section(String title, Widget child) {
      return Card(
        radius: 18,
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(title, style: theme.textTheme.titleSmallEmphasized),
            const SizedBox(height: 10),
            child,
          ],
        ),
      );
    }

    switch (id) {
      case ComponentId.appBars:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            section(
              'Small top app bar',
              M3AppBar(
                title: 'Workspace',
                onLeadingPressed: () => widget.onAction('Back'),
                actions: <Widget>[
                  IconButton(Icons.search, size: 32, onPressed: () => widget.onAction('Search')),
                  IconButton(Icons.moreVert, size: 32, onPressed: () => widget.onAction('More')),
                ],
              ),
            ),
            const SizedBox(height: 10),
            section(
              'Center-aligned top app bar',
              M3AppBar(
                title: 'Material 3',
                centered: true,
                leadingIcon: Icons.dashboard,
                onLeadingPressed: () => widget.onAction('Menu'),
                actions: <Widget>[
                  IconButton(Icons.settings, tonal: true, size: 32, onPressed: () => widget.onAction('Settings')),
                ],
              ),
            ),
          ],
        );

      case ComponentId.badges:
        return section(
          'Dot & numeric badges',
          Wrap(
            spacing: 24,
            runSpacing: 12,
            children: <Widget>[
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(Icons.notifications, size: 22, color: scheme.onSurface),
                  const SizedBox(width: 4),
                  const M3Badge(),
                  const SizedBox(width: 8),
                  Text('Unread indicator', style: label),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(Icons.email, size: 22, color: scheme.onSurface),
                  const SizedBox(width: 4),
                  const M3Badge(label: '4'),
                  const SizedBox(width: 8),
                  Text('Small count', style: label),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(Icons.chat, size: 22, color: scheme.onSurface),
                  const SizedBox(width: 4),
                  const M3Badge(label: '99+'),
                  const SizedBox(width: 8),
                  Text('Overflow count', style: label),
                ],
              ),
            ],
          ),
        );

      case ComponentId.commonButtons:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            section(
              'Emphasis hierarchy',
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  FilledButton('Filled', icon: Icons.edit, onPressed: () => widget.onAction('Filled')),
                  FilledTonalButton('Tonal', icon: Icons.tune, onPressed: () => widget.onAction('Tonal')),
                  ElevatedButton('Elevated', onPressed: () => widget.onAction('Elevated')),
                  OutlinedButton('Outlined', onPressed: () => widget.onAction('Outlined')),
                  TextButton('Text', onPressed: () => widget.onAction('Text')),
                  const FilledButton('Disabled'),
                ],
              ),
            ),
            const SizedBox(height: 10),
            section(
              '5 Expressive size tokens (XS – XL) & square shape morph',
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: <Widget>[
                  FilledTonalButton('XS', size: ButtonSize.xs, onPressed: () => widget.onAction('XS')),
                  FilledTonalButton('SM', size: ButtonSize.sm, onPressed: () => widget.onAction('SM')),
                  FilledButton('MD', size: ButtonSize.md, onPressed: () => widget.onAction('MD')),
                  FilledButton('LG', size: ButtonSize.lg, shape: ButtonShape.square, onPressed: () => widget.onAction('LG')),
                  FilledButton('XL', size: ButtonSize.xl, icon: Icons.sparkles, shape: ButtonShape.square, onPressed: () => widget.onAction('XL')),
                ],
              ),
            ),
          ],
        );

      case ComponentId.buttonGroups:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            section(
              'Standard button group',
              StandardButtonGroup(
                items: const <(IconData, String)>[
                  (Icons.alarm, 'Alarm'),
                  (Icons.timer, 'Timer'),
                  (Icons.stopwatch, 'Clock'),
                  (Icons.hourglass, 'Focus'),
                ],
                selectedIndex: widget.groupIndex.value,
                onSelected: (int i) {
                  widget.onGroupChanged(i);
                  widget.onAction('Standard group $i');
                },
              ),
            ),
            const SizedBox(height: 10),
            section(
              'Connected button group (pill morph on selection)',
              ConnectedButtonGroup(
                segments: const <String>['Day', 'Week', 'Month', 'Year'],
                selectedIndex: widget.connectedIndex.value,
                segmentWidth: 74,
                onChanged: (int i) {
                  widget.onConnectedChanged(i);
                  widget.onAction('Connected $i');
                },
              ),
            ),
          ],
        );

      case ComponentId.extendedFabs:
        return section(
          'Extended FAB variants',
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: <Widget>[
              ExtendedFloatingActionButton(
                icon: Icons.plus,
                label: 'New task',
                variant: FabVariant.primary,
                onPressed: () => widget.onAction('Primary EFAB'),
              ),
              ExtendedFloatingActionButton(
                icon: Icons.edit,
                label: 'Compose',
                variant: FabVariant.tonal,
                onPressed: () => widget.onAction('Tonal EFAB'),
              ),
              ExtendedFloatingActionButton(
                icon: Icons.sparkles,
                label: 'Generate',
                variant: FabVariant.surface,
                onPressed: () => widget.onAction('Surface EFAB'),
              ),
            ],
          ),
        );

      case ComponentId.fabs:
        return section(
          'FAB sizes & color roles',
          Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              FloatingActionButton(icon: Icons.edit, size: 40, variant: FabVariant.surface, focusLabel: 'Small FAB', onPressed: () => widget.onAction('Small FAB')),
              FloatingActionButton(icon: Icons.plus, size: 48, variant: FabVariant.primary, focusLabel: 'Medium FAB', onPressed: () => widget.onAction('Medium FAB')),
              FloatingActionButton(icon: Icons.sparkles, size: 58, variant: FabVariant.tonal, focusLabel: 'Large FAB', onPressed: () => widget.onAction('Large FAB')),
            ],
          ),
        );

      case ComponentId.fabMenu:
        return section(
          'Interactive FAB menu',
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'Tap the FAB to morph its rounded square into a circular close trigger and reveal stacked pill actions.',
                  style: label,
                ),
              ),
              const SizedBox(width: 16),
              FabMenu(
                initiallyExpanded: true,
                items: const <(IconData, String)>[
                  (Icons.email, 'Document'),
                  (Icons.chat, 'Message'),
                  (Icons.folder, 'Folder'),
                ],
                onSelected: widget.onAction,
              ),
            ],
          ),
        );

      case ComponentId.iconButtons:
        return section(
          'Standard, Filled, Tonal, Outlined & toggle morph',
          Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              IconButton(Icons.settings, focusLabel: 'Standard icon', onPressed: () => widget.onAction('Standard icon')),
              IconButton(Icons.edit, tonal: true, focusLabel: 'Tonal icon', onPressed: () => widget.onAction('Tonal icon')),
              IconButton(Icons.arrowForward, filled: true, focusLabel: 'Filled icon', onPressed: () => widget.onAction('Filled icon')),
              IconButton(Icons.bookmark, outlined: true, focusLabel: 'Outlined icon', onPressed: () => widget.onAction('Outlined icon')),
              IconButton(
                Icons.favorite,
                tonal: true,
                selected: _iconToggle,
                focusLabel: 'Toggle favorite',
                onPressed: () {
                  setState(() => _iconToggle = !_iconToggle);
                  widget.onAction(_iconToggle ? 'Favorited' : 'Unfavorited');
                },
              ),
              IconButton(Icons.alarm, tonal: true, shape: ButtonShape.square, size: 42, focusLabel: 'Square icon', onPressed: () => widget.onAction('Square icon')),
            ],
          ),
        );

      case ComponentId.splitButton:
        return section(
          'Interactive split button',
          SplitButton(
            label: 'Export',
            icon: Icons.download,
            menuItems: const <String>[
              'Export PNG',
              'Export SVG',
              'Copy tokens',
            ],
            onPrimaryPressed: () => widget.onAction('Export'),
            onMenuSelected: widget.onAction,
          ),
        );

      case ComponentId.cards:
        return Row(
          children: <Widget>[
            Expanded(
              child: Card(
                variant: CardVariant.elevated,
                radius: 16,
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('Elevated', style: theme.textTheme.titleSmallEmphasized),
                    const SizedBox(height: 4),
                    Text('Subtle shadow separation.', style: theme.textTheme.bodySmall.copyWith(fontSize: 11)),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Card(
                variant: CardVariant.filled,
                radius: 16,
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('Filled', style: theme.textTheme.titleSmallEmphasized),
                    const SizedBox(height: 4),
                    Text('Tonal surface container.', style: theme.textTheme.bodySmall.copyWith(fontSize: 11)),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Card(
                variant: CardVariant.outlined,
                radius: 16,
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('Outlined', style: theme.textTheme.titleSmallEmphasized),
                    const SizedBox(height: 4),
                    Text('Uniform 1px SDF border.', style: theme.textTheme.bodySmall.copyWith(fontSize: 11)),
                  ],
                ),
              ),
            ),
          ],
        );

      case ComponentId.carousel:
        return section(
          'Multi-browse expressive carousel (click any card)',
          M3Carousel(
            items: <(String, String, Color, Color)>[
              ('Spring physics', '6 official M3E tokens', scheme.primaryContainer, scheme.onPrimaryContainer),
              ('35 Shapes', 'Cubic RoundedPolygon', scheme.secondaryContainer, scheme.onSecondaryContainer),
              ('HCT Color', 'Dynamic tonal ramps', scheme.tertiaryContainer, scheme.onTertiaryContainer),
              ('Headless', 'Agent-friendly PNGs', scheme.surfaceContainerHighest, scheme.onSurface),
            ],
          ),
        );

      case ComponentId.checkbox:
        return section(
          'Checkbox states',
          Wrap(
            spacing: 18,
            runSpacing: 8,
            children: <Widget>[
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Checkbox(
                    value: widget.checkA.value,
                    focusLabel: 'Baseline grid',
                    onChanged: (bool v) => widget.checkA.value = v,
                  ),
                  const SizedBox(width: 4),
                  Text('Baseline grid', style: label),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Checkbox(
                    value: widget.checkB.value,
                    focusLabel: 'Snap pixels',
                    onChanged: (bool v) => widget.checkB.value = v,
                  ),
                  const SizedBox(width: 4),
                  Text('Snap pixels', style: label),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const Checkbox(value: true, focusLabel: 'Disabled checked'),
                  const SizedBox(width: 4),
                  Text('Disabled', style: label.copyWith(color: scheme.onSurfaceVariant)),
                ],
              ),
            ],
          ),
        );

      case ComponentId.chips:
        return section(
          'Filter & selection chips',
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final M3Palette p in M3Palette.values)
                FilterChip(
                  _paletteName(p),
                  selected: widget.palette.value == p,
                  onSelected: (_) => widget.onPaletteChanged(p),
                ),
            ],
          ),
        );

      case ComponentId.datePickers:
        return section(
          'Calendar date picker',
          M3DatePicker(
            selectedDay: _selectedDay,
            onDaySelected: (int day) {
              setState(() => _selectedDay = day);
              widget.onAction('Dec $day');
            },
          ),
        );

      case ComponentId.timePickers:
        return section(
          'Input time picker',
          M3TimePicker(
            hour: _hour,
            minute: _minute,
            isPm: _isPm,
            onHourChanged: (int h) => setState(() => _hour = h),
            onMinuteChanged: (int m) => setState(() => _minute = m),
            onPeriodChanged: (bool pm) => setState(() => _isPm = pm),
          ),
        );

      case ComponentId.dialogs:
        return section(
          'Basic alert dialog surface',
          Container(
            width: 320,
            padding: const EdgeInsets.all(18),
            borderRadius: BorderRadius.circular(24),
            color: scheme.surfaceContainerHigh,
            shadow: BoxShadow(
              color: scheme.shadow.withAlpha(0.18),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(Icons.sparkles, size: 20, color: scheme.secondary),
                const SizedBox(height: 8),
                Text('Apply Material 3 Expressive?', style: theme.textTheme.titleMediumEmphasized),
                const SizedBox(height: 6),
                Text(
                  'Updates spring physics, shape morphing and emphasized tokens across all open windows.',
                  style: theme.textTheme.bodySmall.copyWith(fontSize: 11.5),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: <Widget>[
                    TextButton('Cancel', size: ButtonSize.xs, onPressed: () => widget.onAction('Dialog cancel')),
                    const SizedBox(width: 6),
                    FilledButton('Apply', size: ButtonSize.xs, onPressed: () => widget.onAction('Dialog apply')),
                  ],
                ),
              ],
            ),
          ),
        );

      case ComponentId.divider:
        return section(
          'Full-width, inset & vertical dividers',
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text('Full-width divider', style: label),
              const SizedBox(height: 8),
              const Divider(),
              const SizedBox(height: 12),
              Text('Inset divider (24dp)', style: label),
              const SizedBox(height: 8),
              const Divider(indent: 24, endIndent: 24),
              const SizedBox(height: 12),
              SizedBox(
                height: 28,
                child: Row(
                  children: <Widget>[
                    Text('Left pane', style: label),
                    const SizedBox(width: 12),
                    const Divider(axis: Axis.vertical),
                    const SizedBox(width: 12),
                    Text('Right pane', style: label),
                  ],
                ),
              ),
            ],
          ),
        );

      case ComponentId.lists:
        return section(
          'M3E Segmented list (click any row to morph to pill)',
          SegmentedList(
            items: const <(IconData, String, String)>[
              (Icons.notifications, 'Notifications', 'Spring motion alerts enabled'),
              (Icons.palette, 'Dynamic theme', 'HCT tonal palette synced'),
              (Icons.settings, 'Desktop density', 'Compact 34dp controls active'),
              (Icons.window, 'Native chrome', 'AppKit glass & solid modes'),
            ],
            selectedIndex: widget.listIndex.value,
            onSelected: (int i) {
              widget.onListChanged(i);
              widget.onAction('List $i');
            },
          ),
        );

      case ComponentId.loadingIndicator:
        return section(
          '7-shape RoundedPolygon morphing loaders',
          Row(
            children: <Widget>[
              LoadingIndicator(size: 52, contained: true),
              const SizedBox(width: 18),
              LoadingIndicator(size: 44, contained: false),
              const SizedBox(width: 18),
              LoadingIndicator(size: 38, contained: true, color: scheme.tertiary),
            ],
          ),
        );

      case ComponentId.progressIndicators:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            section(
              'Progress value',
              Row(
                children: <Widget>[
                  Text('Value', style: label),
                  const SizedBox(width: 10),
                  Slider(
                    value: widget.intensity.value,
                    width: 240,
                    focusLabel: 'Progress slider',
                    onChanged: (double v) => widget.intensity.value = v,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    '${(widget.intensity.value * 100).round()}%',
                    style: theme.textTheme.labelMediumEmphasized,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            section(
              'Standard progress indicators (determinate & indeterminate)',
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      CircularProgressIndicator(
                        value: widget.intensity.value,
                        size: 42,
                      ),
                      const SizedBox(width: 16),
                      const CircularProgressIndicator(size: 42),
                      const SizedBox(width: 20),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            LinearProgressIndicator(value: widget.intensity.value),
                            const SizedBox(height: 12),
                            const LinearProgressIndicator(),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            section(
              'Expressive wavy progress indicators (clean non-overlapping track gap)',
              Row(
                children: <Widget>[
                  WavyCircularProgressIndicator(
                    value: widget.intensity.value,
                    size: 46,
                  ),
                  const SizedBox(width: 18),
                  WavyLinearProgressIndicator(
                    value: widget.intensity.value,
                    width: 300,
                  ),
                ],
              ),
            ),
          ],
        );

      case ComponentId.menus:
        return section(
          'Expressive menu surface',
          Container(
            width: 210,
            padding: const EdgeInsets.all(6),
            borderRadius: BorderRadius.circular(14),
            color: scheme.surfaceContainerHigh,
            borderColor: scheme.outlineVariant.withAlpha(0.6),
            borderWidth: 1,
            shadow: BoxShadow(color: scheme.shadow.withAlpha(0.16), blurRadius: 12, offset: const Offset(0, 4)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                for (final (IconData ic, String title, String sc) in const <(IconData, String, String)>[
                  (Icons.edit, 'Rename', '⌘R'),
                  (Icons.share, 'Share link', '⇧⌘S'),
                  (Icons.download, 'Export PNG', '⌘E'),
                ])
                  InteractiveRegion(
                    focusLabel: title,
                    onTap: () => widget.onAction(title),
                    builder: (BuildContext context, InteractiveRegionState st) {
                      return Container(
                        height: 32,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        borderRadius: BorderRadius.circular(8),
                        color: st.hovered ? scheme.secondaryContainer : Color.transparent,
                        child: Row(
                          children: <Widget>[
                            Icon(ic, size: 15, color: scheme.onSurfaceVariant),
                            const SizedBox(width: 8),
                            Expanded(child: Text(title, style: label)),
                            Text(sc, style: theme.textTheme.labelSmall.copyWith(fontSize: 10)),
                          ],
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
        );

      case ComponentId.navigationBar:
        return section(
          'Navigation bar',
          SizedBox(
            width: 380,
            child: M3NavigationBar(
              destinations: const <(IconData, String)>[
                (Icons.dashboard, 'Home'),
                (Icons.sparkles, 'Explore'),
                (Icons.bookmark, 'Library'),
                (Icons.settings, 'Settings'),
              ],
              selectedIndex: _navBarIndex,
              onSelected: (int i) => setState(() => _navBarIndex = i),
            ),
          ),
        );

      case ComponentId.navigationDrawer:
        return section(
          'Navigation drawer',
          Container(
            width: 220,
            padding: const EdgeInsets.all(10),
            borderRadius: BorderRadius.circular(18),
            color: scheme.surfaceContainerLow,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 4, 10, 8),
                  child: Text('MAILBOX', style: theme.textTheme.labelSmall.copyWith(letterSpacing: 1.0)),
                ),
                for (int i = 0; i < 3; i += 1) ...<Widget>[
                  _SecondaryNavItem(
                    label: const <String>['Inbox', 'Drafts', 'Archive'][i],
                    selected: _drawerIndex == i,
                    indent: 0,
                    onTap: () => setState(() => _drawerIndex = i),
                  ),
                  const SizedBox(height: 2),
                ],
              ],
            ),
          ),
        );

      case ComponentId.navigationRail:
        return section(
          'Compact desktop navigation rail',
          Text(
            'The live 82px Navigation Rail on the far left of this window uses M3 active pill indicators, Material Symbols icons and keyboard focus states.',
            style: label,
          ),
        );

      case ComponentId.tabs:
        return section(
          'Primary tabs',
          M3TabBar(
            tabs: const <(IconData?, String)>[
              (Icons.dashboard, 'Overview'),
              (Icons.tune, 'Specs'),
              (Icons.sparkles, 'Motion'),
            ],
            selectedIndex: _tabIndex,
            onSelected: (int i) => setState(() => _tabIndex = i),
          ),
        );

      case ComponentId.radioButton:
        return section(
          'Radio button group',
          Wrap(
            spacing: 18,
            runSpacing: 8,
            children: <Widget>[
              for (int i = 0; i < 3; i += 1)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    RadioButton(
                      selected: widget.radioValue.value == i,
                      focusLabel: const <String>['Compact', 'Standard', 'Comfortable'][i],
                      onSelected: () => widget.radioValue.value = i,
                    ),
                    const SizedBox(width: 4),
                    Text(const <String>['Compact', 'Standard', 'Comfortable'][i], style: label),
                  ],
                ),
            ],
          ),
        );

      case ComponentId.search:
        return section(
          'Pure-Dart pill search bar',
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SearchField(
                value: _inlineSearch,
                placeholder: 'Click and type to test pure-Dart input',
                width: 320,
                onChanged: (String v) => setState(() => _inlineSearch = v),
              ),
              const SizedBox(height: 8),
              Text(
                _inlineSearch.isEmpty
                    ? 'Current query: (empty)'
                    : 'Current query: "$_inlineSearch"',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        );

      case ComponentId.sheets:
        return section(
          'Bottom sheet surface with drag handle',
          Container(
            width: 340,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(24),
              topRight: Radius.circular(24),
              bottomLeft: Radius.circular(12),
              bottomRight: Radius.circular(12),
            ),
            color: scheme.surfaceContainerLow,
            borderColor: scheme.outlineVariant.withAlpha(0.5),
            borderWidth: 1,
            child: Column(
              children: <Widget>[
                Container(
                  width: 34,
                  height: 4,
                  borderRadius: BorderRadius.circular(2),
                  color: scheme.onSurfaceVariant.withAlpha(0.4),
                ),
                const SizedBox(height: 12),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text('Share workspace', style: theme.textTheme.titleSmallEmphasized),
                    ),
                    FilledButton('Copy link', size: ButtonSize.xs, onPressed: () => widget.onAction('Copy link')),
                  ],
                ),
              ],
            ),
          ),
        );

      case ComponentId.sliders:
        return section(
          'M3E Vertical-handle slider',
          Row(
            children: <Widget>[
              Text('Intensity', style: label),
              const SizedBox(width: 12),
              Slider(
                value: widget.intensity.value,
                width: 260,
                focusLabel: 'Intensity',
                onChanged: (double v) => widget.intensity.value = v,
              ),
              const SizedBox(width: 10),
              Text(
                '${(widget.intensity.value * 100).round()}%',
                style: theme.textTheme.labelMediumEmphasized,
              ),
            ],
          ),
        );

      case ComponentId.snackbar:
        return section(
          'Floating snackbar',
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (_snackbarVisible)
                M3Snackbar(
                  message: 'Theme tokens updated',
                  actionLabel: 'Undo',
                  onAction: () => widget.onAction('Undo'),
                  onDismiss: () => setState(() => _snackbarVisible = false),
                )
              else
                FilledTonalButton(
                  'Show snackbar',
                  size: ButtonSize.xs,
                  onPressed: () => setState(() => _snackbarVisible = true),
                ),
            ],
          ),
        );

      case ComponentId.switchControl:
        return section(
          'Expressive spring switches',
          Wrap(
            spacing: 24,
            runSpacing: 10,
            children: <Widget>[
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text('Dark mode', style: label),
                  const SizedBox(width: 8),
                  Switch(value: widget.dark, focusLabel: 'Dark mode', onChanged: widget.onDarkChanged),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text('Glass vibrancy', style: label),
                  const SizedBox(width: 8),
                  Switch(value: widget.vibrancy, focusLabel: 'Glass vibrancy', onChanged: widget.onVibrancyChanged),
                ],
              ),
            ],
          ),
        );

      case ComponentId.textFields:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            section(
              _t('单行填充与描边输入框', 'Filled & Outlined text fields'),
              Wrap(
                spacing: 14,
                runSpacing: 12,
                children: <Widget>[
                  M3TextField(
                    label: 'Filled field',
                    value: _filledField,
                    variant: TextFieldVariant.filled,
                    leadingIcon: Icons.edit,
                    supportingText: _t('自绘 M3 外壳 + 原生 NSTextField', 'Self-drawn M3 shell + native NSTextField'),
                    onChanged: (String v) => setState(() => _filledField = v),
                  ),
                  M3TextField(
                    label: 'Outlined field',
                    value: _outlinedField,
                    variant: TextFieldVariant.outlined,
                    leadingIcon: Icons.search,
                    supportingText: _t('支持中文输入法与右键菜单', 'Native IME & right-click menu'),
                    onChanged: (String v) => setState(() => _outlinedField = v),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            section(
              _t('多行输入块 (M3TextArea)', 'Multi-line text area (M3TextArea)'),
              Wrap(
                spacing: 14,
                runSpacing: 12,
                children: <Widget>[
                  M3TextArea(
                    label: _t('描边多行文本块', 'Outlined notes'),
                    value: _multilineField,
                    placeholder: _t('输入多行内容，回车换行…', 'Type multi-line notes…'),
                    supportingText: _t('原生 NSScrollView + NSTextView，支持回车换行与滚轮滚动', 'Native scrollable NSTextView with Enter newlines'),
                    width: 340,
                    maxLines: 4,
                    onChanged: (String v) =>
                        setState(() => _multilineField = v),
                  ),
                  M3TextArea(
                    label: _t('填充多行文本块', 'Filled notes'),
                    value: _multilineField,
                    variant: TextFieldVariant.filled,
                    placeholder: _t('填充样式多行输入…', 'Filled multi-line input…'),
                    supportingText: '${_multilineField.length} ${_t('字', 'chars')}',
                    width: 340,
                    maxLines: 4,
                    onChanged: (String v) =>
                        setState(() => _multilineField = v),
                  ),
                ],
              ),
            ),
          ],
        );

      case ComponentId.toolbars:
        return section(
          'Floating pill toolbar paired with FAB',
          FloatingToolbar(
            actions: const <(IconData, String)>[
              (Icons.arrowBack, 'Previous'),
              (Icons.arrowForward, 'Next'),
              (Icons.creditCard, 'Card'),
              (Icons.moreVert, 'More'),
            ],
            selectedIndex: widget.toolbarIndex.value,
            onSelected: (int i) {
              widget.onToolbarChanged(i);
              widget.onAction('Toolbar $i');
            },
            fabIcon: Icons.plus,
            fabLabel: 'Toolbar create',
            onFabPressed: () => widget.onAction('Toolbar FAB'),
          ),
        );

      case ComponentId.tooltips:
        return section(
          'Plain & Rich tooltips',
          Wrap(
            spacing: 16,
            runSpacing: 12,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                borderRadius: BorderRadius.circular(6),
                color: scheme.inverseSurface,
                child: Text(
                  'Toggle dark appearance (⌘D)',
                  style: theme.textTheme.labelSmall.copyWith(color: scheme.inverseOnSurface),
                ),
              ),
              Container(
                width: 240,
                padding: const EdgeInsets.all(12),
                borderRadius: BorderRadius.circular(14),
                color: scheme.surfaceContainerHigh,
                borderColor: scheme.outlineVariant.withAlpha(0.6),
                borderWidth: 1,
                shadow: BoxShadow(color: scheme.shadow.withAlpha(0.14), blurRadius: 10, offset: const Offset(0, 3)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('Rich tooltip', style: theme.textTheme.labelLargeEmphasized),
                    const SizedBox(height: 3),
                    Text(
                      'Explains expressive spring tokens and supports a follow-up action.',
                      style: theme.textTheme.bodySmall.copyWith(fontSize: 11),
                    ),
                    const SizedBox(height: 6),
                    TextButton('Learn more', size: ButtonSize.xs, onPressed: () => widget.onAction('Tooltip action')),
                  ],
                ),
              ),
            ],
          ),
        );

      case ComponentId.overview:
        return const SizedBox.shrink();
    }
  }
}

class _SecondaryNavItem extends StatelessWidget {
  const _SecondaryNavItem({
    required this.label,
    required this.selected,
    required this.indent,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final double indent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final MaterialThemeData theme = MaterialTheme.of(context);
    final M3ColorScheme scheme = theme.colorScheme;
    return Semantics(
      role: SemanticsRole.tab,
      label: label,
      selected: selected,
      child: InteractiveRegion(
        focusLabel: label,
        onTap: onTap,
        builder: (BuildContext context, InteractiveRegionState st) {
          final Color bg = selected
              ? scheme.secondaryContainer
              : (st.hovered
                    ? scheme.onSurface.withAlpha(0.06)
                    : Color.transparent);
          return Container(
            height: 30,
            padding: EdgeInsets.only(left: 10 + indent, right: 10),
            alignment: Alignment.centerLeft,
            borderRadius: BorderRadius.circular(15),
            color: bg,
            child: Text(
              label,
              softWrap: false,
              style: theme.textTheme.labelMedium.copyWith(
                fontSize: 11.4,
                fontWeight: selected ? 700 : 500,
                color: selected
                    ? scheme.onSecondaryContainer
                    : scheme.onSurfaceVariant,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _OverviewComponentCard extends StatelessWidget {
  const _OverviewComponentCard({
    required this.entry,
    required this.preview,
    required this.onTap,
  });

  final _ComponentEntry entry;
  final Widget preview;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final MaterialThemeData theme = MaterialTheme.of(context);
    final M3ColorScheme scheme = theme.colorScheme;
    return Semantics(
      role: SemanticsRole.button,
      label: 'Open ${entry.title}',
      child: InteractiveRegion(
        focusLabel: 'Open ${entry.title}',
        onTap: onTap,
        builder: (BuildContext context, InteractiveRegionState st) {
          return Container(
            borderRadius: BorderRadius.circular(18),
            color: st.hovered
                ? scheme.surfaceContainerHigh
                : scheme.surfaceContainerLow,
            borderColor: st.hovered
                ? scheme.primary.withAlpha(0.5)
                : scheme.outlineVariant.withAlpha(0.45),
            borderWidth: 1,
            clipBehavior: Clip.hardEdge,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Container(
                  height: 98,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.all(10),
                  color: scheme.primaryContainer.withAlpha(0.42),
                  child: preview,
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 11),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        entry.title,
                        softWrap: false,
                        style: theme.textTheme.titleSmallEmphasized.copyWith(
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        entry.summary,
                        style: theme.textTheme.bodySmall.copyWith(
                          fontSize: 10.6,
                          color: scheme.onSurfaceVariant,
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
    );
  }
}

class _InlineSwitch extends StatelessWidget {
  const _InlineSwitch({
    required this.label,
    required this.value,
    required this.onChanged,
    this.focusLabel,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;
  final String? focusLabel;

  @override
  Widget build(BuildContext context) {
    final MaterialThemeData theme = MaterialTheme.of(context);
    final M3ColorScheme scheme = theme.colorScheme;
    return Row(
      children: <Widget>[
        Text(
          label,
          style: theme.textTheme.bodySmall.copyWith(
            color: scheme.onSurfaceVariant,
            fontSize: 12,
          ),
        ),
        const Spacer(),
        Switch(
          value: value,
          onChanged: onChanged,
          focusLabel: focusLabel ?? label,
        ),
      ],
    );
  }
}
