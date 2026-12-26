part of 'main.dart';

class _GalleryRail extends StatelessWidget {
  const _GalleryRail({required this.page, required this.onSelect});

  final GalleryPage page;
  final ValueChanged<GalleryPage> onSelect;

  @override
  Widget build(BuildContext context) {
    final MaterialThemeData theme = MaterialTheme.of(context);
    final M3ColorScheme scheme = theme.colorScheme;
    return Container(
      width: 82,
      color: scheme.surfaceContainerLow.withAlpha(0.92),
      child: Column(
        children: <Widget>[
          const SizedBox(height: 14),
          SizedBox(
            width: 36,
            height: 36,
            child: Stack(
              alignment: Alignment.center,
              children: <Widget>[
                MaterialShape.preset(
                  MaterialShapeType.cookie9Sided,
                  size: 36,
                  color: scheme.primaryContainer,
                ),
                Icon(Icons.layers, size: 17, color: scheme.onPrimaryContainer),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _RailDestination(
            icon: Icons.dashboard,
            label: _t('概览', 'Overview'),
            selected: page == GalleryPage.overview,
            onTap: () => onSelect(GalleryPage.overview),
          ),
          _RailDestination(
            icon: Icons.tune,
            label: _t('组件', 'Components'),
            selected: page == GalleryPage.components,
            onTap: () => onSelect(GalleryPage.components),
          ),
          _RailDestination(
            icon: Icons.palette,
            label: _t('色彩', 'Color'),
            selected: page == GalleryPage.color,
            onTap: () => onSelect(GalleryPage.color),
          ),
          _RailDestination(
            icon: Icons.textFields,
            label: _t('排版', 'Type'),
            selected: page == GalleryPage.typography,
            onTap: () => onSelect(GalleryPage.typography),
          ),
          _RailDestination(
            icon: Icons.sparkles,
            label: _t('图形', 'Shapes'),
            selected: page == GalleryPage.shapes,
            onTap: () => onSelect(GalleryPage.shapes),
          ),
          _RailDestination(
            icon: Icons.viewQuilt,
            label: _t('滚动', 'Slivers'),
            selected: page == GalleryPage.slivers,
            onTap: () => onSelect(GalleryPage.slivers),
          ),
          _RailDestination(
            icon: Icons.layers,
            label: _t('原生', 'Native'),
            selected: page == GalleryPage.native,
            onTap: () => onSelect(GalleryPage.native),
          ),
          _RailDestination(
            icon: Icons.window,
            label: _t('窗口', 'Window'),
            selected: page == GalleryPage.window,
            onTap: () => onSelect(GalleryPage.window),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            borderRadius: BorderRadius.circular(10),
            color: scheme.surfaceContainerHighest,
            child: Text(
              'M3E',
              style: theme.textTheme.labelSmallEmphasized.copyWith(
                fontSize: 9.5,
                color: scheme.primary,
              ),
            ),
          ),
          const SizedBox(height: 14),
        ],
      ),
    );
  }
}

class _RailDestination extends StatelessWidget {
  const _RailDestination({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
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
        builder: (BuildContext context, InteractiveRegionState state) {
          Color indicator = selected
              ? scheme.secondaryContainer
              : state.hovered
              ? Color.mix(scheme.surfaceContainerLow, scheme.onSurface, 0.06)
              : Color.transparent;
          if (state.focused) {
            indicator = selected
                ? Color.mix(scheme.secondaryContainer, scheme.primary, 0.12)
                : Color.mix(scheme.surfaceContainerLow, scheme.primary, 0.10);
          }
          return SizedBox(
            width: 82,
            height: 54,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Container(
                  width: 56,
                  height: 30,
                  alignment: Alignment.center,
                  borderRadius: BorderRadius.circular(15),
                  color: indicator,
                  child: Icon(
                    icon,
                    size: 18,
                    color: selected
                        ? scheme.onSecondaryContainer
                        : scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  label,
                  style:
                      (selected
                              ? theme.textTheme.labelSmallEmphasized
                              : theme.textTheme.labelSmall)
                          .copyWith(
                            fontSize: 10.2,
                            color: selected
                                ? scheme.onSurface
                                : scheme.onSurfaceVariant,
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

class _GalleryHeader extends StatelessWidget {
  const _GalleryHeader({
    required this.title,
    required this.subtitle,
    required this.dark,
    required this.isZh,
    required this.query,
    this.onBack,
    required this.onToggleTheme,
    required this.onSelectLocale,
    required this.onSearchChanged,
    required this.onSearchSubmitted,
  });

  final String title;
  final String subtitle;
  final bool dark;
  final bool isZh;
  final String query;
  final VoidCallback? onBack;
  final VoidCallback onToggleTheme;
  final ValueChanged<bool> onSelectLocale;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<String> onSearchSubmitted;

  void _openLanguageMenu() {
    CoreBinding.instance.showNativeMenu(
      items: <NativeMenuItem>[
        NativeMenuItem(
          id: 'zh',
          title: '简体中文 (Chinese)',
          checked: isZh,
        ),
        NativeMenuItem(
          id: 'en',
          title: 'English',
          checked: !isZh,
        ),
      ],
      onSelected: (String id) {
        onSelectLocale(id == 'zh');
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final MaterialThemeData theme = MaterialTheme.of(context);
    final M3ColorScheme scheme = theme.colorScheme;
    return SizedBox(
      height: 44,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          if (onBack != null) ...<Widget>[
            IconButton(
              Icons.arrowBack,
              size: 32,
              onPressed: onBack,
              focusLabel: _t('返回', 'Back'),
            ),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: theme.textTheme.titleLargeEmphasized.copyWith(
                    fontSize: 19,
                    letterSpacing: -0.2,
                  ),
                ),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall.copyWith(
                    fontSize: 11.2,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          SearchField(
            value: query,
            placeholder: _t('搜索组件，回车直达', 'Search components (Enter)'),
            width: 220,
            height: 32,
            onChanged: onSearchChanged,
            onSubmitted: onSearchSubmitted,
          ),
          const SizedBox(width: 8),
          Semantics(
            role: SemanticsRole.button,
            label: isZh ? '语言选择' : 'Language selector',
            value: isZh ? '简体中文' : 'English',
            child: InteractiveRegion(
              focusLabel: isZh ? '语言选择' : 'Language selector',
              onTap: _openLanguageMenu,
              builder: (BuildContext context, InteractiveRegionState st) {
                return Container(
                  height: 32,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  alignment: Alignment.center,
                  borderRadius: BorderRadius.circular(16),
                  color: st.hovered
                      ? scheme.secondaryContainer
                      : scheme.surfaceContainerHigh,
                  borderColor: scheme.outlineVariant.withAlpha(0.6),
                  borderWidth: 1,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        isZh ? '简体中文' : 'English',
                        softWrap: false,
                        style: theme.textTheme.labelSmallEmphasized.copyWith(
                          fontSize: 10.6,
                          color: st.hovered
                              ? scheme.onSecondaryContainer
                              : scheme.onSurface,
                        ),
                      ),
                      const SizedBox(width: 2),
                      Icon(
                        Icons.expandMore,
                        size: 14,
                        color: st.hovered
                            ? scheme.onSecondaryContainer
                            : scheme.onSurfaceVariant,
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(width: 6),
          IconButton(
            dark ? Icons.sun : Icons.moon,
            size: 32,
            tonal: true,
            onPressed: onToggleTheme,
            focusLabel: dark
                ? _t('切换浅色外观', 'Switch to light appearance')
                : _t('切换深色外观', 'Switch to dark appearance'),
          ),
        ],
      ),
    );
  }
}
