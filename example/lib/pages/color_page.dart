part of '../main.dart';

class _ColorPage extends StatelessWidget {
  const _ColorPage({
    required this.seed,
    required this.palette,
    required this.contrast,
    required this.onSeedChanged,
    required this.onPaletteChanged,
    required this.onContrastChanged,
  });

  final Signal<int> seed;
  final Signal<M3Palette> palette;
  final Signal<double> contrast;
  final ValueChanged<Color> onSeedChanged;
  final ValueChanged<M3Palette> onPaletteChanged;
  final ValueChanged<double> onContrastChanged;

  @override
  Widget build(BuildContext context) {
    final MaterialThemeData theme = MaterialTheme.of(context);
    final M3ColorScheme scheme = theme.colorScheme;
    final int currentSeed = seed.value;
    final M3Palette selectedPalette = palette.value;
    final double contrastValue = contrast.value;
    final List<Color> ramp = scheme.tonalRamp(selectedPalette);
    final List<Color> surfaces = <Color>[
      scheme.surfaceContainerLowest,
      scheme.surfaceContainerLow,
      scheme.surfaceContainer,
      scheme.surfaceContainerHigh,
      scheme.surfaceContainerHighest,
    ];

    Widget roleSwatch(String name, Color bg, Color fg) {
      return Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        alignment: Alignment.centerLeft,
        borderRadius: BorderRadius.circular(12),
        color: bg,
        child: Text(
          name,
          softWrap: false,
          style: theme.textTheme.labelSmallEmphasized.copyWith(
            color: fg,
            fontSize: 10.5,
          ),
        ),
      );
    }

