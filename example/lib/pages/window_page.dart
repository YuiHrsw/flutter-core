part of '../main.dart';

class _WindowPage extends StatelessWidget {
  const _WindowPage({
    required this.dark,
    required this.lastAction,
    required this.onAction,
    required this.windowStyle,
    required this.alwaysOnTop,
    required this.companionId,
    required this.motionKind,
    required this.onToggleTheme,
    required this.onMotionChanged,
    required this.onStyleChanged,
    required this.onAlwaysOnTopChanged,
    required this.onOpenCompanion,
    required this.onFocusCompanion,
    required this.onCloseCompanion,
  });

  final bool dark;
  final Signal<String> lastAction;
  final ValueChanged<String> onAction;
  final Signal<int> windowStyle;
  final Signal<bool> alwaysOnTop;
  final Signal<int> companionId;
  final Signal<MotionSchemeKind> motionKind;
  final VoidCallback onToggleTheme;
  final ValueChanged<MotionSchemeKind> onMotionChanged;
  final ValueChanged<int> onStyleChanged;
  final ValueChanged<bool> onAlwaysOnTopChanged;
  final VoidCallback onOpenCompanion;
  final VoidCallback onFocusCompanion;
  final VoidCallback onCloseCompanion;

  void _perform(String label, VoidCallback action) {
    action();
    onAction(label);
  }

  void _showNativePopupMenu([Offset? anchor]) {
    final CoreBinding core = CoreBinding.instance;
    final bool isExpressive = motionKind.value == MotionSchemeKind.expressive;
    final bool hasCompanion = companionId.value != 0;
    core.showNativeMenu(
      position: anchor,
      items: <NativeMenuItem>[
        NativeMenuItem(
          id: 'toggle_theme',
          title: dark
              ? _t('切换至浅色主题', 'Switch to Light theme')
              : _t('切换至深色主题', 'Switch to Dark theme'),
          checked: dark,
          shortcut: '⌘D',
        ),
        const NativeMenuItem.separator(),
        NativeMenuItem(
          id: 'motion_expressive',
          title: _t('动效 · M3 Expressive 表现力', 'Motion · M3 Expressive'),
          checked: isExpressive,
        ),
        NativeMenuItem(
          id: 'motion_standard',
          title: _t('动效 · M3 Standard 标准', 'Motion · M3 Standard'),
          checked: !isExpressive,
        ),
        const NativeMenuItem.separator(),
        NativeMenuItem(
          id: 'center_window',
          title: _t('居中窗口', 'Center window'),
        ),
        NativeMenuItem(
          id: 'toggle_companion',
          title: hasCompanion
              ? _t('关闭副窗口', 'Close companion window')
              : _t('打开副窗口', 'Open companion window'),
        ),
        const NativeMenuItem.separator(),
        NativeMenuItem(
          id: 'copy_metrics',
          title: _t('复制运行时指标', 'Copy runtime metrics'),
        ),
        NativeMenuItem(
          id: 'open_m3_blog',
          title: _t('打开 M3 Expressive 文档…', 'Open M3 Expressive docs…'),
        ),
      ],
      onSelected: (String id) {
        switch (id) {
          case 'toggle_theme':
            onToggleTheme();
            onAction('Menu · Toggle theme');
          case 'motion_expressive':
            onMotionChanged(MotionSchemeKind.expressive);
            onAction('Menu · Expressive motion');
          case 'motion_standard':
            onMotionChanged(MotionSchemeKind.standard);
            onAction('Menu · Standard motion');
          case 'center_window':
            core.centerWindow();
            onAction('Menu · Center window');
          case 'toggle_companion':
            if (companionId.value != 0) {
              onCloseCompanion();
              onAction('Menu · Close companion');
            } else {
              onOpenCompanion();
              onAction('Menu · Open companion');
            }
          case 'copy_metrics':
            final Size v = core.viewport.value;
            core.copyToClipboard(
              'viewport=${v.width.round()}x${v.height.round()} '
              'scale=${core.pixelRatio.value.toStringAsFixed(2)}x '
              'backend=${platformBackend.name}',
            );
            onAction('Menu · Copied metrics');
          case 'open_m3_blog':
            core.openUrl(
              'https://m3.material.io/blog/building-with-m3-expressive',
            );
            onAction('Menu · Opened M3 docs');
        }
      },
    );
    onAction('Native menu opened');
  }

