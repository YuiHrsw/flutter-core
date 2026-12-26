library;

import '../core/animation.dart';
import '../core/color.dart';
import '../core/geometry.dart';
import '../core/widget.dart';
import '../widgets/basic.dart' show ScrollbarTheme;
import '../widgets/text.dart';
import 'color_scheme.dart';

class M3TextTheme {
  M3TextTheme._({
    required Color onSurface,
    required Color onSurfaceVariant,
  }) : displayLarge = TextStyle(
         color: onSurface,
         fontSize: 57,
         fontWeight: 400,
         letterSpacing: -0.25,
       ),
       displayMedium = TextStyle(
         color: onSurface,
         fontSize: 45,
         fontWeight: 400,
       ),
       displaySmall = TextStyle(
         color: onSurface,
         fontSize: 36,
         fontWeight: 400,
       ),
       headlineLarge = TextStyle(
         color: onSurface,
         fontSize: 32,
         fontWeight: 400,
       ),
       headlineMedium = TextStyle(
         color: onSurface,
         fontSize: 28,
         fontWeight: 400,
       ),
       headlineSmall = TextStyle(
         color: onSurface,
         fontSize: 24,
         fontWeight: 400,
       ),
       titleLarge = TextStyle(
         color: onSurface,
         fontSize: 22,
         fontWeight: 400,
       ),
       titleMedium = TextStyle(
         color: onSurface,
         fontSize: 16,
         fontWeight: 500,
         letterSpacing: 0.15,
       ),
       titleSmall = TextStyle(
         color: onSurface,
         fontSize: 14,
         fontWeight: 500,
         letterSpacing: 0.1,
       ),
       bodyLarge = TextStyle(
         color: onSurface,
         fontSize: 16,
         fontWeight: 400,
         letterSpacing: 0.5,
       ),
       bodyMedium = TextStyle(
         color: onSurface,
         fontSize: 14,
         fontWeight: 400,
         letterSpacing: 0.25,
       ),
       bodySmall = TextStyle(
         color: onSurfaceVariant,
         fontSize: 12,
         fontWeight: 400,
         letterSpacing: 0.4,
       ),
       labelLarge = TextStyle(
         color: onSurface,
         fontSize: 14,
         fontWeight: 500,
         letterSpacing: 0.1,
       ),
       labelMedium = TextStyle(
         color: onSurfaceVariant,
         fontSize: 12,
         fontWeight: 500,
         letterSpacing: 0.5,
       ),
       labelSmall = TextStyle(
         color: onSurfaceVariant,
         fontSize: 11,
         fontWeight: 500,
         letterSpacing: 0.5,
       ) {
    displayLargeEmphasized = displayLarge.copyWith(fontWeight: 500);
    displayMediumEmphasized = displayMedium.copyWith(fontWeight: 500);
    displaySmallEmphasized = displaySmall.copyWith(fontWeight: 500);
    headlineLargeEmphasized = headlineLarge.copyWith(fontWeight: 500);
    headlineMediumEmphasized = headlineMedium.copyWith(fontWeight: 500);
    headlineSmallEmphasized = headlineSmall.copyWith(fontWeight: 500);
    titleLargeEmphasized = titleLarge.copyWith(fontWeight: 500);
    titleMediumEmphasized = titleMedium.copyWith(fontWeight: 700);
    titleSmallEmphasized = titleSmall.copyWith(fontWeight: 700);
    bodyLargeEmphasized = bodyLarge.copyWith(fontWeight: 500);
    bodyMediumEmphasized = bodyMedium.copyWith(fontWeight: 500);
    bodySmallEmphasized = bodySmall.copyWith(fontWeight: 500);
    labelLargeEmphasized = labelLarge.copyWith(fontWeight: 700);
    labelMediumEmphasized = labelMedium.copyWith(fontWeight: 700);
    labelSmallEmphasized = labelSmall.copyWith(fontWeight: 700);
  }

  final TextStyle displayLarge;
  final TextStyle displayMedium;
  final TextStyle displaySmall;
  final TextStyle headlineLarge;
  final TextStyle headlineMedium;
  final TextStyle headlineSmall;
  final TextStyle titleLarge;
  final TextStyle titleMedium;
  final TextStyle titleSmall;
  final TextStyle bodyLarge;
  final TextStyle bodyMedium;
  final TextStyle bodySmall;
  final TextStyle labelLarge;
  final TextStyle labelMedium;
  final TextStyle labelSmall;
  late final TextStyle displayLargeEmphasized;
  late final TextStyle displayMediumEmphasized;
  late final TextStyle displaySmallEmphasized;
  late final TextStyle headlineLargeEmphasized;
  late final TextStyle headlineMediumEmphasized;
  late final TextStyle headlineSmallEmphasized;
  late final TextStyle titleLargeEmphasized;
  late final TextStyle titleMediumEmphasized;
  late final TextStyle titleSmallEmphasized;
  late final TextStyle bodyLargeEmphasized;
  late final TextStyle bodyMediumEmphasized;
  late final TextStyle bodySmallEmphasized;
  late final TextStyle labelLargeEmphasized;
  late final TextStyle labelMediumEmphasized;
  late final TextStyle labelSmallEmphasized;
}

class MaterialThemeData {
  MaterialThemeData({
    required this.colorScheme,
    this.motionScheme = MotionScheme.expressive,
  }) : textTheme = M3TextTheme._(
         onSurface: colorScheme.onSurface,
         onSurfaceVariant: colorScheme.onSurfaceVariant,
       );

  final M3ColorScheme colorScheme;
  final M3TextTheme textTheme;
  final MotionScheme motionScheme;
}

class MaterialTheme extends Widget {
  const MaterialTheme({super.key, required this.data, required this.child});

  final MaterialThemeData data;
  final Widget child;

  static MaterialThemeData? maybeOf(BuildContext context) =>
      context.findAncestorWidget<MaterialTheme>()?.data;

  static MaterialThemeData of(BuildContext context) {
    final MaterialThemeData? data = maybeOf(context);
    if (data == null) {
      throw StateError(
        'MaterialTheme.of() called without a MaterialTheme ancestor.',
      );
    }
    return data;
  }

  @override
  Node createNode() => _MaterialThemeNode(this);
}

class _MaterialThemeNode extends Node {
  _MaterialThemeNode(MaterialTheme widget) : super(widget);

  MaterialTheme get _widget => widget as MaterialTheme;
  Node? _child;

  @override
  Iterable<Node> get children =>
      _child == null ? const <Node>[] : <Node>[_child!];

  @override
  void onMount() {
    _child = reconcile(
      null,
      ScrollbarTheme(
        thumbColor: _widget.data.colorScheme.onSurfaceVariant.withAlpha(0.32),
        child: _widget.child,
      ),
    );
  }

  @override
  void update(covariant MaterialTheme next) {
    super.update(next);
    _child = reconcile(
      _child,
      ScrollbarTheme(
        thumbColor: next.data.colorScheme.onSurfaceVariant.withAlpha(0.32),
        child: next.child,
      ),
    );
  }

  @override
  void layout(BoxConstraints constraints) {
    final Node? child = _child;
    if (child == null) {
      size = constraints.constrain(Size.zero);
      return;
    }
    child.layout(constraints);
    size = child.size;
  }
}
