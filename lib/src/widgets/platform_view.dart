library;

import '../core/binding.dart';
import '../core/color.dart';
import '../core/geometry.dart';
import '../core/semantics.dart';
import '../core/widget.dart';
import '../material/color_scheme.dart';
import '../material/components.dart' show M3TextField, TextFieldVariant;
import '../material/theme.dart';
import '../scene/scene.dart';
import 'basic.dart';
import 'icon.dart';
import 'interactive.dart';
import 'text.dart';

/// Controller for imperative commands on a [NativeWebView] (or any
/// [PlatformView]).
class WebViewController {
  int _viewId = 0;
  String? _pendingUrl;
  String? _pendingHtml;

  bool get isAttached => _viewId != 0;

  void _attach(int viewId) {
    _viewId = viewId;
    if (_pendingHtml != null) {
      CoreBinding.instance.invokePlatformView(viewId, 'loadHtml', _pendingHtml!);
      _pendingHtml = null;
      _pendingUrl = null;
    } else if (_pendingUrl != null) {
      CoreBinding.instance.invokePlatformView(viewId, 'loadUrl', _pendingUrl!);
      _pendingUrl = null;
    }
  }

  void _detach(int viewId) {
    if (_viewId == viewId) _viewId = 0;
  }

  void loadUrl(String url) {
    if (_viewId == 0) {
      _pendingUrl = url;
      _pendingHtml = null;
      return;
    }
    CoreBinding.instance.invokePlatformView(_viewId, 'loadUrl', url);
  }

  void loadHtml(String html) {
    if (_viewId == 0) {
      _pendingHtml = html;
      _pendingUrl = null;
      return;
    }
    CoreBinding.instance.invokePlatformView(_viewId, 'loadHtml', html);
  }

  void goBack() {
    if (_viewId != 0) CoreBinding.instance.invokePlatformView(_viewId, 'goBack');
  }

  void goForward() {
    if (_viewId != 0) {
      CoreBinding.instance.invokePlatformView(_viewId, 'goForward');
    }
  }

  void reload() {
    if (_viewId != 0) CoreBinding.instance.invokePlatformView(_viewId, 'reload');
  }

  void evaluateJavaScript(String script) {
    if (_viewId != 0) {
      CoreBinding.instance.invokePlatformView(_viewId, 'evalJs', script);
    }
  }
}

/// Low-level portable widget that embeds a native OS platform view inside the
/// 3-layer sandwich compositor (Layer 0 Base GPU → Layer 1 Native View →
/// Layer 2 Transparent Overlay GPU).
///
/// When the active [PlatformBackend] does not support [viewType] (for example
/// in [HeadlessBackend] or on a platform without a given control), renders
/// [fallbackBuilder] automatically.
class PlatformView extends StatefulWidget {
  const PlatformView({
    super.key,
    required this.viewType,
    required this.props,
    required this.fallbackBuilder,
    this.width,
    this.height,
    this.cornerRadius = 0,
    this.onCreated,
    this.onDisposing,
    this.onEvent,
    this.onFocusChanged,
  });

  final String viewType;
  final Map<String, Object?> props;
  final Widget Function(BuildContext context) fallbackBuilder;
  final double? width;
  final double? height;
  final double cornerRadius;
  final ValueChanged<int>? onCreated;
  final ValueChanged<int>? onDisposing;
  final void Function(String kind, String payload)? onEvent;
  final ValueChanged<bool>? onFocusChanged;

  @override
  State<PlatformView> createState() => _PlatformViewState();
}

class _PlatformViewState extends State<PlatformView> {
  int _viewId = 0;
  Map<String, Object?> _lastProps = const <String, Object?>{};

  bool get _supported =>
      CoreBinding.instance.supportsPlatformView(widget.viewType);

  @override
  void initState() {
    super.initState();
    if (_supported) {
      _viewId = CoreBinding.instance.createPlatformView(
        widget.viewType,
        widget.props,
        onEvent: (String kind, String payload) =>
            widget.onEvent?.call(kind, payload),
        onFocusChanged: (bool focused) => widget.onFocusChanged?.call(focused),
      );
      _lastProps = Map<String, Object?>.of(widget.props);
      if (_viewId != 0) {
        widget.onCreated?.call(_viewId);
      }
    }
  }

  @override
  void didUpdateWidget(covariant PlatformView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_viewId == 0) return;
    final Map<String, Object?> diff = <String, Object?>{};
    for (final MapEntry<String, Object?> e in widget.props.entries) {
      if (_lastProps[e.key] != e.value) {
        diff[e.key] = e.value;
      }
    }
    if (diff.isNotEmpty) {
      _lastProps = Map<String, Object?>.of(widget.props);
      CoreBinding.instance.updatePlatformView(_viewId, diff);
    }
  }

  @override
  void dispose() {
    if (_viewId != 0) {
      widget.onDisposing?.call(_viewId);
      CoreBinding.instance.disposePlatformView(_viewId);
      _viewId = 0;
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_viewId == 0) {
      return widget.fallbackBuilder(context);
    }
    return _PlatformViewSlot(
      viewId: _viewId,
      width: widget.width,
      height: widget.height,
      cornerRadius: widget.cornerRadius,
    );
  }
}

