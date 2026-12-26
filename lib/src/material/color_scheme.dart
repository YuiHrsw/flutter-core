library;

import 'package:material_color_utilities/material_color_utilities.dart';

import '../core/color.dart';

const List<int> m3ToneStops = <int>[
  0,
  10,
  20,
  30,
  40,
  50,
  60,
  70,
  80,
  90,
  100,
];

enum M3Palette { primary, secondary, tertiary, neutral, neutralVariant, error }

class M3ColorScheme {
  const M3ColorScheme._({
    required this.seedColor,
    required this.isDark,
    required this.primary,
    required this.onPrimary,
    required this.primaryContainer,
    required this.onPrimaryContainer,
    required this.secondary,
    required this.onSecondary,
    required this.secondaryContainer,
    required this.onSecondaryContainer,
    required this.tertiary,
    required this.onTertiary,
    required this.tertiaryContainer,
    required this.onTertiaryContainer,
    required this.error,
    required this.onError,
    required this.errorContainer,
    required this.onErrorContainer,
    required this.surface,
    required this.onSurface,
    required this.surfaceDim,
    required this.surfaceBright,
    required this.surfaceContainerLowest,
    required this.surfaceContainerLow,
    required this.surfaceContainer,
    required this.surfaceContainerHigh,
    required this.surfaceContainerHighest,
    required this.onSurfaceVariant,
    required this.outline,
    required this.outlineVariant,
    required this.inverseSurface,
    required this.inverseOnSurface,
    required this.inversePrimary,
    required this.shadow,
    required this.scrim,
    required this.surfaceTint,
    required Map<M3Palette, List<Color>> ramps,
    required Map<M3Palette, double> hues,
  }) : _ramps = ramps,
       _hues = hues;

  factory M3ColorScheme.fromSeed({
    required Color seedColor,
    required bool dark,
    double contrastLevel = 0.0,
  }) {
    final int opaqueSeed = 0xFF000000 | (seedColor.value & 0x00FFFFFF);
    final Hct hct = Hct.fromInt(opaqueSeed);
    final DynamicScheme scheme = SchemeTonalSpot(
      sourceColorHct: hct,
      isDark: dark,
      contrastLevel: contrastLevel,
    );
    Color color(int value) => Color(value);
    List<Color> ramp(TonalPalette palette) => List<Color>.unmodifiable(
      <Color>[for (final int tone in m3ToneStops) Color(palette.get(tone))],
    );
    final Map<M3Palette, TonalPalette> palettes =
        <M3Palette, TonalPalette>{
          M3Palette.primary: scheme.primaryPalette,
          M3Palette.secondary: scheme.secondaryPalette,
          M3Palette.tertiary: scheme.tertiaryPalette,
          M3Palette.neutral: scheme.neutralPalette,
          M3Palette.neutralVariant: scheme.neutralVariantPalette,
          M3Palette.error: scheme.errorPalette,
        };
    return M3ColorScheme._(
      seedColor: Color(opaqueSeed),
      isDark: dark,
      primary: color(scheme.primary),
      onPrimary: color(scheme.onPrimary),
      primaryContainer: color(scheme.primaryContainer),
      onPrimaryContainer: color(scheme.onPrimaryContainer),
      secondary: color(scheme.secondary),
      onSecondary: color(scheme.onSecondary),
      secondaryContainer: color(scheme.secondaryContainer),
      onSecondaryContainer: color(scheme.onSecondaryContainer),
      tertiary: color(scheme.tertiary),
      onTertiary: color(scheme.onTertiary),
      tertiaryContainer: color(scheme.tertiaryContainer),
      onTertiaryContainer: color(scheme.onTertiaryContainer),
      error: color(scheme.error),
      onError: color(scheme.onError),
      errorContainer: color(scheme.errorContainer),
      onErrorContainer: color(scheme.onErrorContainer),
      surface: color(scheme.surface),
      onSurface: color(scheme.onSurface),
      surfaceDim: color(scheme.surfaceDim),
      surfaceBright: color(scheme.surfaceBright),
      surfaceContainerLowest: color(scheme.surfaceContainerLowest),
      surfaceContainerLow: color(scheme.surfaceContainerLow),
      surfaceContainer: color(scheme.surfaceContainer),
      surfaceContainerHigh: color(scheme.surfaceContainerHigh),
      surfaceContainerHighest: color(scheme.surfaceContainerHighest),
      onSurfaceVariant: color(scheme.onSurfaceVariant),
      outline: color(scheme.outline),
      outlineVariant: color(scheme.outlineVariant),
      inverseSurface: color(scheme.inverseSurface),
      inverseOnSurface: color(scheme.inverseOnSurface),
      inversePrimary: color(scheme.inversePrimary),
      shadow: color(scheme.shadow),
      scrim: color(scheme.scrim),
      surfaceTint: color(scheme.surfaceTint),
      ramps: <M3Palette, List<Color>>{
        for (final MapEntry<M3Palette, TonalPalette> entry in palettes.entries)
          entry.key: ramp(entry.value),
      },
      hues: <M3Palette, double>{
        for (final MapEntry<M3Palette, TonalPalette> entry in palettes.entries)
          entry.key: entry.value.hue,
      },
    );
  }

  final Color seedColor;
  final bool isDark;
  final Color primary;
  final Color onPrimary;
  final Color primaryContainer;
  final Color onPrimaryContainer;
  final Color secondary;
  final Color onSecondary;
  final Color secondaryContainer;
  final Color onSecondaryContainer;
  final Color tertiary;
  final Color onTertiary;
  final Color tertiaryContainer;
  final Color onTertiaryContainer;
  final Color error;
  final Color onError;
  final Color errorContainer;
  final Color onErrorContainer;
  final Color surface;
  final Color onSurface;
  final Color surfaceDim;
  final Color surfaceBright;
  final Color surfaceContainerLowest;
  final Color surfaceContainerLow;
  final Color surfaceContainer;
  final Color surfaceContainerHigh;
  final Color surfaceContainerHighest;
  final Color onSurfaceVariant;
  final Color outline;
  final Color outlineVariant;
  final Color inverseSurface;
  final Color inverseOnSurface;
  final Color inversePrimary;
  final Color shadow;
  final Color scrim;
  final Color surfaceTint;
  final Map<M3Palette, List<Color>> _ramps;
  final Map<M3Palette, double> _hues;

  List<Color> tonalRamp(M3Palette palette) => _ramps[palette]!;

  double hue(M3Palette palette) => _hues[palette]!;
}
