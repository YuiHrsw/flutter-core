library flutter_core;

export 'src/core/animation.dart';
export 'src/core/binding.dart' show CoreBinding, LayoutAuditIssue, runApp;
export 'src/core/color.dart';
export 'src/core/geometry.dart';
export 'src/core/scheduler.dart' show FrameScheduler, Ticker;
export 'src/core/semantics.dart' show Semantics, SemanticsData, SemanticsRole;
export 'src/core/signal.dart' show ReadableSignal, Signal;
export 'src/core/widget.dart';
export 'src/core/window_options.dart';
export 'src/input/events.dart'
    show KeyEvent, PointerEvent, ScrollEvent, SingleActivator;
export 'src/input/text_input.dart'
    show TextEditingValue, TextInputClient, TextInputConnection, TextRange;
export 'src/material/material.dart';
export 'src/platform/platform.dart'
    show
        NativeMenuItem,
        NativeMenuSection,
        PlatformBackend,
        PlatformCursor,
        PlatformEvent,
        PlatformEventType,
        TextInputOp,
        kModifierAlt,
        kModifierControl,
        kModifierMeta,
        kModifierShift,
        platformBackend,
        registerPlatformBackend;
export 'src/testing/agent_driver.dart' show AgentDriver;
export 'src/testing/headless_backend.dart' show HeadlessBackend;
export 'src/widgets/basic.dart';
export 'src/widgets/editable_text.dart';
export 'src/widgets/icon.dart';
export 'src/widgets/interactive.dart';
export 'src/widgets/platform_view.dart';
export 'src/widgets/shortcuts.dart';
export 'src/widgets/sliver.dart';
export 'src/widgets/text.dart';
