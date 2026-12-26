import 'package:flutter_core/flutter_core.dart';

part 'i18n.dart';
part 'gallery_shell.dart';
part 'pages/overview_page.dart';
part 'pages/controls_page.dart';
part 'pages/expressive_layout_page.dart';
part 'pages/color_page.dart';
part 'pages/typography_page.dart';
part 'pages/slivers_page.dart';
part 'pages/native_page.dart';
part 'pages/window_page.dart';
part 'widgets/badge.dart';
part 'widgets/code_and_links.dart';

const int _defaultSeed = 0xFF6750A4;
const List<String> _surfaceNames = <String>[
  'Lowest',
  'Low',
  'Base',
  'High',
  'Highest',
];

const List<(String, int)> _seedPresets = <(String, int)>[
  ('M3 Purple', 0xFF6750A4),
  ('Indigo', 0xFF3F51B5),
  ('Teal', 0xFF006A6A),
  ('Forest', 0xFF2E7D32),
  ('Amber', 0xFFB26A00),
  ('Coral', 0xFFC62828),
  ('Rose', 0xFFAD1457),
  ('Slate', 0xFF455A64),
];

enum GalleryPage { overview, components, color, typography, shapes, slivers, native, window }

void main() {
  runApp(
    const GalleryApp(),
    title: 'Material 3 Expressive',
    windowSize: const Size(1180, 700),
    minimumSize: const Size(960, 620),
  );
}

String _hex(int argb) =>
    '#${(argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

String _paletteName(M3Palette palette) => switch (palette) {
  M3Palette.primary => 'Primary',
  M3Palette.secondary => 'Secondary',
  M3Palette.tertiary => 'Tertiary',
  M3Palette.neutral => 'Neutral',
  M3Palette.neutralVariant => 'Neutral variant',
  M3Palette.error => 'Error',
};

String _pageTitle(GalleryPage page) => switch (page) {
  GalleryPage.overview => _t('Material 3 Expressive', 'Material 3 Expressive'),
  GalleryPage.components => _t('组件目录', 'Components'),
  GalleryPage.color => _t('色彩系统', 'Color'),
  GalleryPage.typography => _t('排版字体', 'Typography'),
  GalleryPage.shapes => _t('图形与动效', 'Shapes & Motion'),
  GalleryPage.slivers => _t('Slivers 嵌套滚动', 'Slivers & Scroll'),
  GalleryPage.native => _t('原生控件与 WebView', 'Native & WebView'),
  GalleryPage.window => _t('窗口与原生集成', 'Window'),
};

String _pageSubtitle(GalleryPage page) => switch (page) {
  GalleryPage.overview => _t(
    '弹簧物理动效、有机异形几何与紧凑桌面组件。',
    'Spring physics, shape morphing, and expressive desktop components.',
  ),
  GalleryPage.components => _t(
    '完整 Material 3 组件目录与交互式演练场。',
    'Complete Material 3 component catalog with interactive playgrounds.',
  ),
  GalleryPage.color => _t(
    '动态 HCT 色调色板、表面容器层级与对比度检测。',
    'Dynamic HCT tonal palettes, surface containers and contrast-checked roles.',
  ),
  GalleryPage.typography => _t(
    'Material 3 基础与强调字号体系，子像素清晰排版。',
    'Baseline and emphasized Material 3 type roles with subpixel positioning.',
  ),
  GalleryPage.shapes => _t(
    '35 种官方 RoundedPolygon 三次贝塞尔图形与弹簧形变。',
    '35 RoundedPolygon cubic shapes with live ShapeMorph spring transitions.',
  ),
  GalleryPage.slivers => _t(
    '折叠顶栏、吸顶分组、网格/列表与嵌套滚轮无缝交接。',
    'Collapsing SliverAppBar, sticky headers, SliverGrid, SliverList and nested scroll handoff.',
  ),
  GalleryPage.native => _t(
    '三明治分层合成：原生文本框、液态玻璃多样式、应用强调色与 WebView 叠加。',
    'Hybrid 3-layer compositing: native NSTextField, Liquid Glass styles, accent color & WKWebView overlays.',
  ),
  GalleryPage.window => _t(
    '原生桌面窗口控制、玻璃外观、原生菜单与多窗口同步。',
    'Native desktop window controls, chrome styles, and multi-window sync.',
  ),
};

