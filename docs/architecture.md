# 架构与实现说明

`flutter-core` 将框架严格拆分为 **平台无关的 Dart 3 内核** 与 **可插拔的 `PlatformBackend` 平台后端**。Dart 核心负责声明式节点树、`Signal` 细粒度响应式、盒模型与 Sliver 布局、命中测试、焦点与快捷键、文本与异形光栅化图集、语义树、自动布局审计、场景构建以及 Material 3 Expressive 组件库；窗口管理、输入事件、系统菜单、文字 shaping/raster、GPU 绘制与原生控件宿主全部通过 `PlatformBackend` 契约委托给后端。

当前仓库包含两套后端实现：
- **`MacOSPlatformBackend`**（`lib/src/platform/macos_backend.dart` + `native/macos/`）：模块化 AppKit / Metal / CoreText / CoreGraphics / WebKit 原生后端。
- **`HeadlessBackend`**（`lib/src/testing/headless_backend.dart`）：基于软件渲染 + CoreText 真字体（若原生动态库可用）的无头校验后端，供 `AgentDriver` 与 `tool/agent_verify.dart` 进行自动化视觉回归与语义/布局审计。

---

## 1. 跨平台边界

- **契约入口**：[lib/src/platform/platform.dart](../lib/src/platform/platform.dart) 定义了 `PlatformBackend` 接口，涵盖窗口生命周期、帧提交、事件回调、字体 shaping / glyph raster、图集上传、光标、原生 `NSMenu` 弹出菜单、动态系统菜单栏（`setAppMenu`）、剪贴板、外链打开、动态应用强调色、自绘 IME 状态同步以及通用 `PlatformView`（创建、更新、调用方法、销毁、失焦）。
- **默认与覆盖**：`platformBackend` 延迟初始化默认后端（macOS 上为 `MacOSPlatformBackend`），调用方可在 `runApp()` 前通过 `registerPlatformBackend(...)` 注入 `HeadlessBackend` 或未来的 Windows / Linux 后端。
- **零平台泄漏**：`lib/src/core/`、`lib/src/widgets/`、`lib/src/material/` 与 `lib/src/scene/` 不直接依赖 `NativeBindings` 或 AppKit 类型；`NativeTextField`、`NativeTextArea`、`NativeGlassButton`、`NativeWebView` 均构建在通用的 `PlatformView` 抽象之上，并在无原生支持时支持纯 Dart 回退。

---

## 2. 进程、线程与启动链（macOS 后端）

### 进程与线程模型

应用运行在单个 macOS 进程内，包含两类核心执行线程：

- **OS 主线程**：运行 `NSApplication` 主事件循环，负责创建与管理 `NSWindow`、`FCRootView`、`NSVisualEffectView`、双层 `CAMetalLayer`（Base / Overlay）与所有原生子视图，接收 AppKit 输入与系统菜单事件，执行 Metal 编码与 `presentDrawable:`。
- **Dart 主 Isolate 线程**：宿主通过 `dartaotruntime` 的 `LC_MAIN` 入口在独立 pthread 启动 AOT Dart 代码，执行保留树构建、Signal 传播、布局、Sliver 计算、场景打包、图集打包及 CoreText 排版调用。

| 通信方向 | 实现机制 | 典型用途 |
| :--- | :--- | :--- |
| Dart → OS 主线程 | `dispatch_sync` / `dispatch_async` 到 main queue | 窗口/原生视图 CRUD、帧提交、图集上传、光标/外观/强调色更新、弹出菜单与系统菜单栏设置、请求下一帧 |
| OS 主线程 → Dart | `NativeCallable.listener` | 指针/滚轮/键盘、窗口 resize/DPR/close、帧调度、IME 文本事件、原生视图事件与焦点回调、菜单选中回调 |

由于 `NativeCallable.listener` 异步投递至 Dart isolate，`fc_emit` 会为每个事件堆分配 `FcEvent` 副本（及其 `char *text`），Dart 侧读取后立即释放，杜绝悬空栈指针。

### 启动链

标准 Dart SDK 不提供独立的 `libdart.dylib`，因此 `tool/build_macos.sh` 编译两个原生产物：
1. **`libflutter_core_macos.dylib`**：汇总模块化 Objective-C 后端与 `fc_*` C ABI。
2. **`flutter_core_host`**：轻量命令行宿主，链接上述动态库并接收 `dartaotruntime` 路径与 `app.aot` 快照路径。

