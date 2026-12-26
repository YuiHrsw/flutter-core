library;

import 'dart:math' as math;

import '../core/animation.dart';
import '../core/color.dart';
import '../core/geometry.dart';
import '../core/widget.dart';
import '../scene/glyph_atlas.dart';
import '../scene/scene.dart';
import '../widgets/text.dart' show activeDevicePixelRatio, activeGlyphAtlas;
import 'rounded_polygon.dart';
import 'theme.dart';

/// All 35 official Material 3 Expressive shapes, ordered to match the canonical
/// 5×7 shape library grid.
enum MaterialShapeType {
  // Row 1
  circle,
  square,
  slanted,
  arch,
  semiCircle,
  oval,
  pill,

  // Row 2
  triangle,
  arrow,
  fan,
  diamond,
  clamShell,
  pentagon,
  gem,

  // Row 3
  verySunny,
  sunny,
  cookie4Sided,
  cookie6Sided,
  cookie7Sided,
  cookie9Sided,
  cookie12Sided,

  // Row 4
  clover4Leaf,
  clover8Leaf,
  burst,
  softBurst,
  boom,
  softBoom,
  flower,

  // Row 5
  puffy,
  puffyDiamond,
  ghostish,
  pixelCircle,
  pixelTriangle,
  bun,
  heart,
}

double _deg(double degrees) => degrees * math.pi / 180.0;

const CornerRounding _r15 = CornerRounding(radius: 0.15);
const CornerRounding _r20 = CornerRounding(radius: 0.20);
const CornerRounding _r30 = CornerRounding(radius: 0.30);
const CornerRounding _r50 = CornerRounding(radius: 0.50);
const CornerRounding _r100 = CornerRounding(radius: 1.00);

/// Mirrors a right-half path (from top-center to bottom-center) across `x = 0.5`
/// to form a closed clockwise polygon without duplicating axis endpoints.
List<RoundedVertex> _mirrorX(List<RoundedVertex> rightHalf) {
  final List<RoundedVertex> out = List<RoundedVertex>.of(rightHalf);
  for (int i = rightHalf.length - 1; i >= 0; i -= 1) {
    final RoundedVertex v = rightHalf[i];
    if ((v.x - 0.5).abs() < 1e-4 && (i == 0 || i == rightHalf.length - 1)) {
      continue;
    }
    out.add(RoundedVertex(1.0 - v.x, v.y, v.rounding));
  }
  return out;
}

/// Mirrors a top-half path (from left-center to right-center) across `y = 0.5`.
List<RoundedVertex> _mirrorY(List<RoundedVertex> topHalf) {
  final List<RoundedVertex> out = List<RoundedVertex>.of(topHalf);
  for (int i = topHalf.length - 1; i >= 0; i -= 1) {
    final RoundedVertex v = topHalf[i];
    if ((v.y - 0.5).abs() < 1e-4 && (i == 0 || i == topHalf.length - 1)) {
      continue;
    }
    out.add(RoundedVertex(v.x, 1.0 - v.y, v.rounding));
  }
  return out;
}