class GalleryApp extends StatefulWidget {
  const GalleryApp({super.key, this.initialPage = GalleryPage.overview});

  final GalleryPage initialPage;

  @override
  State<GalleryApp> createState() => _GalleryAppState();
}

class _GalleryAppState extends State<GalleryApp> {
  late final Signal<GalleryPage> _page = Signal<GalleryPage>(widget.initialPage);
  final Signal<bool> _dark = Signal<bool>(false);
  final Signal<bool> _vibrancy = Signal<bool>(true);
  final Signal<MotionSchemeKind> _motionKind = Signal<MotionSchemeKind>(
    MotionSchemeKind.expressive,
  );
  final Signal<int> _seed = Signal<int>(_defaultSeed);
  final Signal<double> _contrast = Signal<double>(0.0);
  final Signal<M3Palette> _palette = Signal<M3Palette>(M3Palette.primary);
  final Signal<String> _query = Signal<String>('');
  final Signal<String> _lastAction = Signal<String>('Ready');
  final Signal<bool> _checkA = Signal<bool>(true);
  final Signal<bool> _checkB = Signal<bool>(false);
  final Signal<int> _radioValue = Signal<int>(0);
  final Signal<double> _intensity = Signal<double>(0.68);
  final Signal<int> _groupIndex = Signal<int>(0);
  final Signal<int> _connectedIndex = Signal<int>(1);
  final Signal<int> _toolbarIndex = Signal<int>(0);
  final Signal<int> _listIndex = Signal<int>(0);
  final Signal<MaterialShapeType> _selectedShape = Signal<MaterialShapeType>(
    MaterialShapeType.cookie9Sided,
  );
  final Signal<List<GalleryPage>> _history =
      Signal<List<GalleryPage>>(const <GalleryPage>[]);
  final Signal<int> _windowStyle = Signal<int>(0);
  final Signal<bool> _alwaysOnTop = Signal<bool>(false);
  final Signal<int> _companionId = Signal<int>(0);
  String _lastMenuSignature = '';

  @override
  void initState() {
    super.initState();
    CoreBinding.instance.onWindowClosed = (int windowId) {
      if (_companionId.value == windowId) _companionId.value = 0;
    };
    CoreBinding.instance.setNativeAppearance(dark: _dark.value);
    CoreBinding.instance.setAccentColor(_seed.value);
  }

  void _setDark(bool value) {
    _dark.value = value;
    CoreBinding.instance.setNativeAppearance(dark: value);
  }

  void _toggleTheme() => _setDark(!_dark.value);

  void _setLocale(bool zh) {
    if (_galleryZh.value != zh) {
      _galleryZh.value = zh;
      _runAction(zh ? '语言 · 简体中文' : 'Language · English');
    }
  }

