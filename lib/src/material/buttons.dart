library;

import '../core/color.dart';
import '../core/geometry.dart';
import '../core/semantics.dart';
import '../core/widget.dart';
import '../widgets/basic.dart';
import '../widgets/icon.dart';
import '../widgets/interactive.dart';
import '../widgets/text.dart';
import 'color_scheme.dart';
import 'motion.dart';
import 'theme.dart';

enum _ButtonKind { filled, filledTonal, outlined, text, elevated }

enum ButtonShape { round, square }

/// Compact desktop-tuned Material 3 Expressive button size tokens.
enum ButtonSize {
  xs(height: 28, horizontalPadding: 11, iconPadding: 8, fontSize: 11.5, iconSize: 14, squareRadius: 8),
  sm(height: 34, horizontalPadding: 14, iconPadding: 10, fontSize: 12.5, iconSize: 16, squareRadius: 10),
  md(height: 40, horizontalPadding: 18, iconPadding: 13, fontSize: 13.5, iconSize: 18, squareRadius: 12),
  lg(height: 48, horizontalPadding: 22, iconPadding: 16, fontSize: 15.0, iconSize: 20, squareRadius: 14),
  xl(height: 58, horizontalPadding: 28, iconPadding: 20, fontSize: 17.5, iconSize: 24, squareRadius: 16);

  const ButtonSize({
    required this.height,
    required this.horizontalPadding,
    required this.iconPadding,
    required this.fontSize,
    required this.iconSize,
    required this.squareRadius,
  });

  final double height;
  final double horizontalPadding;
  final double iconPadding;
  final double fontSize;
  final double iconSize;
  final double squareRadius;
}

