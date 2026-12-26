part of '../main.dart';

class _NativePage extends StatefulWidget {
  const _NativePage({
    required this.dark,
    required this.seed,
    required this.lastAction,
    required this.onSeedChanged,
    required this.onResetSystemAccent,
    required this.onAction,
  });

  final bool dark;
  final Signal<int> seed;
  final Signal<String> lastAction;
  final ValueChanged<Color> onSeedChanged;
  final VoidCallback onResetSystemAccent;
  final ValueChanged<String> onAction;

  @override
  State<_NativePage> createState() => _NativePageState();
}

class _NativePageState extends State<_NativePage> {
  final WebViewController _webController = WebViewController();
  String _outlinedText = '试试中文输入法 · 右键查词/翻译';
  String _multilineText = '多行原生 NSTextView 输入块：\n支持回车换行、中文输入法、选区拖拽与系统右键菜单。';
  String _urlInput = 'https://m3.material.io/blog/building-with-m3-expressive';
  String _webTitle = '';
  String _lastJsMessage = '';
  bool _webLoading = false;
  bool _showOverlayMenu = false;
  bool _showOverlayDialog = false;
  int _glassShapeIndex = 0;

  static const List<MaterialShapeType> _glassShapes = <MaterialShapeType>[
    MaterialShapeType.sunny,
    MaterialShapeType.cookie9Sided,
    MaterialShapeType.flower,
    MaterialShapeType.clover4Leaf,
    MaterialShapeType.heart,
  ];

  String _demoHtml(bool dark) {
    final String bg = dark ? '#18151f' : '#fdf8ff';
    final String card = dark ? '#241f2e' : '#ffffff';
    final String text = dark ? '#ede7f6' : '#1d1b20';
    final String sub = dark ? '#bdb4cb' : '#49454f';
    final String accent = dark ? '#d0bcff' : '#6750a4';
    final String accentFg = dark ? '#381e72' : '#ffffff';
    return '''<!doctype html>
<html>
<head>
<meta charset="utf-8" />
<meta name="viewport" content="width=device-width,initial-scale=1" />
<title>WKWebView 分层叠加演示</title>
<style>
  * { box-sizing: border-box; font-family: -apple-system, BlinkMacSystemFont, "PingFang SC", "SF Pro Text", sans-serif; }
  body { margin: 0; padding: 18px; background: $bg; color: $text; }
  .hero { background: $card; border-radius: 16px; padding: 16px; border: 1px solid rgba(128,128,160,0.22); }
  h2 { margin: 0 0 6px; font-size: 15.5px; font-weight: 700; }
  p { margin: 0 0 12px; font-size: 12.5px; line-height: 1.55; color: $sub; }
  .row { display: flex; gap: 8px; flex-wrap: wrap; margin-bottom: 12px; }
  button {
    border: none; border-radius: 99px; padding: 7px 14px; font-size: 12px; font-weight: 600;
    background: $accent; color: $accentFg; cursor: pointer;
  }
  button.sec { background: rgba(128,128,160,0.16); color: $text; }
  input {
    width: 100%; padding: 8px 11px; border-radius: 10px; font-size: 12.5px;
    border: 1px solid rgba(128,128,160,0.35); background: transparent; color: $text;
    outline: none;
  }
  #log { margin-top: 10px; font-size: 11.5px; color: $sub; font-family: Menlo, monospace; }
  .grid { display: grid; grid-template-columns: repeat(2, 1fr); gap: 10px; margin-top: 12px; }
  .tile { background: $card; border-radius: 12px; padding: 12px; border: 1px solid rgba(128,128,160,0.18); font-size: 12px; line-height: 1.45; }
</style>
</head>
<body>
  <div class="hero">
    <h2>macOS 原生 WKWebView · 三明治分层合成</h2>
    <p>可直接滚动、选字、右键调出 WebKit 菜单，或点击上方 <b>叠加菜单 / 叠加弹窗</b> 体验自绘 Metal 浮层盖在网页上方并精准拦截点击。</p>
    <div class="row">
      <button onclick="sendMsg('WebKit JS 消息 (' + new Date().toLocaleTimeString() + ')')">JS → Dart 通信</button>
      <button class="sec" onclick="sendMsg('计数：' + (++window._c))">点击计数</button>
    </div>
    <input id="webInput" placeholder="WebKit HTML 输入框 — 支持原生中文输入法与右键菜单" />
    <div id="log">就绪 · window.webkit.messageHandlers.flutterCore 已连接</div>
  </div>
  <div class="grid">
    <div class="tile"><b>Layer 0 · 底层 Metal</b><br/>绘制卡片、渐变与动画图形，供液态玻璃实时折射。</div>
    <div class="tile"><b>Layer 1 · 原生视图层</b><br/>真实 WKWebView / NSTextField / 液态玻璃，带裁剪与圆角。</div>
    <div class="tile"><b>Layer 2 · 顶层 Metal</b><br/>按需启用透明覆盖层，精准路由 overlayHitRects 点击。</div>
    <div class="tile"><b>零重型依赖</b><br/>纯系统 AppKit + Metal + WebKit，极轻体积。</div>
  </div>
  <script>
    window._c = 0;
    function sendMsg(msg) {
      document.getElementById('log').textContent = '已发送: ' + msg;
      if (window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.flutterCore) {
        window.webkit.messageHandlers.flutterCore.postMessage(msg);
      }
    }
    window.receiveFromDart = function(msg) {
      document.getElementById('log').textContent = 'Dart → JS: ' + msg;
    };
  </script>
</body>
</html>''';
  }

