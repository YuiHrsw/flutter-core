library;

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
import 'buttons.dart';
import 'color_scheme.dart';
import 'theme.dart';

/// Material 3 small dot or large numeric badge.
class M3Badge extends StatelessWidget {
  const M3Badge({
    super.key,
    this.label,
    this.backgroundColor,
    this.foregroundColor,
  });

  final String? label;
  final Color? backgroundColor;
  final Color? foregroundColor;

  @override
  Widget build(BuildContext context) {
    final MaterialThemeData theme = MaterialTheme.of(context);
    final M3ColorScheme scheme = theme.colorScheme;
    final Color bg = backgroundColor ?? scheme.error;
    final Color fg = foregroundColor ?? scheme.onError;
    if (label == null || label!.isEmpty) {
      return Container(
        width: 7,
        height: 7,
        borderRadius: BorderRadius.circular(3.5),
        color: bg,
      );
    }
    return Container(
      height: 16,
      padding: const EdgeInsets.symmetric(horizontal: 5),
      alignment: Alignment.center,
      borderRadius: BorderRadius.circular(8),
      color: bg,
      child: Text(
        label!,
        style: theme.textTheme.labelSmallEmphasized.copyWith(
          color: fg,
          fontSize: 9.5,
        ),
      ),
    );
  }
}

/// Material 3 horizontal or vertical divider.
class Divider extends StatelessWidget {
  const Divider({
    super.key,
    this.axis = Axis.horizontal,
    this.thickness = 1,
    this.indent = 0,
    this.endIndent = 0,
    this.color,
  });

  final Axis axis;
  final double thickness;
  final double indent;
  final double endIndent;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final Color lineColor =
        color ?? MaterialTheme.of(context).colorScheme.outlineVariant;
    if (axis == Axis.horizontal) {
      return Padding(
        padding: EdgeInsets.only(left: indent, right: endIndent),
        child: Container(height: thickness, color: lineColor),
      );
    }
    return Padding(
      padding: EdgeInsets.only(top: indent, bottom: endIndent),
      child: Container(width: thickness, color: lineColor),
    );
  }
}

/// Compact Material 3 top app bar.
class M3AppBar extends StatelessWidget {
  const M3AppBar({
    super.key,
    required this.title,
    this.leadingIcon = Icons.arrowBack,
    this.onLeadingPressed,
    this.actions = const <Widget>[],
    this.centered = false,
  });

  final String title;
  final IconData? leadingIcon;
  final VoidCallback? onLeadingPressed;
  final List<Widget> actions;
  final bool centered;

  @override
  Widget build(BuildContext context) {
    final MaterialThemeData theme = MaterialTheme.of(context);
    final M3ColorScheme scheme = theme.colorScheme;
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      borderRadius: BorderRadius.circular(14),
      color: scheme.surfaceContainer,
      child: Row(
        children: <Widget>[
          if (leadingIcon != null) ...<Widget>[
            IconButton(
              leadingIcon!,
              size: 32,
              focusLabel: 'App bar leading',
              onPressed: onLeadingPressed ?? () {},
            ),
            const SizedBox(width: 6),
          ],
          Expanded(
            child: Align(
              alignment: centered ? Alignment.center : Alignment.centerLeft,
              child: Text(
                title,
                style: theme.textTheme.titleMediumEmphasized.copyWith(
                  fontSize: 15,
                ),
              ),
            ),
          ),
          for (int i = 0; i < actions.length; i += 1) ...<Widget>[
            if (i > 0) const SizedBox(width: 4),
            actions[i],
          ],
        ],
      ),
    );
  }
}

enum TextFieldVariant { filled, outlined }

/// Hybrid Material 3 Text Field (Filled & Outlined, single-line or multi-line):
/// self-drawn M3E shell paired with a borderless native OS text control
/// (`NSTextField` when `maxLines == 1`, `NSTextView` when `maxLines > 1` on
/// macOS), with automatic pure-Dart fallback on headless / unsupported backends.
class M3TextField extends StatefulWidget {
  const M3TextField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.onSubmitted,
    this.placeholder = '',
    this.supportingText,
    this.leadingIcon,
    this.variant = TextFieldVariant.outlined,
    this.width = 240,
    this.maxLines = 1,
    this.useNative = true,
  });

  final String label;
  final String value;
  final ValueChanged<String> onChanged;
  final ValueChanged<String>? onSubmitted;
  final String placeholder;
  final String? supportingText;
  final IconData? leadingIcon;
  final TextFieldVariant variant;
  final double width;
  final int maxLines;
  final bool useNative;

  @override
  State<M3TextField> createState() => _M3TextFieldState();
}