宿主 `main()` 调用 `fc_host_run(runtime_path, snapshot_path)`：
1. `dlopen` 加载 `dartaotruntime`，通过 `dlsym("Dart_Initialize")` 与 Mach-O `LC_MAIN.entryoff` 定位入口。
2. 启动独立 pthread 运行 Dart AOT 快照。
3. 主线程初始化 `NSApplication` 与 `FCAppDelegate`（若 Dart 尚未下发自定义菜单栏则安装默认基础菜单），进入 `[NSApp run]`。
4. Dart 代码调用 `runApp()`，经 FFI 创建主窗口、注册 `NativeCallable.listener` 并调度首帧。

---

## 3. 模块化 macOS 原生架构

`native/macos/` 按职责拆分为 7 个专注单元，共享内部头文件 `fc_macos_internal.h`：

| 文件 | 职责 |
| :--- | :--- |
| `fc_macos_internal.h` | 模块间共享结构体（`FCWindowHost`、`FCWindow`、`FCView`、`FCRootView`、`FCPlatformViewSlot`）与跨文件函数声明 |
| `fc_macos.m` | 宿主启动、`FCAppDelegate`、`FCWindow` 快捷键优先级分发、`FCRootView` / `FCView` 视图树、指针/键盘/滚轮事件与 `NSTextInputClient` 自绘 IME 协议 |
| `fc_metal.m` | Metal 管线、40-float 实例化着色器（Mode 0/1）、R8 字形图集上传、三明治双层渲染与空间重叠传递提升 |
| `fc_text.m` | CoreText 排版、多字体回退、`MaterialSymbolsRounded.ttf`（通过 `dladdr` 动态定位）图标解析与 CoreGraphics 1/4 像素子像素光栅化 |
| `fc_menu_system.m` | 原生右键/弹出菜单（`NSMenu`）、声明式动态系统菜单栏（`NSApp.mainMenu`）、`NSWorkspace.openURL:`、`NSPasteboard` 剪贴板与动态强调色广播 |
| `fc_platform_view.m` | 原生 `PlatformView` 宿主：`NSTextField`（单行垂直居中）、`NSTextView`（多行滚动、失焦收起选区）、macOS 26 `NSGlassEffectView`（4 种玻璃样式 + 图标按钮）以及按裁剪区同步几何 |
| `fc_webview.m` | `WKWebView` 托管、URL/HTML 加载、前进/后退/刷新、JS 执行与 `window.webkit.messageHandlers.flutterCore` 双向消息桥接 |

---

## 4. 三明治分层合成（PlatformView Compositing）

为同时实现「自绘内容作为 Liquid Glass 背景被实时折射」与「自绘下拉菜单/弹窗盖在原生输入框和 `WKWebView` 之上」，每个窗口的视图层级由下至上构成三层三明治：

```text
FCRootView (翻转坐标系，覆盖整个窗口内容区)
├── NSVisualEffectView             ── 窗口底层毛玻璃材质（Glass 风格下透出桌面）
├── FCView (Layer 0 Base Metal)    ── 自绘底层界面、卡片、M3E 图形与文字
├── gPlatformViewContainer (Layer 1)── 裁剪容器，按 frame & cornerRadius 托管原生视图
│     ├── FCNativeTextField / ScrollView(NSTextView)
│     ├── NSGlassEffectView + NSButton (macOS 26 Liquid Glass)
│     └── WKWebView
└── FCOverlayView (Layer 2 Metal)  ── 透明覆盖层，承载遮挡在原生视图之上的自绘浮层
```

### 精确的空间重叠传递提升（Spatial Overlap Promotion）

在 `fc_submit_frame` 提交一帧 40-float 图元数组时，原生层不会简单地以「第一个 PlatformView」一刀切，而是执行逐图元的精确分层：
1. 顺序遍历所有图元；遇到 `mode == 2`（PlatformView 槽位）时，记录其可见裁剪矩形到 `seenPvRects`，并更新该原生视图的 `frame`、裁剪层与圆角遮罩。
2. 遇到普通自绘图元（`mode == 0` 或 `mode == 1`）时：
   - 若其边界矩形与任一已出现的 `seenPvRects` 相交，或与已被提升到 Layer 2 的 `overlayRects` 相交，则将该图元提升至 **Layer 2（Overlay Metal）**，并把其矩形加入 `overlayRects`（传递闭包，保证弹窗内部的图标、文字、按钮与阴影全部随弹窗一起留在上层）。
   - 否则留在 **Layer 0（Base Metal）**。
3. 同一时刻将所有 Layer 2 矩形写入 `overlayHitRects`。`FCOverlayView.hitTest:` 仅在命中 `overlayHitRects` 时拦截事件并转发给 Dart，其他区域直接穿透给 Layer 1 的原生控件或 `WKWebView`。

---

## 5. 文本输入、快捷键与系统菜单栏

### 混合文本输入架构