  void _syncSystemMenuBar({
    required bool zh,
    required bool dark,
    required MotionSchemeKind motionKind,
    required GalleryPage page,
    required bool hasCompanion,
  }) {
    final String sig = '$zh|$dark|$motionKind|$page|$hasCompanion';
    if (sig == _lastMenuSignature) return;
    _lastMenuSignature = sig;
    final bool isExpressive = motionKind == MotionSchemeKind.expressive;
    String tr(String z, String e) => zh ? z : e;

    CoreBinding.instance.setAppMenu(
      <NativeMenuSection>[
        NativeMenuSection(
          title: 'Material 3 Expressive',
          items: <NativeMenuItem>[
            NativeMenuItem(
              id: 'os:about',
              title: tr('关于 Material 3 Expressive', 'About Material 3 Expressive'),
            ),
            const NativeMenuItem.separator(),
            NativeMenuItem(
              id: 'os:hide',
              title: tr('隐藏应用', 'Hide Material 3 Expressive'),
              shortcut: '⌘H',
            ),
            NativeMenuItem(
              id: 'os:hideOthers',
              title: tr('隐藏其他', 'Hide Others'),
              shortcut: '⌥⌘H',
            ),
            NativeMenuItem(
              id: 'os:showAll',
              title: tr('全部显示', 'Show All'),
            ),
            const NativeMenuItem.separator(),
            NativeMenuItem(
              id: 'os:quit',
              title: tr('退出', 'Quit Material 3 Expressive'),
              shortcut: '⌘Q',
            ),
          ],
        ),
        NativeMenuSection(
          title: tr('编辑', 'Edit'),
          items: <NativeMenuItem>[
            NativeMenuItem(id: 'os:undo', title: tr('撤销', 'Undo'), shortcut: '⌘Z'),
            NativeMenuItem(id: 'os:redo', title: tr('重做', 'Redo'), shortcut: '⇧⌘Z'),
            const NativeMenuItem.separator(),
            NativeMenuItem(id: 'os:cut', title: tr('剪切', 'Cut'), shortcut: '⌘X'),
            NativeMenuItem(id: 'os:copy', title: tr('拷贝', 'Copy'), shortcut: '⌘C'),
            NativeMenuItem(id: 'os:paste', title: tr('粘贴', 'Paste'), shortcut: '⌘V'),
            NativeMenuItem(id: 'os:selectAll', title: tr('全选', 'Select All'), shortcut: '⌘A'),
          ],
        ),
        NativeMenuSection(
          title: tr('视图', 'View'),
          items: <NativeMenuItem>[
            NativeMenuItem(
              id: 'view:dark',
              title: tr('深色模式', 'Dark Mode'),
              checked: dark,
              shortcut: '⌘D',
            ),
            const NativeMenuItem.separator(),
            NativeMenuItem(
              id: 'motion:expressive',
              title: tr('动效 · M3 Expressive 表现力', 'Motion · M3 Expressive'),
              checked: isExpressive,
            ),
            NativeMenuItem(
              id: 'motion:standard',
              title: tr('动效 · M3 Standard 标准', 'Motion · M3 Standard'),
              checked: !isExpressive,
            ),
            const NativeMenuItem.separator(),
            NativeMenuItem(
              id: 'lang:zh',
              title: '简体中文',
              checked: zh,
            ),
            NativeMenuItem(
              id: 'lang:en',
              title: 'English',
              checked: !zh,
            ),
            const NativeMenuItem.separator(),
            NativeMenuItem(
              id: 'accent:system',
              title: tr('重置为系统强调色', 'Reset to System Accent'),
            ),
          ],
        ),
        NativeMenuSection(
          title: tr('导航', 'Navigate'),
          items: <NativeMenuItem>[
            NativeMenuItem(id: 'nav:overview', title: tr('概览', 'Overview'), checked: page == GalleryPage.overview, shortcut: '⌘1'),
            NativeMenuItem(id: 'nav:components', title: tr('组件目录', 'Components'), checked: page == GalleryPage.components, shortcut: '⌘2'),
            NativeMenuItem(id: 'nav:color', title: tr('色彩系统', 'Color'), checked: page == GalleryPage.color, shortcut: '⌘3'),
            NativeMenuItem(id: 'nav:typography', title: tr('排版字体', 'Typography'), checked: page == GalleryPage.typography, shortcut: '⌘4'),
            NativeMenuItem(id: 'nav:shapes', title: tr('图形与动效', 'Shapes & Motion'), checked: page == GalleryPage.shapes, shortcut: '⌘5'),
            NativeMenuItem(id: 'nav:slivers', title: tr('Slivers 嵌套滚动', 'Slivers & Scroll'), checked: page == GalleryPage.slivers, shortcut: '⌘6'),
            NativeMenuItem(id: 'nav:native', title: tr('原生控件与 WebView', 'Native & WebView'), checked: page == GalleryPage.native, shortcut: '⌘7'),
            NativeMenuItem(id: 'nav:window', title: tr('窗口与原生集成', 'Window'), checked: page == GalleryPage.window, shortcut: '⌘8'),
          ],
        ),
        NativeMenuSection(
          title: tr('窗口', 'Window'),
          isWindowMenu: true,
          items: <NativeMenuItem>[
            NativeMenuItem(id: 'os:minimize', title: tr('最小化', 'Minimize'), shortcut: '⌘M'),
            NativeMenuItem(id: 'os:zoom', title: tr('缩放', 'Zoom')),
            NativeMenuItem(id: 'win:fullscreen', title: tr('切换全屏', 'Toggle Full Screen')),
            NativeMenuItem(id: 'win:center', title: tr('居中窗口', 'Center Window')),
            const NativeMenuItem.separator(),
            NativeMenuItem(
              id: 'win:companion',
              title: hasCompanion
                  ? tr('关闭副窗口', 'Close Companion Window')
                  : tr('打开副窗口', 'Open Companion Window'),
            ),
            const NativeMenuItem.separator(),
            NativeMenuItem(id: 'os:close', title: tr('关闭窗口', 'Close'), shortcut: '⌘W'),
          ],
        ),
        NativeMenuSection(
          title: tr('帮助', 'Help'),
          items: <NativeMenuItem>[
            NativeMenuItem(
              id: 'help:m3e',
              title: tr('Material 3 Expressive 官方博客', 'Material 3 Expressive Blog'),
            ),
            NativeMenuItem(
              id: 'help:components',
              title: tr('Material 3 组件规范', 'Material 3 Component Specs'),
            ),
          ],
        ),
      ],
      onSelected: _handleAppMenuAction,
    );
  }

