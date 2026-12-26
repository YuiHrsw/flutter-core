library;

import 'dart:math' as math;

import 'scheduler.dart';
import 'signal.dart';

typedef Curve = double Function(double t);

double linearCurve(double t) => t;

double emphasizedDecelerate(double t) {
  final double inverse = 1 - t;
  return 1 - inverse * inverse * inverse;
}

double emphasizedAccelerate(double t) => t * t * t;

double standardCurve(double t) {
  if (t < 0.5) return 4 * t * t * t;
  final double inverse = -2 * t + 2;
  return 1 - inverse * inverse * inverse / 2;
}

/// Physical spring specification parameterized by Material 3 Expressive's
/// `dampingRatio` and `stiffness`.
class SpringDescription {
  const SpringDescription({
    required this.stiffness,
    required this.dampingRatio,
    this.mass = 1.0,
  });

  /// Material 3 Expressive spatial springs (bouncy, energetic overshoot).
  static const SpringDescription expressiveFastSpatial = SpringDescription(
    stiffness: 800,
    dampingRatio: 0.6,
  );
  static const SpringDescription expressiveDefaultSpatial = SpringDescription(
    stiffness: 380,
    dampingRatio: 0.8,
  );
  static const SpringDescription expressiveSlowSpatial = SpringDescription(
    stiffness: 200,
    dampingRatio: 0.8,
  );

  /// Material 3 Expressive effects springs (critically damped, no overshoot).
  static const SpringDescription expressiveFastEffects = SpringDescription(
    stiffness: 3800,
    dampingRatio: 1.0,
  );
  static const SpringDescription expressiveDefaultEffects = SpringDescription(
    stiffness: 1600,
    dampingRatio: 1.0,
  );
  static const SpringDescription expressiveSlowEffects = SpringDescription(
    stiffness: 800,
    dampingRatio: 1.0,
  );

  /// Material 3 Standard spatial springs (calm, minimal bounce).
  static const SpringDescription standardFastSpatial = SpringDescription(
    stiffness: 1400,
    dampingRatio: 0.9,
  );
  static const SpringDescription standardDefaultSpatial = SpringDescription(
    stiffness: 700,
    dampingRatio: 0.9,
  );
  static const SpringDescription standardSlowSpatial = SpringDescription(
    stiffness: 300,
    dampingRatio: 0.9,
  );

  static const SpringDescription spatial = expressiveDefaultSpatial;
  static const SpringDescription effects = expressiveDefaultEffects;

  final double stiffness;
  final double dampingRatio;
  final double mass;

  double get damping => 2.0 * dampingRatio * math.sqrt(stiffness * mass);
}

enum MotionSchemeKind { expressive, standard }

/// Material 3 Expressive motion token scheme providing 6 standard spring specs.
class MotionScheme {
  const MotionScheme._({
    required this.kind,
    required this.fastSpatial,
    required this.defaultSpatial,
    required this.slowSpatial,
    required this.fastEffects,
    required this.defaultEffects,
    required this.slowEffects,
  });

  static const MotionScheme expressive = MotionScheme._(
    kind: MotionSchemeKind.expressive,
    fastSpatial: SpringDescription.expressiveFastSpatial,
    defaultSpatial: SpringDescription.expressiveDefaultSpatial,
    slowSpatial: SpringDescription.expressiveSlowSpatial,
    fastEffects: SpringDescription.expressiveFastEffects,
    defaultEffects: SpringDescription.expressiveDefaultEffects,
    slowEffects: SpringDescription.expressiveSlowEffects,
  );

  static const MotionScheme standard = MotionScheme._(
    kind: MotionSchemeKind.standard,
    fastSpatial: SpringDescription.standardFastSpatial,
    defaultSpatial: SpringDescription.standardDefaultSpatial,
    slowSpatial: SpringDescription.standardSlowSpatial,
    fastEffects: SpringDescription.expressiveFastEffects,
    defaultEffects: SpringDescription.expressiveDefaultEffects,
    slowEffects: SpringDescription.expressiveSlowEffects,
  );

  final MotionSchemeKind kind;
  final SpringDescription fastSpatial;
  final SpringDescription defaultSpatial;
  final SpringDescription slowSpatial;
  final SpringDescription fastEffects;
  final SpringDescription defaultEffects;
  final SpringDescription slowEffects;
}