    return SingleChildScrollView(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            flex: 11,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Card(
                  radius: 20,
                  padding: const EdgeInsets.all(14),
                  color: scheme.primaryContainer,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Icon(
                            Icons.palette,
                            size: 16,
                            color: scheme.onPrimaryContainer,
                          ),
                          const SizedBox(width: 7),
                          Text(
                            _t('动态 HCT 种子色', 'Dynamic HCT seed'),
                            style: theme.textTheme.titleSmallEmphasized.copyWith(
                              color: scheme.onPrimaryContainer,
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            borderRadius: BorderRadius.circular(99),
                            color: scheme.primary,
                            child: Text(
                              _hex(currentSeed),
                              style: theme.textTheme.labelSmallEmphasized
                                  .copyWith(
                                    color: scheme.onPrimary,
                                    fontSize: 10,
                                  ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'One seed generates all 6 tonal palettes, surface containers and contrast-checked roles.',
                        style: theme.textTheme.bodySmall.copyWith(
                          color: scheme.onPrimaryContainer.withAlpha(0.8),
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: <Widget>[
                          for (final (String name, int argb) in _seedPresets)
                            Semantics(
                              role: SemanticsRole.toggleButton,
                              label: name,
                              selected: currentSeed == argb,
                              child: InteractiveRegion(
                                focusLabel: name,
                                onTap: () => onSeedChanged(Color(argb)),
                                builder: (
                                  BuildContext context,
                                  InteractiveRegionState st,
                                ) {
                                  final bool sel = currentSeed == argb;
                                  return Container(
                                    width: 34,
                                    height: 34,
                                    alignment: Alignment.center,
                                    borderRadius: BorderRadius.circular(
                                      sel ? 10 : 17,
                                    ),
                                    color: Color(argb),
                                    borderColor: sel
                                        ? scheme.onPrimaryContainer
                                        : scheme.surface.withAlpha(0.5),
                                    borderWidth: sel ? 2 : 1,
                                    child: sel
                                        ? const Icon(
                                            Icons.check,
                                            size: 16,
                                            color: Color(0xFFFFFFFF),
                                          )
                                        : null,
                                  );
                                },
                              ),
                            ),
                        ],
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
                          Text(
                            'Tonal palette · ${_paletteName(selectedPalette)}',
                            style: theme.textTheme.titleSmallEmphasized,
                          ),
                          const Spacer(),
                          Text(
                            'H${scheme.hue(selectedPalette).round()}° · SchemeTonalSpot',
                            style: theme.textTheme.labelSmall.copyWith(
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: <Widget>[
                          for (final M3Palette p in M3Palette.values)
                            FilterChip(
                              _paletteName(p),
                              selected: selectedPalette == p,
                              onSelected: (_) => onPaletteChanged(p),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: <Widget>[
                          for (int i = 0; i < m3ToneStops.length; i += 1) ...<Widget>[
                            if (i > 0) const SizedBox(width: 3),
                            Expanded(
                              child: Column(
                                children: <Widget>[
                                  Container(
                                    height: 38,
                                    color: ramp[i],
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '${m3ToneStops[i]}',
                                    style: theme.textTheme.labelSmall.copyWith(
                                      fontSize: 8.8,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: <Widget>[
                          Text(
                            'Contrast level',
                            style: theme.textTheme.bodySmall.copyWith(
                              fontSize: 12,
                              color: scheme.onSurface,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Slider(
                            value: contrastValue,
                            min: -1.0,
                            max: 1.0,
                            width: 220,
                            focusLabel: 'Contrast level',
                            onChanged: onContrastChanged,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            contrastValue >= 0
                                ? '+${contrastValue.toStringAsFixed(2)}'
                                : contrastValue.toStringAsFixed(2),
                            style: theme.textTheme.labelSmallEmphasized,
                          ),
                        ],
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
                      Text(
                        'Surface container hierarchy',
                        style: theme.textTheme.titleSmallEmphasized,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: <Widget>[
                          for (int i = 0; i < surfaces.length; i += 1) ...<Widget>[
                            if (i > 0) const SizedBox(width: 6),
                            Expanded(
                              child: Column(
                                children: <Widget>[
                                  Container(
                                    height: 30,
                                    color: surfaces[i],
                                    borderRadius: BorderRadius.circular(9),
                                    borderColor: scheme.outlineVariant.withAlpha(
                                      0.65,
                                    ),
                                    borderWidth: 1,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _surfaceNames[i],
                                    style: theme.textTheme.labelSmall.copyWith(
                                      fontSize: 9.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 9,
            child: Card(
              radius: 20,
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Text(
                        'Color roles',
                        style: theme.textTheme.titleSmallEmphasized,
                      ),
                      const Spacer(),
                      const _Badge(label: 'M3 TOKENS'),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Semantic foreground/container pairings updated live from seed and contrast.',
                    style: theme.textTheme.bodySmall.copyWith(fontSize: 11),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: roleSwatch('Primary', scheme.primary, scheme.onPrimary),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: roleSwatch(
                          'Primary container',
                          scheme.primaryContainer,
                          scheme.onPrimaryContainer,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: roleSwatch(
                          'Secondary',
                          scheme.secondary,
                          scheme.onSecondary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: roleSwatch(
                          'Secondary container',
                          scheme.secondaryContainer,
                          scheme.onSecondaryContainer,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: roleSwatch(
                          'Tertiary',
                          scheme.tertiary,
                          scheme.onTertiary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: roleSwatch(
                          'Tertiary container',
                          scheme.tertiaryContainer,
                          scheme.onTertiaryContainer,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: roleSwatch('Error', scheme.error, scheme.onError),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: roleSwatch(
                          'Error container',
                          scheme.errorContainer,
                          scheme.onErrorContainer,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: roleSwatch(
                          'Inverse surface',
                          scheme.inverseSurface,
                          scheme.inverseOnSurface,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: roleSwatch(
                          'Inverse primary',
                          scheme.inversePrimary,
                          scheme.onPrimaryContainer,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Container(
                          height: 40,
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          alignment: Alignment.centerLeft,
                          borderRadius: BorderRadius.circular(12),
                          color: scheme.surface,
                          borderColor: scheme.outline,
                          borderWidth: 1,
                          child: Text(
                            'Outline',
                            style: theme.textTheme.labelSmallEmphasized
                                .copyWith(color: scheme.onSurface),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Container(
                          height: 40,
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          alignment: Alignment.centerLeft,
                          borderRadius: BorderRadius.circular(12),
                          color: scheme.surface,
                          borderColor: scheme.outlineVariant,
                          borderWidth: 1,
                          child: Text(
                            'Outline variant',
                            style: theme.textTheme.labelSmallEmphasized
                                .copyWith(color: scheme.onSurfaceVariant),
                          ),
                        ),
                      ),
                    ],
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
