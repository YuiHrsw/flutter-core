library;

import '../core/animation.dart';
import '../core/widget.dart';
import 'theme.dart';

/// Feeds two Material 3 Expressive spring-driven values to interactive
/// controls:
/// - [press]: bouncy spatial spring driving corner morph & tactile scale/padding
/// - [activation]: critically damped effects spring driving state-layer alpha
class InteractiveMorph extends StatefulWidget {
  const InteractiveMorph({
    super.key,
    required this.pressed,
    required this.focused,
    required this.hovered,
    required this.builder,
  });

  final bool pressed;
  final bool focused;
  final bool hovered;
  final Widget Function(
    BuildContext context,
    double press,
    double activation,
  )
  builder;

  @override
  State<InteractiveMorph> createState() => _InteractiveMorphState();
}

class _InteractiveMorphState extends State<InteractiveMorph> {
  final AnimationController _press = AnimationController(initialValue: 0);
  final AnimationController _activation = AnimationController(initialValue: 0);

  double get _activationTarget =>
      widget.pressed || widget.focused ? 1.0 : (widget.hovered ? 0.72 : 0.0);

  @override
  void initState() {
    super.initState();
    _press.jumpTo(widget.pressed ? 1.0 : 0.0);
    _activation.jumpTo(_activationTarget);
  }

  @override
  void didUpdateWidget(covariant InteractiveMorph oldWidget) {
    super.didUpdateWidget(oldWidget);
    final MotionScheme scheme = MaterialTheme.maybeOf(context)?.motionScheme ??
        MotionScheme.expressive;
    if (oldWidget.pressed != widget.pressed) {
      _press.animateWithSpring(
        widget.pressed ? 1.0 : 0.0,
        spring: scheme.fastSpatial,
      );
    }
    final double target = _activationTarget;
    final double oldTarget = oldWidget.pressed || oldWidget.focused
        ? 1.0
        : (oldWidget.hovered ? 0.72 : 0.0);
    if ((target - oldTarget).abs() > 0.001) {
      _activation.animateWithSpring(target, spring: scheme.fastEffects);
    }
  }

  @override
  void dispose() {
    _press.dispose();
    _activation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return widget.builder(
      context,
      _press.progress.value,
      _activation.progress.value,
    );
  }
}