/// Repeats a path `reps` times radially around `(0.5, 0.5)`.
/// When [mirroring] is true, each sector mirrors the input points across its
/// bisector (matching `MaterialShapes.kt`'s `doRepeat`).
List<RoundedVertex> _repeatRadial(
  List<RoundedVertex> points,
  int reps, {
  bool mirroring = false,
  double centerX = 0.5,
  double centerY = 0.5,
}) {
  final List<double> angles = <double>[];
  final List<double> distances = <double>[];
  for (final RoundedVertex p in points) {
    final double dx = p.x - centerX;
    final double dy = p.y - centerY;
    angles.add(math.atan2(dy, dx));
    distances.add(math.sqrt(dx * dx + dy * dy));
  }

  final List<RoundedVertex> out = <RoundedVertex>[];
  if (!mirroring) {
    final double step = (2.0 * math.pi) / reps;
    for (int rep = 0; rep < reps; rep += 1) {
      final double offset = rep * step;
      for (int i = 0; i < points.length; i += 1) {
        final double a = angles[i] + offset;
        final double d = distances[i];
        out.add(
          RoundedVertex(
            centerX + d * math.cos(a),
            centerY + d * math.sin(a),
            points[i].rounding,
          ),
        );
      }
    }
    return out;
  }

  final int actualReps = reps * 2;
  final double sectionAngle = (2.0 * math.pi) / actualReps;
  for (int rep = 0; rep < actualReps; rep += 1) {
    final bool reversed = rep.isOdd;
    for (int idx = 0; idx < points.length; idx += 1) {
      final int i = reversed ? points.length - 1 - idx : idx;
      if (reversed && (i == 0 || i == points.length - 1)) {
        // Avoid duplicating points sitting directly on the mirror axes.
        final double rel = angles[i] - angles.first;
        if (i == 0 && rel.abs() < 1e-3) continue;
        if (i == points.length - 1 && (rel.abs() - sectionAngle).abs() < 1e-3) {
          continue;
        }
      }
      final double a = reversed
          ? sectionAngle * rep + sectionAngle - angles[i] + 2.0 * angles.first
          : sectionAngle * rep + angles[i];
      final double d = distances[i];
      out.add(
        RoundedVertex(
          centerX + d * math.cos(a),
          centerY + d * math.sin(a),
          points[i].rounding,
        ),
      );
    }
  }
  return out;
}

/// Official Material 3 Expressive shape catalog backed by exact normalized
/// [RoundedPolygon] cubic Bézier geometry.
abstract final class MaterialShapes {
  static final Map<MaterialShapeType, RoundedPolygon> _cache =
      <MaterialShapeType, RoundedPolygon>{};

  static const List<MaterialShapeType> all = MaterialShapeType.values;

  static RoundedPolygon of(MaterialShapeType type) {
    return _cache.putIfAbsent(type, () => _build(type));
  }

  static RoundedPolygon get circle => of(MaterialShapeType.circle);
  static RoundedPolygon get square => of(MaterialShapeType.square);
  static RoundedPolygon get slanted => of(MaterialShapeType.slanted);
  static RoundedPolygon get arch => of(MaterialShapeType.arch);
  static RoundedPolygon get semiCircle => of(MaterialShapeType.semiCircle);
  static RoundedPolygon get oval => of(MaterialShapeType.oval);
  static RoundedPolygon get pill => of(MaterialShapeType.pill);
  static RoundedPolygon get triangle => of(MaterialShapeType.triangle);
  static RoundedPolygon get arrow => of(MaterialShapeType.arrow);
  static RoundedPolygon get fan => of(MaterialShapeType.fan);
  static RoundedPolygon get diamond => of(MaterialShapeType.diamond);
  static RoundedPolygon get clamShell => of(MaterialShapeType.clamShell);
  static RoundedPolygon get pentagon => of(MaterialShapeType.pentagon);
  static RoundedPolygon get gem => of(MaterialShapeType.gem);
  static RoundedPolygon get verySunny => of(MaterialShapeType.verySunny);
  static RoundedPolygon get sunny => of(MaterialShapeType.sunny);
  static RoundedPolygon get cookie4Sided => of(MaterialShapeType.cookie4Sided);
  static RoundedPolygon get cookie6Sided => of(MaterialShapeType.cookie6Sided);
  static RoundedPolygon get cookie7Sided => of(MaterialShapeType.cookie7Sided);
  static RoundedPolygon get cookie9Sided => of(MaterialShapeType.cookie9Sided);
  static RoundedPolygon get cookie12Sided =>
      of(MaterialShapeType.cookie12Sided);
  static RoundedPolygon get clover4Leaf => of(MaterialShapeType.clover4Leaf);
  static RoundedPolygon get clover8Leaf => of(MaterialShapeType.clover8Leaf);
  static RoundedPolygon get burst => of(MaterialShapeType.burst);
  static RoundedPolygon get softBurst => of(MaterialShapeType.softBurst);
  static RoundedPolygon get boom => of(MaterialShapeType.boom);
  static RoundedPolygon get softBoom => of(MaterialShapeType.softBoom);
  static RoundedPolygon get flower => of(MaterialShapeType.flower);
  static RoundedPolygon get puffy => of(MaterialShapeType.puffy);
  static RoundedPolygon get puffyDiamond => of(MaterialShapeType.puffyDiamond);
  static RoundedPolygon get ghostish => of(MaterialShapeType.ghostish);
  static RoundedPolygon get pixelCircle => of(MaterialShapeType.pixelCircle);
  static RoundedPolygon get pixelTriangle =>
      of(MaterialShapeType.pixelTriangle);
  static RoundedPolygon get bun => of(MaterialShapeType.bun);
  static RoundedPolygon get heart => of(MaterialShapeType.heart);