- **桌面原生模式**：`M3TextField`、`M3TextArea` 与 `SearchField` 由 Dart 绘制 M3E 外壳、标签、前缀图标、焦点描边与清除按钮，内部嵌入无边框原生 `NSTextField`（按 `cellSizeForBounds:` 垂直居中）或可滚动 `NSTextView`（`M3TextArea`）。完整保留系统中文 IME 候选框、拖拽选区、右键查词/翻译/听写与原生撤销栈。失焦时 `FCTextAreaHandler.textDidEndEditing:` 自动折叠选区，同时为 `selectedTextAttributes` 显式指定前景与背景色，避免失焦残留灰白选块。
- **自绘 IME 回退模式**：`EditableTextLine` 与 `FCView <NSTextInputClient>` 完整实现了 `insertText:replacementRange:`、`setMarkedText:selectedRange:replacementRange:`、`unmarkText` 与 `firstRectForCharacterRange:`，在 Headless 校验或纯自绘场景下无缝工作。

### 快捷键与菜单分发顺序

AppKit 在 `NSApplication.sendEvent:` 中会先调用 `[keyWindow performKeyEquivalent:]`，再调用 `[NSApp.mainMenu performKeyEquivalent:]`。因此 `FCWindow.performKeyEquivalent:` 按以下严格优先级处理：
1. 优先交由 `[[NSApp mainMenu] performKeyEquivalent:event]` 执行：使 Edit 菜单的 `⌘A / ⌘C / ⌘V / ⌘X / ⌘Z / ⇧⌘Z`、Window 菜单的 `⌘W / ⌘M`、App 菜单的 `⌘Q / ⌘H` 以及 Dart 注册的菜单快捷键（`⌘D`、`⌘1`–`⌘8`）沿 AppKit Responder Chain 精准派发。
2. 若当前 `firstResponder != self.fcView`（焦点位于原生文本框或 `WKWebView` 内），直接返回 `NO`，将 `⌘←/→/⌫`、`⌃A/E`、`⌃⌘Space` 等原生编辑快捷键完全交还给聚焦的原生控件。
3. 仅当焦点在自绘 `FCView` 内且主菜单未消费时，才将 Command/Control 组合键转发给 Dart 的 `Shortcuts` 系统。

在 `fc_set_app_menu` 中，包含标准系统 Responder 动作（`os:*`）的菜单会自动启用 `autoenablesItems = YES`，而纯 Dart 自定义菜单保留显式 `enabled` 状态控制。

---

## 6. C ABI 与场景图元协议

### C ABI（`native/abi.h`）

`native/abi.h` 是 Dart FFI（`lib/src/ffi/native_bindings.dart`）与原生后端的唯一二进制契约：
- **事件类型（`FcEventType`）**：覆盖指针按下/移动/抬起/离开、滚轮、键盘按下/抬起、窗口 resize/DPR/close、帧信号、原生菜单选中、右键菜单、IME 文本事件（`FC_EVENT_TEXT_INPUT`）、PlatformView 事件与焦点通知（`FC_EVENT_PLATFORM_VIEW_EVENT` / `FOCUS`）以及系统菜单栏回调（`FC_EVENT_APP_MENU_SELECT`）。
- **核心函数组**：窗口与多窗口（`fc_run_app` / `fc_create_window` / `fc_window_*`）、渲染与图集（`fc_request_frame` / `fc_submit_frame` / `fc_atlas_upload`）、字体与图标（`fc_shape_text` / `fc_rasterize_glyph` / `fc_shape_material_icon`）、系统集成（`fc_show_context_menu` / `fc_set_app_menu` / `fc_open_url` / `fc_set_clipboard_text` / `fc_get_clipboard_text` / `fc_set_accent_color`）、自绘 IME（`fc_text_input_*`）与通用原生视图（`fc_platform_view_*`）。

### 40-Float 场景图元协议（`SceneBuilder`）

每条图元固定占用 40 个 `float`（160 字节），直接按偏移索引，绕开 Dart 与 Metal 结构体对齐差异：

| 下标 | 含义 |
| :--- | :--- |
| `0` | `mode`：`0` = SDF 圆角矩形，`1` = R8 图集精灵，`2` = PlatformView 槽位 |
| `1–4` | 布局矩形 `x, y, w, h` |
| `5–8` | Mode 0：四角圆角半径 `(tl, tr, br, bl)`；Mode 2：`[5]` 为裁剪圆角半径，`[6]` 为 `viewId` |
| `9–12` | Mode 0：顶部填充色 RGBA；Mode 1：精灵 tint 色 RGBA |
| `13–16` | Mode 0：底部填充色 RGBA（垂直线性渐变） |
| `17–20` | Mode 0：描边色 RGBA |
| `21` | Mode 0：描边宽度 |
| `22–25` | Mode 0：阴影色 RGBA |
| `26–29` | Mode 0：阴影 `blurRadius`、`offsetX`、`offsetY`、几何膨胀量 |
| `30–33` | Mode 1：图集纹理坐标 `u0, v0, u1, v1` |
| `34–37` | 裁剪矩形 `x, y, w, h` |
| `38` | 裁剪圆角半径 |
| `39` | 裁剪开关（`0` 关闭 / `1` 开启） |

