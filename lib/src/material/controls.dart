library;

import 'dart:math' as math;

import '../core/animation.dart';
import '../core/color.dart';
import '../core/geometry.dart';
import '../core/semantics.dart';
import '../core/widget.dart';
import '../input/events.dart';
import '../scene/glyph_atlas.dart';
import '../scene/scene.dart';
import '../widgets/basic.dart';
import '../widgets/icon.dart';
import '../widgets/interactive.dart';
import '../widgets/text.dart';
import 'color_scheme.dart';
import 'motion.dart';
import 'rounded_polygon.dart';
import 'theme.dart';

class Switch extends StatefulWidget {
  const Switch({
    super.key,
    required this.value,
    this.onChanged,
    this.focusLabel = 'Switch',
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String focusLabel;

  @override
  State<Switch> createState() => _SwitchState();
}

class _SwitchState extends State<Switch> {
  final AnimationController _position = AnimationController(initialValue: 0);

  @override
  void initState() {
    super.initState();
    _position.jumpTo(widget.value ? 1.0 : 0.0);
  }

  @override
  void didUpdateWidget(covariant Switch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      final MotionScheme scheme =
          MaterialTheme.maybeOf(context)?.motionScheme ??
          MotionScheme.expressive;
      _position.animateWithSpring(
        widget.value ? 1.0 : 0.0,
        spring: scheme.fastSpatial,
      );
    }
  }

  @override
  void dispose() {
    _position.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final MaterialThemeData theme = MaterialTheme.of(context);
    final M3ColorScheme scheme = theme.colorScheme;
    final bool enabled = widget.onChanged != null;
    return Semantics(
      role: SemanticsRole.switchControl,
      label: widget.focusLabel,
      checked: widget.value,
      enabled: enabled,
      child: InteractiveRegion(
        enabled: enabled,
        focusLabel: widget.focusLabel,
        onTap: enabled ? () => widget.onChanged!(!widget.value) : null,
        builder: (BuildContext context, InteractiveRegionState state) {
          final double raw = _position.progress.value;
          final double tColor = raw.clamp(0.0, 1.0);
          final double thumbSize =
              (14 + 6 * tColor + (state.pressed ? 3 : 0)).clamp(12.0, 23.0);
          final double left = (13 + 18 * raw - thumbSize / 2).clamp(2.0, 42.0 - thumbSize);
          final double top = (26 - thumbSize) / 2;
          Color track = enabled
              ? Color.mix(scheme.surfaceContainerHighest, scheme.primary, tColor)
              : scheme.onSurface.withAlpha(0.12);
          if (enabled) {
            final double layer = state.pressed
                ? 0.10
                : state.focused
                ? 0.10
                : state.hovered
                ? 0.08
                : 0;
            if (layer > 0) {
              track = Color.mix(
                track,
                tColor > 0.5 ? scheme.onPrimary : scheme.onSurface,
                layer,
              );
            }
          }
          final Color border = enabled
              ? Color.mix(scheme.outline, Color.transparent, tColor)
              : scheme.onSurface.withAlpha(0.12);
          final Color thumb = enabled
              ? Color.mix(scheme.outline, scheme.onPrimary, tColor)
              : Color.mix(scheme.surface, scheme.onSurface.withAlpha(0.38), tColor);
          return SizedBox(
            width: 44,
            height: 26,
            child: Stack(
              children: <Widget>[
                Container(
                  width: 44,
                  height: 26,
                  borderRadius: BorderRadius.circular(13),
                  color: track,
                  borderColor: border,
                  borderWidth: tColor < 0.5 ? 1.5 : 0,
                ),
                Positioned(
                  left: left,
                  top: top,
                  width: thumbSize,
                  height: thumbSize,
                  child: Container(
                    alignment: Alignment.center,
                    borderRadius: BorderRadius.circular(thumbSize / 2),
                    color: thumb,
                    child: tColor > 0.65
                        ? Icon(Icons.check, size: 12, color: scheme.primary)
                        : null,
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

/// Material 3 Expressive slider with vertical pill handle, active/inactive
/// track gap, end stop indicator, and spring-animated handle narrowing.
class Slider extends StatefulWidget {
  const Slider({
    super.key,
    required this.value,
    this.min = 0.0,
    this.max = 1.0,
    this.width = 210,
    this.onChanged,
    this.focusLabel = 'Slider',
    this.showValueBadge = true,
  });

  final double value;
  final double min;
  final double max;
  final double width;
  final ValueChanged<double>? onChanged;
  final String focusLabel;
  final bool showValueBadge;

  @override
  State<StatefulWidget> createState() => _SliderState();
}

class _SliderState extends State<Slider> {
  bool _hovered = false;
  bool _focused = false;
  bool _pressed = false;
  final AnimationController _activation = AnimationController(initialValue: 0);
  final AnimationController _press = AnimationController(initialValue: 0);

  bool get _enabled => widget.onChanged != null;

  @override
  void dispose() {
    _activation.dispose();
    _press.dispose();
    super.dispose();
  }

  void _animateInteraction() {
    final MotionScheme scheme =
        MaterialTheme.maybeOf(context)?.motionScheme ??
        MotionScheme.expressive;
    _activation.animateWithSpring(
      _pressed || _focused ? 1.0 : (_hovered ? 0.75 : 0.0),
      spring: scheme.fastEffects,
    );
    _press.animateWithSpring(
      _pressed ? 1.0 : 0.0,
      spring: scheme.fastSpatial,
    );
  }

  void _onHover(bool value) {
    if (_hovered == value) return;
    _hovered = value;
    _animateInteraction();
    setState(() {});
  }

  void _onFocus(bool value) {
    if (_focused == value) return;
    _focused = value;
    _animateInteraction();
    setState(() {});
  }

  void _emitFromLocal(Offset local) {
    if (!_enabled) return;
    const double edge = 8;
    final double trackWidth = math.max(1, widget.width - edge * 2);
    final double fraction = ((local.dx - edge) / trackWidth).clamp(0.0, 1.0);
    double next = widget.min + (widget.max - widget.min) * fraction;
    next = (next * 20).round() / 20.0;
    widget.onChanged!(next);
  }

  void _onPointerDown(PointerEvent event) {
    if (!_enabled) return;
    _pressed = true;
    _animateInteraction();
    setState(() {});
    _emitFromLocal(event.localPosition);
  }

  void _onPointerMove(PointerEvent event) {
    if (!_enabled || !_pressed) return;
    _emitFromLocal(event.localPosition);
  }

  void _onPointerUp(PointerEvent event) {
    if (_pressed) {
      _pressed = false;
      _animateInteraction();
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final MaterialThemeData theme = MaterialTheme.of(context);
    final M3ColorScheme scheme = theme.colorScheme;
    final double range = widget.max - widget.min;
    final double fraction = range <= 0
        ? 0.0
        : ((widget.value - widget.min) / range).clamp(0.0, 1.0);
    const double edge = 8;
    final double trackWidth = math.max(1, widget.width - edge * 2);
    final double thumbX = edge + trackWidth * fraction;
    final Color activeColor = _enabled
        ? scheme.primary
        : scheme.onSurface.withAlpha(0.38);
    final Color inactiveColor = _enabled
        ? scheme.secondaryContainer
        : scheme.onSurface.withAlpha(0.12);
    final double press = _press.progress.value;
    final double activation = _activation.progress.value.clamp(0.0, 1.0);

    // M3E vertical pill handle narrows slightly & grows taller when pressed
    final double handleWidth = (4.0 - 1.5 * press).clamp(2.2, 5.0);
    final double handleHeight = (24.0 + 4.0 * press).clamp(22.0, 30.0);
    const double trackH = 10.0;
    final double gap = 5.0 + 1.5 * press.clamp(0.0, 1.2);
    final double activeEnd = math.max(edge, thumbX - handleWidth * 0.5 - gap);
    final double inactiveStart = math.min(
      edge + trackWidth,
      thumbX + handleWidth * 0.5 + gap,
    );
    final double activeW = math.max(0.0, activeEnd - edge);
    final double inactiveW = math.max(0.0, edge + trackWidth - inactiveStart);
    final int percent = (fraction * 100).round();

    return Semantics(
      role: SemanticsRole.slider,
      label: widget.focusLabel,
      value: '$percent%',
      enabled: _enabled,
      child: PointerRegion(
        enabled: _enabled,
        focusable: true,
        focusLabel: widget.focusLabel,
        onPointerDown: _onPointerDown,
        onPointerMove: _onPointerMove,
        onPointerUp: _onPointerUp,
        onHoverChanged: _onHover,
        onFocusChanged: _onFocus,
        child: SizedBox(
          width: widget.width,
          height: 32,
          child: Stack(
            children: <Widget>[
              if (activeW > 1)
                Positioned(
                  left: edge,
                  top: (32 - trackH) / 2,
                  width: activeW,
                  height: trackH,
                  child: Container(
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(trackH / 2),
                      bottomLeft: const Radius.circular(trackH / 2),
                      topRight: const Radius.circular(2.5),
                      bottomRight: const Radius.circular(2.5),
                    ),
                    color: activeColor,
                  ),
                ),
              if (inactiveW > 1)
                Positioned(
                  left: inactiveStart,
                  top: (32 - trackH) / 2,
                  width: inactiveW,
                  height: trackH,
                  child: Container(
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(2.5),
                      bottomLeft: const Radius.circular(2.5),
                      topRight: const Radius.circular(trackH / 2),
                      bottomRight: const Radius.circular(trackH / 2),
                    ),
                    color: inactiveColor,
                  ),
                ),
              // M3E end stop indicator dot
              if (inactiveW > 10)
                Positioned(
                  left: edge + trackWidth - 6,
                  top: 14,
                  width: 4,
                  height: 4,
                  child: Container(
                    borderRadius: BorderRadius.circular(2),
                    color: activeColor.withAlpha(0.72),
                  ),
                ),
              // Vertical M3E pill handle
              Positioned(
                left: thumbX - handleWidth / 2,
                top: (32 - handleHeight) / 2,
                width: handleWidth,
                height: handleHeight,
                child: Container(
                  borderRadius: BorderRadius.circular(handleWidth / 2),
                  color: activeColor,
                ),
              ),
              if (widget.showValueBadge && _enabled && activation > 0.25)
                Positioned(
                  left: (thumbX - 18).clamp(0.0, widget.width - 36),
                  top: -22,
                  width: 36,
                  height: 20,
                  child: Container(
                    alignment: Alignment.center,
                    borderRadius: BorderRadius.circular(10),
                    color: scheme.inverseSurface,
                    child: Text(
                      '$percent',
                      style: theme.textTheme.labelSmall.copyWith(
                        color: scheme.inverseOnSurface,
                        fontSize: 10,
                        fontWeight: 600,
                      ),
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

class Checkbox extends StatelessWidget {
  const Checkbox({
    super.key,
    required this.value,
    this.onChanged,
    this.focusLabel = 'Checkbox',
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String focusLabel;

  @override
  Widget build(BuildContext context) {
    final M3ColorScheme scheme = MaterialTheme.of(context).colorScheme;
    final bool enabled = onChanged != null;
    return Semantics(
      role: SemanticsRole.checkbox,
      label: focusLabel,
      checked: value,
      enabled: enabled,
      child: InteractiveRegion(
        enabled: enabled,
        focusLabel: focusLabel,
        onTap: enabled ? () => onChanged!(!value) : null,
        builder: (BuildContext context, InteractiveRegionState state) {
          Color fill = value
              ? (enabled ? scheme.primary : scheme.onSurface.withAlpha(0.12))
              : Color.transparent;
          Color border = value
              ? (enabled ? scheme.primary : scheme.onSurface.withAlpha(0.12))
              : (enabled
                    ? scheme.onSurfaceVariant
                    : scheme.onSurface.withAlpha(0.38));
          if (enabled && state.focused) border = scheme.primary;
          return InteractiveMorph(
            pressed: state.pressed,
            focused: state.focused,
            hovered: state.hovered,
            builder: (BuildContext context, double press, double activation) {
              final double extent = (18 + 2.5 * press).clamp(16.0, 22.0);
              Color animatedFill = fill;
              if (enabled && activation > 0) {
                animatedFill = value
                    ? Color.mix(fill, scheme.onPrimary, 0.10 * activation.clamp(0.0, 1.0))
                    : Color.mix(scheme.surface, scheme.primary, 0.10 * activation.clamp(0.0, 1.0));
              }
              return SizedBox(
                width: 28,
                height: 28,
                child: Center(
                  child: Container(
                    width: extent,
                    height: extent,
                    alignment: Alignment.center,
                    borderRadius: BorderRadius.circular((4 + 3 * press).clamp(2.0, 9.0)),
                    color: animatedFill,
                    borderColor: border,
                    borderWidth: 1.8,
                    child: value
                        ? Icon(Icons.check, size: 13, color: scheme.onPrimary)
                        : null,
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class RadioButton extends StatelessWidget {
  const RadioButton({
    super.key,
    required this.selected,
    this.onSelected,
    this.focusLabel = 'Radio button',
  });

  final bool selected;
  final VoidCallback? onSelected;
  final String focusLabel;

  @override
  Widget build(BuildContext context) {
    final M3ColorScheme scheme = MaterialTheme.of(context).colorScheme;
    final bool enabled = onSelected != null;
    return Semantics(
      role: SemanticsRole.radio,
      label: focusLabel,
      selected: selected,
      enabled: enabled,
      child: InteractiveRegion(
        enabled: enabled,
        focusLabel: focusLabel,
        onTap: enabled ? onSelected : null,
        builder: (BuildContext context, InteractiveRegionState state) {
          Color border = selected
              ? (enabled ? scheme.primary : scheme.onSurface.withAlpha(0.12))
              : (enabled
                    ? scheme.onSurfaceVariant
                    : scheme.onSurface.withAlpha(0.38));
          if (enabled && state.focused) border = scheme.primary;
          return InteractiveMorph(
            pressed: state.pressed,
            focused: state.focused,
            hovered: state.hovered,
            builder: (BuildContext context, double press, double activation) {
              final double extent = (18 + 2.5 * press).clamp(16.0, 22.0);
              return SizedBox(
                width: 28,
                height: 28,
                child: Center(
                  child: Container(
                    width: extent,
                    height: extent,
                    alignment: Alignment.center,
                    borderRadius: BorderRadius.circular(extent / 2),
                    borderColor: border,
                    borderWidth: 1.8,
                    color: activation > 0
                        ? scheme.primary.withAlpha(0.10 * activation.clamp(0.0, 1.0))
                        : Color.transparent,
                    child: selected
                        ? Container(
                            width: (8 + 2 * press).clamp(6.0, 11.0),
                            height: (8 + 2 * press).clamp(6.0, 11.0),
                            borderRadius: BorderRadius.circular(6),
                            color: enabled
                                ? scheme.primary
                                : scheme.onSurface.withAlpha(0.12),
                          )
                        : null,
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

/// Standard Material 3 linear progress indicator supporting both determinate
/// ([value] in `0..1`, with M3 track gap + stop dot) and indeterminate
/// ([value] == `null`) animated modes.
class LinearProgressIndicator extends StatefulWidget {
  const LinearProgressIndicator({
    super.key,
    this.value,
    this.height = 4,
    this.color,
    this.trackColor,
  });

  final double? value;
  final double height;
  final Color? color;
  final Color? trackColor;

  @override
  State<LinearProgressIndicator> createState() =>
      _LinearProgressIndicatorState();
}

class _LinearProgressIndicatorState extends State<LinearProgressIndicator> {
  final AnimationController _indeterminate = AnimationController(
    duration: const Duration(milliseconds: 1600),
    initialValue: 0,
  );

  @override
  void initState() {
    super.initState();
    if (widget.value == null) _indeterminate.repeat();
  }

  @override
  void didUpdateWidget(covariant LinearProgressIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != null && widget.value == null) {
      _indeterminate.repeat();
    } else if (oldWidget.value == null && widget.value != null) {
      _indeterminate.jumpTo(0);
    }
  }

  @override
  void dispose() {
    _indeterminate.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final M3ColorScheme scheme = MaterialTheme.of(context).colorScheme;
    final Color active = widget.color ?? scheme.primary;
    final Color track = widget.trackColor ?? scheme.secondaryContainer;
    final double h = widget.height;

    if (widget.value == null) {
      final double p = _indeterminate.progress.value;
      // Smooth Material indeterminate bar sliding left-to-right
      final double head = (p * 1.45).clamp(0.0, 1.0);
      final double tail = ((p - 0.35) * 1.54).clamp(0.0, 1.0);
      final int leftFlex = (tail * 100).round().clamp(0, 99);
      final int barFlex = ((head - tail) * 100).round().clamp(1, 100 - leftFlex);
      final int rightFlex = math.max(0, 100 - leftFlex - barFlex);
      return Semantics(
        role: SemanticsRole.progress,
        label: 'Indeterminate linear progress',
        child: SizedBox(
          height: h,
          child: Row(
            children: <Widget>[
              if (leftFlex > 0)
                Expanded(
                  flex: leftFlex,
                  child: Container(
                    height: h,
                    borderRadius: BorderRadius.circular(h / 2),
                    color: track,
                  ),
                ),
              if (leftFlex > 0) const SizedBox(width: 4),
              Expanded(
                flex: barFlex,
                child: Container(
                  height: h,
                  borderRadius: BorderRadius.circular(h / 2),
                  color: active,
                ),
              ),
              if (rightFlex > 0) const SizedBox(width: 4),
              if (rightFlex > 0)
                Expanded(
                  flex: rightFlex,
                  child: Container(
                    height: h,
                    borderRadius: BorderRadius.circular(h / 2),
                    color: track,
                  ),
                ),
            ],
          ),
        ),
      );
    }

    final double fraction = widget.value!.clamp(0.0, 1.0);
    return Semantics(
      role: SemanticsRole.progress,
      label: 'Linear progress',
      value: '${(fraction * 100).round()}%',
      child: _AnimatedProgress(
        value: fraction,
        builder: (BuildContext context, double animated) {
          final double clamped = animated.clamp(0.0, 1.0);
          final int filled = (clamped * 100).round().clamp(1, 99);
          return SizedBox(
            height: h,
            child: clamped <= 0.01
                ? Container(
                    borderRadius: BorderRadius.circular(h / 2),
                    color: track,
                  )
                : clamped >= 0.99
                ? Container(
                    borderRadius: BorderRadius.circular(h / 2),
                    color: active,
                  )
                : Row(
                    children: <Widget>[
                      Expanded(
                        flex: filled,
                        child: Container(
                          height: h,
                          borderRadius: BorderRadius.circular(h / 2),
                          color: active,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        flex: 100 - filled,
                        child: Stack(
                          children: <Widget>[
                            Container(
                              height: h,
                              borderRadius: BorderRadius.circular(h / 2),
                              color: track,
                            ),
                            Positioned(
                              right: 0,
                              top: 0,
                              width: h,
                              height: h,
                              child: Container(
                                borderRadius: BorderRadius.circular(h / 2),
                                color: active,
                              ),
                            ),
                          ],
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

/// Standard Material 3 circular progress indicator (non-wavy smooth ring)
/// supporting both determinate ([value] in `0..1`, with crisp M3 track gap)
/// and indeterminate ([value] == `null`, continuous spinning arc) modes.
class CircularProgressIndicator extends StatefulWidget {
  const CircularProgressIndicator({
    super.key,
    this.value,
    this.size = 38,
    this.strokeWidth = 3.5,
    this.color,
    this.trackColor,
  });

  final double? value;
  final double size;
  final double strokeWidth;
  final Color? color;
  final Color? trackColor;

  @override
  State<CircularProgressIndicator> createState() =>
      _CircularProgressIndicatorState();
}

class _CircularProgressIndicatorState extends State<CircularProgressIndicator> {
  final AnimationController _spin = AnimationController(
    duration: const Duration(milliseconds: 1400),
    initialValue: 0,
  );

  @override
  void initState() {
    super.initState();
    if (widget.value == null) _spin.repeat();
  }

  @override
  void didUpdateWidget(covariant CircularProgressIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != null && widget.value == null) {
      _spin.repeat();
    } else if (oldWidget.value == null && widget.value != null) {
      _spin.jumpTo(0);
    }
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final M3ColorScheme scheme = MaterialTheme.of(context).colorScheme;
    final Color active = widget.color ?? scheme.primary;
    final Color track = widget.trackColor ?? scheme.secondaryContainer;
    final double? val = widget.value?.clamp(0.0, 1.0);
    final double phase = _spin.progress.value;
    return Semantics(
      role: SemanticsRole.progress,
      label: val == null
          ? 'Indeterminate circular progress'
          : 'Circular progress',
      value: val == null ? null : '${(val * 100).round()}%',
      child: _StandardRingWidget(
        size: widget.size,
        strokeWidth: widget.strokeWidth,
        value: val,
        phase: phase,
        color: active,
        trackColor: track,
      ),
    );
  }
}

class _StandardRingWidget extends Widget {
  const _StandardRingWidget({
    required this.size,
    required this.strokeWidth,
    required this.value,
    required this.phase,
    required this.color,
    required this.trackColor,
  });

  final double size;
  final double strokeWidth;
  final double? value;
  final double phase;
  final Color color;
  final Color trackColor;

  @override
  Node createNode() => _StandardRingNode(this);
}

class _StandardRingNode extends Node {
  _StandardRingNode(_StandardRingWidget widget) : super(widget);

  _StandardRingWidget get _widget => widget as _StandardRingWidget;

  @override
  void layout(BoxConstraints constraints) {
    size = constraints.constrain(Size(_widget.size, _widget.size));
  }

  @override
  void paint(SceneBuilder scene, Offset origin, ClipInfo clip) {
    final GlyphAtlas? atlas = activeGlyphAtlas;
    if (atlas == null) return;
    final _StandardRingWidget w = _widget;
    final double dpr = activeDevicePixelRatio;
    final int side = math.max(8, (w.size * dpr).round()) + 2;
    final double sw = w.strokeWidth * dpr;
    final double cx = side * 0.5;
    final double cy = side * 0.5;
    final double baseR = math.max(2.0, (w.size * 0.5 - w.strokeWidth * 0.6 - 1.0) * dpr);
    final double pad = 1.0 / dpr;
    // Angular gap so active & track arcs never touch or overlap.
    final double gapAngle = (sw * 2.2) / baseR;

    void drawArc(Object cacheKey, double startA, double sweepA, Color col) {
      if (sweepA <= 0.02) return;
      final GlyphPlacement place = atlas.resolveMask(cacheKey, side, side, dpr, () {
        final int steps = math.max(8, (sweepA / (math.pi * 2.0) * 56).ceil());
        final List<double> pts = <double>[];
        for (int i = 0; i <= steps; i += 1) {
          final double a = startA + sweepA * (i / steps);
          pts
            ..add(cx + baseR * math.cos(a))
            ..add(cy + baseR * math.sin(a));
        }
        return rasterizePolylineStroke(pts, width: side, height: side, strokeWidth: sw);
      });
      if (place.isEmpty) return;
      scene.addSprite(
        rect: Rect.fromLTWH(origin.dx - pad, origin.dy - pad, place.width, place.height),
        u0: place.u0,
        v0: place.v0,
        u1: place.u1,
        v1: place.v1,
        color: col,
        clip: clip,
      );
    }

    if (w.value == null) {
      // Indeterminate spinning breathing arc
      final int step = (w.phase * 36).round() % 36;
      final double p = step / 36.0;
      final double startA = -math.pi * 0.5 + p * math.pi * 2.0;
      final double sweepA = math.pi * (0.45 + 0.35 * math.sin(p * math.pi * 2.0));
      drawArc(('stdCI', side, step), startA, sweepA, w.color);
      return;
    }

    final int valBucket = (w.value! * 40).round();
    final double frac = valBucket / 40.0;
    const double startA = -math.pi * 0.5;
    final double sweepA = frac * math.pi * 2.0;
    // Track ONLY spans the remaining inactive arc with M3 gap at both ends!
    if (frac < 0.98) {
      final double trackStart = frac <= 0.02 ? startA : startA + sweepA + gapAngle;
      final double trackSweep = frac <= 0.02
          ? math.pi * 2.0
          : math.max(0.0, math.pi * 2.0 - sweepA - gapAngle * 2.0);
      drawArc(('stdCT', side, valBucket), trackStart, trackSweep, w.trackColor);
    }
    if (frac > 0.01) {
      drawArc(('stdCA', side, valBucket), startA, sweepA, w.color);
    }
  }
}

/// Material 3 Expressive wavy linear progress indicator rendered with pure-Dart
/// analytic anti-aliased stroke coverage (smooth flowing sine wave + stop dot).
class WavyLinearProgressIndicator extends StatefulWidget {
  const WavyLinearProgressIndicator({
    super.key,
    required this.value,
    this.width = 220,
    this.height = 12,
    this.strokeWidth = 3.2,
    this.wavelength = 24,
    this.color,
    this.trackColor,
    this.animateWave = true,
  });

  final double value;
  final double width;
  final double height;
  final double strokeWidth;
  final double wavelength;
  final Color? color;
  final Color? trackColor;
  final bool animateWave;

  @override
  State<WavyLinearProgressIndicator> createState() =>
      _WavyLinearProgressIndicatorState();
}

class _WavyLinearProgressIndicatorState
    extends State<WavyLinearProgressIndicator> {
  final AnimationController _phase = AnimationController(
    duration: const Duration(milliseconds: 1400),
    initialValue: 0,
  );
  final AnimationController _valueCtrl = AnimationController(initialValue: 0);

  @override
  void initState() {
    super.initState();
    _valueCtrl.jumpTo(widget.value.clamp(0.0, 1.0));
    if (widget.animateWave) _phase.repeat();
  }

  @override
  void didUpdateWidget(covariant WavyLinearProgressIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((oldWidget.value - widget.value).abs() > 0.001) {
      final MotionScheme scheme =
          MaterialTheme.maybeOf(context)?.motionScheme ??
          MotionScheme.expressive;
      _valueCtrl.animateWithSpring(
        widget.value.clamp(0.0, 1.0),
        spring: scheme.defaultSpatial,
      );
    }
  }

  @override
  void dispose() {
    _phase.dispose();
    _valueCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final M3ColorScheme scheme = MaterialTheme.of(context).colorScheme;
    final Color active = widget.color ?? scheme.primary;
    final Color track = widget.trackColor ?? scheme.secondaryContainer;
    final double frac = _valueCtrl.progress.value.clamp(0.0, 1.0);
    final double phase = _phase.progress.value;
    final double activeW = widget.width * frac;
    final double trackStart = math.min(widget.width, activeW + 6);
    final double trackW = math.max(0.0, widget.width - trackStart);

    return Semantics(
      role: SemanticsRole.progress,
      label: 'Wavy progress',
      value: '${(frac * 100).round()}%',
      child: SizedBox(
        width: widget.width,
        height: widget.height,
        child: Stack(
          children: <Widget>[
            if (trackW > 2)
              Positioned(
                left: trackStart,
                top: (widget.height - widget.strokeWidth) / 2,
                width: trackW,
                height: widget.strokeWidth,
                child: Container(
                  borderRadius: BorderRadius.circular(widget.strokeWidth / 2),
                  color: track,
                ),
              ),
            if (trackW > 8)
              Positioned(
                left: widget.width - widget.strokeWidth,
                top: (widget.height - widget.strokeWidth) / 2,
                width: widget.strokeWidth,
                height: widget.strokeWidth,
                child: Container(
                  borderRadius: BorderRadius.circular(widget.strokeWidth / 2),
                  color: active,
                ),
              ),
            if (activeW > 4)
              Positioned(
                left: 0,
                top: 0,
                width: activeW,
                height: widget.height,
                child: _WavyStrokeWidget(
                  width: activeW,
                  height: widget.height,
                  strokeWidth: widget.strokeWidth,
                  wavelength: widget.wavelength,
                  phase: phase,
                  color: active,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _WavyStrokeWidget extends Widget {
  const _WavyStrokeWidget({
    required this.width,
    required this.height,
    required this.strokeWidth,
    required this.wavelength,
    required this.phase,
    required this.color,
  });

  final double width;
  final double height;
  final double strokeWidth;
  final double wavelength;
  final double phase;
  final Color color;

  @override
  Node createNode() => _WavyStrokeNode(this);
}

class _WavyStrokeNode extends Node {
  _WavyStrokeNode(_WavyStrokeWidget widget) : super(widget);

  _WavyStrokeWidget get _widget => widget as _WavyStrokeWidget;

  @override
  void layout(BoxConstraints constraints) {
    size = constraints.constrain(Size(_widget.width, _widget.height));
  }

  @override
  void paint(SceneBuilder scene, Offset origin, ClipInfo clip) {
    final GlyphAtlas? atlas = activeGlyphAtlas;
    if (atlas == null || size.width <= 1 || size.height <= 1) return;
    final _WavyStrokeWidget w = _widget;
    final double dpr = activeDevicePixelRatio;
    final int pw = math.max(2, (size.width * dpr).round()) + 2;
    final int ph = math.max(2, (size.height * dpr).round()) + 2;
    final int phaseStep = (w.phase * 24).round() % 24;
    final int widthBucket = (size.width * dpr * 0.5).round();
    final Object key = ('wavyL', widthBucket, ph, phaseStep);
    final GlyphPlacement placement = atlas.resolveMask(key, pw, ph, dpr, () {
      final double sw = w.strokeWidth * dpr;
      final double amp = math.max(0.5, (size.height - w.strokeWidth) * 0.42 * dpr);
      final double cy = ph * 0.5;
      final double wl = w.wavelength * dpr;
      final double startX = 1.0 + sw * 0.5;
      final double endX = pw - 1.0 - sw * 0.5;
      final int samples = math.max(8, ((endX - startX) / 2.5).ceil());
      final List<double> pts = <double>[];
      final double phaseRad = (phaseStep / 24.0) * math.pi * 2.0;
      for (int i = 0; i <= samples; i += 1) {
        final double t = i / samples;
        final double x = startX + (endX - startX) * t;
        final double y = cy + amp * math.sin((x / wl) * math.pi * 2.0 - phaseRad);
        pts
          ..add(x)
          ..add(y);
      }
      return rasterizePolylineStroke(pts, width: pw, height: ph, strokeWidth: sw);
    });
    if (placement.isEmpty) return;
    final double pad = 1.0 / dpr;
    scene.addSprite(
      rect: Rect.fromLTWH(
        origin.dx - pad,
        origin.dy - pad,
        placement.width,
        placement.height,
      ),
      u0: placement.u0,
      v0: placement.v0,
      u1: placement.u1,
      v1: placement.v1,
      color: w.color,
      clip: clip,
    );
  }
}

/// Material 3 Expressive circular wavy progress ring.
class WavyCircularProgressIndicator extends StatefulWidget {
  const WavyCircularProgressIndicator({
    super.key,
    required this.value,
    this.size = 44,
    this.strokeWidth = 3.2,
    this.color,
    this.trackColor,
  });

  final double value;
  final double size;
  final double strokeWidth;
  final Color? color;
  final Color? trackColor;

  @override
  State<WavyCircularProgressIndicator> createState() =>
      _WavyCircularProgressIndicatorState();
}

class _WavyCircularProgressIndicatorState
    extends State<WavyCircularProgressIndicator> {
  final AnimationController _spin = AnimationController(
    duration: const Duration(milliseconds: 2400),
    initialValue: 0,
  );

  @override
  void initState() {
    super.initState();
    _spin.repeat();
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final M3ColorScheme scheme = MaterialTheme.of(context).colorScheme;
    final Color active = widget.color ?? scheme.primary;
    final Color track = widget.trackColor ?? scheme.secondaryContainer;
    return Semantics(
      role: SemanticsRole.progress,
      label: 'Circular wavy progress',
      value: '${(widget.value.clamp(0.0, 1.0) * 100).round()}%',
      child: _WavyRingWidget(
        size: widget.size,
        strokeWidth: widget.strokeWidth,
        value: widget.value.clamp(0.0, 1.0),
        phase: _spin.progress.value,
        color: active,
        trackColor: track,
      ),
    );
  }
}

class _WavyRingWidget extends Widget {
  const _WavyRingWidget({
    required this.size,
    required this.strokeWidth,
    required this.value,
    required this.phase,
    required this.color,
    required this.trackColor,
  });

  final double size;
  final double strokeWidth;
  final double value;
  final double phase;
  final Color color;
  final Color trackColor;

  @override
  Node createNode() => _WavyRingNode(this);
}

class _WavyRingNode extends Node {
  _WavyRingNode(_WavyRingWidget widget) : super(widget);

  _WavyRingWidget get _widget => widget as _WavyRingWidget;

  @override
  void layout(BoxConstraints constraints) {
    size = constraints.constrain(Size(_widget.size, _widget.size));
  }

  @override
  void paint(SceneBuilder scene, Offset origin, ClipInfo clip) {
    final GlyphAtlas? atlas = activeGlyphAtlas;
    if (atlas == null) return;
    final _WavyRingWidget w = _widget;
    final double dpr = activeDevicePixelRatio;
    final int side = math.max(8, (w.size * dpr).round()) + 2;
    final double sw = w.strokeWidth * dpr;
    final double cx = side * 0.5;
    final double cy = side * 0.5;
    final double baseR = (w.size * 0.5 - w.strokeWidth - 2.0) * dpr;
    final int valBucket = (w.value * 40).round();
    final double frac = valBucket / 40.0;
    final int phaseStep = (w.phase * 24).round() % 24;
    final double pad = 1.0 / dpr;
    const double startA = -math.pi * 0.5;
    final double sweep = frac * math.pi * 2.0;
    // M3E gap between the active wavy arc and the inactive track arc so the
    // circular track NEVER peeks underneath the active wave.
    final double gapAngle = (sw * 2.4) / math.max(1.0, baseR);

    // Track ONLY spans the remaining inactive segment!
    if (frac < 0.96) {
      final double trackStart = frac <= 0.02 ? startA : startA + sweep + gapAngle;
      final double trackSweep = frac <= 0.02
          ? math.pi * 2.0
          : math.max(0.0, math.pi * 2.0 - sweep - gapAngle * 2.0);
      if (trackSweep > 0.04) {
        final GlyphPlacement trackPlace = atlas.resolveMask(
          ('wavyCT', side, valBucket),
          side,
          side,
          dpr,
          () {
            final int steps = math.max(8, (trackSweep / (math.pi * 2.0) * 48).ceil());
            final List<double> pts = <double>[];
            for (int i = 0; i <= steps; i += 1) {
              final double a = trackStart + trackSweep * (i / steps);
              pts
                ..add(cx + baseR * math.cos(a))
                ..add(cy + baseR * math.sin(a));
            }
            return rasterizePolylineStroke(
              pts,
              width: side,
              height: side,
              strokeWidth: sw,
            );
          },
        );
        if (!trackPlace.isEmpty) {
          scene.addSprite(
            rect: Rect.fromLTWH(
              origin.dx - pad,
              origin.dy - pad,
              trackPlace.width,
              trackPlace.height,
            ),
            u0: trackPlace.u0,
            v0: trackPlace.v0,
            u1: trackPlace.u1,
            v1: trackPlace.v1,
            color: w.trackColor,
            clip: clip,
          );
        }
      }
    }

    // Active wavy arc
    if (frac > 0.02) {
      final GlyphPlacement activePlace = atlas.resolveMask(
        ('wavyCA', side, valBucket, phaseStep),
        side,
        side,
        dpr,
        () {
          final double activeSweep = math.max(0.15, sweep);
          final double amp = 1.6 * dpr;
          final double phaseRad = (phaseStep / 24.0) * math.pi * 2.0;
          final List<double> pts = <double>[];
          const int steps = 56;
          for (int i = 0; i <= steps; i += 1) {
            final double t = i / steps;
            final double a = startA + activeSweep * t;
            final double r = baseR + amp * math.sin(a * 8.0 - phaseRad);
            pts
              ..add(cx + r * math.cos(a))
              ..add(cy + r * math.sin(a));
          }
          return rasterizePolylineStroke(
            pts,
            width: side,
            height: side,
            strokeWidth: sw,
          );
        },
      );
      if (!activePlace.isEmpty) {
        scene.addSprite(
          rect: Rect.fromLTWH(
            origin.dx - pad,
            origin.dy - pad,
            activePlace.width,
            activePlace.height,
          ),
          u0: activePlace.u0,
          v0: activePlace.v0,
          u1: activePlace.u1,
          v1: activePlace.v1,
          color: w.color,
          clip: clip,
        );
      }
    }
  }
}

class _AnimatedProgress extends StatefulWidget {
  const _AnimatedProgress({required this.value, required this.builder});

  final double value;
  final Widget Function(BuildContext context, double value) builder;

  @override
  State<_AnimatedProgress> createState() => _AnimatedProgressState();
}

class _AnimatedProgressState extends State<_AnimatedProgress> {
  final AnimationController _controller = AnimationController(initialValue: 0);

  @override
  void initState() {
    super.initState();
    _controller.jumpTo(widget.value);
  }

  @override
  void didUpdateWidget(covariant _AnimatedProgress oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((oldWidget.value - widget.value).abs() > 0.0001) {
      final MotionScheme scheme =
          MaterialTheme.maybeOf(context)?.motionScheme ??
          MotionScheme.expressive;
      _controller.animateWithSpring(widget.value, spring: scheme.defaultSpatial);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return widget.builder(context, _controller.progress.value);
  }
}

class FilterChip extends StatelessWidget {
  const FilterChip(
    this.label, {
    super.key,
    required this.selected,
    this.onSelected,
    this.leadingIcon,
    this.focusLabel,
  });

  final String label;
  final bool selected;
  final ValueChanged<bool>? onSelected;
  final IconData? leadingIcon;
  final String? focusLabel;

  @override
  Widget build(BuildContext context) {
    final MaterialThemeData theme = MaterialTheme.of(context);
    final M3ColorScheme scheme = theme.colorScheme;
    final bool enabled = onSelected != null;
    return Semantics(
      role: SemanticsRole.chip,
      label: focusLabel ?? label,
      selected: selected,
      enabled: enabled,
      child: InteractiveRegion(
        enabled: enabled,
        focusLabel: focusLabel ?? label,
        onTap: enabled ? () => onSelected!(!selected) : null,
        builder: (BuildContext context, InteractiveRegionState state) {
          final Color fill = selected
              ? (enabled
                    ? scheme.secondaryContainer
                    : scheme.onSurface.withAlpha(0.12))
              : Color.transparent;
          final Color foreground = enabled
              ? (selected ? scheme.onSecondaryContainer : scheme.onSurfaceVariant)
              : scheme.onSurface.withAlpha(0.38);
          final Color border = selected
              ? (enabled ? Color.transparent : scheme.onSurface.withAlpha(0.12))
              : (enabled
                    ? scheme.outlineVariant
                    : scheme.onSurface.withAlpha(0.12));
          final double borderWidth = selected ? 0 : 1;
          return InteractiveMorph(
            pressed: state.pressed,
            focused: state.focused,
            hovered: state.hovered,
            builder: (BuildContext context, double press, double activation) {
              Color animatedFill = fill;
              if (enabled) {
                final Color stateLayer = selected
                    ? scheme.onSecondaryContainer
                    : scheme.onSurfaceVariant;
                final double layer = 0.10 * activation.clamp(0.0, 1.0);
                if (layer > 0) {
                  animatedFill = fill.a == 0
                      ? stateLayer.withAlpha(layer)
                      : Color.mix(fill, stateLayer, layer);
                }
              }
              return Container(
                height: 30,
                padding: EdgeInsets.only(
                  left: selected ? 8 : 11,
                  right: 11,
                ),
                borderRadius: BorderRadius.circular(
                  (selected ? 15.0 - 4.0 * press : 8.0 + 4.0 * press).clamp(6.0, 15.0),
                ),
                color: animatedFill,
                borderColor: border,
                borderWidth: borderWidth,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    if (selected) ...<Widget>[
                      Icon(Icons.check, size: 14, color: foreground),
                      const SizedBox(width: 5),
                    ] else if (leadingIcon != null) ...<Widget>[
                      Icon(leadingIcon!, size: 14, color: foreground),
                      const SizedBox(width: 5),
                    ],
                    Text(
                      label,
                      style: theme.textTheme.labelLargeEmphasized.copyWith(
                        color: foreground,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