  static RoundedPolygon _build(MaterialShapeType type) {
    return switch (type) {
      MaterialShapeType.circle => RoundedPolygon.circle().normalized(),

      MaterialShapeType.square => RoundedPolygon.rectangle(
        width: 1.0,
        height: 1.0,
        rounding: _r30,
      ).normalized(),

      MaterialShapeType.slanted => RoundedPolygon.fromVertices(
        _repeatRadial(const <RoundedVertex>[
          RoundedVertex(
            0.926,
            0.970,
            CornerRounding(radius: 0.189, smoothing: 0.811),
          ),
          RoundedVertex(
            -0.021,
            0.967,
            CornerRounding(radius: 0.187, smoothing: 0.057),
          ),
        ], 2),
      ).normalized(),

      MaterialShapeType.arch => RoundedPolygon.regular(
        numVertices: 4,
        perVertexRounding: const <CornerRounding>[_r100, _r100, _r20, _r20],
      ).rotated(_deg(-135)).normalized(),

      MaterialShapeType.semiCircle => RoundedPolygon.rectangle(
        width: 1.6,
        height: 1.0,
        perVertexRounding: const <CornerRounding>[_r20, _r20, _r100, _r100],
      ).normalized(),

      MaterialShapeType.oval => RoundedPolygon.circle()
          .scaled(1.0, 0.64)
          .rotated(_deg(-45))
          .normalized(),

      MaterialShapeType.pill => RoundedPolygon.rectangle(
        width: 1.24,
        height: 1.0,
        rounding: _r50,
      ).rotated(_deg(-45)).normalized(),

      MaterialShapeType.triangle => RoundedPolygon.regular(
        numVertices: 3,
        rounding: _r20,
      ).rotated(_deg(-90)).normalized(),

      MaterialShapeType.arrow => RoundedPolygon.fromVertices(
        const <RoundedVertex>[
          RoundedVertex(0.500, 0.892, CornerRounding(radius: 0.313)),
          RoundedVertex(-0.216, 1.050, CornerRounding(radius: 0.207)),
          RoundedVertex(0.499, -0.160, CornerRounding(radius: 0.215, smoothing: 1.0)),
          RoundedVertex(1.225, 1.060, CornerRounding(radius: 0.211)),
        ],
      ).normalized(),

      MaterialShapeType.fan => RoundedPolygon.fromVertices(
        const <RoundedVertex>[
          RoundedVertex(1.004, 1.000, CornerRounding(radius: 0.148, smoothing: 0.417)),
          RoundedVertex(0.000, 1.000, CornerRounding(radius: 0.151)),
          RoundedVertex(0.000, -0.003, CornerRounding(radius: 0.148)),
          RoundedVertex(0.978, 0.020, CornerRounding(radius: 0.803)),
        ],
      ).normalized(),

      MaterialShapeType.diamond => RoundedPolygon.fromVertices(
        const <RoundedVertex>[
          RoundedVertex(0.500, 0.000, CornerRounding(radius: 0.14, smoothing: 0.3)),
          RoundedVertex(0.910, 0.500, CornerRounding(radius: 0.15)),
          RoundedVertex(0.500, 1.000, CornerRounding(radius: 0.14, smoothing: 0.3)),
          RoundedVertex(0.090, 0.500, CornerRounding(radius: 0.15)),
        ],
      ).normalized(),

      MaterialShapeType.clamShell => RoundedPolygon.fromVertices(
        const <RoundedVertex>[
          RoundedVertex(0.171, 0.159, CornerRounding(radius: 0.159)),
          RoundedVertex(0.829, 0.159, CornerRounding(radius: 0.159)),
          RoundedVertex(1.000, 0.500, CornerRounding(radius: 0.159)),
          RoundedVertex(0.829, 0.841, CornerRounding(radius: 0.159)),
          RoundedVertex(0.171, 0.841, CornerRounding(radius: 0.159)),
          RoundedVertex(0.000, 0.500, CornerRounding(radius: 0.159)),
        ],
      ).normalized(),

      MaterialShapeType.pentagon => RoundedPolygon.regular(
        numVertices: 5,
        rounding: _r30,
      ).rotated(_deg(-90)).normalized(),

      MaterialShapeType.gem => RoundedPolygon.fromVertices(
        _mirrorX(const <RoundedVertex>[
          RoundedVertex(0.500, -0.023, CornerRounding(radius: 0.241, smoothing: 0.778)),
          RoundedVertex(0.927, 0.258, CornerRounding(radius: 0.228)),
          RoundedVertex(1.005, 0.792, CornerRounding(radius: 0.208)),
          RoundedVertex(0.500, 1.023, CornerRounding(radius: 0.241, smoothing: 0.778)),
        ]),
      ).normalized(),

      MaterialShapeType.verySunny => RoundedPolygon.star(
        numVerticesPerRadius: 8,
        innerRadius: 0.65,
        rounding: _r15,
      ).normalized(),

      MaterialShapeType.sunny => RoundedPolygon.star(
        numVerticesPerRadius: 8,
        innerRadius: 0.80,
        rounding: _r15,
      ).normalized(),

      MaterialShapeType.cookie4Sided => RoundedPolygon.fromVertices(
        _repeatRadial(
          const <RoundedVertex>[
            RoundedVertex(1.237, 1.236, CornerRounding(radius: 0.258)),
            RoundedVertex(0.500, 0.918, CornerRounding(radius: 0.233)),
          ],
          4,
        ),
      ).normalized(),

      MaterialShapeType.cookie6Sided => RoundedPolygon.star(
        numVerticesPerRadius: 6,
        innerRadius: 0.75,
        rounding: _r50,
      ).rotated(_deg(-90)).normalized(),

      MaterialShapeType.cookie7Sided => RoundedPolygon.star(
        numVerticesPerRadius: 7,
        innerRadius: 0.75,
        rounding: _r50,
      ).rotated(_deg(-90)).normalized(),

      MaterialShapeType.cookie9Sided => RoundedPolygon.star(
        numVerticesPerRadius: 9,
        innerRadius: 0.80,
        rounding: _r50,
      ).rotated(_deg(-90)).normalized(),

      MaterialShapeType.cookie12Sided => RoundedPolygon.star(
        numVerticesPerRadius: 12,
        innerRadius: 0.80,
        rounding: _r50,
      ).rotated(_deg(-90)).normalized(),

      MaterialShapeType.clover4Leaf => RoundedPolygon.fromVertices(
        _repeatRadial(
          const <RoundedVertex>[
            RoundedVertex(0.500, 0.074),
            RoundedVertex(0.725, -0.099, CornerRounding(radius: 0.476)),
          ],
          4,
          mirroring: true,
        ),
      ).normalized(),

      MaterialShapeType.clover8Leaf => RoundedPolygon.fromVertices(
        _repeatRadial(
          const <RoundedVertex>[
            RoundedVertex(0.500, 0.036),
            RoundedVertex(0.758, -0.101, CornerRounding(radius: 0.209)),
          ],
          8,
          mirroring: false,
        ),
      ).normalized(),

      MaterialShapeType.burst => RoundedPolygon.star(
        numVerticesPerRadius: 12,
        innerRadius: 0.73,
      ).normalized(),

      MaterialShapeType.softBurst => RoundedPolygon.star(
        numVerticesPerRadius: 10,
        innerRadius: 0.69,
        rounding: const CornerRounding(radius: 0.16),
        innerRounding: const CornerRounding(radius: 0.05),
      ).rotated(_deg(-90)).normalized(),

      MaterialShapeType.boom => RoundedPolygon.star(
        numVerticesPerRadius: 15,
        innerRadius: 0.44,
      ).rotated(_deg(-90)).normalized(),

      MaterialShapeType.softBoom => _buildSoftBoom(),

      MaterialShapeType.flower => RoundedPolygon.star(
        numVerticesPerRadius: 8,
        innerRadius: 0.588,
        rounding: const CornerRounding(radius: 0.14),
        innerRounding: CornerRounding.unrounded,
      ).normalized(),

      MaterialShapeType.puffy => RoundedPolygon.fromVertices(
        _mirrorX(const <RoundedVertex>[
          RoundedVertex(0.500, 0.053),
          RoundedVertex(0.545, -0.040, CornerRounding(radius: 0.405)),
          RoundedVertex(0.670, -0.035, CornerRounding(radius: 0.426)),
          RoundedVertex(0.717, 0.066, CornerRounding(radius: 0.574)),
          RoundedVertex(0.722, 0.128),
          RoundedVertex(0.777, 0.002, CornerRounding(radius: 0.360)),
          RoundedVertex(0.914, 0.149, CornerRounding(radius: 0.660)),
          RoundedVertex(0.926, 0.289, CornerRounding(radius: 0.660)),
          RoundedVertex(0.881, 0.346),
          RoundedVertex(0.940, 0.344, CornerRounding(radius: 0.126)),
          RoundedVertex(1.003, 0.437, CornerRounding(radius: 0.255)),
          RoundedVertex(1.003, 0.563, CornerRounding(radius: 0.255)),
          RoundedVertex(0.940, 0.656, CornerRounding(radius: 0.126)),
          RoundedVertex(0.881, 0.654),
          RoundedVertex(0.926, 0.711, CornerRounding(radius: 0.660)),
          RoundedVertex(0.914, 0.851, CornerRounding(radius: 0.660)),
          RoundedVertex(0.777, 0.998, CornerRounding(radius: 0.360)),
          RoundedVertex(0.722, 0.872),
          RoundedVertex(0.717, 0.934, CornerRounding(radius: 0.574)),
          RoundedVertex(0.670, 1.035, CornerRounding(radius: 0.426)),
          RoundedVertex(0.545, 1.040, CornerRounding(radius: 0.405)),
          RoundedVertex(0.500, 0.947),
        ]),
      ).scaled(1.0, 0.742).normalized(),

      MaterialShapeType.puffyDiamond => RoundedPolygon.fromVertices(
        _repeatRadial(
          const <RoundedVertex>[
            RoundedVertex(0.870, 0.130, CornerRounding(radius: 0.146)),
            RoundedVertex(0.818, 0.357),
            RoundedVertex(1.000, 0.332, CornerRounding(radius: 0.853)),
          ],
          4,
          mirroring: true,
        ),
      ).normalized(),

      MaterialShapeType.ghostish => RoundedPolygon.fromVertices(
        _mirrorX(const <RoundedVertex>[
          RoundedVertex(0.500, 0.000, _r100),
          RoundedVertex(1.000, 0.000, _r100),
          RoundedVertex(1.000, 1.140, CornerRounding(radius: 0.254, smoothing: 0.106)),
          RoundedVertex(0.575, 0.906, CornerRounding(radius: 0.253)),
        ]),
      ).normalized(),

      MaterialShapeType.pixelCircle => RoundedPolygon.fromVertices(
        _mirrorX(const <RoundedVertex>[
          RoundedVertex(0.500, 0.000),
          RoundedVertex(0.704, 0.000),
          RoundedVertex(0.704, 0.065),
          RoundedVertex(0.843, 0.065),
          RoundedVertex(0.843, 0.148),
          RoundedVertex(0.926, 0.148),
          RoundedVertex(0.926, 0.296),
          RoundedVertex(1.000, 0.296),
          RoundedVertex(1.000, 0.704),
          RoundedVertex(0.926, 0.704),
          RoundedVertex(0.926, 0.852),
          RoundedVertex(0.843, 0.852),
          RoundedVertex(0.843, 0.935),
          RoundedVertex(0.704, 0.935),
          RoundedVertex(0.704, 1.000),
          RoundedVertex(0.500, 1.000),
        ]),
      ).normalized(),

      MaterialShapeType.pixelTriangle => RoundedPolygon.fromVertices(
        _mirrorY(const <RoundedVertex>[
          RoundedVertex(0.110, 0.500),
          RoundedVertex(0.113, 0.000),
          RoundedVertex(0.287, 0.000),
          RoundedVertex(0.287, 0.087),
          RoundedVertex(0.421, 0.087),
          RoundedVertex(0.421, 0.170),
          RoundedVertex(0.560, 0.170),
          RoundedVertex(0.560, 0.265),
          RoundedVertex(0.674, 0.265),
          RoundedVertex(0.675, 0.344),
          RoundedVertex(0.789, 0.344),
          RoundedVertex(0.789, 0.439),
          RoundedVertex(0.888, 0.439),
          RoundedVertex(0.888, 0.500),
        ]),
      ).normalized(),

      MaterialShapeType.bun => RoundedPolygon.fromVertices(
        _mirrorX(const <RoundedVertex>[
          RoundedVertex(0.500, 0.000),
          RoundedVertex(0.968, 0.000, _r100),
          RoundedVertex(0.992, 0.369, _r100),
          RoundedVertex(0.853, 0.482, _r100),
          RoundedVertex(0.796, 0.500),
          RoundedVertex(0.853, 0.518, _r100),
          RoundedVertex(0.992, 0.631, _r100),
          RoundedVertex(0.968, 1.000, _r100),
          RoundedVertex(0.500, 1.000),
        ]),
      ).normalized(),

      MaterialShapeType.heart => RoundedPolygon.fromVertices(
        _mirrorX(const <RoundedVertex>[
          RoundedVertex(0.500, 0.268, CornerRounding(radius: 0.016)),
          RoundedVertex(0.792, -0.066, CornerRounding(radius: 0.958)),
          RoundedVertex(1.064, 0.276, _r100),
          RoundedVertex(0.501, 0.946, CornerRounding(radius: 0.16)),
        ]),
      ).normalized(),
    };
  }