class _PlatformViewSlot extends Widget {
  const _PlatformViewSlot({
    required this.viewId,
    this.width,
    this.height,
    required this.cornerRadius,
  });

  final int viewId;
  final double? width;
  final double? height;
  final double cornerRadius;

  @override
  Node createNode() => _PlatformViewSlotNode(this);
}

class _PlatformViewSlotNode extends Node {
  _PlatformViewSlotNode(_PlatformViewSlot widget) : super(widget);

  _PlatformViewSlot get _widget => widget as _PlatformViewSlot;

  @override
  void layout(BoxConstraints constraints) {
    final double w =
        _widget.width ??
        (constraints.hasBoundedWidth ? constraints.maxWidth : 240);
    final double h =
        _widget.height ??
        (constraints.hasBoundedHeight ? constraints.maxHeight : 120);
    size = constraints.constrain(Size(w, h));
  }

  @override
  void paint(SceneBuilder scene, Offset origin, ClipInfo clip) {
    scene.addPlatformView(
      viewId: _widget.viewId,
      rect: Rect.fromLTWH(origin.dx, origin.dy, size.width, size.height),
      cornerRadius: _widget.cornerRadius,
      clip: clip,
    );
  }
}

/// Visual styles for macOS 26 [NativeGlassButton] (`NSGlassEffectView`).
enum GlassButtonStyle {
  /// Neutral frosted Liquid Glass (`NSGlassEffectViewStyleRegular`).
  regular,

  /// Ultra-transparent refractive Liquid Glass (`NSGlassEffectViewStyleClear`).
  clear,

  /// Soft theme-tinted Liquid Glass.
  tinted,

  /// High-emphasis prominent Liquid Glass tinted with primary accent color.
  prominent,
}

/// Hybrid Material 3 Expressive text field: self-drawn M3 rounded/filled shell
/// paired with a borderless native OS text control (`NSTextField` on macOS).
///
/// Now unified with [M3TextField] (`useNative: true`).
class NativeTextField extends StatelessWidget {
  const NativeTextField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.onSubmitted,
    this.placeholder = '',
    this.supportingText,
    this.leadingIcon,
    this.variant = TextFieldVariant.outlined,
    this.width = 260,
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

  @override
  Widget build(BuildContext context) {
    return M3TextField(
      label: label,
      value: value,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      placeholder: placeholder,
      supportingText: supportingText,
      leadingIcon: leadingIcon,
      variant: variant,
      width: width,
      useNative: true,
    );
  }
}

/// Native macOS Liquid Glass button (`NSGlassEffectView` on macOS 26 Tahoe,
/// within-window `NSVisualEffectView` on macOS 13–15) that refracts the live
/// Layer 0 GPU content rendered directly behind it.
///
/// Gracefully falls back to a translucent Material pill button on platforms
/// without native glass support or in [HeadlessBackend].
class NativeGlassButton extends StatelessWidget {
  const NativeGlassButton({
    super.key,
    required this.title,
    required this.onPressed,
    this.style = GlassButtonStyle.regular,
    this.sfSymbol = '',
    this.fallbackIcon,
    this.tintColor,
    this.width = 132,
    this.height = 36,
    this.cornerRadius = 18,
  });

  final String title;
  final VoidCallback onPressed;
  final GlassButtonStyle style;
  final String sfSymbol;
  final IconData? fallbackIcon;
  final Color? tintColor;
  final double width;
  final double height;
  final double cornerRadius;

