# flutter-core

基于可移植 **Dart 3** 内核与可插拔平台后端的声明式桌面 UI 框架。Dart 核心负责保留式节点树、Signal 响应式状态、约束与 Sliver 布局、命中测试、焦点与快捷键、场景构建、语义树以及 **Material 3 Expressive** 组件库；窗口管理、输入法、文本排版/光栅化、GPU 渲染与原生控件挂载通过平台无关的 `PlatformBackend` 契约交给具体后端实现。运行时不依赖 Flutter Engine。

当前仓库提供两套后端实现：
- **macOS 后端**（`MacOSPlatformBackend`）：模块化 AppKit / Metal / CoreText / CoreGraphics / WebKit 原生实现，支持三明治分层合成、原生混合文本输入、macOS 26 Liquid Glass、动态系统菜单栏与多窗口。
- **Headless 校验后端**（`HeadlessBackend`）：结合 CoreText 真字体光栅化与软件渲染，输出 2x Retina 截图、语义树与自动布局审计，供自动化测试与 AI Agent 闭环验证使用。

## 快速开始

### 环境要求
- **Dart SDK**：3.10+（自动识别标准 Dart SDK 或 Flutter SDK 内置 Dart）
- **macOS**：macOS 13+（Liquid Glass 实时折射效果需 macOS 26+）及 Xcode Command Line Tools

### 运行 Material 3 Expressive Gallery

```bash
./tool/run_macos.sh
```

脚本会依次编译模块化 macOS 原生动态库与宿主、解析依赖、AOT 编译 `example/` 并启动窗口。如需手动指定 Dart 路径或运行自定义工程：

```bash
# 指定 Dart SDK
DART=/path/to/dart-sdk/bin/dart ./tool/run_macos.sh

# 运行其他依赖 flutter_core 的工程（需包含 pubspec.yaml 与 lib/main.dart）
./tool/run_macos.sh path/to/your_app

# 仅构建、不启动窗口
./tool/build_macos.sh [app_dir]
```

> 离线依赖说明：构建脚本优先沿用外部环境变量 `PUB_CACHE`；未设置时自动使用仓库内置 `.pub-cache`（已缓存 `material_color_utilities` 与 `collection`）。如需改用全局缓存，可设置 `PUB_CACHE="$HOME/.pub-cache"`。

### 运行无头回归与视觉校验

```bash
dart run tool/agent_verify.dart [output_dir]
```

该脚本会在无窗口环境下遍历 Gallery 所有页面与交互状态（中英文切换、搜索框回车守卫、IME 组合态/上屏态、SplitButton、Sliver 滚动、WebView 叠加菜单与弹窗、系统菜单栏等），输出 2x PNG 截图并执行零越界/零遮挡布局审计。

## Gallery 示例一览

`example/` 实现了一个紧凑桌面风格的 **Material 3 Expressive Gallery**，支持顶部下拉实时切换 **简体中文 / English**、明暗主题切换（`⌘D`）、全局组件搜索（输入时不打断焦点，按 `Enter` 直达目标组件）以及左侧 `NavigationRail` 8 个顶层页面：

| 页面 | 内容与能力展示 |
| --- | --- |
| **概览 (Overview)** | M3E 设计总览、动态配色切换入口、快速跳转卡片与栈式导航 |
| **组件 (Components)** | 二级导航覆盖官方 M3E 组件库：5 种按钮样式/尺寸、SplitButton、ConnectedButtonGroup、IconButton、FAB / Extended FAB、Checkbox / Radio / Switch、FilterChip、Slider、线性/环形/波浪进度条、LoadingIndicator、输入框/多行输入块、Card、Menus、Dialogs、Toolbars，并附官方规范链接与可一键复制的代码片段 |
| **色彩 (Color)** | 基于 `material_color_utilities`（HCT + `SchemeTonalSpot`）的完整动态角色色、Tonal Palette 色阶与对比度调节 |
| **排版 (Typography)** | 30 级 M3E Type Scale（15 个 Baseline + 15 个 Emphasized）及 400–700 字重样张 |
| **图形 (Shapes)** | 35 个官方 `RoundedPolygon` 轮廓矩阵、平滑抗锯齿圆角与连续 Morph 交互动画 |
| **滚动 (Slivers)** | `CustomScrollView`、`SliverAppBar` 折叠/吸顶、`SliverList`、`SliverGrid`、嵌套横向滚动与主题联动滚动条 |
| **原生 (Native)** | 自绘外壳 + 原生 `NSTextField` / `NSTextView` 混合文本输入、macOS 26 Liquid Glass 多样式按钮（`regular` / `clear` / `tinted` / `prominent`）+ 动态应用强调色、`WKWebView` 双向 JS Bridge 与 Layer 2 自绘叠加菜单/弹窗 |
| **窗口 (Window)** | 原生窗口控制（最小化/缩放/全屏/居中/尺寸/标题/Glass 与 Solid 材质切换）、多窗口 Companion 共享 Signal、原生 `NSMenu` 弹出菜单、系统剪贴板、外链打开与动态系统菜单栏 |