  void _cycleGlassShape(String label) {
    setState(() {
      _glassShapeIndex = (_glassShapeIndex + 1) % _glassShapes.length;
    });
    widget.onAction(label);
  }

  void _loadUrlFromInput() {
    String url = _urlInput.trim();
    if (url.isEmpty) return;
    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      url = 'https://$url';
    }
    _webController.loadUrl(url);
    widget.onAction('${_t('加载网页', 'WebView load')} $url');
  }

  @override
  Widget build(BuildContext context) {
    final MaterialThemeData theme = MaterialTheme.of(context);
    final M3ColorScheme scheme = theme.colorScheme;
    final MaterialShapeType backdropShape = _glassShapes[_glassShapeIndex];
    final int currentSeed = widget.seed.value;
    final String titleDisplay = _webTitle.isEmpty
        ? _t('WebView 分层叠加演示', 'Interactive WebView Demo')
        : _webTitle;
    final String jsPill = _lastJsMessage.isEmpty
        ? _t('点击网页内按钮可向 Dart 发送消息', 'Tap a button inside WebView → Dart')
        : _lastJsMessage;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // Left column: Hybrid Native TextFields + Liquid Glass Showcase & Accent Color
        Expanded(
          flex: 5,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // 1. Unified hybrid M3TextField (self-drawn shell + borderless NSTextField)
              Card(
                radius: 20,
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Icon(Icons.textFields, size: 16, color: scheme.primary),
                        const SizedBox(width: 7),
                        Text(
                          _t('原生文本输入体验', 'Native NSTextField'),
                          style: theme.textTheme.titleSmallEmphasized,
                        ),
                        const Spacer(),
                        const _Badge(label: 'M3 + APPKIT'),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _t(
                        '所有文本框已统一为自绘 M3 外壳 + 无边框原生 NSTextField（完整输入法、右键查词/翻译、撤销栈）。',
                        'All fields unified: self-drawn M3 shell + borderless native NSTextField (IME, right-click Look Up, Undo).',
                      ),
                      style: theme.textTheme.bodySmall.copyWith(fontSize: 10.6),
                    ),
                    const SizedBox(height: 9),
                    M3TextField(
                      label: _t('描边输入框', 'Outlined native input'),
                      value: _outlinedText,
                      leadingIcon: Icons.edit,
                      placeholder: _t('输入中文或右键呼出系统菜单…', 'Type or right-click…'),
                      width: 380,
                      onChanged: (String v) => setState(() => _outlinedText = v),
                      onSubmitted: (String v) =>
                          widget.onAction('${_t('已提交', 'Submitted')}: $v'),
                    ),
                    const SizedBox(height: 8),
                    M3TextArea(
                      label: _t('多行输入块 (NSTextView)', 'Multi-line text area'),
                      value: _multilineText,
                      variant: TextFieldVariant.filled,
                      placeholder: _t('多行输入，支持回车换行与滚动…', 'Multi-line native notes…'),
                      width: 380,
                      maxLines: 3,
                      onChanged: (String v) =>
                          setState(() => _multilineText = v),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              // 2. Liquid Glass Button Styles + macOS App Accent Color
              Expanded(
                child: Card(
                  radius: 20,
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Icon(Icons.sparkles, size: 16, color: scheme.primary),
                          const SizedBox(width: 7),
                          Text(
                            _t('液态玻璃样式 & 应用强调色', 'Liquid Glass & App Accent'),
                            style: theme.textTheme.titleSmallEmphasized,
                          ),
                          const Spacer(),
                          const _Badge(label: 'LIQUID GLASS'),
                        ],
                      ),
                      const SizedBox(height: 6),
                      // App Accent Color bar synced to macOS AppleAccentColor & M3 seed
                      Row(
                        children: <Widget>[
                          Text(
                            _t('强调色', 'Accent'),
                            style: theme.textTheme.labelSmall.copyWith(
                              fontSize: 10.5,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(width: 8),
                          for (final (String name, int argb) in _seedPresets)
                            Padding(
                              padding: const EdgeInsets.only(right: 5),
                              child: Semantics(
                                role: SemanticsRole.button,
                                label: name,
                                selected: currentSeed == argb,
                                child: InteractiveRegion(
                                  focusLabel: name,
                                  onTap: () {
                                    widget.onSeedChanged(Color(argb));
                                    widget.onAction(
                                      '${_t('应用强调色', 'App accent')} · $name',
                                    );
                                  },
                                  builder: (
                                    BuildContext context,
                                    InteractiveRegionState st,
                                  ) {
                                    final bool active = currentSeed == argb;
                                    return Container(
                                      width: 20,
                                      height: 20,
                                      alignment: Alignment.center,
                                      borderRadius: BorderRadius.circular(10),
                                      color: Color(argb),
                                      borderColor: active
                                          ? scheme.onSurface
                                          : Color.transparent,
                                      borderWidth: active ? 2 : 0,
                                      child: active
                                          ? const Icon(
                                              Icons.check,
                                              size: 11,
                                              color: Color(0xFFFFFFFF),
                                            )
                                          : null,
                                    );
                                  },
                                ),
                              ),
                            ),
                          const Spacer(),
                          TextButton(
                            _t('系统默认', 'System'),
                            size: ButtonSize.xs,
                            onPressed: widget.onResetSystemAccent,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      // Centered Liquid Glass showcase over vibrant Layer 0 Metal shapes
                      Expanded(
                        child: Container(
                          borderRadius: BorderRadius.circular(16),
                          gradient: Gradient(
                            from: scheme.primaryContainer,
                            to: scheme.tertiaryContainer,
                          ),
                          clipBehavior: Clip.hardEdge,
                          child: Stack(
                            children: <Widget>[
                              // Rich high-contrast Layer 0 geometric backdrop
                              // directly behind BOTH rows of Liquid Glass buttons
                              // so real-time refraction & edge bending stand out!
                              Positioned(
                                left: -12,
                                top: -10,
                                child: AnimatedMaterialShape(
                                  shape: backdropShape,
                                  size: 112,
                                  color: scheme.primary.withAlpha(0.85),
                                ),
                              ),
                              Positioned(
                                left: 94,
                                top: 48,
                                child: AnimatedMaterialShape(
                                  shape: _glassShapes[(_glassShapeIndex + 1) %
                                      _glassShapes.length],
                                  size: 96,
                                  color: scheme.secondary.withAlpha(0.76),
                                ),
                              ),
                              Positioned(
                                right: 98,
                                top: -8,
                                child: AnimatedMaterialShape(
                                  shape: MaterialShapeType.burst,
                                  size: 88,
                                  color: scheme.tertiary.withAlpha(0.80),
                                ),
                              ),
                              Positioned(
                                right: -12,
                                top: 54,
                                child: AnimatedMaterialShape(
                                  shape: _glassShapes[(_glassShapeIndex + 2) %
                                      _glassShapes.length],
                                  size: 110,
                                  color: scheme.primary.withAlpha(0.78),
                                ),
                              ),
                              Positioned(
                                left: 22,
                                bottom: 26,
                                child: AnimatedMaterialShape(
                                  shape: _glassShapes[(_glassShapeIndex + 3) %
                                      _glassShapes.length],
                                  size: 96,
                                  color: scheme.tertiary.withAlpha(0.84),
                                ),
                              ),
                              Positioned(
                                left: 162,
                                bottom: 44,
                                child: AnimatedMaterialShape(
                                  shape: _glassShapes[(_glassShapeIndex + 4) %
                                      _glassShapes.length],
                                  size: 92,
                                  color: scheme.error.withAlpha(0.68),
                                ),
                              ),
                              Positioned(
                                right: 62,
                                bottom: 20,
                                child: AnimatedMaterialShape(
                                  shape: MaterialShapeType.clover8Leaf,
                                  size: 94,
                                  color: scheme.secondary.withAlpha(0.82),
                                ),
                              ),
                              Positioned(
                                left: 242,
                                top: 72,
                                child: AnimatedMaterialShape(
                                  shape: MaterialShapeType.sunny,
                                  size: 64,
                                  color: scheme.primary.withAlpha(0.62),
                                ),
                              ),
                              Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: <Widget>[
                                    // Row 1: Regular, Clear, Tinted Liquid Glass
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: <Widget>[
                                        NativeGlassButton(
                                          title: _t('标准玻璃', 'Regular'),
                                          style: GlassButtonStyle.regular,
                                          sfSymbol: 'sparkles',
                                          fallbackIcon: Icons.sparkles,
                                          width: 114,
                                          height: 36,
                                          onPressed: () => _cycleGlassShape(
                                            _t('标准液态玻璃', 'Regular glass'),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        NativeGlassButton(
                                          title: _t('通透玻璃', 'Clear'),
                                          style: GlassButtonStyle.clear,
                                          sfSymbol: 'drop.fill',
                                          fallbackIcon: Icons.circle,
                                          width: 114,
                                          height: 36,
                                          onPressed: () => _cycleGlassShape(
                                            _t('通透液态玻璃', 'Clear glass'),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        NativeGlassButton(
                                          title: _t('染色玻璃', 'Tinted'),
                                          style: GlassButtonStyle.tinted,
                                          sfSymbol: 'paintbrush.fill',
                                          fallbackIcon: Icons.palette,
                                          width: 114,
                                          height: 36,
                                          tintColor:
                                              scheme.primary.withAlpha(0.28),
                                          onPressed: () => _cycleGlassShape(
                                            _t('染色液态玻璃', 'Tinted glass'),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    // Row 2: Prominent Accent Glass + Circular Icon Glass Buttons
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: <Widget>[
                                        NativeGlassButton(
                                          title: _t('强调色玻璃 · 发往 JS', 'Prominent · JS'),
                                          style: GlassButtonStyle.prominent,
                                          sfSymbol: 'paperplane.fill',
                                          fallbackIcon: Icons.arrowForward,
                                          width: 176,
                                          height: 36,
                                          tintColor:
                                              scheme.primary.withAlpha(0.88),
                                          onPressed: () {
                                            _webController.evaluateJavaScript(
                                              "window.receiveFromDart && window.receiveFromDart('来自液态玻璃按钮的问候!')",
                                            );
                                            widget.onAction(
                                              _t('强调玻璃 → JS', 'Prominent → JS'),
                                            );
                                          },
                                        ),
                                        const SizedBox(width: 8),
                                        NativeGlassButton(
                                          title: '',
                                          style: GlassButtonStyle.regular,
                                          sfSymbol: 'wand.and.stars',
                                          fallbackIcon: Icons.sparkles,
                                          width: 36,
                                          height: 36,
                                          cornerRadius: 18,
                                          onPressed: () => _cycleGlassShape(
                                            _t('圆形图标玻璃', 'Icon glass'),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        NativeGlassButton(
                                          title: '',
                                          style: GlassButtonStyle.clear,
                                          sfSymbol: 'heart.fill',
                                          fallbackIcon: Icons.favorite,
                                          width: 36,
                                          height: 36,
                                          cornerRadius: 18,
                                          onPressed: () => _cycleGlassShape(
                                            _t('通透图标玻璃', 'Clear icon glass'),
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
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 14),
        // Right column: Embedded WKWebView + Live Layer 2 Self-Drawn Overlay Demo
        Expanded(
          flex: 7,
          child: Card(
            radius: 20,
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Icon(Icons.layers, size: 16, color: scheme.primary),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        titleDisplay,
                        softWrap: false,
                        style: theme.textTheme.titleSmallEmphasized,
                      ),
                    ),
                    if (_webLoading) ...<Widget>[
                      _Badge(label: _t('加载中', 'LOADING')),
                      const SizedBox(width: 6),
                    ],
                    FilledTonalButton(
                      _showOverlayMenu
                          ? _t('收起菜单', 'Hide menu')
                          : _t('叠加菜单', 'Overlay menu'),
                      size: ButtonSize.xs,
                      onPressed: () => setState(() {
                        _showOverlayMenu = !_showOverlayMenu;
                        _showOverlayDialog = false;
                      }),
                    ),
                    const SizedBox(width: 6),
                    FilledButton(
                      _showOverlayDialog
                          ? _t('关闭弹窗', 'Close dialog')
                          : _t('叠加弹窗', 'Overlay dialog'),
                      size: ButtonSize.xs,
                      onPressed: () => setState(() {
                        _showOverlayDialog = !_showOverlayDialog;
                        _showOverlayMenu = false;
                      }),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: <Widget>[
                    IconButton(
                      Icons.arrowBack,
                      size: 28,
                      onPressed: () => _webController.goBack(),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      Icons.refresh,
                      size: 28,
                      onPressed: () => _webController.reload(),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: SearchField(
                        value: _urlInput,
                        placeholder: 'https://m3.material.io',
                        width: 260,
                        height: 28,
                        onChanged: (String v) => setState(() => _urlInput = v),
                        onSubmitted: (_) => _loadUrlFromInput(),
                      ),
                    ),
                    const SizedBox(width: 6),
                    OutlinedButton(
                      _t('访问', 'Go'),
                      size: ButtonSize.xs,
                      onPressed: _loadUrlFromInput,
                    ),
                    const SizedBox(width: 6),
                    TextButton(
                      _t('本地演示', 'Local demo'),
                      size: ButtonSize.xs,
                      onPressed: () {
                        _webController.loadHtml(_demoHtml(widget.dark));
                        widget.onAction(_t('WebView · 本地演示', 'WebView · Local'));
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: Stack(
                    children: <Widget>[
                      NativeWebView(
                        initialHtml: _demoHtml(widget.dark),
                        controller: _webController,
                        cornerRadius: 14,
                        onTitleChanged: (String t) =>
                            setState(() => _webTitle = t),
                        onUrlChanged: (String u) {
                          if (u.startsWith('http')) {
                            setState(() => _urlInput = u);
                          }
                        },
                        onLoadingChanged: (bool loading) =>
                            setState(() => _webLoading = loading),
                        onMessage: (String msg) {
                          setState(() => _lastJsMessage = msg);
                          widget.onAction('JS → Dart: $msg');
                        },
                      ),
                      Positioned(
                        right: 12,
                        bottom: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          borderRadius: BorderRadius.circular(12),
                          color: scheme.inverseSurface.withAlpha(0.92),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Icon(
                                Icons.bolt,
                                size: 12,
                                color: scheme.inversePrimary,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                jsPill,
                                softWrap: false,
                                style: theme.textTheme.labelSmall.copyWith(
                                  fontSize: 10.2,
                                  color: scheme.inverseOnSurface,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (_showOverlayMenu)
                        Positioned(
                          right: 12,
                          top: 8,
                          child: Container(
                            width: 214,
                            padding: const EdgeInsets.all(6),
                            borderRadius: BorderRadius.circular(14),
                            color: scheme.surfaceContainer,
                            borderColor: scheme.outlineVariant,
                            borderWidth: 1,
                            shadow: BoxShadow(
                              color: const Color(0x30000000),
                              blurRadius: 18,
                              offset: const Offset(0, 6),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: <Widget>[
                                _OverlayMenuAction(
                                  icon: Icons.bolt,
                                  label: _t('调用网页 JS 回调', 'Call JS receiveFromDart()'),
                                  onTap: () {
                                    _webController.evaluateJavaScript(
                                      "window.receiveFromDart && window.receiveFromDart('点击了 Layer 2 叠加菜单!')",
                                    );
                                    setState(() => _showOverlayMenu = false);
                                    widget.onAction(_t('叠加菜单 → JS', 'Overlay Menu → JS'));
                                  },
                                ),
                                _OverlayMenuAction(
                                  icon: Icons.openInNew,
                                  label: _t('打开 m3.material.io', 'Load m3.material.io'),
                                  onTap: () {
                                    _webController.loadUrl(
                                      'https://m3.material.io/blog/building-with-m3-expressive',
                                    );
                                    setState(() => _showOverlayMenu = false);
                                    widget.onAction(_t('叠加菜单 → M3 官网', 'Overlay Menu → M3'));
                                  },
                                ),
                                _OverlayMenuAction(
                                  icon: Icons.refresh,
                                  label: _t('恢复本地演示 HTML', 'Reset local demo HTML'),
                                  onTap: () {
                                    _webController
                                        .loadHtml(_demoHtml(widget.dark));
                                    setState(() => _showOverlayMenu = false);
                                    widget.onAction(_t('叠加菜单 → 本地演示', 'Overlay Menu → Local'));
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                      if (_showOverlayDialog)
                        Positioned(
                          left: 0,
                          top: 0,
                          right: 0,
                          bottom: 0,
                          child: Container(
                            alignment: Alignment.center,
                            borderRadius: BorderRadius.circular(14),
                            color: const Color(0x66000000),
                            child: Container(
                              width: 310,
                              padding: const EdgeInsets.all(18),
                              borderRadius: BorderRadius.circular(22),
                              color: scheme.surfaceContainerHigh,
                              shadow: BoxShadow(
                                color: const Color(0x3D000000),
                                blurRadius: 24,
                                offset: const Offset(0, 10),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Row(
                                    children: <Widget>[
                                      Icon(
                                        Icons.layers,
                                        size: 18,
                                        color: scheme.primary,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        _t('Layer 2 Metal 自绘弹窗', 'Layer 2 Metal Overlay'),
                                        style: theme
                                            .textTheme.titleSmallEmphasized,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    _t(
                                      '此弹窗绘制在 WKWebView 上方的 Layer 2 透明 Metal 层中，并通过 overlayHitRects 精准拦截所有点击事件。',
                                      'This self-drawn M3E dialog renders in Layer 2 above WKWebView and intercepts all pointer events cleanly via overlayHitRects.',
                                    ),
                                    style: theme.textTheme.bodySmall.copyWith(
                                      fontSize: 11.5,
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: <Widget>[
                                      TextButton(
                                        _t('发消息给 JS', 'Send JS ping'),
                                        size: ButtonSize.xs,
                                        onPressed: () {
                                          _webController.evaluateJavaScript(
                                            "window.receiveFromDart && window.receiveFromDart('来自 Layer 2 弹窗确认!')",
                                          );
                                          setState(
                                            () => _showOverlayDialog = false,
                                          );
                                          widget.onAction(_t('弹窗 → JS', 'Dialog → JS'));
                                        },
                                      ),
                                      const SizedBox(width: 6),
                                      FilledButton(
                                        _t('关闭', 'Dismiss'),
                                        size: ButtonSize.xs,
                                        onPressed: () => setState(
                                          () => _showOverlayDialog = false,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _OverlayMenuAction extends StatelessWidget {
  const _OverlayMenuAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final MaterialThemeData theme = MaterialTheme.of(context);
    final M3ColorScheme scheme = theme.colorScheme;
    return InteractiveRegion(
      focusLabel: label,
      onTap: onTap,
      builder: (BuildContext context, InteractiveRegionState st) {
        return Container(
          height: 30,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          borderRadius: BorderRadius.circular(8),
          color: st.hovered ? scheme.secondaryContainer : Color.transparent,
          child: Row(
            children: <Widget>[
              Icon(
                icon,
                size: 14,
                color: st.hovered
                    ? scheme.onSecondaryContainer
                    : scheme.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  softWrap: false,
                  style: theme.textTheme.labelMedium.copyWith(
                    fontSize: 11.2,
                    color: st.hovered
                        ? scheme.onSecondaryContainer
                        : scheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
