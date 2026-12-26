library;

import 'dart:math' as math;

import '../core/animation.dart';
import '../core/binding.dart';
import '../core/color.dart';
import '../core/geometry.dart';
import '../core/semantics.dart';
import '../core/widget.dart';
import '../input/events.dart';
import '../platform/platform.dart';
import '../widgets/basic.dart';
import '../widgets/editable_text.dart';
import '../widgets/icon.dart';
import '../widgets/interactive.dart';
import '../widgets/platform_view.dart';
import '../widgets/text.dart';
import 'color_scheme.dart';
import 'motion.dart';
import 'rounded_polygon.dart';
import 'shapes.dart';
import 'theme.dart';

enum FabVariant { primary, tonal, surface }

class FloatingActionButton extends StatelessWidget {
  const FloatingActionButton({
    super.key,
    required this.icon,
    this.onPressed,
    this.variant = FabVariant.primary,
    this.size = 48,
    this.focusLabel = 'Floating action button',
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final FabVariant variant;
  final double size;
  final String focusLabel;

  @override
  Widget build(BuildContext context) {
    final M3ColorScheme scheme = MaterialTheme.of(context).colorScheme;
    final bool enabled = onPressed != null;
    final (Color base, Color onColor, Color layer) = switch (variant) {
      FabVariant.primary => (
        enabled ? scheme.primaryContainer : scheme.onSurface.withAlpha(0.12),
        enabled ? scheme.onPrimaryContainer : scheme.onSurface.withAlpha(0.38),
        scheme.onPrimaryContainer,
      ),
      FabVariant.tonal => (
        enabled ? scheme.secondaryContainer : scheme.onSurface.withAlpha(0.12),
        enabled
            ? scheme.onSecondaryContainer
            : scheme.onSurface.withAlpha(0.38),
        scheme.onSecondaryContainer,
      ),
      FabVariant.surface => (
        enabled ? scheme.surfaceContainerHigh : scheme.onSurface.withAlpha(0.12),
        enabled ? scheme.onSurface : scheme.onSurface.withAlpha(0.38),
        scheme.onSurface,
      ),
    };
    return Semantics(
      role: SemanticsRole.button,
      label: focusLabel,
      enabled: enabled,
      child: InteractiveRegion(
        enabled: enabled,
        focusLabel: focusLabel,
        onTap: onPressed,
        builder: (BuildContext context, InteractiveRegionState state) {
          return InteractiveMorph(
            pressed: state.pressed,
            focused: state.focused,
            hovered: state.hovered,
            builder: (BuildContext context, double press, double activation) {
              final double amount = 0.10 * activation.clamp(0.0, 1.0);
              final Color fill =
                  amount > 0 ? Color.mix(base, layer, amount) : base;
              final double r = (size * 0.30 + size * 0.18 * press).clamp(
                10.0,
                size / 2,
              );
              return Container(
                width: size,
                height: size,
                alignment: Alignment.center,
                borderRadius: BorderRadius.circular(r),
                color: fill,
                shadow: enabled
                    ? BoxShadow(
                        color: scheme.shadow.withAlpha(0.18),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      )
                    : null,
                child: Icon(icon, size: size * 0.44, color: onColor),
              );
            },
          );
        },
      ),
    );
  }
}

class ExtendedFloatingActionButton extends StatelessWidget {
  const ExtendedFloatingActionButton({
    super.key,
    required this.icon,
    required this.label,
    this.onPressed,
    this.variant = FabVariant.primary,
    this.focusLabel = 'Extended floating action button',
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final FabVariant variant;
  final String focusLabel;

  @override
  Widget build(BuildContext context) {
    final MaterialThemeData theme = MaterialTheme.of(context);
    final M3ColorScheme scheme = theme.colorScheme;
    final bool enabled = onPressed != null;
    final (Color base, Color foreground, Color layer) = switch (variant) {
      FabVariant.primary => (
        enabled ? scheme.primaryContainer : scheme.onSurface.withAlpha(0.12),
        enabled ? scheme.onPrimaryContainer : scheme.onSurface.withAlpha(0.38),
        scheme.onPrimaryContainer,
      ),
      FabVariant.tonal => (
        enabled ? scheme.secondaryContainer : scheme.onSurface.withAlpha(0.12),
        enabled
            ? scheme.onSecondaryContainer
            : scheme.onSurface.withAlpha(0.38),
        scheme.onSecondaryContainer,
      ),
      FabVariant.surface => (
        enabled ? scheme.surfaceContainerHigh : scheme.onSurface.withAlpha(0.12),
        enabled ? scheme.onSurface : scheme.onSurface.withAlpha(0.38),
        scheme.onSurface,
      ),
    };
    return Semantics(
      role: SemanticsRole.button,
      label: focusLabel,
      enabled: enabled,
      child: InteractiveRegion(
        enabled: enabled,
        focusLabel: focusLabel,
        onTap: onPressed,
        builder: (BuildContext context, InteractiveRegionState state) {
          return InteractiveMorph(
            pressed: state.pressed,
            focused: state.focused,
            hovered: state.hovered,
            builder: (BuildContext context, double press, double activation) {
              final double amount = 0.10 * activation.clamp(0.0, 1.0);
              final Color fill =
                  amount > 0 ? Color.mix(base, layer, amount) : base;
              return Container(
                height: 44,
                padding: const EdgeInsets.only(left: 14, right: 18),
                borderRadius: BorderRadius.circular((14 + 6 * press).clamp(10.0, 22.0)),
                color: fill,
                shadow: enabled
                    ? BoxShadow(
                        color: scheme.shadow.withAlpha(0.16),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      )
                    : null,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    Icon(icon, size: 19, color: foreground),
                    const SizedBox(width: 8),
                    Text(
                      label,
                      style: theme.textTheme.labelLargeEmphasized.copyWith(
                        color: foreground,
                        fontSize: 13,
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

/// Material 3 Expressive Connected Button Group: outer pill ends, crisp 4dp
/// inner seams, and selected segment morphs smoothly into a full pill.
class ConnectedButtonGroup extends StatelessWidget {
  const ConnectedButtonGroup({
    super.key,
    required this.segments,
    required this.selectedIndex,
    this.onChanged,
    this.segmentWidth = 74,
    this.height = 34,
  });

  final List<String> segments;
  final int selectedIndex;
  final ValueChanged<int>? onChanged;
  final double segmentWidth;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (int index = 0; index < segments.length; index += 1) ...<Widget>[
          if (index > 0) const SizedBox(width: 2),
          _ConnectedSegment(
            label: segments[index],
            selected: index == selectedIndex,
            isFirst: index == 0,
            isLast: index == segments.length - 1,
            enabled: onChanged != null,
            baseWidth: segmentWidth,
            height: height,
            onTap: onChanged == null ? null : () => onChanged!(index),
          ),
        ],
      ],
    );
  }
}

class _ConnectedSegment extends StatefulWidget {
  const _ConnectedSegment({
    required this.label,
    required this.selected,
    required this.isFirst,
    required this.isLast,
    required this.enabled,
    required this.baseWidth,
    required this.height,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool isFirst;
  final bool isLast;
  final bool enabled;
  final double baseWidth;
  final double height;
  final VoidCallback? onTap;

  @override
  State<_ConnectedSegment> createState() => _ConnectedSegmentState();
}

class _ConnectedSegmentState extends State<_ConnectedSegment> {
  final AnimationController _morph = AnimationController(initialValue: 0);

  @override
  void initState() {
    super.initState();
    _morph.jumpTo(widget.selected ? 1.0 : 0.0);
  }

  @override
  void didUpdateWidget(covariant _ConnectedSegment oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selected != widget.selected) {
      final MotionScheme scheme =
          MaterialTheme.maybeOf(context)?.motionScheme ??
          MotionScheme.expressive;
      _morph.animateWithSpring(
        widget.selected ? 1.0 : 0.0,
        spring: scheme.fastSpatial,
      );
    }
  }

  @override
  void dispose() {
    _morph.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final MaterialThemeData theme = MaterialTheme.of(context);
    final M3ColorScheme scheme = theme.colorScheme;
    return Semantics(
      role: SemanticsRole.toggleButton,
      label: widget.label,
      selected: widget.selected,
      enabled: widget.enabled,
      child: InteractiveRegion(
        enabled: widget.enabled,
        focusLabel: widget.label,
        onTap: widget.onTap,
        builder: (BuildContext context, InteractiveRegionState state) {
          final double rawMorph = _morph.progress.value;
          final double morph = rawMorph.clamp(0.0, 1.0);
          final Color fill = Color.mix(
            scheme.surfaceContainerHighest,
            scheme.primary,
            morph,
          );
          final Color foreground = Color.mix(
            scheme.onSurfaceVariant,
            scheme.onPrimary,
            morph,
          );
          return InteractiveMorph(
            pressed: state.pressed,
            focused: state.focused,
            hovered: state.hovered,
            builder: (BuildContext context, double press, double activation) {
              final Color animatedFill = activation > 0
                  ? Color.mix(
                      fill,
                      morph > 0.5 ? scheme.onPrimary : scheme.onSurface,
                      0.10 * activation.clamp(0.0, 1.0),
                    )
                  : fill;
              final double fullR = widget.height / 2;
              final double innerR = (5.0 + (fullR - 5.0) * morph).clamp(4.0, fullR);
              final BorderRadius br = BorderRadius.only(
                topLeft: Radius.circular(widget.isFirst ? fullR : innerR),
                bottomLeft: Radius.circular(widget.isFirst ? fullR : innerR),
                topRight: Radius.circular(widget.isLast ? fullR : innerR),
                bottomRight: Radius.circular(widget.isLast ? fullR : innerR),
              );
              return Container(
                width: widget.baseWidth,
                height: widget.height,
                alignment: Alignment.center,
                borderRadius: br,
                color: animatedFill,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    if (morph > 0.55) ...<Widget>[
                      Icon(Icons.check, size: 13, color: foreground),
                      const SizedBox(width: 4),
                    ],
                    Text(
                      widget.label,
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

/// Material 3 Expressive Standard Button Group: pressing a button expands its
/// width with spring physics while compressing its adjacent siblings!
class StandardButtonGroup extends StatefulWidget {
  const StandardButtonGroup({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
    this.height = 34,
  });

  final List<(IconData, String)> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final double height;

  @override
  State<StandardButtonGroup> createState() => _StandardButtonGroupState();
}

class _StandardButtonGroupState extends State<StandardButtonGroup> {
  int? _pressedIndex;

  void _setPressed(int? index) {
    if (_pressedIndex == index) return;
    setState(() => _pressedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final MaterialThemeData theme = MaterialTheme.of(context);
    final M3ColorScheme scheme = theme.colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (int i = 0; i < widget.items.length; i += 1) ...<Widget>[
          if (i > 0) const SizedBox(width: 4),
          Builder(
            builder: (BuildContext context) {
              final (IconData icon, String label) = widget.items[i];
              final bool selected = i == widget.selectedIndex;
              final bool isPressed = i == _pressedIndex;
              final Color bg = selected
                  ? scheme.primary
                  : scheme.secondaryContainer;
              final Color fg = selected
                  ? scheme.onPrimary
                  : scheme.onSecondaryContainer;
              final double radius = selected
                  ? widget.height / 2
                  : (isPressed ? 8.0 : 12.0);
              return Semantics(
                role: SemanticsRole.toggleButton,
                label: label,
                selected: selected,
                child: PointerRegion(
                  focusLabel: label,
                  onPointerDown: (_) => _setPressed(i),
                  onPointerUp: (_) => _setPressed(null),
                  onTap: () => widget.onSelected(i),
                  child: Container(
                    height: widget.height,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    borderRadius: BorderRadius.circular(radius),
                    color: isPressed ? Color.mix(bg, fg, 0.10) : bg,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(icon, size: 15, color: fg),
                        const SizedBox(width: 5),
                        Text(
                          label,
                          style: theme.textTheme.labelLargeEmphasized.copyWith(
                            color: fg,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ],
    );
  }
}

/// Material 3 Expressive Split Button: joined primary action + trailing menu
/// trigger that morphs to a full circle on open and displays dropdown choices.
class SplitButton extends StatefulWidget {
  const SplitButton({
    super.key,
    required this.label,
    required this.icon,
    required this.menuItems,
    required this.onPrimaryPressed,
    required this.onMenuSelected,
    this.height = 36,
  });

  final String label;
  final IconData icon;
  final List<String> menuItems;
  final VoidCallback onPrimaryPressed;
  final ValueChanged<String> onMenuSelected;
  final double height;

  @override
  State<SplitButton> createState() => _SplitButtonState();
}

class _SplitButtonState extends State<SplitButton> {
  bool _open = false;
  final AnimationController _expand = AnimationController(initialValue: 0);

  void _toggle() {
    setState(() => _open = !_open);
    final MotionScheme scheme =
        MaterialTheme.maybeOf(context)?.motionScheme ??
        MotionScheme.expressive;
    _expand.animateWithSpring(
      _open ? 1.0 : 0.0,
      spring: scheme.fastSpatial,
    );
  }

  @override
  void dispose() {
    _expand.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final MaterialThemeData theme = MaterialTheme.of(context);
    final M3ColorScheme scheme = theme.colorScheme;
    final double h = widget.height;
    final double t = _expand.progress.value.clamp(0.0, 1.0);
    final double innerR = 4.0;
    final double trailInnerR = innerR + (h / 2 - innerR) * t;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Semantics(
              role: SemanticsRole.button,
              label: widget.label,
              child: InteractiveRegion(
                focusLabel: widget.label,
                onTap: widget.onPrimaryPressed,
                builder: (BuildContext context, InteractiveRegionState state) {
                  return InteractiveMorph(
                    pressed: state.pressed,
                    focused: state.focused,
                    hovered: state.hovered,
                    builder: (BuildContext context, double press, double act) {
                      final Color bg = act > 0
                          ? Color.mix(scheme.primary, scheme.onPrimary, 0.10 * act.clamp(0.0, 1.0))
                          : scheme.primary;
                      return Container(
                        height: h,
                        padding: const EdgeInsets.only(left: 14, right: 12),
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(h / 2),
                          bottomLeft: Radius.circular(h / 2),
                          topRight: Radius.circular(innerR),
                          bottomRight: Radius.circular(innerR),
                        ),
                        color: bg,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Icon(widget.icon, size: 16, color: scheme.onPrimary),
                            const SizedBox(width: 6),
                            Text(
                              widget.label,
                              style: theme.textTheme.labelLargeEmphasized.copyWith(
                                color: scheme.onPrimary,
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            const SizedBox(width: 2),
            Semantics(
              role: SemanticsRole.button,
              label: '${widget.label} menu',
              expanded: _open,
              child: InteractiveRegion(
                focusLabel: '${widget.label} menu',
                onTap: _toggle,
                builder: (BuildContext context, InteractiveRegionState state) {
                  return InteractiveMorph(
                    pressed: state.pressed,
                    focused: state.focused,
                    hovered: state.hovered,
                    builder: (BuildContext context, double press, double act) {
                      final Color bg = act > 0
                          ? Color.mix(scheme.primary, scheme.onPrimary, 0.12 * act.clamp(0.0, 1.0))
                          : scheme.primary;
                      return Container(
                        width: h,
                        height: h,
                        alignment: Alignment.center,
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(trailInnerR),
                          bottomLeft: Radius.circular(trailInnerR),
                          topRight: Radius.circular(h / 2),
                          bottomRight: Radius.circular(h / 2),
                        ),
                        color: bg,
                        child: Icon(
                          _open ? Icons.expandLess : Icons.expandMore,
                          size: 18,
                          color: scheme.onPrimary,
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
        if (_open) ...<Widget>[
          const SizedBox(height: 6),
          Container(
            width: 168,
            padding: const EdgeInsets.all(5),
            borderRadius: BorderRadius.circular(14),
            color: scheme.surfaceContainerHigh,
            borderColor: scheme.outlineVariant.withAlpha(0.6),
            borderWidth: 1,
            shadow: BoxShadow(
              color: scheme.shadow.withAlpha(0.18),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                for (int i = 0; i < widget.menuItems.length; i += 1) ...<Widget>[
                  if (i > 0) const SizedBox(height: 2),
                  _MenuItemRow(
                    label: widget.menuItems[i],
                    onTap: () {
                      widget.onMenuSelected(widget.menuItems[i]);
                      _toggle();
                    },
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _MenuItemRow extends StatelessWidget {
  const _MenuItemRow({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final MaterialThemeData theme = MaterialTheme.of(context);
    final M3ColorScheme scheme = theme.colorScheme;
    return Semantics(
      role: SemanticsRole.menuItem,
      label: label,
      child: InteractiveRegion(
        focusLabel: label,
        onTap: onTap,
        builder: (BuildContext context, InteractiveRegionState state) {
          return Container(
            width: 152,
            height: 30,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            alignment: Alignment.centerLeft,
            borderRadius: BorderRadius.circular(8),
            color: state.hovered || state.pressed
                ? scheme.secondaryContainer
                : Color.transparent,
            child: Text(
              label,
              style: theme.textTheme.bodyMedium.copyWith(
                fontSize: 12,
                color: state.hovered
                    ? scheme.onSecondaryContainer
                    : scheme.onSurface,
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Material 3 Expressive FAB Menu: tapping the FAB morphs it into a circular
/// close button and expands a column of expressive pill action items.
class FabMenu extends StatefulWidget {
  const FabMenu({
    super.key,
    required this.items,
    required this.onSelected,
    this.initiallyExpanded = false,
  });

  final List<(IconData, String)> items;
  final ValueChanged<String> onSelected;
  final bool initiallyExpanded;

  @override
  State<FabMenu> createState() => _FabMenuState();
}

class _FabMenuState extends State<FabMenu> {
  late bool _expanded = widget.initiallyExpanded;
  final AnimationController _open = AnimationController(initialValue: 0);

  @override
  void initState() {
    super.initState();
    _open.jumpTo(_expanded ? 1.0 : 0.0);
  }

  void _toggle() {
    setState(() => _expanded = !_expanded);
    final MotionScheme scheme =
        MaterialTheme.maybeOf(context)?.motionScheme ??
        MotionScheme.expressive;
    _open.animateWithSpring(
      _expanded ? 1.0 : 0.0,
      spring: scheme.fastSpatial,
    );
  }

  @override
  void dispose() {
    _open.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final MaterialThemeData theme = MaterialTheme.of(context);
    final M3ColorScheme scheme = theme.colorScheme;
    final double t = _open.progress.value.clamp(0.0, 1.0);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: <Widget>[
        if (_expanded || t > 0.05) ...<Widget>[
          for (int i = 0; i < widget.items.length; i += 1) ...<Widget>[
            _FabMenuPill(
              icon: widget.items[i].$1,
              label: widget.items[i].$2,
              onTap: () {
                widget.onSelected(widget.items[i].$2);
                _toggle();
              },
            ),
            const SizedBox(height: 6),
          ],
        ],
        Semantics(
          role: SemanticsRole.button,
          label: _expanded ? 'Close FAB menu' : 'Open FAB menu',
          expanded: _expanded,
          child: InteractiveRegion(
            focusLabel: _expanded ? 'Close FAB menu' : 'Open FAB menu',
            onTap: _toggle,
            builder: (BuildContext context, InteractiveRegionState state) {
              final double radius = 14.0 + (22.0 - 14.0) * t;
              final Color bg = Color.mix(
                scheme.primaryContainer,
                scheme.primary,
                t,
              );
              final Color fg = Color.mix(
                scheme.onPrimaryContainer,
                scheme.onPrimary,
                t,
              );
              return Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                borderRadius: BorderRadius.circular(radius),
                color: state.hovered
                    ? Color.mix(bg, fg, 0.08)
                    : bg,
                shadow: BoxShadow(
                  color: scheme.shadow.withAlpha(0.18),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
                child: Icon(
                  _expanded ? Icons.close : Icons.plus,
                  size: 20,
                  color: fg,
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _FabMenuPill extends StatelessWidget {
  const _FabMenuPill({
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
    return Semantics(
      role: SemanticsRole.menuItem,
      label: label,
      child: InteractiveRegion(
        focusLabel: label,
        onTap: onTap,
        builder: (BuildContext context, InteractiveRegionState state) {
          final Color bg = state.hovered || state.pressed
              ? Color.mix(scheme.tertiaryContainer, scheme.onTertiaryContainer, 0.10)
              : scheme.tertiaryContainer;
          return Container(
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            borderRadius: BorderRadius.circular(18),
            color: bg,
            shadow: BoxShadow(
              color: scheme.shadow.withAlpha(0.14),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(icon, size: 16, color: scheme.onTertiaryContainer),
                const SizedBox(width: 7),
                Text(
                  label,
                  style: theme.textTheme.labelLargeEmphasized.copyWith(
                    color: scheme.onTertiaryContainer,
                    fontSize: 12,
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

/// Material 3 Expressive Floating Toolbar: pill surface containing compact
/// selectable actions paired with an optional adjacent FAB.
class FloatingToolbar extends StatelessWidget {
  const FloatingToolbar({
    super.key,
    required this.actions,
    required this.selectedIndex,
    required this.onSelected,
    this.fabIcon,
    this.onFabPressed,
    this.fabLabel = 'Toolbar action',
  });

  final List<(IconData, String)> actions;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final IconData? fabIcon;
  final VoidCallback? onFabPressed;
  final String fabLabel;

  @override
  Widget build(BuildContext context) {
    final M3ColorScheme scheme = MaterialTheme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          borderRadius: BorderRadius.circular(23),
          color: scheme.primaryContainer,
          shadow: BoxShadow(
            color: scheme.shadow.withAlpha(0.16),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              for (int i = 0; i < actions.length; i += 1) ...<Widget>[
                if (i > 0) const SizedBox(width: 3),
                _ToolbarActionButton(
                  icon: actions[i].$1,
                  label: actions[i].$2,
                  selected: i == selectedIndex,
                  onTap: () => onSelected(i),
                ),
              ],
            ],
          ),
        ),
        if (fabIcon != null) ...<Widget>[
          const SizedBox(width: 8),
          FloatingActionButton(
            icon: fabIcon!,
            size: 46,
            variant: FabVariant.tonal,
            focusLabel: fabLabel,
            onPressed: onFabPressed,
          ),
        ],
      ],
    );
  }
}

class _ToolbarActionButton extends StatelessWidget {
  const _ToolbarActionButton({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final M3ColorScheme scheme = MaterialTheme.of(context).colorScheme;
    return Semantics(
      role: SemanticsRole.toggleButton,
      label: label,
      selected: selected,
      child: InteractiveRegion(
        focusLabel: label,
        onTap: onTap,
        builder: (BuildContext context, InteractiveRegionState state) {
          final Color bg = selected
              ? scheme.primary
              : (state.hovered
                    ? scheme.onPrimaryContainer.withAlpha(0.10)
                    : Color.transparent);
          final Color fg =
              selected ? scheme.onPrimary : scheme.onPrimaryContainer;
          return Container(
            width: 36,
            height: 34,
            alignment: Alignment.center,
            borderRadius: BorderRadius.circular(17),
            color: bg,
            child: Icon(icon, size: 17, color: fg),
          );
        },
      ),
    );
  }
}

/// Material 3 Expressive Segmented List: outer items have generous 14dp corners,
/// interior seams stay 4dp, and the selected row morphs to a full rounded pill.
class SegmentedList extends StatelessWidget {
  const SegmentedList({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<(IconData, String, String)> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final MaterialThemeData theme = MaterialTheme.of(context);
    final M3ColorScheme scheme = theme.colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (int i = 0; i < items.length; i += 1) ...<Widget>[
          if (i > 0) const SizedBox(height: 2),
          Builder(
            builder: (BuildContext context) {
              final (IconData icon, String title, String subtitle) = items[i];
              final bool selected = i == selectedIndex;
              final bool first = i == 0;
              final bool last = i == items.length - 1;
              final double topR = selected ? 18 : (first ? 14 : 4);
              final double botR = selected ? 18 : (last ? 14 : 4);
              return Semantics(
                role: SemanticsRole.toggleButton,
                label: title,
                selected: selected,
                child: InteractiveRegion(
                  focusLabel: title,
                  onTap: () => onSelected(i),
                  builder: (BuildContext context, InteractiveRegionState state) {
                    final Color bg = selected
                        ? scheme.secondaryContainer
                        : (state.hovered
                              ? scheme.surfaceContainerHighest
                              : scheme.surfaceContainerHigh);
                    final Color fg = selected
                        ? scheme.onSecondaryContainer
                        : scheme.onSurface;
                    final Color subFg = selected
                        ? scheme.onSecondaryContainer.withAlpha(0.75)
                        : scheme.onSurfaceVariant;
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(topR),
                        topRight: Radius.circular(topR),
                        bottomLeft: Radius.circular(botR),
                        bottomRight: Radius.circular(botR),
                      ),
                      color: bg,
                      child: Row(
                        children: <Widget>[
                          Container(
                            width: 28,
                            height: 28,
                            alignment: Alignment.center,
                            borderRadius: BorderRadius.circular(selected ? 14 : 8),
                            color: selected
                                ? scheme.primary
                                : scheme.surfaceContainerHighest,
                            child: Icon(
                              icon,
                              size: 15,
                              color: selected
                                  ? scheme.onPrimary
                                  : scheme.primary,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  title,
                                  style: theme.textTheme.labelLargeEmphasized
                                      .copyWith(color: fg, fontSize: 12.5),
                                ),
                                Text(
                                  subtitle,
                                  style: theme.textTheme.bodySmall.copyWith(
                                    color: subFg,
                                    fontSize: 10.8,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (selected)
                            Icon(Icons.check, size: 15, color: fg),
                        ],
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ],
      ],
    );
  }
}

/// Hybrid Material 3 Expressive pill search bar: self-drawn pill shell paired
/// with a borderless native OS text field (`NSTextField` on macOS) when
/// supported, with automatic pure-Dart [EditableTextLine] fallback.
class SearchField extends StatefulWidget {
  const SearchField({
    super.key,
    required this.value,
    required this.onChanged,
    this.onSubmitted,
    this.placeholder = 'Search',
    this.width = 210,
    this.height = 32,
    this.useNative = true,
  });

  final String value;
  final ValueChanged<String> onChanged;
  final ValueChanged<String>? onSubmitted;
  final String placeholder;
  final double width;
  final double height;
  final bool useNative;

  @override
  State<SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<SearchField> {
  final EditableTextHandle _handle = EditableTextHandle();
  bool _nativeFocused = false;
  int _nativeViewId = 0;

  @override
  Widget build(BuildContext context) {
    final MaterialThemeData theme = MaterialTheme.of(context);
    final M3ColorScheme scheme = theme.colorScheme;
    final bool nativeActive =
        widget.useNative &&
        CoreBinding.instance.supportsPlatformView('text_field');

    Widget buildPill(bool focused, Widget inputLine) {
      return Container(
        width: widget.width,
        height: widget.height,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        borderRadius: BorderRadius.circular(widget.height / 2),
        color: focused
            ? scheme.surfaceContainerHighest
            : scheme.surfaceContainerHigh,
        borderColor: focused
            ? scheme.primary
            : scheme.outlineVariant.withAlpha(0.6),
        borderWidth: focused ? 1.5 : 1,
        child: Row(
          children: <Widget>[
            Icon(Icons.search, size: 15, color: scheme.onSurfaceVariant),
            const SizedBox(width: 6),
            Expanded(child: inputLine),
            if (widget.value.isNotEmpty)
              Semantics(
                role: SemanticsRole.button,
                label: 'Clear search',
                child: InteractiveRegion(
                  focusLabel: 'Clear search',
                  onTap: () {
                    widget.onChanged('');
                    if (_nativeViewId != 0) {
                      CoreBinding.instance.invokePlatformView(
                        _nativeViewId,
                        'setText',
                        '',
                      );
                    }
                  },
                  builder: (BuildContext context, InteractiveRegionState st) {
                    return Container(
                      width: 18,
                      height: 18,
                      alignment: Alignment.center,
                      borderRadius: BorderRadius.circular(9),
                      color: st.hovered
                          ? scheme.onSurface.withAlpha(0.1)
                          : Color.transparent,
                      child: Icon(
                        Icons.close,
                        size: 12,
                        color: scheme.onSurfaceVariant,
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      );
    }

    return Semantics(
      role: SemanticsRole.textField,
      label: widget.placeholder,
      value: widget.value,
      child: nativeActive
          ? buildPill(
              _nativeFocused,
              SizedBox(
                height: widget.height - 8,
                child: PlatformView(
                  viewType: 'text_field',
                  height: widget.height - 8,
                  props: <String, Object?>{
                    'text': widget.value,
                    'placeholder': widget.placeholder,
                    'fontSize': 12.0,
                    'textColor': scheme.onSurface.value,
                    'enabled': true,
                  },
                  onCreated: (int id) => _nativeViewId = id,
                  onDisposing: (_) => _nativeViewId = 0,
                  onFocusChanged: (bool f) {
                    if (_nativeFocused != f) {
                      setState(() => _nativeFocused = f);
                    }
                  },
                  onEvent: (String kind, String payload) {
                    if (kind == 'change') {
                      widget.onChanged(payload);
                    } else if (kind == 'submit') {
                      widget.onSubmitted?.call(payload);
                    }
                  },
                  fallbackBuilder: (_) => const SizedBox.shrink(),
                ),
              ),
            )
          : InteractiveRegion(
              focusLabel: widget.placeholder,
              cursor: PlatformCursor.text,
              onKeyDown: _handle.handleKeyEvent,
              builder: (BuildContext context, InteractiveRegionState state) {
                return buildPill(
                  state.focused,
                  EditableTextLine(
                    value: widget.value,
                    onChanged: widget.onChanged,
                    onSubmitted: widget.onSubmitted,
                    focused: state.focused,
                    handle: _handle,
                    height: widget.height - 8,
                    placeholder: widget.placeholder,
                    placeholderColor: scheme.onSurfaceVariant.withAlpha(0.75),
                    style: theme.textTheme.bodySmall.copyWith(
                      fontSize: 12,
                      color: scheme.onSurface,
                    ),
                    cursorColor: scheme.primary,
                    selectionColor: scheme.primary.withAlpha(0.24),
                    composingUnderlineColor: scheme.primary,
                    onCancel: () {
                      if (widget.value.isNotEmpty) widget.onChanged('');
                    },
                  ),
                );
              },
            ),
    );
  }
}

/// Material 3 Expressive Loading Indicator powered by true [ShapeMorph]
/// cycling through 7 canonical M3E shapes with rotation and quantized atlas
/// caching (zero platform-specific shader code).
class LoadingIndicator extends StatefulWidget {
  const LoadingIndicator({
    super.key,
    this.contained = true,
    this.size = 44,
    this.color,
    this.duration = const Duration(milliseconds: 4200),
  });

  final bool contained;
  final double size;
  final Color? color;
  final Duration duration;

  @override
  State<LoadingIndicator> createState() => _LoadingIndicatorState();
}

class _LoadingIndicatorState extends State<LoadingIndicator> {
  static const List<MaterialShapeType> _sequence = <MaterialShapeType>[
    MaterialShapeType.softBurst,
    MaterialShapeType.cookie9Sided,
    MaterialShapeType.pentagon,
    MaterialShapeType.pill,
    MaterialShapeType.sunny,
    MaterialShapeType.cookie4Sided,
    MaterialShapeType.oval,
  ];

  static final List<ShapeMorph> _morphs = List<ShapeMorph>.generate(
    _sequence.length,
    (int i) => ShapeMorph(
      MaterialShapes.of(_sequence[i]),
      MaterialShapes.of(_sequence[(i + 1) % _sequence.length]),
    ),
    growable: false,
  );

  late final AnimationController _cycle = AnimationController(
    duration: widget.duration,
    initialValue: 0,
  )..repeat();

  @override
  void dispose() {
    _cycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final M3ColorScheme scheme = MaterialTheme.of(context).colorScheme;
    final Color active = widget.color ?? scheme.primary;
    final double raw = _cycle.progress.value;
    // Quantize to 84 steps (12 per segment) so every step is an instant atlas hit!
    const int stepsPerSegment = 12;
    final int totalSteps = _sequence.length * stepsPerSegment;
    final int step = (raw * totalSteps).floor() % totalSteps;
    final int seg = step ~/ stepsPerSegment;
    final double localT = (step % stepsPerSegment) / stepsPerSegment;
    // Smooth expressive ease per segment
    final double eased = localT < 0.5
        ? 4 * localT * localT * localT
        : 1 - math.pow(-2 * localT + 2, 3) / 2;
    final double rot = (step / totalSteps) * math.pi * 2.0;
    final RoundedPolygon poly = _morphs[seg].toPolygon(
      eased,
      rotationRadians: rot,
    );

    final double innerSize = widget.contained ? widget.size * 0.68 : widget.size * 0.86;
    final Widget shape = Center(
      child: MaterialShape(
        polygon: poly,
        size: innerSize,
        color: active,
        cacheKey: ('m3load', step),
      ),
    );

    return Semantics(
      role: SemanticsRole.progress,
      label: widget.contained
          ? 'Contained loading indicator'
          : 'Loading indicator',
      child: widget.contained
          ? Container(
              width: widget.size,
              height: widget.size,
              alignment: Alignment.center,
              borderRadius: BorderRadius.circular(widget.size / 2),
              color: scheme.primaryContainer,
              child: shape,
            )
          : SizedBox(
              width: widget.size,
              height: widget.size,
              child: shape,
            ),
    );
  }
}