  static RoundedPolygon _buildSoftBoom() {
    const int petals = 16;
    const double innerRadius = 0.33;
    const double halfTipWidth = 0.038;
    const CornerRounding tipRounding = CornerRounding(radius: 0.08);
    final List<RoundedVertex> verts = <RoundedVertex>[];
    for (int k = 0; k < petals; k += 1) {
      final double angle = (2.0 * math.pi * k) / petals;
      final double cosA = math.cos(angle);
      final double sinA = math.sin(angle);
      final double valleyAngle = angle - math.pi * 0.5 - math.pi / petals;
      verts.add(
        RoundedVertex(
          0.5 + innerRadius * math.cos(valleyAngle),
          0.5 + innerRadius * math.sin(valleyAngle),
        ),
      );
      for (final double dx in const <double>[-halfTipWidth, halfTipWidth]) {
        const double dy = -0.5;
        verts.add(
          RoundedVertex(
            0.5 + dx * cosA - dy * sinA,
            0.5 + dx * sinA + dy * cosA,
            tipRounding,
          ),
        );
      }
    }
    return RoundedPolygon.fromVertices(verts).normalized();
  }
}

class MaterialShapeSpec {
  const MaterialShapeSpec({
    required this.shape,
    this.widthFactor = 1,
    this.heightFactor = 1,
  });

