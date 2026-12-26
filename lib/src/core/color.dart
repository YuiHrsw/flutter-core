library;

import 'dart:math' as math;

import 'geometry.dart';

class Color {
  const Color(this.value);

  static const Color transparent = Color(0x00000000);
  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF000000);

  final int value;

  double get a => ((value >> 24) & 0xFF) / 255;
  double get r => ((value >> 16) & 0xFF) / 255;
  double get g => ((value >> 8) & 0xFF) / 255;
  double get b => (value & 0xFF) / 255;

  Color withAlpha(double alpha) => Color(
    (value & 0x00FFFFFF) |
        ((alpha.clamp(0, 1) * 255).round() << 24),
  );

  Color withOpacity(double opacity) => withAlpha(opacity);

  static Color lerp(Color a, Color b, double t) {
    final f = t.clamp(0, 1);
    int channel(double x, double y) =>
        ((x + (y - x) * f).clamp(0, 1) * 255).round();
    return Color(
      (channel(a.a, b.a) << 24) |
          (channel(a.r, b.r) << 16) |
          (channel(a.g, b.g) << 8) |
          channel(a.b, b.b),
    );
  }

  static Color mix(Color a, Color b, [double t = 0.5]) => lerp(a, b, t);

  @override
  bool operator ==(Object other) => other is Color && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() =>
      'Color(0x${value.toRadixString(16).padLeft(8, '0').toUpperCase()})';
}

class BoxShadow {
  const BoxShadow({
    this.color = const Color(0x40000000),
    this.blurRadius = 12,
    this.offset = Offset.zero,
  });

  final Color color;
  final double blurRadius;
  final Offset offset;

  double get extent => blurRadius * 1.5 + math.max(offset.dx.abs(), offset.dy.abs());

  @override
  bool operator ==(Object other) =>
      other is BoxShadow &&
      other.color == color &&
      other.blurRadius == blurRadius &&
      other.offset == offset;

  @override
  int get hashCode => Object.hash(color, blurRadius, offset);
}

class Gradient {
  const Gradient({required this.from, required this.to});

  final Color from;
  final Color to;
}