/// Convenience multi-line Material 3 text area block (backed by native
/// scrollable `NSTextView` on macOS).
class M3TextArea extends StatelessWidget {
  const M3TextArea({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.placeholder = '',
    this.supportingText,
    this.variant = TextFieldVariant.outlined,
    this.width = 360,
    this.maxLines = 4,
    this.useNative = true,
  });

  final String label;
  final String value;
  final ValueChanged<String> onChanged;
  final String placeholder;
  final String? supportingText;
  final TextFieldVariant variant;
  final double width;
  final int maxLines;
  final bool useNative;

  @override
  Widget build(BuildContext context) {
    return M3TextField(
      label: label,
      value: value,
      onChanged: onChanged,
      placeholder: placeholder,
      supportingText: supportingText,
      variant: variant,
      width: width,
      maxLines: maxLines < 2 ? 4 : maxLines,
      useNative: useNative,
    );
  }
}

class _M3TextFieldState extends State<M3TextField> {
  final EditableTextHandle _handle = EditableTextHandle();
  bool _nativeFocused = false;
  int _nativeViewId = 0;

  @override
  Widget build(BuildContext context) {
    final MaterialThemeData theme = MaterialTheme.of(context);
    final M3ColorScheme scheme = theme.colorScheme;
    final bool filled = widget.variant == TextFieldVariant.filled;
    final bool multiline = widget.maxLines > 1;
    final String pvType = multiline ? 'text_area' : 'text_field';
    final bool nativeActive =
        widget.useNative && CoreBinding.instance.supportsPlatformView(pvType);
    final double editorH = multiline
        ? (widget.maxLines * 18.0).clamp(44.0, 260.0)
        : 20.0;
    final double shellH = multiline ? editorH + 26.0 : 46.0;

    Widget buildShell(bool focused, Widget inputBody) {
      final Color borderColor = focused
          ? scheme.primary
          : (filled
                ? scheme.onSurfaceVariant.withAlpha(0.55)
                : scheme.outline);
      return Container(
        height: shellH,
        padding: EdgeInsets.symmetric(
          horizontal: 11,
          vertical: multiline ? 6 : 0,
        ),
        borderRadius: filled
            ? const BorderRadius.only(
                topLeft: Radius.circular(8),
                topRight: Radius.circular(8),
              )
            : BorderRadius.circular(multiline ? 12 : 10),
        color: filled
            ? (focused
                  ? scheme.surfaceContainerHighest
                  : scheme.surfaceContainerHigh)
            : scheme.surface.withAlpha(0.01),
        borderColor: filled ? Color.transparent : borderColor,
        borderWidth: filled ? 0 : (focused ? 1.8 : 1.0),
        child: Row(
          crossAxisAlignment: multiline
              ? CrossAxisAlignment.start
              : CrossAxisAlignment.center,
          children: <Widget>[
            if (widget.leadingIcon != null) ...<Widget>[
              Padding(
                padding: EdgeInsets.only(top: multiline ? 2 : 0),
                child: Icon(
                  widget.leadingIcon!,
                  size: 16,
                  color: focused ? scheme.primary : scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: Column(
                mainAxisAlignment: multiline
                    ? MainAxisAlignment.start
                    : MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    widget.label,
                    softWrap: false,
                    style: theme.textTheme.labelSmall.copyWith(
                      fontSize: 9.5,
                      color: focused ? scheme.primary : scheme.onSurfaceVariant,
                    ),
                  ),
                  if (multiline) const SizedBox(height: 3),
                  inputBody,
                ],
              ),
            ),
            if (nativeActive && widget.value.isNotEmpty)
              InteractiveRegion(
                focusLabel: 'Clear ${widget.label}',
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
          ],
        ),
      );
    }

    bool handleMultilineFallbackKey(KeyEvent event) {
      if (event.key == 'backspace') {
        if (widget.value.isNotEmpty) {
          widget.onChanged(widget.value.substring(0, widget.value.length - 1));
        }
        return true;
      }
      if (event.key == 'enter') {
        widget.onChanged('${widget.value}\n');
        return true;
      }
      if (event.character.isNotEmpty) {
        widget.onChanged('${widget.value}${event.character}');
        return true;
      }
      return false;
    }

    return Semantics(
      role: SemanticsRole.textField,
      label: widget.label,
      value: widget.value,
      child: SizedBox(
        width: widget.width,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (nativeActive)
              buildShell(
                _nativeFocused,
                SizedBox(
                  height: editorH,
                  child: PlatformView(
                    viewType: pvType,
                    height: editorH,
                    props: <String, Object?>{
                      'text': widget.value,
                      'placeholder': widget.placeholder,
                      'fontSize': 12.2,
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
            else if (multiline)
              InteractiveRegion(
                focusLabel: widget.label,
                cursor: PlatformCursor.text,
                onKeyDown: handleMultilineFallbackKey,
                builder: (BuildContext context, InteractiveRegionState st) {
                  final bool empty = widget.value.isEmpty;
                  return buildShell(
                    st.focused,
                    SizedBox(
                      height: editorH,
                      child: SingleChildScrollView(
                        child: Text(
                          empty ? widget.placeholder : widget.value,
                          softWrap: true,
                          style: theme.textTheme.bodySmall.copyWith(
                            fontSize: 12.2,
                            color: empty
                                ? scheme.onSurfaceVariant.withAlpha(0.65)
                                : scheme.onSurface,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              )
            else
              InteractiveRegion(
                focusLabel: widget.label,
                cursor: PlatformCursor.text,
                onKeyDown: _handle.handleKeyEvent,
                builder: (BuildContext context, InteractiveRegionState st) {
                  return buildShell(
                    st.focused,
                    EditableTextLine(
                      value: widget.value,
                      onChanged: widget.onChanged,
                      onSubmitted: widget.onSubmitted,
                      focused: st.focused,
                      handle: _handle,
                      height: 18,
                      placeholder: widget.placeholder,
                      placeholderColor:
                          scheme.onSurfaceVariant.withAlpha(0.65),
                      style: theme.textTheme.bodySmall.copyWith(
                        fontSize: 12.2,
                        color: scheme.onSurface,
                      ),
                      cursorColor: scheme.primary,
                      selectionColor: scheme.primary.withAlpha(0.24),
                      composingUnderlineColor: scheme.primary,
                    ),
                  );
                },
              ),
            if (filled)
              Container(
                height: _nativeFocused ? 2.0 : 1.5,
                color: _nativeFocused
                    ? scheme.primary
                    : scheme.primary.withAlpha(0.65),
              ),
            if (widget.supportingText != null) ...<Widget>[
              const SizedBox(height: 3),
              Padding(
                padding: const EdgeInsets.only(left: 10),
                child: Text(
                  widget.supportingText!,
                  style: theme.textTheme.labelSmall.copyWith(
                    fontSize: 10,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Material 3 Expressive Multi-Browse Carousel: selecting any item expands it
/// smoothly with spring physics while neighboring items stay compact pills.
class M3Carousel extends StatefulWidget {
  const M3Carousel({
    super.key,
    required this.items,
    this.height = 128,
  });

  final List<(String, String, Color, Color)> items;
  final double height;

  @override
  State<M3Carousel> createState() => _M3CarouselState();
}

class _M3CarouselState extends State<M3Carousel> {
  int _active = 0;
  final AnimationController _anim = AnimationController(initialValue: 1);

  void _select(int index) {
    if (_active == index) return;
    setState(() => _active = index);
    final MotionScheme scheme =
        MaterialTheme.maybeOf(context)?.motionScheme ??
        MotionScheme.expressive;
    _anim
      ..jumpTo(0)
      ..animateWithSpring(1.0, spring: scheme.defaultSpatial);
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final MaterialThemeData theme = MaterialTheme.of(context);
    final double t = _anim.progress.value.clamp(0.0, 1.0);
    return SizedBox(
      height: widget.height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (int i = 0; i < widget.items.length; i += 1) ...<Widget>[
            if (i > 0) const SizedBox(width: 8),
            Expanded(
              flex: i == _active ? (12 + (14 * t).round()) : 8,
              child: Semantics(
                role: SemanticsRole.toggleButton,
                label: widget.items[i].$1,
                selected: i == _active,
                child: InteractiveRegion(
                  focusLabel: widget.items[i].$1,
                  onTap: () => _select(i),
                  builder: (BuildContext context, InteractiveRegionState st) {
                    final (String title, String sub, Color bg, Color fg) =
                        widget.items[i];
                    final bool active = i == _active;
                    return Container(
                      padding: const EdgeInsets.all(14),
                      borderRadius: BorderRadius.circular(22),
                      color: st.hovered ? Color.mix(bg, fg, 0.08) : bg,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          const Spacer(),
                          Text(
                            title,
                            softWrap: false,
                            style: theme.textTheme.titleSmallEmphasized
                                .copyWith(color: fg, fontSize: active ? 15 : 12.5),
                          ),
                          if (active) ...<Widget>[
                            const SizedBox(height: 2),
                            Text(
                              sub,
                              softWrap: false,
                              style: theme.textTheme.bodySmall.copyWith(
                                color: fg.withAlpha(0.82),
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Material 3 Primary / Secondary Tab Bar.
class M3TabBar extends StatelessWidget {
  const M3TabBar({
    super.key,
    required this.tabs,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<(IconData?, String)> tabs;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final MaterialThemeData theme = MaterialTheme.of(context);
    final M3ColorScheme scheme = theme.colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Row(
          children: <Widget>[
            for (int i = 0; i < tabs.length; i += 1)
              Expanded(
                child: Semantics(
                  role: SemanticsRole.tab,
                  label: tabs[i].$2,
                  selected: i == selectedIndex,
                  child: InteractiveRegion(
                    focusLabel: tabs[i].$2,
                    onTap: () => onSelected(i),
                    builder: (BuildContext context, InteractiveRegionState st) {
                      final bool sel = i == selectedIndex;
                      final Color fg = sel
                          ? scheme.primary
                          : scheme.onSurfaceVariant;
                      return Container(
                        height: 40,
                        color: st.hovered
                            ? scheme.onSurface.withAlpha(0.05)
                            : Color.transparent,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: <Widget>[
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                if (tabs[i].$1 != null) ...<Widget>[
                                  Icon(tabs[i].$1!, size: 15, color: fg),
                                  const SizedBox(width: 5),
                                ],
                                Text(
                                  tabs[i].$2,
                                  style:
                                      (sel
                                              ? theme.textTheme.labelLargeEmphasized
                                              : theme.textTheme.labelLarge)
                                          .copyWith(color: fg, fontSize: 12),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Container(
                              width: 42,
                              height: 3,
                              borderRadius: BorderRadius.circular(1.5),
                              color: sel ? scheme.primary : Color.transparent,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
          ],
        ),
        const Divider(),
      ],
    );
  }
}

/// Compact Material 3 bottom Navigation Bar preview.
class M3NavigationBar extends StatelessWidget {
  const M3NavigationBar({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<(IconData, String)> destinations;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final MaterialThemeData theme = MaterialTheme.of(context);
    final M3ColorScheme scheme = theme.colorScheme;
    return Container(
      height: 58,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      borderRadius: BorderRadius.circular(16),
      color: scheme.surfaceContainer,
      child: Row(
        children: <Widget>[
          for (int i = 0; i < destinations.length; i += 1)
            Expanded(
              child: Semantics(
                role: SemanticsRole.tab,
                label: destinations[i].$2,
                selected: i == selectedIndex,
                child: InteractiveRegion(
                  focusLabel: destinations[i].$2,
                  onTap: () => onSelected(i),
                  builder: (BuildContext context, InteractiveRegionState st) {
                    final bool sel = i == selectedIndex;
                    return Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        Container(
                          width: 48,
                          height: 26,
                          alignment: Alignment.center,
                          borderRadius: BorderRadius.circular(13),
                          color: sel
                              ? scheme.secondaryContainer
                              : (st.hovered
                                    ? scheme.onSurface.withAlpha(0.06)
                                    : Color.transparent),
                          child: Icon(
                            destinations[i].$1,
                            size: 16,
                            color: sel
                                ? scheme.onSecondaryContainer
                                : scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          destinations[i].$2,
                          style: theme.textTheme.labelSmall.copyWith(
                            fontSize: 10,
                            fontWeight: sel ? 700 : 500,
                            color: sel
                                ? scheme.onSurface
                                : scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Material 3 Snackbar surface.
class M3Snackbar extends StatelessWidget {
  const M3Snackbar({
    super.key,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.onDismiss,
  });

  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final MaterialThemeData theme = MaterialTheme.of(context);
    final M3ColorScheme scheme = theme.colorScheme;
    return Container(
      height: 42,
      padding: const EdgeInsets.only(left: 14, right: 8),
      borderRadius: BorderRadius.circular(10),
      color: scheme.inverseSurface,
      shadow: BoxShadow(
        color: scheme.shadow.withAlpha(0.24),
        blurRadius: 10,
        offset: const Offset(0, 3),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            message,
            style: theme.textTheme.bodySmall.copyWith(
              color: scheme.inverseOnSurface,
              fontSize: 12,
            ),
          ),
          if (actionLabel != null) ...<Widget>[
            const SizedBox(width: 14),
            InteractiveRegion(
              focusLabel: actionLabel!,
              onTap: onAction ?? () {},
              builder: (BuildContext context, InteractiveRegionState st) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  borderRadius: BorderRadius.circular(6),
                  color: st.hovered
                      ? scheme.inversePrimary.withAlpha(0.14)
                      : Color.transparent,
                  child: Text(
                    actionLabel!,
                    style: theme.textTheme.labelLargeEmphasized.copyWith(
                      color: scheme.inversePrimary,
                      fontSize: 12,
                    ),
                  ),
                );
              },
            ),
          ],
          if (onDismiss != null) ...<Widget>[
            const SizedBox(width: 4),
            IconButton(
              Icons.close,
              size: 26,
              focusLabel: 'Dismiss snackbar',
              onPressed: onDismiss,
            ),
          ],
        ],
      ),
    );
  }
}

/// Compact interactive Material 3 calendar Date Picker.
class M3DatePicker extends StatelessWidget {
  const M3DatePicker({
    super.key,
    required this.selectedDay,
    required this.onDaySelected,
  });

  final int selectedDay;
  final ValueChanged<int> onDaySelected;

  static const List<String> _weekdays = <String>[
    'S',
    'M',
    'T',
    'W',
    'T',
    'F',
    'S',
  ];

  @override
  Widget build(BuildContext context) {
    final MaterialThemeData theme = MaterialTheme.of(context);
    final M3ColorScheme scheme = theme.colorScheme;
    return Container(
      width: 268,
      padding: const EdgeInsets.all(14),
      borderRadius: BorderRadius.circular(22),
      color: scheme.surfaceContainerHigh,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'SELECT DATE',
            style: theme.textTheme.labelSmall.copyWith(
              fontSize: 9.5,
              letterSpacing: 0.9,
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Dec $selectedDay, 2026',
            style: theme.textTheme.titleLargeEmphasized.copyWith(fontSize: 18),
          ),
          const SizedBox(height: 10),
          const Divider(),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              for (final String d in _weekdays)
                Expanded(
                  child: Center(
                    child: Text(
                      d,
                      style: theme.textTheme.labelSmall.copyWith(
                        fontSize: 10,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          for (int week = 0; week < 4; week += 1) ...<Widget>[
            Row(
              children: <Widget>[
                for (int col = 0; col < 7; col += 1)
                  Expanded(
                    child: Builder(
                      builder: (BuildContext context) {
                        final int day = week * 7 + col + 1;
                        final bool sel = day == selectedDay;
                        return Center(
                          child: Semantics(
                            role: SemanticsRole.toggleButton,
                            label: 'Dec $day',
                            selected: sel,
                            child: InteractiveRegion(
                              focusLabel: 'Dec $day',
                              onTap: () => onDaySelected(day),
                              builder: (
                                BuildContext context,
                                InteractiveRegionState st,
                              ) {
                                return Container(
                                  width: 28,
                                  height: 28,
                                  alignment: Alignment.center,
                                  borderRadius: BorderRadius.circular(14),
                                  color: sel
                                      ? scheme.primary
                                      : (st.hovered
                                            ? scheme.surfaceContainerHighest
                                            : Color.transparent),
                                  child: Text(
                                    '$day',
                                    style: theme.textTheme.labelSmall.copyWith(
                                      fontSize: 11,
                                      fontWeight: sel ? 700 : 500,
                                      color: sel
                                          ? scheme.onPrimary
                                          : scheme.onSurface,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 3),
          ],
        ],
      ),
    );
  }
}

/// Compact interactive Material 3 Time Picker.
class M3TimePicker extends StatelessWidget {
  const M3TimePicker({
    super.key,
    required this.hour,
    required this.minute,
    required this.isPm,
    required this.onHourChanged,
    required this.onMinuteChanged,
    required this.onPeriodChanged,
  });

  final int hour;
  final int minute;
  final bool isPm;
  final ValueChanged<int> onHourChanged;
  final ValueChanged<int> onMinuteChanged;
  final ValueChanged<bool> onPeriodChanged;

  @override
  Widget build(BuildContext context) {
    final MaterialThemeData theme = MaterialTheme.of(context);
    final M3ColorScheme scheme = theme.colorScheme;

    Widget box(String value, bool active, VoidCallback onTap, String label) {
      return Semantics(
        role: SemanticsRole.button,
        label: label,
        child: InteractiveRegion(
          focusLabel: label,
          onTap: onTap,
          builder: (BuildContext context, InteractiveRegionState st) {
            return Container(
              width: 62,
              height: 52,
              alignment: Alignment.center,
              borderRadius: BorderRadius.circular(12),
              color: active
                  ? scheme.primaryContainer
                  : scheme.surfaceContainerHighest,
              borderColor: active ? scheme.primary : Color.transparent,
              borderWidth: active ? 1.5 : 0,
              child: Text(
                value,
                style: theme.textTheme.headlineSmallEmphasized.copyWith(
                  fontSize: 26,
                  color: active
                      ? scheme.onPrimaryContainer
                      : scheme.onSurface,
                ),
              ),
            );
          },
        ),
      );
    }

    Widget periodBtn(String label, bool active, VoidCallback onTap) {
      return InteractiveRegion(
        focusLabel: label,
        onTap: onTap,
        builder: (BuildContext context, InteractiveRegionState st) {
          return Container(
            width: 42,
            height: 25,
            alignment: Alignment.center,
            borderRadius: BorderRadius.circular(6),
            color: active ? scheme.tertiaryContainer : Color.transparent,
            child: Text(
              label,
              style: theme.textTheme.labelSmallEmphasized.copyWith(
                fontSize: 10.5,
                color: active
                    ? scheme.onTertiaryContainer
                    : scheme.onSurfaceVariant,
              ),
            ),
          );
        },
      );
    }

    return Container(
      width: 224,
      padding: const EdgeInsets.all(14),
      borderRadius: BorderRadius.circular(22),
      color: scheme.surfaceContainerHigh,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'ENTER TIME',
            style: theme.textTheme.labelSmall.copyWith(
              fontSize: 9.5,
              letterSpacing: 0.9,
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              box(
                hour.toString().padLeft(2, '0'),
                true,
                () => onHourChanged((hour % 12) + 1),
                'Increment hour',
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text(
                  ':',
                  style: theme.textTheme.headlineSmallEmphasized.copyWith(
                    fontSize: 24,
                  ),
                ),
              ),
              box(
                minute.toString().padLeft(2, '0'),
                false,
                () => onMinuteChanged((minute + 5) % 60),
                'Increment minute',
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.all(2),
                borderRadius: BorderRadius.circular(8),
                borderColor: scheme.outlineVariant,
                borderWidth: 1,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    periodBtn('AM', !isPm, () => onPeriodChanged(false)),
                    periodBtn('PM', isPm, () => onPeriodChanged(true)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Click hour/minute boxes to cycle.',
            style: theme.textTheme.labelSmall.copyWith(
              fontSize: 10,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