  void _handleAppMenuAction(String id) {
    switch (id) {
      case 'view:dark':
        _toggleTheme();
      case 'motion:expressive':
        _motionKind.value = MotionSchemeKind.expressive;
      case 'motion:standard':
        _motionKind.value = MotionSchemeKind.standard;
      case 'lang:zh':
        _setLocale(true);
      case 'lang:en':
        _setLocale(false);
      case 'accent:system':
        _resetSystemAccent();
      case 'nav:overview':
        _selectTab(GalleryPage.overview);
      case 'nav:components':
        _selectTab(GalleryPage.components);
      case 'nav:color':
        _selectTab(GalleryPage.color);
      case 'nav:typography':
        _selectTab(GalleryPage.typography);
      case 'nav:shapes':
        _selectTab(GalleryPage.shapes);
      case 'nav:slivers':
        _selectTab(GalleryPage.slivers);
      case 'nav:native':
        _selectTab(GalleryPage.native);
      case 'nav:window':
        _selectTab(GalleryPage.window);
      case 'win:fullscreen':
        CoreBinding.instance.toggleFullScreen();
      case 'win:center':
        CoreBinding.instance.centerWindow();
      case 'win:companion':
        if (_companionId.value != 0) {
          _closeCompanion();
        } else {
          _openCompanion();
        }
      case 'help:m3e':
        CoreBinding.instance.openUrl(
          'https://m3.material.io/blog/building-with-m3-expressive',
        );
      case 'help:components':
        CoreBinding.instance.openUrl('https://m3.material.io/components');
    }
  }

  void _setSeed(Color color) {
    _seed.value = color.value;
    CoreBinding.instance.setAccentColor(color.value);
  }

  void _resetSystemAccent() {
    CoreBinding.instance.setAccentColor(null);
    _runAction(_t('已重置为系统强调色', 'Reset to system accent'));
  }

  void _setQuery(String value) {
    // Do NOT jump pages mid-typing (avoids interrupting focus / Chinese IME).
    _query.value = value;
  }

  void _submitQuery(String value) {
    _query.value = value;
    if (value.trim().isNotEmpty && _page.value != GalleryPage.components) {
      _openPage(GalleryPage.components);
    }
  }