enum _AnimationMode { idle, tween, spring, repeat }

/// Unified frame-ticker-driven animation controller supporting velocity-preserving
/// retargetable springs, curves, and deterministic headless stepping.
class AnimationController {
  AnimationController({
    this.duration = const Duration(milliseconds: 220),
    this.curve = emphasizedDecelerate,
    double initialValue = 1.0,
  }) : progress = Signal<double>(initialValue),
       _from = initialValue,
       _to = initialValue,
       _position = initialValue {
    _ticker = Ticker(_onTick);
  }

  final Duration duration;
  final Curve curve;
  final Signal<double> progress;

  late final Ticker _ticker;
  _AnimationMode _mode = _AnimationMode.idle;
  double _from;
  double _to;
  double _position;
  double _velocity = 0.0;
  SpringDescription _spring = SpringDescription.expressiveDefaultSpatial;
  int _lastElapsedUs = 0;

  double get value => progress.value;
  double get velocity => _velocity;
  bool get isAnimating => _ticker.isActive;

  void jumpTo(double value) {
    _ticker.stop();
    _mode = _AnimationMode.idle;
    _from = value;
    _to = value;
    _position = value;
    _velocity = 0.0;
    progress.value = value;
  }

  void animateTo(double target, {bool animate = true}) {
    if ((progress.value - target).abs() < 0.0001 && _velocity.abs() < 0.01) {
      jumpTo(target);
      return;
    }
    _from = progress.value;
    _to = target;
    _position = progress.value;
    _velocity = 0.0;
    if (!animate || duration.inMicroseconds <= 0) {
      jumpTo(target);
      return;
    }
    _mode = _AnimationMode.tween;
    _lastElapsedUs = 0;
    _ticker
      ..stop()
      ..start();
  }

  /// Launches or retargets a physical spring simulation while preserving
  /// current velocity so rapid interruptions stay completely fluid.
  void animateWithSpring(
    double target, {
    SpringDescription spring = SpringDescription.expressiveDefaultSpatial,
    bool animate = true,
  }) {
    if ((progress.value - target).abs() < 0.0005 && _velocity.abs() < 0.005) {
      jumpTo(target);
      return;
    }
    _from = progress.value;
    _to = target;
    _position = progress.value;
    _spring = spring;
    if (!animate) {
      jumpTo(target);
      return;
    }
    _mode = _AnimationMode.spring;
    _lastElapsedUs = 0;
    _ticker
      ..stop()
      ..start();
  }

  /// Loops continuously in `[0, 1)` for indeterminate progress / loading shapes.
  void repeat() {
    _mode = _AnimationMode.repeat;
    _lastElapsedUs = 0;
    _velocity = 0.0;
    _ticker
      ..stop()
      ..start();
  }

  void _onTick(Duration elapsed) {
    final int elapsedUs = elapsed.inMicroseconds;
    switch (_mode) {
      case _AnimationMode.idle:
        _ticker.stop();
      case _AnimationMode.tween:
        final double raw = elapsedUs / duration.inMicroseconds;
        if (raw >= 1.0) {
          jumpTo(_to);
          return;
        }
        _position = _from + (_to - _from) * curve(raw);
        progress.value = _position;
      case _AnimationMode.spring:
        final double dt =
            ((elapsedUs - _lastElapsedUs) / 1000000.0).clamp(0.001, 0.033);
        _lastElapsedUs = elapsedUs;
        final double k = _spring.stiffness;
        final double c = _spring.damping;
        final double invM = 1.0 / _spring.mass;
        const int substeps = 8;
        final double step = dt / substeps;
        for (int i = 0; i < substeps; i += 1) {
          final double acc = (-k * (_position - _to) - c * _velocity) * invM;
          _velocity += acc * step;
          _position += _velocity * step;
        }
        if ((_position - _to).abs() < 0.0008 && _velocity.abs() < 0.008) {
          jumpTo(_to);
          return;
        }
        progress.value = _position;
      case _AnimationMode.repeat:
        final double raw = elapsedUs / duration.inMicroseconds;
        final double phase = raw - raw.floorToDouble();
        _position = phase;
        progress.value = phase;
    }
  }

  void dispose() {
    _ticker.dispose();
  }
}
