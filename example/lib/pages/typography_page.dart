part of '../main.dart';

class _TypographyPage extends StatefulWidget {
  const _TypographyPage();

  @override
  State<_TypographyPage> createState() => _TypographyPageState();
}

class _TypographyPageState extends State<_TypographyPage> {
  int _scaleTab = 0; // 0 = Emphasized, 1 = Baseline

  @override
  Widget build(BuildContext context) {
    final MaterialThemeData theme = MaterialTheme.of(context);
    final M3ColorScheme scheme = theme.colorScheme;
    final bool emphasized = _scaleTab == 0;
    final M3TextTheme tt = theme.textTheme;
    final TextStyle meta = tt.labelSmall.copyWith(
      fontSize: 9.8,
      color: scheme.onSurfaceVariant,
    );

    Widget sampleRow(String role, String spec, String text, TextStyle style) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            SizedBox(
              width: 112,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(role, style: meta.copyWith(color: scheme.onSurface)),
                  Text(spec, style: meta.copyWith(fontSize: 8.8)),
                ],
              ),
            ),
            Expanded(child: Text(text, style: style, softWrap: false)),
          ],
        ),
      );
    }

    Widget weightRow(String code, String label, int weight) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: <Widget>[
            SizedBox(width: 40, child: Text(code, style: meta)),
            Expanded(
              child: Text(
                label,
                style: tt.bodyMedium.copyWith(
                  fontSize: 14,
                  fontWeight: weight,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            flex: 12,
            child: Card(
              radius: 20,
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Icon(Icons.textFields, size: 17, color: scheme.primary),
                      const SizedBox(width: 7),
                      Text(
                        _t('Material 3 字号体系', 'Material 3 type scale'),
                        style: tt.titleSmallEmphasized,
                      ),
                      const Spacer(),
                      ConnectedButtonGroup(
                        segments: <String>[
                          _t('强调体', 'Emphasized'),
                          _t('标准体', 'Baseline'),
                        ],
                        selectedIndex: _scaleTab,
                        segmentWidth: 78,
                        height: 28,
                        onChanged: (int i) => setState(() => _scaleTab = i),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  sampleRow(
                    'Display small',
                    emphasized ? '32pt · 500' : '32pt · 400',
                    'Expressive hierarchy',
                    (emphasized ? tt.displaySmallEmphasized : tt.displaySmall)
                        .copyWith(fontSize: 30),
                  ),
                  sampleRow(
                    'Headline medium',
                    emphasized ? '24pt · 500' : '24pt · 400',
                    'Desktop clarity',
                    (emphasized
                            ? tt.headlineMediumEmphasized
                            : tt.headlineMedium)
                        .copyWith(fontSize: 23),
                  ),
                  sampleRow(
                    'Headline small',
                    emphasized ? '20pt · 500' : '20pt · 400',
                    'Material 3 Expressive',
                    (emphasized ? tt.headlineSmallEmphasized : tt.headlineSmall)
                        .copyWith(fontSize: 19),
                  ),
                  sampleRow(
                    'Title large',
                    emphasized ? '18pt · 500' : '18pt · 400',
                    'Color, shape & motion',
                    (emphasized ? tt.titleLargeEmphasized : tt.titleLarge)
                        .copyWith(fontSize: 17),
                  ),
                  sampleRow(
                    'Title medium',
                    emphasized ? '15pt · 700' : '15pt · 500',
                    'Compact section header',
                    (emphasized ? tt.titleMediumEmphasized : tt.titleMedium)
                        .copyWith(fontSize: 15),
                  ),
                  sampleRow(
                    'Title small',
                    emphasized ? '13.5pt · 700' : '13.5pt · 500',
                    'Card subtitle & toolbar',
                    (emphasized ? tt.titleSmallEmphasized : tt.titleSmall)
                        .copyWith(fontSize: 13.5),
                  ),
                  const Divider(),
                  sampleRow(
                    'Body large',
                    emphasized ? '14pt · 500' : '14pt · 400',
                    'Portable core with clean platform boundaries.',
                    (emphasized ? tt.bodyLargeEmphasized : tt.bodyLarge)
                        .copyWith(fontSize: 13.5),
                  ),
                  sampleRow(
                    'Body medium',
                    emphasized ? '13pt · 500' : '13pt · 400',
                    'Controls use spring physics and state layers.',
                    (emphasized ? tt.bodyMediumEmphasized : tt.bodyMedium)
                        .copyWith(fontSize: 12.5),
                  ),
                  sampleRow(
                    'Body small',
                    emphasized ? '11.5pt · 500' : '11.5pt · 400',
                    'Supporting captions and host telemetry.',
                    (emphasized ? tt.bodySmallEmphasized : tt.bodySmall)
                        .copyWith(fontSize: 11.5),
                  ),
                  const Divider(),
                  sampleRow(
                    'Label large',
                    emphasized ? '12.5pt · 700' : '12.5pt · 500',
                    'PRIMARY ACTION BUTTON',
                    (emphasized ? tt.labelLargeEmphasized : tt.labelLarge)
                        .copyWith(fontSize: 12),
                  ),
                  sampleRow(
                    'Label medium',
                    emphasized ? '11.5pt · 700' : '11.5pt · 500',
                    'NAVIGATION DESTINATION',
                    (emphasized ? tt.labelMediumEmphasized : tt.labelMedium)
                        .copyWith(fontSize: 11),
                  ),
                  sampleRow(
                    'Label small',
                    emphasized ? '10pt · 700' : '10pt · 500',
                    'TONE 40 · SURFACE CONTAINER',
                    (emphasized ? tt.labelSmallEmphasized : tt.labelSmall)
                        .copyWith(fontSize: 10),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 8,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Card(
                  radius: 20,
                  padding: const EdgeInsets.all(16),
                  color: scheme.primaryContainer,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Text(
                            'SPECIMEN',
                            style: meta.copyWith(
                              color: scheme.onPrimaryContainer.withAlpha(0.72),
                              letterSpacing: 0.9,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '30 roles · 15 + 15',
                            style: meta.copyWith(
                              color: scheme.onPrimaryContainer.withAlpha(0.72),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Aa',
                        style: tt.displayLargeEmphasized.copyWith(
                          color: scheme.onPrimaryContainer,
                          fontSize: 54,
                          letterSpacing: -1,
                        ),
                      ),
                      Text(
                        'Editorial contrast for desktop.',
                        style: tt.titleSmallEmphasized.copyWith(
                          color: scheme.onPrimaryContainer,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'M3 Expressive pairs emphasized display & label weights with crisp subpixel positioning.',
                        style: tt.bodySmall.copyWith(
                          color: scheme.onPrimaryContainer.withAlpha(0.8),
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  radius: 20,
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Icon(Icons.bolt, size: 16, color: scheme.primary),
                          const SizedBox(width: 7),
                          Text('Weight scale', style: tt.titleSmallEmphasized),
                        ],
                      ),
                      const SizedBox(height: 6),
                      weightRow('400', 'Regular — body & baseline', 400),
                      weightRow('500', 'Medium — display & emphasized body', 500),
                      weightRow('600', 'Semibold — compact headers', 600),
                      weightRow('700', 'Bold — emphasized labels & titles', 700),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  variant: CardVariant.outlined,
                  radius: 20,
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Emphasized vs Baseline',
                        style: tt.titleSmallEmphasized,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Use emphasized styles to anchor focal actions, status metrics and card titles while keeping body copy calm and scannable.',
                        style: tt.bodySmall.copyWith(fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