![Material 3 Expressive Gallery 概览](docs/screenshots/overview-zh.png)

| 组件目录 (Components) | 35 种图形库 (Shapes) |
| :---: | :---: |
| ![Components](docs/screenshots/components.png) | ![Shapes](docs/screenshots/shapes.png) |

| 多滚动布局 (Slivers) | 原生控件、液态玻璃与 WebView |
| :---: | :---: |
| ![Slivers](docs/screenshots/slivers.png) | ![Native & WebView](docs/screenshots/native-webview.png) |

## 核心架构

### 1. 跨平台边界（`PlatformBackend`）

- 平台契约定义在 [lib/src/platform/platform.dart](lib/src/platform/platform.dart)，抽象了窗口生命周期、帧提交、事件回调、文本排版与字形光栅化、原生菜单与系统菜单栏、剪贴板、打开 URL、应用强调色及通用 `PlatformView` 生命周期。
- `CoreBinding`、布局/滚动引擎、Material 3 组件、场景构建与 `PlatformView` 节点均只依赖 `platformBackend`，不出现任何 AppKit 或 FFI 细节；接入 Windows（如 Win32 + D3D11/Skia）或 Linux 后端只需实现并注册 `PlatformBackend`。

### 2. 三明治分层合成（PlatformView Compositing）

为同时保留自绘 UI 的跨平台一致性与原生控件/WebView 的完整系统能力，渲染管线采用 3 层三明治合成架构：

```text
Layer 2: 透明 Overlay Metal Layer  ── 自绘弹出菜单、Dialog、下拉浮层（叠加在原生视图之上）
Layer 1: 裁剪后的原生 PlatformView ── NSTextField / NSTextView / NSGlassEffectView / WKWebView
Layer 0: 底层 Base Metal Layer     ── 主界面自绘图形、文字、阴影、渐变与 M3E 动效
```

- 帧提交时按图元绘制顺序执行精确的空间重叠传递提升（Spatial Overlap Promotion）：凡是绘制在 `PlatformView` 之后且与原生视图区域（或已被提升的浮层）发生相交的图元，自动提升至 Layer 2 透明 Metal 层渲染；其余无关区域保留在 Layer 0，支持同一窗口内多张原生卡片与多层自绘弹层共存。
- 命中测试通过 `overlayHitRects` 精准控制事件穿透：点在 Layer 2 自绘菜单/弹窗上时由 Dart 消费，点在原生控件或 `WKWebView` 区域时直接交由原生响应。

### 3. 混合文本输入与原生快捷键

- **统一文本控件**：`M3TextField`、`M3TextArea` 与 `SearchField` 采用「自绘 M3E 外壳 + 无边框原生 `NSTextField` / `NSTextView`」方案，开箱即用系统中文输入法（IME）、选区拖拽、右键查词/翻译、撤销栈与标准编辑快捷键（`⌘A / ⌘C / ⌘V / ⌘X / ⌘Z / ⇧⌘Z`）。
- **纯 Dart 自绘回退**：同时内置 `EditableTextLine` 与 `NSTextInputClient` 协议桥接，在 Headless 后端或无原生视图环境下无缝退化为纯 Dart 自绘编辑。
- **动态系统菜单栏**：通过 `CoreBinding.setAppMenu` 下发声明式菜单结构，macOS 后端映射为 `NSApp.mainMenu`，同时兼容标准 AppKit Responder 动作（`os:*`）与 Dart 自定义快捷键菜单项。

### 4. Dart 核心与 Material 3 Expressive

- **响应式与节点树**：`Widget` / `StatelessWidget` / `StatefulWidget` + 保留式 `Node` 树；`Signal<T>` 自动依赖追踪，细粒度标脏并由 `CoreBinding` 合并帧提交。
- **布局与滚动**：支持标准盒模型约束布局（`Row`、`Column`、`Stack`、`Wrap`、`Expanded`、`Flexible`、`ClipRRect` 等）以及 `SingleChildScrollView`、`CustomScrollView`、`SliverAppBar`、`SliverList`、`SliverGrid` 与 `ScrollbarTheme`。
- **图形与动效**：`AnimationController` + 阻尼弹簧（Spatial / Effects）与 M3E 曲线；`SceneBuilder` 将圆角矩形、多边形/异形路径、波浪进度条、字形精灵打包为单缓冲实例化 Metal Draw；`GlyphAtlas` 在 Dart 侧执行 1/4 像素子像素定位的 shelf packing 并上传至 4096×4096 R8 纹理。
- **Material Symbols Rounded**：内置 `assets/fonts/MaterialSymbolsRounded.ttf`，复用文字字形管线按 DPR 清晰光栅化并动态着色。

### 5. Agent-Friendly 设计

- **语义树（`Semantics`）**：为控件暴露角色（`SemanticsRole`）、标签、值与选中/禁用状态，支持语义化查询与操作定位。
- **布局自动审计（`LayoutAuditIssue`）**：每帧自动检测内容溢出、父子裁剪越界与非法几何尺寸。
- **无头驱动（`AgentDriver` + `HeadlessBackend`）**：支持在 CLI 中模拟点击、输入、IME 组合、滚轮滚动与快捷键，直接产出带 CoreText 真字体的高清 PNG 截图用于视觉验收。