  @override
  Widget build(BuildContext context) {
    final MaterialThemeData theme = MaterialTheme.of(context);
    final M3ColorScheme scheme = theme.colorScheme;
    final CoreBinding core = CoreBinding.instance;
    final Size viewport = core.viewport.value;
    final double ratio = core.pixelRatio.value;
    final int companion = companionId.value;

    return SingleChildScrollView(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            flex: 7,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Card(
                  radius: 20,
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Icon(Icons.window, size: 17, color: scheme.primary),
                          const SizedBox(width: 8),
                          Text(
                            _t('原生窗口控制', 'Native window controls'),
                            style: theme.textTheme.titleSmallEmphasized,
                          ),
                          const Spacer(),
                          const _Badge(label: 'NATIVE HOST'),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _t(
                          '所有窗口命令均通过纯 Dart 的 PlatformBackend 接口路由到原生宿主。',
                          'Window commands route cleanly through the pure-Dart PlatformBackend interface.',
                        ),
                        style: theme.textTheme.bodySmall.copyWith(fontSize: 11.2),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: <Widget>[
                          FilledButton(
                            _t('最小化', 'Minimize'),
                            onPressed: () =>
                                _perform(_t('最小化', 'Minimize'), core.minimizeWindow),
                          ),
                          FilledTonalButton(
                            _t('缩放', 'Zoom'),
                            onPressed: () => _perform(_t('缩放', 'Zoom'), core.zoomWindow),
                          ),
                          OutlinedButton(
                            _t('全屏', 'Full screen'),
                            onPressed: () => _perform(
                              _t('全屏', 'Full screen'),
                              core.toggleFullScreen,
                            ),
                          ),
                          TextButton(
                            _t('居中', 'Center'),
                            onPressed: () =>
                                _perform(_t('居中', 'Center'), core.centerWindow),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: <Widget>[
                          OutlinedButton(
                            _t('默认 1180×700', 'Default 1180×700'),
                            size: ButtonSize.xs,
                            onPressed: () => _perform(
                              _t('默认尺寸', 'Default size'),
                              () => core.setWindowContentSize(
                                const Size(1180, 700),
                              ),
                            ),
                          ),
                          OutlinedButton(
                            _t('紧凑 980×640', 'Compact 980×640'),
                            size: ButtonSize.xs,
                            onPressed: () => _perform(
                              _t('紧凑尺寸', 'Compact size'),
                              () => core.setWindowContentSize(
                                const Size(980, 640),
                              ),
                            ),
                          ),
                          TextButton(
                            _t('修改标题', 'Set title'),
                            size: ButtonSize.xs,
                            onPressed: () => _perform(
                              _t('修改标题', 'Set title'),
                              () => core.setWindowTitle(
                                _t('M3 Expressive · 窗口演示', 'M3 Expressive · Window'),
                              ),
                            ),
                          ),
                          TextButton(
                            _t('恢复标题', 'Reset title'),
                            size: ButtonSize.xs,
                            onPressed: () => _perform(
                              _t('恢复标题', 'Reset title'),
                              () => core.setWindowTitle('Material 3 Expressive'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: <Widget>[
                          Text(
                            _t('窗口材质', 'Chrome style'),
                            style: theme.textTheme.bodySmall.copyWith(
                              fontSize: 12,
                              color: scheme.onSurface,
                            ),
                          ),
                          const SizedBox(width: 10),
                          ConnectedButtonGroup(
                            segments: <String>[
                              _t('毛玻璃', 'Glass'),
                              _t('纯色', 'Solid'),
                            ],
                            selectedIndex: windowStyle.value,
                            onChanged: onStyleChanged,
                            segmentWidth: 66,
                            height: 30,
                          ),
                          const Spacer(),
                          SizedBox(
                            width: 156,
                            child: _InlineSwitch(
                              label: _t('窗口置顶', 'Always on top'),
                              value: alwaysOnTop.value,
                              onChanged: onAlwaysOnTopChanged,
                              focusLabel: _t('窗口置顶', 'Always on top'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: <Widget>[
                          Text(
                            _t('多窗口同步', 'Companion window'),
                            style: theme.textTheme.bodySmall.copyWith(
                              fontSize: 12,
                              color: scheme.onSurface,
                            ),
                          ),
                          const SizedBox(width: 8),
                          _Badge(
                            label: companion == 0
                                ? _t('已关闭', 'CLOSED')
                                : _t('运行中', 'OPEN'),
                          ),
                          const Spacer(),
                          if (companion == 0)
                            FilledTonalButton(
                              _t('打开副窗口', 'Open companion'),
                              icon: Icons.window,
                              size: ButtonSize.xs,
                              onPressed: onOpenCompanion,
                            )
                          else ...<Widget>[
                            OutlinedButton(
                              _t('聚焦', 'Focus'),
                              size: ButtonSize.xs,
                              onPressed: onFocusCompanion,
                            ),
                            const SizedBox(width: 6),
                            TextButton(
                              _t('关闭', 'Close'),
                              size: ButtonSize.xs,
                              onPressed: onCloseCompanion,
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  radius: 20,
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Icon(Icons.menu, size: 17, color: scheme.primary),
                          const SizedBox(width: 8),
                          Text(
                            _t('原生弹出菜单', 'Native popup menu'),
                            style: theme.textTheme.titleSmallEmphasized,
                          ),
                          const Spacer(),
                          const _Badge(label: 'NSMENU'),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _t(
                          '通过 PlatformBackend 弹出真实系统菜单（macOS NSMenu），支持勾选态、快捷键与分隔线。',
                          'Pops up a real OS menu (NSMenu on macOS) with checkmarks, shortcuts and separators through PlatformBackend.',
                        ),
                        style: theme.textTheme.bodySmall.copyWith(fontSize: 11.2),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: <Widget>[
                          FilledButton(
                            _t('弹出原生菜单', 'Pop up native menu'),
                            icon: Icons.menu,
                            onPressed: _showNativePopupMenu,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Semantics(
                              role: SemanticsRole.button,
                              label: _t('右键弹出原生菜单区域', 'Right-click native menu zone'),
                              child: InteractiveRegion(
                                focusLabel: _t('右键弹出原生菜单区域', 'Right-click native menu zone'),
                                onTap: _showNativePopupMenu,
                                onSecondaryTap: (PointerEvent e) =>
                                    _showNativePopupMenu(e.position),
                                builder: (
                                  BuildContext context,
                                  InteractiveRegionState st,
                                ) {
                                  return Container(
                                    height: 38,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                    ),
                                    alignment: Alignment.center,
                                    borderRadius: BorderRadius.circular(12),
                                    color: st.hovered
                                        ? scheme.secondaryContainer
                                        : scheme.surfaceContainerHigh,
                                    borderColor: scheme.outlineVariant,
                                    borderWidth: 1,
                                    child: Text(
                                      _t(
                                        '在此处右键（或左键）弹出 macOS 原生菜单',
                                        'Right-click (or click) anywhere here for OS menu',
                                      ),
                                      softWrap: false,
                                      style: theme.textTheme.labelSmallEmphasized
                                          .copyWith(
                                            fontSize: 10.6,
                                            color: st.hovered
                                                ? scheme.onSecondaryContainer
                                                : scheme.onSurfaceVariant,
                                          ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: <Widget>[
                          Icon(Icons.bolt, size: 13, color: scheme.primary),
                          const SizedBox(width: 6),
                          Text(
                            '${_t('最近操作', 'Last action')} · ${lastAction.value}',
                            style: theme.textTheme.labelSmall.copyWith(
                              fontSize: 10.5,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            flex: 5,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Card(
                  variant: CardVariant.outlined,
                  radius: 20,
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Icon(Icons.info, size: 17, color: scheme.primary),
                          const SizedBox(width: 8),
                          Text(
                            _t('宿主运行时指标', 'Host runtime metrics'),
                            style: theme.textTheme.titleSmallEmphasized,
                          ),
                          const Spacer(),
                          const _Badge(label: 'LIVE'),
                        ],
                      ),
                      const SizedBox(height: 10),
                      _MetricRow(
                        label: _t('视口尺寸', 'Viewport'),
                        value:
                            '${viewport.width.round()} × ${viewport.height.round()}',
                      ),
                      _MetricRow(
                        label: _t('缩放倍率', 'Scale'),
                        value: '${ratio.toStringAsFixed(2)}×',
                      ),
                      _MetricRow(
                        label: _t('主题外观', 'Theme'),
                        value: dark ? _t('深色', 'Dark') : _t('浅色', 'Light'),
                      ),
                      _MetricRow(
                        label: _t('动效方案', 'Motion'),
                        value: motionKind.value == MotionSchemeKind.expressive
                            ? _t('M3 Expressive 表现力', 'M3 Expressive')
                            : _t('M3 Standard 标准', 'M3 Standard'),
                      ),
                      _MetricRow(
                        label: _t('图形后端', 'Backend'),
                        value: platformBackend.name,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _CodeSnippetCard(
                  title: 'Native menu API',
                  code: '''CoreBinding.instance.showNativeMenu(
  position: event.position,
  items: const [
    NativeMenuItem(
      id: 'dark',
      title: 'Dark theme',
      checked: true,
      shortcut: '⌘D',
    ),
    NativeMenuItem.separator(),
    NativeMenuItem(id: 'center', title: 'Center'),
  ],
  onSelected: (id) => handleMenu(id),
);''',
                  onAction: onAction,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricRow extends StatelessWidget {
  const _MetricRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final MaterialThemeData theme = MaterialTheme.of(context);
    final M3ColorScheme scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: <Widget>[
          SizedBox(
            width: 76,
            child: Text(
              label,
              style: theme.textTheme.labelSmall.copyWith(
                fontSize: 10.2,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodySmall.copyWith(
                fontSize: 12,
                color: scheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CompanionGallery extends StatelessWidget {
  const _CompanionGallery({required this.state});

  final _GalleryAppState state;

  @override
  Widget build(BuildContext context) {
    final bool dark = state._dark.value;
    final int seedValue = state._seed.value;
    final double contrastValue = state._contrast.value;
    final double intensity = state._intensity.value;
    final M3ColorScheme scheme = M3ColorScheme.fromSeed(
      seedColor: Color(seedValue),
      dark: dark,
      contrastLevel: contrastValue,
    );
    final MaterialThemeData theme = MaterialThemeData(colorScheme: scheme);
    return Shortcuts(
      bindings: state._shortcuts,
      child: MaterialTheme(
        data: theme,
        child: Container(
          color: scheme.surface.withAlpha(dark ? 0.90 : 0.92),
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  MaterialShape.preset(
                    state._selectedShape.value,
                    size: 32,
                    color: scheme.primary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Companion window',
                          style: theme.textTheme.titleMediumEmphasized,
                        ),
                        Text(
                          'Live Signal sync with main gallery.',
                          style: theme.textTheme.bodySmall.copyWith(
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const _Badge(label: 'LINKED'),
                ],
              ),
              const SizedBox(height: 14),
              Card(
                variant: CardVariant.outlined,
                radius: 18,
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    _InlineSwitch(
                      label: 'Dark appearance',
                      value: dark,
                      onChanged: state._setDark,
                    ),
                    const SizedBox(height: 6),
                    _InlineSwitch(
                      label: 'Always on top',
                      value: state._alwaysOnTop.value,
                      onChanged: state._setAlwaysOnTop,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: <Widget>[
                        Text('Intensity', style: theme.textTheme.bodySmall),
                        const SizedBox(width: 8),
                        Slider(
                          value: intensity,
                          width: 210,
                          onChanged: (double v) => state._intensity.value = v,
                          focusLabel: 'Companion intensity',
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    WavyLinearProgressIndicator(value: intensity, width: 320),
                  ],
                ),
              ),
              const Spacer(),
              Row(
                children: <Widget>[
                  FilledButton(
                    'Focus main',
                    size: ButtonSize.xs,
                    onPressed: () => CoreBinding.instance.focusWindow(
                      CoreBinding.instance.primaryWindowId,
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    'Close companion',
                    size: ButtonSize.xs,
                    onPressed: state._closeCompanion,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