  void _runAction(String label) => _lastAction.value = label;

  void _openPage(GalleryPage destination) {
    if (_page.value == destination) return;
    _history.value = <GalleryPage>[..._history.value, _page.value];
    _page.value = destination;
  }

  void _selectTab(GalleryPage destination) {
    _history.value = const <GalleryPage>[];
    _page.value = destination;
  }

  void _goBack() {
    final List<GalleryPage> history = _history.value;
    if (history.isEmpty) return;
    _page.value = history.last;
    _history.value = history.sublist(0, history.length - 1);
  }

  void _setWindowStyle(int style) {
    _windowStyle.value = style;
    CoreBinding.instance.setWindowStyle(WindowChromeStyle.values[style]);
    final int companion = _companionId.value;
    if (companion != 0) {
      CoreBinding.instance.setWindowStyle(
        WindowChromeStyle.values[style],
        windowId: companion,
      );
    }
  }

  void _setAlwaysOnTop(bool value) {
    _alwaysOnTop.value = value;
    CoreBinding.instance.setWindowAlwaysOnTop(value);
    final int companion = _companionId.value;
    if (companion != 0) {
      CoreBinding.instance.setWindowAlwaysOnTop(value, windowId: companion);
    }
  }

  void _openCompanion() {
    final int existing = _companionId.value;
    if (existing != 0) {
      CoreBinding.instance.focusWindow(existing);
      return;
    }
    final int windowId = CoreBinding.instance.openWindow(
      (int window) => _CompanionGallery(state: this),
      title: 'Gallery Companion',
      windowSize: const Size(520, 560),
      minimumSize: const Size(460, 500),
    );
    _companionId.value = windowId;
    CoreBinding.instance.setWindowStyle(
      WindowChromeStyle.values[_windowStyle.value],
      windowId: windowId,
    );
    CoreBinding.instance.setWindowAlwaysOnTop(
      _alwaysOnTop.value,
      windowId: windowId,
    );
    CoreBinding.instance.setNativeAppearance(dark: _dark.value);
  }

  void _focusCompanion() {
    final int companion = _companionId.value;
    if (companion != 0) CoreBinding.instance.focusWindow(companion);
  }

  void _closeCompanion() {
    final int companion = _companionId.value;
    if (companion != 0) CoreBinding.instance.closeWindow(companion);
  }

  Map<SingleActivator, VoidCallback> get _shortcuts =>
      <SingleActivator, VoidCallback>{
        const SingleActivator(<String>{'d'}, primary: true): _toggleTheme,
      };