  @override
  Widget build(BuildContext context) {
    final MaterialThemeData theme = MaterialTheme.of(context);
    final M3ColorScheme scheme = theme.colorScheme;
    final bool isProminent = style == GlassButtonStyle.prominent;
    final Color fg = isProminent ? scheme.onPrimary : scheme.onSurface;
    final int tintArgb = switch (style) {
      GlassButtonStyle.regular => 0,
      GlassButtonStyle.clear => 0,
      GlassButtonStyle.tinted =>
        (tintColor ?? scheme.primary.withAlpha(0.26)).value,
      GlassButtonStyle.prominent =>
        (tintColor ?? scheme.primary.withAlpha(0.86)).value,
    };
    final String nativeStyle = switch (style) {
      GlassButtonStyle.clear => 'clear',
      _ => 'regular',
    };

    return Semantics(
      role: SemanticsRole.button,
      label: title.isEmpty ? sfSymbol : title,
      child: SizedBox(
        width: width,
        height: height,
        child: PlatformView(
          viewType: 'glass_button',
          width: width,
          height: height,
          cornerRadius: cornerRadius,
          props: <String, Object?>{
            'title': title,
            'symbol': sfSymbol,
            'glassStyle': nativeStyle,
            'cornerRadius': cornerRadius,
            'tint': tintArgb,
            'foregroundColor': fg.value,
          },
          onEvent: (String kind, String _) {
            if (kind == 'click') onPressed();
          },
          fallbackBuilder: (BuildContext context) {
            final Color bg = switch (style) {
              GlassButtonStyle.regular => scheme.surface.withAlpha(0.72),
              GlassButtonStyle.clear => scheme.surface.withAlpha(0.32),
              GlassButtonStyle.tinted =>
                (tintColor ?? scheme.primaryContainer).withAlpha(0.62),
              GlassButtonStyle.prominent =>
                (tintColor ?? scheme.primary).withAlpha(0.88),
            };
            return InteractiveRegion(
              focusLabel: title.isEmpty ? sfSymbol : title,
              onTap: onPressed,
              builder: (BuildContext context, InteractiveRegionState st) {
                return Container(
                  width: width,
                  height: height,
                  alignment: Alignment.center,
                  padding: EdgeInsets.symmetric(
                    horizontal: title.isEmpty ? 0 : 12,
                  ),
                  borderRadius: BorderRadius.circular(cornerRadius),
                  color: st.hovered ? bg.withAlpha(0.92) : bg,
                  borderColor: isProminent
                      ? Color.transparent
                      : scheme.onSurface.withAlpha(0.20),
                  borderWidth: isProminent ? 0 : 1,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      if (fallbackIcon != null) ...<Widget>[
                        Icon(fallbackIcon!, size: 14, color: fg),
                        if (title.isNotEmpty) const SizedBox(width: 6),
                      ],
                      if (title.isNotEmpty)
                        Text(
                          title,
                          softWrap: false,
                          style: theme.textTheme.labelLargeEmphasized.copyWith(
                            fontSize: 12,
                            color: fg,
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
    );
  }
}

/// Embedded native WebView (`WKWebView` on macOS) hosted inside the 3-layer
/// sandwich compositor so self-drawn overlays (dialogs, dropdown menus,
/// floating toolbars, pinned headers) render and intercept clicks cleanly on
/// top of live web content.
class NativeWebView extends StatefulWidget {
  const NativeWebView({
    super.key,
    this.initialUrl,
    this.initialHtml,
    this.controller,
    this.cornerRadius = 16,
    this.onTitleChanged,
    this.onUrlChanged,
    this.onLoadingChanged,
    this.onMessage,
  });

  final String? initialUrl;
  final String? initialHtml;
  final WebViewController? controller;
  final double cornerRadius;
  final ValueChanged<String>? onTitleChanged;
  final ValueChanged<String>? onUrlChanged;
  final ValueChanged<bool>? onLoadingChanged;
  final ValueChanged<String>? onMessage;

  @override
  State<NativeWebView> createState() => _NativeWebViewState();
}

class _NativeWebViewState extends State<NativeWebView> {
  @override
  Widget build(BuildContext context) {
    final MaterialThemeData theme = MaterialTheme.of(context);
    final M3ColorScheme scheme = theme.colorScheme;
    return PlatformView(
      viewType: 'webview',
      cornerRadius: widget.cornerRadius,
      props: <String, Object?>{
        if (widget.initialUrl != null) 'url': widget.initialUrl,
        if (widget.initialHtml != null) 'html': widget.initialHtml,
      },
      onCreated: (int id) => widget.controller?._attach(id),
      onDisposing: (int id) => widget.controller?._detach(id),
      onEvent: (String kind, String payload) {
        switch (kind) {
          case 'title':
            widget.onTitleChanged?.call(payload);
          case 'url':
            widget.onUrlChanged?.call(payload);
          case 'loading':
            widget.onLoadingChanged?.call(payload == '1');
          case 'message':
            widget.onMessage?.call(payload);
        }
      },
      fallbackBuilder: (BuildContext context) {
        return Container(
          alignment: Alignment.center,
          padding: const EdgeInsets.all(16),
          borderRadius: BorderRadius.circular(widget.cornerRadius),
          color: scheme.surfaceContainerHigh,
          borderColor: scheme.outlineVariant,
          borderWidth: 1,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(Icons.openInNew, size: 24, color: scheme.primary),
              const SizedBox(height: 8),
              Text(
                'Native WebView (WKWebView)',
                style: theme.textTheme.titleSmallEmphasized,
              ),
              const SizedBox(height: 4),
              Text(
                widget.initialUrl ?? 'Interactive local HTML canvas',
                style: theme.textTheme.bodySmall.copyWith(
                  fontSize: 11,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
