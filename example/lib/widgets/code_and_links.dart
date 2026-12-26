part of '../main.dart';

/// Compact clickable pill link that opens an external documentation URL in the
/// system default browser via [CoreBinding.openUrl].
class _LinkChip extends StatelessWidget {
  const _LinkChip({
    required this.label,
    required this.url,
    this.icon = Icons.openInNew,
    this.onOpened,
  });

  final String label;
  final String url;
  final IconData icon;
  final ValueChanged<String>? onOpened;

  @override
  Widget build(BuildContext context) {
    final MaterialThemeData theme = MaterialTheme.of(context);
    final M3ColorScheme scheme = theme.colorScheme;
    return Semantics(
      role: SemanticsRole.button,
      label: label,
      value: url,
      child: InteractiveRegion(
        focusLabel: label,
        onTap: () {
          CoreBinding.instance.openUrl(url);
          onOpened?.call('Opened $label');
        },
        builder: (BuildContext context, InteractiveRegionState st) {
          return Container(
            height: 26,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            borderRadius: BorderRadius.circular(13),
            color: st.hovered
                ? scheme.secondaryContainer
                : scheme.surfaceContainerHigh,
            borderColor: st.hovered
                ? scheme.primary.withAlpha(0.45)
                : scheme.outlineVariant.withAlpha(0.65),
            borderWidth: 1,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  icon,
                  size: 12.5,
                  color: st.hovered
                      ? scheme.onSecondaryContainer
                      : scheme.primary,
                ),
                const SizedBox(width: 5),
                Text(
                  label,
                  softWrap: false,
                  style: theme.textTheme.labelSmallEmphasized.copyWith(
                    fontSize: 10.6,
                    color: st.hovered
                        ? scheme.onSecondaryContainer
                        : scheme.onSurface,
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

/// Compact M3E code snippet card using SF Mono / system monospace font with
/// line numbers and one-click clipboard copy.
class _CodeSnippetCard extends StatefulWidget {
  const _CodeSnippetCard({
    required this.title,
    required this.code,
    this.language = 'Dart',
    this.showLanguageBadge = true,
    this.docLabel,
    this.docUrl,
    this.onAction,
  });

  final String title;
  final String code;
  final String language;
  final bool showLanguageBadge;
  final String? docLabel;
  final String? docUrl;
  final ValueChanged<String>? onAction;

  @override
  State<_CodeSnippetCard> createState() => _CodeSnippetCardState();
}

class _CodeSnippetCardState extends State<_CodeSnippetCard> {
  bool _copied = false;

  void _copy() {
    CoreBinding.instance.copyToClipboard(widget.code);
    widget.onAction?.call('Copied ${widget.title}');
    if (!_copied) setState(() => _copied = true);
  }

  @override
  void didUpdateWidget(covariant _CodeSnippetCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.code != widget.code && _copied) {
      _copied = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final MaterialThemeData theme = MaterialTheme.of(context);
    final M3ColorScheme scheme = theme.colorScheme;
    final List<String> lines = widget.code.trimRight().split('\n');

    return Card(
      variant: CardVariant.outlined,
      radius: 16,
      padding: const EdgeInsets.all(12),
      color: scheme.surfaceContainerLow,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.code, size: 15, color: scheme.primary),
              const SizedBox(width: 6),
              Text(
                widget.title,
                style: theme.textTheme.labelLargeEmphasized.copyWith(
                  fontSize: 11.8,
                ),
              ),
              if (widget.showLanguageBadge) ...<Widget>[
                const SizedBox(width: 6),
                _Badge(label: widget.language.toUpperCase()),
              ],
              const Spacer(),
              if (widget.docLabel != null && widget.docUrl != null) ...<Widget>[
                _LinkChip(
                  label: widget.docLabel!,
                  url: widget.docUrl!,
                  onOpened: widget.onAction,
                ),
                const SizedBox(width: 6),
              ],
              Semantics(
                role: SemanticsRole.button,
                label: 'Copy ${widget.title}',
                child: InteractiveRegion(
                  focusLabel: 'Copy ${widget.title}',
                  onTap: _copy,
                  builder: (BuildContext context, InteractiveRegionState st) {
                    return Container(
                      height: 26,
                      padding: const EdgeInsets.symmetric(horizontal: 9),
                      borderRadius: BorderRadius.circular(13),
                      color: _copied
                          ? scheme.primaryContainer
                          : st.hovered
                          ? scheme.surfaceContainerHighest
                          : scheme.surfaceContainerHigh,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(
                            _copied ? Icons.check : Icons.contentCopy,
                            size: 12.5,
                            color: _copied
                                ? scheme.onPrimaryContainer
                                : scheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _copied ? _t('已复制', 'Copied') : _t('复制', 'Copy'),
                            softWrap: false,
                            style: theme.textTheme.labelSmallEmphasized.copyWith(
                              fontSize: 10.4,
                              color: _copied
                                  ? scheme.onPrimaryContainer
                                  : scheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            borderRadius: BorderRadius.circular(10),
            color: scheme.surfaceContainerHighest.withAlpha(0.75),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  for (int i = 0; i < lines.length; i += 1)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 1),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          SizedBox(
                            width: 20,
                            child: Text(
                              '${i + 1}',
                              softWrap: false,
                              style: TextStyle(
                                fontSize: 10.2,
                                fontWeight: 400,
                                monospace: true,
                                color: scheme.onSurfaceVariant.withAlpha(0.55),
                              ),
                            ),
                          ),
                          Text(
                            lines[i].isEmpty ? ' ' : lines[i],
                            softWrap: false,
                            style: TextStyle(
                              fontSize: 11.0,
                              fontWeight: 500,
                              monospace: true,
                              color: lines[i].trimLeft().startsWith('//')
                                  ? scheme.onSurfaceVariant
                                  : scheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