  final MaterialShapeType shape;
  final double widthFactor;
  final double heightFactor;
}

const List<MaterialShapeSpec> materialShapeLibrary = <MaterialShapeSpec>[
  MaterialShapeSpec(shape: MaterialShapeType.circle),
  MaterialShapeSpec(shape: MaterialShapeType.square),
  MaterialShapeSpec(shape: MaterialShapeType.slanted),
  MaterialShapeSpec(shape: MaterialShapeType.arch),
  MaterialShapeSpec(shape: MaterialShapeType.semiCircle),
  MaterialShapeSpec(shape: MaterialShapeType.oval),
  MaterialShapeSpec(shape: MaterialShapeType.pill),
  MaterialShapeSpec(shape: MaterialShapeType.triangle),
  MaterialShapeSpec(shape: MaterialShapeType.arrow),
  MaterialShapeSpec(shape: MaterialShapeType.fan),
  MaterialShapeSpec(shape: MaterialShapeType.diamond),
  MaterialShapeSpec(shape: MaterialShapeType.clamShell),
  MaterialShapeSpec(shape: MaterialShapeType.pentagon),
  MaterialShapeSpec(shape: MaterialShapeType.gem),
  MaterialShapeSpec(shape: MaterialShapeType.verySunny),
  MaterialShapeSpec(shape: MaterialShapeType.sunny),
  MaterialShapeSpec(shape: MaterialShapeType.cookie4Sided),
  MaterialShapeSpec(shape: MaterialShapeType.cookie6Sided),
  MaterialShapeSpec(shape: MaterialShapeType.cookie7Sided),
  MaterialShapeSpec(shape: MaterialShapeType.cookie9Sided),
  MaterialShapeSpec(shape: MaterialShapeType.cookie12Sided),
  MaterialShapeSpec(shape: MaterialShapeType.clover4Leaf),
  MaterialShapeSpec(shape: MaterialShapeType.clover8Leaf),
  MaterialShapeSpec(shape: MaterialShapeType.burst),
  MaterialShapeSpec(shape: MaterialShapeType.softBurst),
  MaterialShapeSpec(shape: MaterialShapeType.boom),
  MaterialShapeSpec(shape: MaterialShapeType.softBoom),
  MaterialShapeSpec(shape: MaterialShapeType.flower),
  MaterialShapeSpec(shape: MaterialShapeType.puffy),
  MaterialShapeSpec(shape: MaterialShapeType.puffyDiamond),
  MaterialShapeSpec(shape: MaterialShapeType.ghostish),
  MaterialShapeSpec(shape: MaterialShapeType.pixelCircle),
  MaterialShapeSpec(shape: MaterialShapeType.pixelTriangle),
  MaterialShapeSpec(shape: MaterialShapeType.bun),
  MaterialShapeSpec(shape: MaterialShapeType.heart),
];