  Widget _pageBody(GalleryPage page, {required bool dark}) {
    switch (page) {
      case GalleryPage.overview:
        return _OverviewPage(
          motionKind: _motionKind,
          selectedShape: _selectedShape,
          toolbarIndex: _toolbarIndex,
          listIndex: _listIndex,
          intensity: _intensity,
          onMotionChanged: (MotionSchemeKind k) => _motionKind.value = k,
          onShapeChanged: (MaterialShapeType s) => _selectedShape.value = s,
          onToolbarChanged: (int i) => _toolbarIndex.value = i,
          onListChanged: (int i) => _listIndex.value = i,
          onOpen: _openPage,
          onAction: _runAction,
        );
      case GalleryPage.components:
        return _ControlsPage(
          dark: dark,
          vibrancy: _vibrancy.value,
          query: _query,
          lastAction: _lastAction,
          palette: _palette,
          checkA: _checkA,
          checkB: _checkB,
          radioValue: _radioValue,
          intensity: _intensity,
          groupIndex: _groupIndex,
          connectedIndex: _connectedIndex,
          toolbarIndex: _toolbarIndex,
          listIndex: _listIndex,
          onPaletteChanged: (M3Palette value) => _palette.value = value,
          onDarkChanged: _setDark,
          onVibrancyChanged: (bool value) => _vibrancy.value = value,
          onGroupChanged: (int i) => _groupIndex.value = i,
          onConnectedChanged: (int i) => _connectedIndex.value = i,
          onToolbarChanged: (int i) => _toolbarIndex.value = i,
          onListChanged: (int i) => _listIndex.value = i,
          onAction: _runAction,
        );
      case GalleryPage.shapes:
        return _ExpressiveLayoutPage(
          selectedShape: _selectedShape,
          motionKind: _motionKind,
          onSelectShape: (MaterialShapeType s) => _selectedShape.value = s,
          onMotionChanged: (MotionSchemeKind k) => _motionKind.value = k,
          onAction: _runAction,
        );
      case GalleryPage.color:
        return _ColorPage(
          seed: _seed,
          palette: _palette,
          contrast: _contrast,
          onSeedChanged: _setSeed,
          onPaletteChanged: (M3Palette value) => _palette.value = value,
          onContrastChanged: (double value) => _contrast.value = value,
        );
      case GalleryPage.typography:
        return const _TypographyPage();
      case GalleryPage.slivers:
        return _SliversPage(onAction: _runAction);
      case GalleryPage.native:
        return _NativePage(
          dark: dark,
          seed: _seed,
          lastAction: _lastAction,
          onSeedChanged: _setSeed,
          onResetSystemAccent: _resetSystemAccent,
          onAction: _runAction,
        );
      case GalleryPage.window:
        return _WindowPage(
          dark: dark,
          lastAction: _lastAction,
          onAction: _runAction,
          windowStyle: _windowStyle,
          alwaysOnTop: _alwaysOnTop,
          companionId: _companionId,
          motionKind: _motionKind,
          onToggleTheme: _toggleTheme,
          onMotionChanged: (MotionSchemeKind k) => _motionKind.value = k,
          onStyleChanged: _setWindowStyle,
          onAlwaysOnTopChanged: _setAlwaysOnTop,
          onOpenCompanion: _openCompanion,
          onFocusCompanion: _focusCompanion,
          onCloseCompanion: _closeCompanion,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool dark = _dark.value;
    final bool vibrancy = _vibrancy.value;
    final int seedValue = _seed.value;
    final double contrastValue = _contrast.value;
    final GalleryPage page = _page.value;
    final bool isZh = _galleryZh.value;
    final bool canGoBack = _history.value.isNotEmpty;
    final MotionSchemeKind motionKind = _motionKind.value;
    _syncSystemMenuBar(
      zh: isZh,
      dark: dark,
      motionKind: motionKind,
      page: page,
      hasCompanion: _companionId.value != 0,
    );
    final MotionScheme motion = motionKind == MotionSchemeKind.expressive
        ? MotionScheme.expressive
        : MotionScheme.standard;
    final M3ColorScheme scheme = M3ColorScheme.fromSeed(
      seedColor: Color(seedValue),
      dark: dark,
      contrastLevel: contrastValue,
    );
    final MaterialThemeData theme = MaterialThemeData(
      colorScheme: scheme,
      motionScheme: motion,
    );
    final Color background = vibrancy
        ? scheme.surface.withAlpha(dark ? 0.90 : 0.92)
        : scheme.surface;
    return Shortcuts(
      bindings: _shortcuts,
      child: MaterialTheme(
        data: theme,
        child: Container(
          color: background,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _GalleryRail(
                page: page,
                onSelect: _selectTab,
              ),
              Container(width: 1, color: scheme.outlineVariant.withAlpha(0.42)),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      _GalleryHeader(
                        title: _pageTitle(page),
                        subtitle: _pageSubtitle(page),
                        dark: dark,
                        isZh: isZh,
                        query: _query.value,
                        onBack: canGoBack ? _goBack : null,
                        onToggleTheme: _toggleTheme,
                        onSelectLocale: _setLocale,
                        onSearchChanged: _setQuery,
                        onSearchSubmitted: _submitQuery,
                      ),
                      const SizedBox(height: 12),
                      Expanded(
                        child: _pageBody(page, dark: dark),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