更多底层线程模型、启动链与 C ABI 细节见 [docs/architecture.md](docs/architecture.md)。

## 目录结构

```text
.
├── lib/
│   ├── flutter_core.dart                 # 框架统一出口
│   └── src/
│       ├── core/                         # Signal、Widget/Node、Animation、Semantics、CoreBinding
│       ├── input/                        # Pointer/Key/Scroll 事件、SingleActivator、TextInput 协议
│       ├── platform/                     # PlatformBackend 契约与 MacOSPlatformBackend 适配器
│       ├── ffi/                          # C ABI FFI 绑定与原生内存管理
│       ├── scene/                        # SceneBuilder 图元缓冲与 GlyphAtlas
│       ├── material/                     # M3E 配色、主题、35 Shapes、RoundedPolygon、Motion 与全套组件
│       ├── widgets/                      # 基础布局、Sliver、Text、EditableText、Icon、PlatformView、Shortcuts
│       └── testing/                      # HeadlessBackend 与 AgentDriver
├── native/
│   ├── abi.h                             # 纯 C ABI 契约
│   └── macos/
│       ├── fc_macos_internal.h           # 模块间内部声明
│       ├── fc_macos.m                    # 应用生命周期、NSWindow、事件分发与 IME 桥接
│       ├── fc_metal.m                    # Metal 管线、三明治双层渲染与纹理上传
│       ├── fc_text.m                     # CoreText 排版、回退字体与 CoreGraphics 字形光栅化
│       ├── fc_menu_system.m              # NSMenu 弹出菜单、动态 NSApp.mainMenu 与系统能力
│       ├── fc_platform_view.m            # NSTextField / NSTextView / NSGlassEffectView 托管与同步
│       ├── fc_webview.m                  # WKWebView 托管与 flutterCore JS Bridge
│       └── host.m                        # CLI 宿主入口
├── assets/fonts/                         # MaterialSymbolsRounded.ttf 与 Apache 2.0 LICENSE
├── example/lib/
│   ├── main.dart                         # Gallery 入口、全局状态、动态菜单栏与多窗口管理
│   ├── gallery_shell.dart                # 侧边 NavigationRail、顶部搜索与语言切换栏
│   ├── i18n.dart                         # 中英文双语表
│   ├── pages/                            # 8 个 Gallery 页面模块
│   └── widgets/                          # Badge、规范外链与代码片段卡片
├── docs/architecture.md                  # 架构与边界文档
└── tool/
    ├── build_macos.sh                    # 编译 macOS 原生库与 Dart AOT 快照
    ├── run_macos.sh                      # 构建并启动应用
    └── agent_verify.dart                 # 无头视觉回归与布局审计脚本
```

## 最小应用示例

```dart
import 'package:flutter_core/flutter_core.dart';

void main() {
  final Signal<int> count = Signal<int>(0);

  runApp(
    MaterialTheme(
      data: MaterialThemeData(
        colorScheme: M3ColorScheme.fromSeed(
          seedColor: const Color(0xFF006A6A),
        ),
      ),
      child: CounterApp(count: count),
    ),
    title: 'Hello flutter-core',
    windowSize: const Size(720, 460),
    minimumSize: const Size(520, 360),
  );
}

class CounterApp extends StatelessWidget {
  const CounterApp({required this.count});
  final Signal<int> count;

  @override
  Widget build(BuildContext context) {
    final MaterialThemeData theme = MaterialTheme.of(context);
    return Container(
      color: theme.colorScheme.surface,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              'Count: ${count.value}',
              style: theme.textTheme.headlineMedium,
            ),
            const SizedBox(height: 16),
            FilledButton(
              'Increment',
              icon: Icons.plus,
              onPressed: () => count.value++,
            ),
          ],
        ),
      ),
    );
  }
}
```

## 当前边界

- **平台覆盖**：目前完整实现了 macOS 后端与 Headless 校验后端；Windows（Win32 + GPU）与 Linux 后端尚未接入，但 Dart 核心已完全解耦。
- **构建与打包**：原生层目前通过 `tool/build_macos.sh` 调用 Clang 编译，产物为命令行宿主与动态库，尚未接入 Dart native assets（`hook/build.dart`）或 `.app` bundle 打包。
- **渲染与文本能力**：阴影采用解析近似；尚未实现通用图片解码/纹理控件、富文本（多样式 `TextSpan`）与完整屏幕阅读器（VoiceOver AX）自绘树桥接。
- **系统强调色限制**：macOS AppKit 不允许进程在运行时动态更改系统级 `NSColor.controlAccentColor` 与 `NSMenu` 高亮色（遵循系统偏好设置）；应用内强调色切换会实时同步到自绘主题、原生输入框光标/选区高亮与 Liquid Glass `tintColor`。
- **增量优化**：当前重建帧执行整树约束布局与场景提交，后续可进一步演进为按边界缓存的局部重排与脏区复用。