/// Renders any Material 3 Expressive [MaterialShapeType] or custom
/// [RoundedPolygon] via analytic anti-aliased coverage rasterization cached in
/// [GlyphAtlas].
class MaterialShape extends Widget {
  const MaterialShape({
    super.key,
    this.size = 32,
    this.width,
    this.height,
    required this.color,
    this.shape,
    this.polygon,
    this.cacheKey,
  });

  const MaterialShape.preset(
    MaterialShapeType this.shape, {
    super.key,
    this.size = 32,
    this.width,
    this.height,
    required this.color,
  }) : polygon = null,
       cacheKey = null;

  final double size;
  final double? width;
  final double? height;
  final Color color;
  final MaterialShapeType? shape;
  final RoundedPolygon? polygon;
  final Object? cacheKey;

  @override
  Node createNode() => _MaterialShapeNode(this);
}

class _MaterialShapeNode extends Node {
  _MaterialShapeNode(MaterialShape widget) : super(widget);

  MaterialShape get _widget => widget as MaterialShape;

  @override
  void layout(BoxConstraints constraints) {
    size = constraints.constrain(
      Size(_widget.width ?? _widget.size, _widget.height ?? _widget.size),
    );
  }

  @override
  void paint(SceneBuilder scene, Offset origin, ClipInfo clip) {
    final MaterialShape w = _widget;
    final RoundedPolygon? poly =
        w.polygon ?? (w.shape != null ? MaterialShapes.of(w.shape!) : null);
    if (poly == null) return;
    final GlyphAtlas? atlas = activeGlyphAtlas;
    if (atlas == null || size.width <= 0 || size.height <= 0) return;
    final double dpr = activeDevicePixelRatio;
    final int drawW = math.max(1, (size.width * dpr).round());
    final int drawH = math.max(1, (size.height * dpr).round());
    const int pad = 1;
    final int pixelW = drawW + pad * 2;
    final int pixelH = drawH + pad * 2;
    final Object key = w.cacheKey != null
        ? ('m3k', w.cacheKey!, drawW, drawH)
        : w.shape != null
        ? ('m3shape', w.shape!, drawW, drawH)
        : ('m3poly', identityHashCode(poly), drawW, drawH);
    final GlyphPlacement placement = atlas.resolveMask(
      key,
      pixelW,
      pixelH,
      dpr,
      () => poly.rasterize(pixelW, pixelH, padding: pad.toDouble()),
    );
    if (placement.isEmpty) return;
    final double padLogical = pad / dpr;
    scene.addSprite(
      rect: Rect.fromLTWH(
        origin.dx - padLogical,
        origin.dy - padLogical,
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

/// Automatically morphs smoothly between [MaterialShapeType] values using
/// [ShapeMorph] and the active [MotionScheme]'s spatial spring.
class AnimatedMaterialShape extends StatefulWidget {
  const AnimatedMaterialShape({
    super.key,
    required this.shape,
    required this.color,
    this.size = 72,
    this.rotationTurns = 0.0,
  });

  final MaterialShapeType shape;
  final Color color;
  final double size;
  final double rotationTurns;

  @override
  State<AnimatedMaterialShape> createState() => _AnimatedMaterialShapeState();
}

class _AnimatedMaterialShapeState extends State<AnimatedMaterialShape> {
  final AnimationController _morphProgress = AnimationController(initialValue: 1);
  late MaterialShapeType _fromShape = widget.shape;
  late MaterialShapeType _toShape = widget.shape;
  ShapeMorph? _morph;

  @override
  void didUpdateWidget(covariant AnimatedMaterialShape oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.shape != widget.shape) {
      final RoundedPolygon current = _currentPolygon();
      _fromShape = _toShape;
      _toShape = widget.shape;
      _morph = ShapeMorph(current, MaterialShapes.of(_toShape));
      _morphProgress.jumpTo(0.0);
      final MotionScheme scheme =
          MaterialTheme.maybeOf(context)?.motionScheme ??
          MotionScheme.expressive;
      _morphProgress.animateWithSpring(1.0, spring: scheme.defaultSpatial);
    }
  }

  RoundedPolygon _currentPolygon() {
    final ShapeMorph? morph = _morph;
    if (morph == null || _morphProgress.value >= 0.999) {
      return MaterialShapes.of(_toShape);
    }
    return morph.toPolygon(_morphProgress.value);
  }

  @override
  void dispose() {
    _morphProgress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double p = _morphProgress.progress.value;
    if (_morph == null || (p - 1.0).abs() < 0.002 && !_morphProgress.isAnimating) {
      return MaterialShape.preset(
        _toShape,
        size: widget.size,
        color: widget.color,
      );
    }
    final int step = (p * 48).round();
    final double quantized = step / 48.0;
    final RoundedPolygon poly = _morph!.toPolygon(
      quantized,
      rotationRadians: widget.rotationTurns * math.pi * 2.0 * quantized,
    );
    return MaterialShape(
      polygon: poly,
      size: widget.size,
      color: widget.color,
      cacheKey: ('am', _fromShape.index, _toShape.index, step),
    );
  }
}

MaterialShape materialShapeFromSpec(
  MaterialShapeSpec spec, {
  Key? key,
  double size = 32,
  required Color color,
}) {
  return MaterialShape.preset(
    spec.shape,
    key: key,
    size: size,
    width: size * spec.widthFactor,
    height: size * spec.heightFactor,
    color: color,
  );
}