class FilledButton extends StatelessWidget {
  const FilledButton(
    this.label, {
    super.key,
    this.onPressed,
    this.icon,
    this.focusLabel,
    this.shape = ButtonShape.round,
    this.size = ButtonSize.sm,
    this.height,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final String? focusLabel;
  final ButtonShape shape;
  final ButtonSize size;
  final double? height;

  @override
  Widget build(BuildContext context) => _M3Button(
    kind: _ButtonKind.filled,
    label: label,
    icon: icon,
    onPressed: onPressed,
    focusLabel: focusLabel,
    shape: shape,
    size: size,
    heightOverride: height,
  );
}

class FilledTonalButton extends StatelessWidget {
  const FilledTonalButton(
    this.label, {
    super.key,
    this.onPressed,
    this.icon,
    this.focusLabel,
    this.shape = ButtonShape.round,
    this.size = ButtonSize.sm,
    this.height,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final String? focusLabel;
  final ButtonShape shape;
  final ButtonSize size;
  final double? height;

  @override
  Widget build(BuildContext context) => _M3Button(
    kind: _ButtonKind.filledTonal,
    label: label,
    icon: icon,
    onPressed: onPressed,
    focusLabel: focusLabel,
    shape: shape,
    size: size,
    heightOverride: height,
  );
}

class OutlinedButton extends StatelessWidget {
  const OutlinedButton(
    this.label, {
    super.key,
    this.onPressed,
    this.icon,
    this.focusLabel,
    this.shape = ButtonShape.round,
    this.size = ButtonSize.sm,
    this.height,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final String? focusLabel;
  final ButtonShape shape;
  final ButtonSize size;
  final double? height;

  @override
  Widget build(BuildContext context) => _M3Button(
    kind: _ButtonKind.outlined,
    label: label,
    icon: icon,
    onPressed: onPressed,
    focusLabel: focusLabel,
    shape: shape,
    size: size,
    heightOverride: height,
  );
}

class TextButton extends StatelessWidget {
  const TextButton(
    this.label, {
    super.key,
    this.onPressed,
    this.icon,
    this.focusLabel,
    this.shape = ButtonShape.round,
    this.size = ButtonSize.sm,
    this.height,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final String? focusLabel;
  final ButtonShape shape;
  final ButtonSize size;
  final double? height;

  @override
  Widget build(BuildContext context) => _M3Button(
    kind: _ButtonKind.text,
    label: label,
    icon: icon,
    onPressed: onPressed,
    focusLabel: focusLabel,
    shape: shape,
    size: size,
    heightOverride: height,
  );
}

class ElevatedButton extends StatelessWidget {
  const ElevatedButton(
    this.label, {
    super.key,
    this.onPressed,
    this.icon,
    this.focusLabel,
    this.shape = ButtonShape.round,
    this.size = ButtonSize.sm,
    this.height,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final String? focusLabel;
  final ButtonShape shape;
  final ButtonSize size;
  final double? height;

  @override
  Widget build(BuildContext context) => _M3Button(
    kind: _ButtonKind.elevated,
    label: label,
    icon: icon,
    onPressed: onPressed,
    focusLabel: focusLabel,
    shape: shape,
    size: size,
    heightOverride: height,
  );
}

class _M3Button extends StatelessWidget {
  const _M3Button({
    required this.kind,
    required this.label,
    required this.icon,
    required this.onPressed,
    required this.focusLabel,
    required this.shape,
    required this.size,
    this.heightOverride,
  });

  final _ButtonKind kind;
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final String? focusLabel;
  final ButtonShape shape;
  final ButtonSize size;
  final double? heightOverride;

  @override
  Widget build(BuildContext context) {
    final MaterialThemeData theme = MaterialTheme.of(context);
    final M3ColorScheme scheme = theme.colorScheme;
    final bool enabled = onPressed != null;
    final double h = heightOverride ?? size.height;

    return Semantics(
      role: SemanticsRole.button,
      label: focusLabel ?? label,
      enabled: enabled,
      child: InteractiveRegion(
        enabled: enabled,
        focusLabel: focusLabel ?? label,
        onTap: onPressed,
        builder: (BuildContext context, InteractiveRegionState state) {
          Color fill;
          Color foreground;
          Color outline = Color.transparent;
          double outlineWidth = 0;
          Color stateLayer;
          BoxShadow? shadow;
          switch (kind) {
            case _ButtonKind.filled:
              fill = enabled ? scheme.primary : scheme.onSurface.withAlpha(0.12);
              foreground = enabled
                  ? scheme.onPrimary
                  : scheme.onSurface.withAlpha(0.38);
              stateLayer = scheme.onPrimary;
            case _ButtonKind.filledTonal:
              fill = enabled
                  ? scheme.secondaryContainer
                  : scheme.onSurface.withAlpha(0.12);
              foreground = enabled
                  ? scheme.onSecondaryContainer
                  : scheme.onSurface.withAlpha(0.38);
              stateLayer = scheme.onSecondaryContainer;
            case _ButtonKind.outlined:
              fill = Color.transparent;
              foreground = enabled
                  ? scheme.primary
                  : scheme.onSurface.withAlpha(0.38);
              stateLayer = scheme.primary;
              outline = enabled
                  ? scheme.outline
                  : scheme.onSurface.withAlpha(0.12);
              outlineWidth = 1;
            case _ButtonKind.text:
              fill = Color.transparent;
              foreground = enabled
                  ? scheme.primary
                  : scheme.onSurface.withAlpha(0.38);
              stateLayer = scheme.primary;
            case _ButtonKind.elevated:
              fill = enabled
                  ? scheme.surfaceContainerLow
                  : scheme.onSurface.withAlpha(0.12);
              foreground = enabled
                  ? scheme.primary
                  : scheme.onSurface.withAlpha(0.38);
              stateLayer = scheme.primary;
              if (enabled) {
                shadow = BoxShadow(
                  color: scheme.shadow.withAlpha(0.16),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                );
              }
          }
          return InteractiveMorph(
            pressed: state.pressed,
            focused: state.focused,
            hovered: state.hovered,
            builder: (BuildContext context, double press, double activation) {
              Color animatedFill = fill;
              if (enabled) {
                final double layer = 0.10 * activation.clamp(0.0, 1.0);
                if (layer > 0) {
                  animatedFill = fill.a == 0
                      ? stateLayer.withAlpha(layer)
                      : Color.mix(fill, stateLayer, layer);
                }
              }
              final double basePad =
                  icon == null ? size.horizontalPadding : size.iconPadding;
              final double roundRadius = h / 2;
              final double squareRadius = size.squareRadius;
              final double radius = (shape == ButtonShape.round
                      ? roundRadius - (roundRadius - squareRadius) * press
                      : squareRadius + (roundRadius - squareRadius) * press)
                  .clamp(4.0, h / 2);
              return Container(
                height: h,
                padding: EdgeInsets.symmetric(horizontal: basePad),
                borderRadius: BorderRadius.circular(radius),
                color: animatedFill,
                borderColor: outline,
                borderWidth: outlineWidth,
                shadow: shadow,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    if (icon != null) ...<Widget>[
                      Icon(icon!, size: size.iconSize, color: foreground),
                      const SizedBox(width: 6),
                    ],
                    Text(
                      label,
                      style: theme.textTheme.labelLargeEmphasized.copyWith(
                        color: foreground,
                        fontSize: size.fontSize,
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

class IconButton extends StatelessWidget {
  const IconButton(
    this.icon, {
    super.key,
    this.onPressed,
    this.focusLabel,
    this.filled = false,
    this.tonal = false,
    this.outlined = false,
    this.selected = false,
    this.shape = ButtonShape.round,
    this.size = 34,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String? focusLabel;
  final bool filled;
  final bool tonal;
  final bool outlined;
  final bool selected;
  final ButtonShape shape;
  final double size;

  @override
  Widget build(BuildContext context) {
    final MaterialThemeData theme = MaterialTheme.of(context);
    final M3ColorScheme scheme = theme.colorScheme;
    final bool enabled = onPressed != null;
    final String label = focusLabel ?? 'Icon button';
    return Semantics(
      role: SemanticsRole.iconButton,
      label: label,
      selected: selected ? true : null,
      enabled: enabled,
      child: InteractiveRegion(
        enabled: enabled,
        focusLabel: label,
        onTap: onPressed,
        builder: (BuildContext context, InteractiveRegionState state) {
          Color fill = Color.transparent;
          Color foreground = enabled
              ? scheme.onSurfaceVariant
              : scheme.onSurface.withAlpha(0.38);
          Color stateLayer = scheme.onSurfaceVariant;
          Color outline = Color.transparent;
          double outlineWidth = 0;
          if (filled || selected) {
            fill = enabled ? scheme.primary : scheme.onSurface.withAlpha(0.12);
            foreground = enabled
                ? scheme.onPrimary
                : scheme.onSurface.withAlpha(0.38);
            stateLayer = scheme.onPrimary;
          } else if (tonal) {
            fill = enabled
                ? scheme.secondaryContainer
                : scheme.onSurface.withAlpha(0.12);
            foreground = enabled
                ? scheme.onSecondaryContainer
                : scheme.onSurface.withAlpha(0.38);
            stateLayer = scheme.onSecondaryContainer;
          }
          if (outlined && !filled && !tonal && !selected) {
            outline = enabled
                ? scheme.outline
                : scheme.onSurface.withAlpha(0.12);
            outlineWidth = 1;
          }
          return InteractiveMorph(
            pressed: state.pressed,
            focused: state.focused,
            hovered: state.hovered,
            builder: (BuildContext context, double press, double activation) {
              Color animatedFill = fill;
              if (enabled) {
                final double layer = 0.10 * activation.clamp(0.0, 1.0);
                if (layer > 0) {
                  animatedFill = fill.a == 0
                      ? stateLayer.withAlpha(layer)
                      : Color.mix(fill, stateLayer, layer);
                }
              }
              final double roundRadius = size / 2;
              final double squareRadius = size * 0.28;
              final ButtonShape effectiveShape = selected
                  ? (shape == ButtonShape.round
                        ? ButtonShape.square
                        : ButtonShape.round)
                  : shape;
              final double radius = (effectiveShape == ButtonShape.round
                      ? roundRadius - (roundRadius - squareRadius) * press
                      : squareRadius + (roundRadius - squareRadius) * press)
                  .clamp(4.0, size / 2);
              return Container(
                width: size,
                height: size,
                alignment: Alignment.center,
                borderRadius: BorderRadius.circular(radius),
                color: animatedFill,
                borderColor: outline,
                borderWidth: outlineWidth,
                child: Icon(icon, size: size * 0.50, color: foreground),
              );
            },
          );
        },
      ),
    );
  }
}