- **纯通用 GPU 着色器**：所有 35 种 Material 3 Expressive `RoundedPolygon` 图形、`ShapeMorph` 动画中间帧与波浪/环形抗锯齿进度条路径，均在 Dart 侧基于几何采样光栅化至共享 R8 `GlyphAtlas` 并通过 **Mode 1 精灵** 提交。Metal 着色器无需维护任何特定形状代码，跨平台移植到 Direct3D / Vulkan / WebGPU 只需实现 Mode 0 和 Mode 1 两个分支。
- **阴影近似**：Mode 0 使用 logistic CDF 近似高斯模糊阴影 `mask(d) = 1 / (1 + exp(1.7 * d / sigma))`，所有颜色与裁剪均采用预乘 Alpha（`One, OneMinusSourceAlpha`）。
- **嵌套裁剪**：`ClipInfo.intersect()` 维护父子裁剪交集，确保滚动视口中的圆角卡片与原生视图都不会越界溢出。

---

## 7. 文字、图标与图集管线

- **排版与回退**：`fc_shape_text` 使用 CoreText `CTTypesetter` 逐行断行与排版，自动利用系统字体回退支持中文与符号；`weight < 0` 约定映射为等宽字体（Menlo），用于代码片段卡片。
- **子像素清晰度**：`fc_rasterize_glyph` 按 1/4 设备像素的 `(subpixel_x, subpixel_y)` 偏移光栅化灰度位图；`GlyphAtlas`（4096×4096 R8 shelf packing）按 `(fontId, glyphId, scale, subpixelX, subpixelY)` 缓存字形，在保持 CoreText 字距与 kerning 的同时让位图 1:1 落在设备像素网格上。
- **Material Symbols Rounded**：`fc_shape_material_icon` 通过 `dladdr` 相对动态库路径自动加载 `MaterialSymbolsRounded.ttf`（支持 AOT 宿主与 `dart run` 无头脚本双路径查找），图标直接复用文字字形图集与 tint 管线。

---

## 8. 单帧时序与多窗口

1. 指针、键盘、滚轮、原生视图回调或 `Signal<T>` 写入触发 `Node.markNeedsBuild()`。
2. `CoreBinding` 登记脏节点并向所有需要刷新的 `_WindowSession` 调用 `fc_request_frame(windowId)`。
3. 主线程投递 `FC_EVENT_FRAME` 到 Dart；`CoreBinding` 按树深度升序重建脏子树并通过 `reconcile` 复用节点。
4. 根节点按 `BoxConstraints.tight(viewport)` 执行布局（含 `SingleChildScrollView` / `CustomScrollView` Sliver 协议与 `ScrollbarTheme`）。
5. 收集语义树（`Semantics`）并按需执行 `LayoutAuditIssue` 越界/遮挡审计。
6. 生成本窗口 `SceneBuilder` 40-float 缓冲；若共享 `GlyphAtlas` 变脏则调用 `fc_atlas_upload` 整体同步一次。
7. 调用 `fc_submit_frame` 交由主线程拆分 Layer 0 / Layer 1 / Layer 2 并执行 Metal 绘制呈现。

多窗口通过 `CoreBinding.openWindow(...)` 创建独立 `_WindowSession`（独立 `NSWindow`、节点树、场景缓冲、焦点与指针捕获），同时共享 `Signal` 状态与 `GlyphAtlas`，事件严格按 `FcEvent.window` 路由。

---

## 9. Agent-Friendly 校验体系

- **`Semantics` 树**：控件通过 `Semantics(role:, label:, value:, selected:, enabled:)` 声明语义信息，`CoreBinding.collectSemantics()` 导出包含全局坐标与状态的平铺语义表。
- **自动布局审计**：`CoreBinding.auditLayout()` 自动检查节点尺寸非法、文本或子控件超出父级裁剪范围等问题并返回 `LayoutAuditIssue` 列表。
- **`HeadlessBackend` + `AgentDriver`**：在无窗口环境下加载同一套 Dart 应用与 CoreText 字体渲染，支持脚本化点击、输入、IME 组合/上屏、滚动、快捷键与截图输出；`tool/agent_verify.dart` 作为端到端回归套件验证所有页面零布局问题。
