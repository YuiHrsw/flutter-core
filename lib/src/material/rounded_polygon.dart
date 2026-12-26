library;

import 'dart:math' as math;
import 'dart:typed_data';

const double _distanceEpsilon = 1e-4;
const double _angleEpsilon = 1e-6;

double _hypot(double x, double y) => math.sqrt(x * x + y * y);

/// Rounding parameters for a polygon corner, matching Material 3's
/// `RoundedPolygon` / `CornerRounding` geometry model.
class CornerRounding {
  const CornerRounding({this.radius = 0, this.smoothing = 0});

  static const CornerRounding unrounded = CornerRounding();

  final double radius;
  final double smoothing;
}

/// A 2D cubic Bézier curve segment defined by two anchors and two controls.
class Cubic {
  const Cubic(
    this.anchor0X,
    this.anchor0Y,
    this.control0X,
    this.control0Y,
    this.control1X,
    this.control1Y,
    this.anchor1X,
    this.anchor1Y,
  );

  factory Cubic.straightLine(double x0, double y0, double x1, double y1) {
    return Cubic(
      x0,
      y0,
      x0 + (x1 - x0) / 3.0,
      y0 + (y1 - y0) / 3.0,
      x0 + (x1 - x0) * (2.0 / 3.0),
      y0 + (y1 - y0) * (2.0 / 3.0),
      x1,
      y1,
    );
  }

  /// Creates a cubic Bézier approximating a circular arc centered at
  /// `(centerX, centerY)` from `(x0, y0)` to `(x1, y1)`.
  factory Cubic.circularArc(
    double centerX,
    double centerY,
    double x0,
    double y0,
    double x1,
    double y1,
  ) {
    final double p0x = x0 - centerX;
    final double p0y = y0 - centerY;
    final double p1x = x1 - centerX;
    final double p1y = y1 - centerY;
    final double d0 = _hypot(p0x, p0y);
    final double d1 = _hypot(p1x, p1y);
    if (d0 < _distanceEpsilon || d1 < _distanceEpsilon) {
      return Cubic.straightLine(x0, y0, x1, y1);
    }
    final double p0dx = p0x / d0;
    final double p0dy = p0y / d0;
    final double p1dx = p1x / d1;
    final double p1dy = p1y / d1;
    // Rotate 90 degrees clockwise in Y-down coordinates: (x, y) -> (-y, x).
    final double r0x = -p0dy;
    final double r0y = p0dx;
    final double r1x = -p1dy;
    final double r1y = p1dx;
    final bool clockwise = (r0x * p1x + r0y * p1y) >= 0;
    final double cosa = (p0dx * p1dx + p0dy * p1dy).clamp(-1.0, 1.0);
    if (cosa > 0.999) {
      return Cubic.straightLine(x0, y0, x1, y1);
    }
    final double oneMinusCos = 1.0 - cosa;
    final double k =
        d0 *
        (4.0 / 3.0) *
        (math.sqrt(2.0 * oneMinusCos) -
            math.sqrt(math.max(0.0, 1.0 - cosa * cosa))) /
        oneMinusCos *
        (clockwise ? 1.0 : -1.0);
    return Cubic(
      x0,
      y0,
      x0 + r0x * k,
      y0 + r0y * k,
      x1 - r1x * k,
      y1 - r1y * k,
      x1,
      y1,
    );
  }

  final double anchor0X;
  final double anchor0Y;
  final double control0X;
  final double control0Y;
  final double control1X;
  final double control1Y;
  final double anchor1X;
  final double anchor1Y;

  Cubic reversed() => Cubic(
    anchor1X,
    anchor1Y,
    control1X,
    control1Y,
    control0X,
    control0Y,
    anchor0X,
    anchor0Y,
  );

  Cubic transformed(double Function(double x, double y) tx, double Function(double x, double y) ty) {
    return Cubic(
      tx(anchor0X, anchor0Y),
      ty(anchor0X, anchor0Y),
      tx(control0X, control0Y),
      ty(control0X, control0Y),
      tx(control1X, control1Y),
      ty(control1X, control1Y),
      tx(anchor1X, anchor1Y),
      ty(anchor1X, anchor1Y),
    );
  }

  double _evalX(double t) {
    final double u = 1.0 - t;
    return u * u * u * anchor0X +
        3.0 * u * u * t * control0X +
        3.0 * u * t * t * control1X +
        t * t * t * anchor1X;
  }

  double _evalY(double t) {
    final double u = 1.0 - t;
    return u * u * u * anchor0Y +
        3.0 * u * u * t * control0Y +
        3.0 * u * t * t * control1Y +
        t * t * t * anchor1Y;
  }

  double evalX(double t) => _evalX(t);
  double evalY(double t) => _evalY(t);

  /// Splits this cubic at parameter `t` ∈ (0, 1) via De Casteljau's algorithm.
  (Cubic, Cubic) split(double t) {
    final double u = 1.0 - t;
    final double p01x = u * anchor0X + t * control0X;
    final double p01y = u * anchor0Y + t * control0Y;
    final double p12x = u * control0X + t * control1X;
    final double p12y = u * control0Y + t * control1Y;
    final double p23x = u * control1X + t * anchor1X;
    final double p23y = u * control1Y + t * anchor1Y;
    final double p012x = u * p01x + t * p12x;
    final double p012y = u * p01y + t * p12y;
    final double p123x = u * p12x + t * p23x;
    final double p123y = u * p12y + t * p23y;
    final double midX = u * p012x + t * p123x;
    final double midY = u * p012y + t * p123y;
    return (
      Cubic(anchor0X, anchor0Y, p01x, p01y, p012x, p012y, midX, midY),
      Cubic(midX, midY, p123x, p123y, p23x, p23y, anchor1X, anchor1Y),
    );
  }

  /// Approximates arc length using 8-segment chord summation.
  double approximateLength() {
    double sum = 0.0;
    double px = anchor0X;
    double py = anchor0Y;
    for (int i = 1; i <= 8; i += 1) {
      final double t = i / 8.0;
      final double nx = _evalX(t);
      final double ny = _evalY(t);
      sum += _hypot(nx - px, ny - py);
      px = nx;
      py = ny;
    }
    return sum;
  }

  static Cubic lerp(Cubic a, Cubic b, double t) => Cubic(
    a.anchor0X + (b.anchor0X - a.anchor0X) * t,
    a.anchor0Y + (b.anchor0Y - a.anchor0Y) * t,
    a.control0X + (b.control0X - a.control0X) * t,
    a.control0Y + (b.control0Y - a.control0Y) * t,
    a.control1X + (b.control1X - a.control1X) * t,
    a.control1Y + (b.control1Y - a.control1Y) * t,
    a.anchor1X + (b.anchor1X - a.anchor1X) * t,
    a.anchor1Y + (b.anchor1Y - a.anchor1Y) * t,
  );

  /// Exact axis-aligned bounding box of this cubic: `[minX, minY, maxX, maxY]`.
  void expandBounds(List<double> bounds) {
    _includePoint(bounds, anchor0X, anchor0Y);
    _includePoint(bounds, anchor1X, anchor1Y);
    _includeExtrema(
      anchor0X,
      control0X,
      control1X,
      anchor1X,
      (double t) => _includePoint(bounds, _evalX(t), _evalY(t)),
    );
    _includeExtrema(
      anchor0Y,
      control0Y,
      control1Y,
      anchor1Y,
      (double t) => _includePoint(bounds, _evalX(t), _evalY(t)),
    );
  }

  static void _includePoint(List<double> b, double x, double y) {
    if (x < b[0]) b[0] = x;
    if (y < b[1]) b[1] = y;
    if (x > b[2]) b[2] = x;
    if (y > b[3]) b[3] = y;
  }

  static void _includeExtrema(
    double p0,
    double p1,
    double p2,
    double p3,
    void Function(double t) visit,
  ) {
    // Derivative: 3 * (a*t^2 + 2*b*t + c) = 0
    final double a = -p0 + 3.0 * p1 - 3.0 * p2 + p3;
    final double b = 2.0 * (p0 - 2.0 * p1 + p2);
    final double c = p1 - p0;
    if (a.abs() < 1e-9) {
      if (b.abs() > 1e-9) {
        final double t = -c / b;
        if (t > 0.0 && t < 1.0) visit(t);
      }
      return;
    }
    final double disc = b * b - 4.0 * a * c;
    if (disc < 0) return;
    final double sqrtDisc = math.sqrt(disc);
    final double t0 = (-b + sqrtDisc) / (2.0 * a);
    final double t1 = (-b - sqrtDisc) / (2.0 * a);
    if (t0 > 0.0 && t0 < 1.0) visit(t0);
    if (t1 > 0.0 && t1 < 1.0) visit(t1);
  }
}

/// Vertex with optional individual [CornerRounding].
class RoundedVertex {
  const RoundedVertex(
    this.x,
    this.y, [
    this.rounding = CornerRounding.unrounded,
  ]);

  final double x;
  final double y;
  final CornerRounding rounding;
}

class _RoundedCorner {
  _RoundedCorner(
    this.p0x,
    this.p0y,
    this.p1x,
    this.p1y,
    this.p2x,
    this.p2y,
    this.rounding,
  ) {
    final double v01x = p0x - p1x;
    final double v01y = p0y - p1y;
    final double v21x = p2x - p1x;
    final double v21y = p2y - p1y;
    final double d01 = _hypot(v01x, v01y);
    final double d21 = _hypot(v21x, v21y);
    if (d01 > _distanceEpsilon && d21 > _distanceEpsilon) {
      d1x = v01x / d01;
      d1y = v01y / d01;
      d2x = v21x / d21;
      d2y = v21y / d21;
      cornerRadius = rounding.radius;
      smoothing = rounding.smoothing;
      cosAngle = (d1x * d2x + d1y * d2y).clamp(-1.0, 1.0);
      sinAngle = math.sqrt(math.max(0.0, 1.0 - cosAngle * cosAngle));
      expectedRoundCut = sinAngle > 1e-3
          ? cornerRadius * (cosAngle + 1.0) / sinAngle
          : 0.0;
    } else {
      d1x = 0;
      d1y = 0;
      d2x = 0;
      d2y = 0;
      cornerRadius = 0;
      smoothing = 0;
      cosAngle = 0;
      sinAngle = 0;
      expectedRoundCut = 0;
    }
  }

  final double p0x;
  final double p0y;
  final double p1x;
  final double p1y;
  final double p2x;
  final double p2y;
  final CornerRounding rounding;

  late final double d1x;
  late final double d1y;
  late final double d2x;
  late final double d2y;
  late final double cornerRadius;
  late final double smoothing;
  late final double cosAngle;
  late final double sinAngle;
  late final double expectedRoundCut;

  double get expectedCut => (1.0 + smoothing) * expectedRoundCut;

  List<Cubic> getCubics(double allowedCut0, double allowedCut1) {
    final double allowedCut = math.min(allowedCut0, allowedCut1);
    if (expectedRoundCut < _distanceEpsilon ||
        allowedCut < _distanceEpsilon ||
        cornerRadius < _distanceEpsilon) {
      return <Cubic>[Cubic.straightLine(p1x, p1y, p1x, p1y)];
    }

    final double actualRoundCut = math.min(allowedCut, expectedRoundCut);
    final double actualSmoothing0 = _actualSmoothing(allowedCut0);
    final double actualSmoothing1 = _actualSmoothing(allowedCut1);
    final double actualR = cornerRadius * actualRoundCut / expectedRoundCut;
    final double centerDistance = math.sqrt(
      actualR * actualR + actualRoundCut * actualRoundCut,
    );
    final double bisectorX = d1x + d2x;
    final double bisectorY = d1y + d2y;
    final double bisectorLen = _hypot(bisectorX, bisectorY);
    if (bisectorLen < _distanceEpsilon) {
      return <Cubic>[Cubic.straightLine(p1x, p1y, p1x, p1y)];
    }
    final double centerX = p1x + (bisectorX / bisectorLen) * centerDistance;
    final double centerY = p1y + (bisectorY / bisectorLen) * centerDistance;

    final double ci0x = p1x + d1x * actualRoundCut;
    final double ci0y = p1y + d1y * actualRoundCut;
    final double ci2x = p1x + d2x * actualRoundCut;
    final double ci2y = p1y + d2y * actualRoundCut;

    final Cubic? flanking0 = actualSmoothing0 > _angleEpsilon
        ? _computeFlankingCurve(
            actualRoundCut,
            actualSmoothing0,
            p1x,
            p1y,
            p0x,
            p0y,
            ci0x,
            ci0y,
            ci2x,
            ci2y,
            centerX,
            centerY,
            actualR,
          )
        : null;
    final Cubic? flanking2 = actualSmoothing1 > _angleEpsilon
        ? _computeFlankingCurve(
            actualRoundCut,
            actualSmoothing1,
            p1x,
            p1y,
            p2x,
            p2y,
            ci2x,
            ci2y,
            ci0x,
            ci0y,
            centerX,
            centerY,
            actualR,
          ).reversed()
        : null;

    final double arcStartX = flanking0?.anchor1X ?? ci0x;
    final double arcStartY = flanking0?.anchor1Y ?? ci0y;
    final double arcEndX = flanking2?.anchor0X ?? ci2x;
    final double arcEndY = flanking2?.anchor0Y ?? ci2y;

    final Cubic arc = Cubic.circularArc(
      centerX,
      centerY,
      arcStartX,
      arcStartY,
      arcEndX,
      arcEndY,
    );
    return <Cubic>[
      if (flanking0 != null) flanking0,
      arc,
      if (flanking2 != null) flanking2,
    ];
  }

  double _actualSmoothing(double allowedCut) {
    if (allowedCut > expectedCut) return smoothing;
    if (allowedCut > expectedRoundCut) {
      final double denom = expectedCut - expectedRoundCut;
      return denom > _distanceEpsilon
          ? smoothing * (allowedCut - expectedRoundCut) / denom
          : 0.0;
    }
    return 0.0;
  }

  static Cubic _computeFlankingCurve(
    double actualRoundCut,
    double actualSmoothing,
    double cornerX,
    double cornerY,
    double sideStartX,
    double sideStartY,
    double ci0x,
    double ci0y,
    double ci2x,
    double ci2y,
    double centerX,
    double centerY,
    double actualR,
  ) {
    final double dx = sideStartX - cornerX;
    final double dy = sideStartY - cornerY;
    final double len = _hypot(dx, dy);
    final double dirX = dx / len;
    final double dirY = dy / len;

    final double curveStartX = cornerX + dirX * actualRoundCut * (1.0 + actualSmoothing);
    final double curveStartY = cornerY + dirY * actualRoundCut * (1.0 + actualSmoothing);

    final double midX = (ci0x + ci2x) * 0.5;
    final double midY = (ci0y + ci2y) * 0.5;
    final double px = ci0x + (midX - ci0x) * actualSmoothing;
    final double py = ci0y + (midY - ci0y) * actualSmoothing;
    final double pToCenterLen = _hypot(px - centerX, py - centerY);
    final double curveEndX = centerX + (px - centerX) / pToCenterLen * actualR;
    final double curveEndY = centerY + (py - centerY) / pToCenterLen * actualR;

    final double tangX = -(curveEndY - centerY);
    final double tangY = curveEndX - centerX;

    final (double, double)? hit = _lineIntersection(
      sideStartX,
      sideStartY,
      dirX,
      dirY,
      curveEndX,
      curveEndY,
      tangX,
      tangY,
    );
    final double anchorEndX = hit?.$1 ?? ci0x;
    final double anchorEndY = hit?.$2 ?? ci0y;
    final double anchorStartX = (curveStartX + anchorEndX * 2.0) / 3.0;
    final double anchorStartY = (curveStartY + anchorEndY * 2.0) / 3.0;
    return Cubic(
      curveStartX,
      curveStartY,
      anchorStartX,
      anchorStartY,
      anchorEndX,
      anchorEndY,
      curveEndX,
      curveEndY,
    );
  }

  static (double, double)? _lineIntersection(
    double p0x,
    double p0y,
    double d0x,
    double d0y,
    double p1x,
    double p1y,
    double d1x,
    double d1y,
  ) {
    // Rotate d1 by 90 deg: (-d1y, d1x)
    final double r1x = -d1y;
    final double r1y = d1x;
    final double denom = d0x * r1x + d0y * r1y;
    if (denom.abs() < _angleEpsilon) return null;
    final double num = (p1x - p0x) * r1x + (p1y - p0y) * r1y;
    if (denom.abs() < num.abs() * _angleEpsilon) return null;
    final double k = num / denom;
    return (p0x + d0x * k, p0y + d0y * k);
  }
}

/// A closed 2D shape represented by a loop of cubic Bézier segments,
/// faithfully implementing Material 3's `RoundedPolygon` geometry.
class RoundedPolygon {
  const RoundedPolygon.fromCubics(this.cubics);

  factory RoundedPolygon.fromVertices(
    List<RoundedVertex> vertices, {
    CornerRounding defaultRounding = CornerRounding.unrounded,
  }) {
    final int n = vertices.length;
    assert(n >= 3, 'A polygon requires at least 3 vertices.');
    final List<_RoundedCorner> corners = <_RoundedCorner>[];
    for (int i = 0; i < n; i += 1) {
      final RoundedVertex prev = vertices[(i + n - 1) % n];
      final RoundedVertex curr = vertices[i];
      final RoundedVertex next = vertices[(i + 1) % n];
      final CornerRounding r = curr.rounding.radius > 0
          ? curr.rounding
          : defaultRounding;
      corners.add(
        _RoundedCorner(prev.x, prev.y, curr.x, curr.y, next.x, next.y, r),
      );
    }

    // Compute cut ratios for every edge (i -> i+1).
    final List<(double, double)> cutAdjusts = List<(double, double)>.generate(
      n,
      (int i) {
        final _RoundedCorner c0 = corners[i];
        final _RoundedCorner c1 = corners[(i + 1) % n];
        final double expectedRoundCut =
            c0.expectedRoundCut + c1.expectedRoundCut;
        final double expectedCut = c0.expectedCut + c1.expectedCut;
        final double sideSize = _hypot(
          vertices[i].x - vertices[(i + 1) % n].x,
          vertices[i].y - vertices[(i + 1) % n].y,
        );
        if (expectedRoundCut > sideSize && expectedRoundCut > _distanceEpsilon) {
          return (sideSize / expectedRoundCut, 0.0);
        }
        if (expectedCut > sideSize &&
            (expectedCut - expectedRoundCut) > _distanceEpsilon) {
          return (
            1.0,
            (sideSize - expectedRoundCut) / (expectedCut - expectedRoundCut),
          );
        }
        return (1.0, 1.0);
      },
      growable: false,
    );

    final List<List<Cubic>> cornerCubics = <List<Cubic>>[];
    for (int i = 0; i < n; i += 1) {
      final _RoundedCorner c = corners[i];
      final (double r0, double s0) = cutAdjusts[(i + n - 1) % n];
      final (double r1, double s1) = cutAdjusts[i];
      final double allowed0 =
          c.expectedRoundCut * r0 + (c.expectedCut - c.expectedRoundCut) * s0;
      final double allowed1 =
          c.expectedRoundCut * r1 + (c.expectedCut - c.expectedRoundCut) * s1;
      cornerCubics.add(c.getCubics(allowed0, allowed1));
    }

    final List<Cubic> out = <Cubic>[];
    for (int i = 0; i < n; i += 1) {
      final List<Cubic> curr = cornerCubics[i];
      final List<Cubic> next = cornerCubics[(i + 1) % n];
      for (final Cubic cubic in curr) {
        if (_hypot(
              cubic.anchor1X - cubic.anchor0X,
              cubic.anchor1Y - cubic.anchor0Y,
            ) >
            _distanceEpsilon) {
          out.add(cubic);
        }
      }
      final Cubic last = curr.last;
      final Cubic firstNext = next.first;
      if (_hypot(
            firstNext.anchor0X - last.anchor1X,
            firstNext.anchor0Y - last.anchor1Y,
          ) >
          _distanceEpsilon) {
        out.add(
          Cubic.straightLine(
            last.anchor1X,
            last.anchor1Y,
            firstNext.anchor0X,
            firstNext.anchor0Y,
          ),
        );
      }
    }
    return RoundedPolygon.fromCubics(List<Cubic>.unmodifiable(out));
  }

  /// Regular convex polygon centered at `(centerX, centerY)`.
  factory RoundedPolygon.regular({
    required int numVertices,
    double radius = 1.0,
    double centerX = 0.0,
    double centerY = 0.0,
    CornerRounding rounding = CornerRounding.unrounded,
    List<CornerRounding>? perVertexRounding,
  }) {
    final List<RoundedVertex> verts = <RoundedVertex>[];
    for (int i = 0; i < numVertices; i += 1) {
      final double angle = (2.0 * math.pi * i) / numVertices;
      verts.add(
        RoundedVertex(
          centerX + radius * math.cos(angle),
          centerY + radius * math.sin(angle),
          perVertexRounding != null ? perVertexRounding[i] : rounding,
        ),
      );
    }
    return RoundedPolygon.fromVertices(verts);
  }

  /// Smooth circle constructed as an exact 4-arc circular loop (or N-gon circle).
  factory RoundedPolygon.circle({
    double radius = 1.0,
    double centerX = 0.0,
    double centerY = 0.0,
  }) {
    return RoundedPolygon.fromCubics(<Cubic>[
      Cubic.circularArc(
        centerX,
        centerY,
        centerX + radius,
        centerY,
        centerX,
        centerY + radius,
      ),
      Cubic.circularArc(
        centerX,
        centerY,
        centerX,
        centerY + radius,
        centerX - radius,
        centerY,
      ),
      Cubic.circularArc(
        centerX,
        centerY,
        centerX - radius,
        centerY,
        centerX,
        centerY - radius,
      ),
      Cubic.circularArc(
        centerX,
        centerY,
        centerX,
        centerY - radius,
        centerX + radius,
        centerY,
      ),
    ]);
  }

  /// Axis-aligned rectangle centered at `(centerX, centerY)`.
  ///
  /// Vertices are ordered clockwise starting from bottom-right `(hw, hh)`,
  /// matching `androidx.graphics.shapes.RoundedPolygon.rectangle`.
  factory RoundedPolygon.rectangle({
    double width = 2.0,
    double height = 2.0,
    CornerRounding rounding = CornerRounding.unrounded,
    List<CornerRounding>? perVertexRounding,
    double centerX = 0.0,
    double centerY = 0.0,
  }) {
    final double hw = width / 2.0;
    final double hh = height / 2.0;
    final List<RoundedVertex> verts = <RoundedVertex>[
      RoundedVertex(
        centerX + hw,
        centerY + hh,
        perVertexRounding != null ? perVertexRounding[0] : rounding,
      ),
      RoundedVertex(
        centerX - hw,
        centerY + hh,
        perVertexRounding != null ? perVertexRounding[1] : rounding,
      ),
      RoundedVertex(
        centerX - hw,
        centerY - hh,
        perVertexRounding != null ? perVertexRounding[2] : rounding,
      ),
      RoundedVertex(
        centerX + hw,
        centerY - hh,
        perVertexRounding != null ? perVertexRounding[3] : rounding,
      ),
    ];
    return RoundedPolygon.fromVertices(verts);
  }

  /// Star polygon with alternating outer and inner vertices.
  factory RoundedPolygon.star({
    required int numVerticesPerRadius,
    double radius = 1.0,
    double innerRadius = 0.5,
    CornerRounding rounding = CornerRounding.unrounded,
    CornerRounding? innerRounding,
    List<CornerRounding>? perVertexRounding,
    double centerX = 0.0,
    double centerY = 0.0,
  }) {
    final CornerRounding innerR = innerRounding ?? rounding;
    final List<RoundedVertex> verts = <RoundedVertex>[];
    final int total = numVerticesPerRadius * 2;
    for (int i = 0; i < total; i += 1) {
      final double angle = (math.pi * i) / numVerticesPerRadius;
      final bool outer = i.isEven;
      final double r = outer ? radius : innerRadius;
      final CornerRounding cr = perVertexRounding != null
          ? perVertexRounding[i]
          : (outer ? rounding : innerR);
      verts.add(
        RoundedVertex(
          centerX + r * math.cos(angle),
          centerY + r * math.sin(angle),
          cr,
        ),
      );
    }
    return RoundedPolygon.fromVertices(verts);
  }

  final List<Cubic> cubics;

  /// Axis-aligned bounding box `[minX, minY, maxX, maxY]`.
  List<double> calculateBounds() {
    final List<double> b = <double>[
      double.infinity,
      double.infinity,
      double.negativeInfinity,
      double.negativeInfinity,
    ];
    for (final Cubic c in cubics) {
      c.expandBounds(b);
    }
    return b;
  }

  RoundedPolygon transformed(
    double Function(double x, double y) tx,
    double Function(double x, double y) ty,
  ) {
    return RoundedPolygon.fromCubics(
      List<Cubic>.unmodifiable(
        cubics.map((Cubic c) => c.transformed(tx, ty)),
      ),
    );
  }

  RoundedPolygon rotated(double radians, {double cx = 0.0, double cy = 0.0}) {
    final double cosA = math.cos(radians);
    final double sinA = math.sin(radians);
    return transformed(
      (double x, double y) => cx + (x - cx) * cosA - (y - cy) * sinA,
      (double x, double y) => cy + (x - cx) * sinA + (y - cy) * cosA,
    );
  }

  RoundedPolygon scaled(
    double sx,
    double sy, {
    double cx = 0.0,
    double cy = 0.0,
  }) {
    return transformed(
      (double x, double y) => cx + (x - cx) * sx,
      (double x, double y) => cy + (y - cy) * sy,
    );
  }

  /// Normalizes the polygon to fit inside `[0, 1] × [0, 1]` while preserving
  /// its aspect ratio and centering the shorter axis.
  RoundedPolygon normalized() {
    final List<double> b = calculateBounds();
    final double width = b[2] - b[0];
    final double height = b[3] - b[1];
    final double side = math.max(width, height);
    if (side < _distanceEpsilon) return this;
    final double offsetX = (side - width) * 0.5 - b[0];
    final double offsetY = (side - height) * 0.5 - b[1];
    return transformed(
      (double x, double y) => (x + offsetX) / side,
      (double x, double y) => (y + offsetY) / side,
    );
  }

  /// Rasterizes this normalized `[0, 1] × [0, 1]` polygon into an 8-bit
  /// anti-aliased alpha coverage mask of size `width × height` using exact
  /// analytic trapezoidal scanline coverage.
  ///
  /// The shape is mapped into `[padding .. width - padding] × [padding .. height - padding]`.
  Uint8List rasterize(int width, int height, {double padding = 1.0}) {
    final double drawW = math.max(1.0, width - padding * 2.0);
    final double drawH = math.max(1.0, height - padding * 2.0);
    final List<double> edges = <double>[];
    final int count = cubics.length;
    for (int i = 0; i < count; i += 1) {
      final Cubic c = cubics[i];
      _flattenCubic(
        padding + c.anchor0X * drawW,
        padding + c.anchor0Y * drawH,
        padding + c.control0X * drawW,
        padding + c.control0Y * drawH,
        padding + c.control1X * drawW,
        padding + c.control1Y * drawH,
        padding + c.anchor1X * drawW,
        padding + c.anchor1Y * drawH,
        edges,
        0,
      );
      // Guarantee an airtight closed contour between consecutive cubics so
      // scanline winding can never leak across a floating-point gap.
      final Cubic next = cubics[(i + 1) % count];
      final double x1 = padding + c.anchor1X * drawW;
      final double y1 = padding + c.anchor1Y * drawH;
      final double nx0 = padding + next.anchor0X * drawW;
      final double ny0 = padding + next.anchor0Y * drawH;
      if ((ny0 - y1).abs() > 1e-7) {
        edges
          ..add(x1)
          ..add(y1)
          ..add(nx0)
          ..add(ny0);
      }
    }

    final Float64List area = Float64List(width * height);
    final Float64List cover = Float64List((width + 1) * height);

    for (int i = 0; i < edges.length; i += 4) {
      _rasterizeSegment(
        edges[i],
        edges[i + 1],
        edges[i + 2],
        edges[i + 3],
        width,
        height,
        area,
        cover,
      );
    }

    final Uint8List pixels = Uint8List(width * height);
    for (int y = 0; y < height; y += 1) {
      double acc = 0.0;
      final int areaRow = y * width;
      final int coverRow = y * (width + 1);
      for (int x = 0; x < width; x += 1) {
        acc += cover[coverRow + x];
        final double val = (acc + area[areaRow + x]).abs();
        final int alpha = val >= 1.0
            ? 255
            : val <= 0.0
            ? 0
            : (val * 255.0 + 0.5).toInt();
        pixels[areaRow + x] = alpha;
      }
    }
    return pixels;
  }

  static void _flattenCubic(
    double x0,
    double y0,
    double x1,
    double y1,
    double x2,
    double y2,
    double x3,
    double y3,
    List<double> out,
    int depth,
  ) {
    // Wang's flatness metric: max distance of controls from chord <= 0.12 px.
    final double ux = 3.0 * x1 - 2.0 * x0 - x3;
    final double uy = 3.0 * y1 - 2.0 * y0 - y3;
    final double vx = 3.0 * x2 - 2.0 * x3 - x0;
    final double vy = 3.0 * y2 - 2.0 * y3 - y0;
    final double errSq = math.max(ux * ux + uy * uy, vx * vx + vy * vy);
    // 16 * tol^2 where tol = 0.1 px => 0.16
    if (errSq <= 0.16 || depth >= 10) {
      if ((y3 - y0).abs() > 1e-7) {
        out
          ..add(x0)
          ..add(y0)
          ..add(x3)
          ..add(y3);
      }
      return;
    }
    final double x01 = (x0 + x1) * 0.5;
    final double y01 = (y0 + y1) * 0.5;
    final double x12 = (x1 + x2) * 0.5;
    final double y12 = (y1 + y2) * 0.5;
    final double x23 = (x2 + x3) * 0.5;
    final double y23 = (y2 + y3) * 0.5;
    final double x012 = (x01 + x12) * 0.5;
    final double y012 = (y01 + y12) * 0.5;
    final double x123 = (x12 + x23) * 0.5;
    final double y123 = (y12 + y23) * 0.5;
    final double xm = (x012 + x123) * 0.5;
    final double ym = (y012 + y123) * 0.5;
    _flattenCubic(x0, y0, x01, y01, x012, y012, xm, ym, out, depth + 1);
    _flattenCubic(xm, ym, x123, y123, x23, y23, x3, y3, out, depth + 1);
  }

  static void _rasterizeSegment(
    double x0,
    double y0,
    double x1,
    double y1,
    int width,
    int height,
    Float64List area,
    Float64List cover,
  ) {
    final double dyTotal = y1 - y0;
    if (dyTotal.abs() < 1e-9) return;
    double dir = 1.0;
    if (y0 > y1) {
      final double tx = x0;
      x0 = x1;
      x1 = tx;
      final double ty = y0;
      y0 = y1;
      y1 = ty;
      dir = -1.0;
    }
    if (y1 <= 0.0 || y0 >= height) return;

    final double invDy = 1.0 / (y1 - y0);
    final double dxPerY = (x1 - x0) * invDy;

    if (y0 < 0.0) {
      x0 += (0.0 - y0) * dxPerY;
      y0 = 0.0;
    }
    if (y1 > height) {
      x1 -= (y1 - height) * dxPerY;
      y1 = height.toDouble();
    }

    int row = y0.floor();
    if (row < 0) row = 0;

    double curY = y0;
    double curX = x0;
    while (curY < y1 && row < height) {
      final double nextY = math.min(y1, (row + 1).toDouble());
      final double segDy = nextY - curY;
      final double nextX = nextY >= y1 ? x1 : curX + dxPerY * segDy;
      if (segDy > 0.0) {
        _rasterizeRowPiece(
          row,
          curX,
          curY,
          nextX,
          nextY,
          dir,
          width,
          area,
          cover,
        );
      }
      curY = nextY;
      curX = nextX;
      row += 1;
    }
  }

  static void _rasterizeRowPiece(
    int row,
    double x0,
    double y0,
    double x1,
    double y1,
    double dir,
    int width,
    Float64List area,
    Float64List cover,
  ) {
    final double signedDy = (y1 - y0) * dir;
    final int areaRow = row * width;
    final int coverRow = row * (width + 1);

    // Entire piece left of viewport: contributes full winding to column 0.
    if (x0 <= 0.0 && x1 <= 0.0) {
      cover[coverRow] += signedDy;
      return;
    }
    // Entire piece right of viewport: contributes nothing inside viewport.
    if (x0 >= width && x1 >= width) return;

    // Order left-to-right along X while preserving signedDy sign.
    double lx = x0;
    double ly = y0;
    double rx = x1;
    double ry = y1;
    if (lx > rx) {
      final double tx = lx;
      lx = rx;
      rx = tx;
      final double ty = ly;
      ly = ry;
      ry = ty;
    }

    final double spanX = rx - lx;
    if (spanX < 1e-9) {
      final int col = lx.floor();
      if (col < 0) {
        cover[coverRow] += signedDy;
      } else if (col < width) {
        final double fracRight = 1.0 - (lx - col);
        area[areaRow + col] += signedDy * fracRight;
        cover[coverRow + col + 1] += signedDy;
      }
      return;
    }

    final double dyPerX = (ry - ly) / spanX;

    // Part to the left of x = 0.
    if (lx < 0.0) {
      final double crossY = ly + (0.0 - lx) * dyPerX;
      final double leftDy = (crossY - ly).abs() * dir;
      cover[coverRow] += leftDy;
      lx = 0.0;
      ly = crossY;
    }
    if (rx > width) {
      final double crossY = ly + (width - lx) * dyPerX;
      rx = width.toDouble();
      ry = crossY;
    }

    int col = lx.floor();
    if (col < 0) col = 0;
    double cx = lx;
    double cy = ly;
    while (cx < rx && col < width) {
      final double nx = math.min(rx, (col + 1).toDouble());
      final double ny = nx >= rx ? ry : cy + (nx - cx) * dyPerX;
      final double cellDy = (ny - cy).abs() * dir;
      final double avgLocalX = (cx + nx) * 0.5 - col;
      area[areaRow + col] += cellDy * (1.0 - avgLocalX);
      cover[coverRow + col + 1] += cellDy;
      cx = nx;
      cy = ny;
      col += 1;
    }
  }
}

/// Smoothly morphs between any two normalized [RoundedPolygon] instances by
/// aligning both loops by perimeter progress starting from 12 o'clock and
/// subdividing both into matching cubic pairs.
class ShapeMorph {
  factory ShapeMorph(RoundedPolygon start, RoundedPolygon end) {
    final List<Cubic> a = _canonicalizeLoop(start.cubics);
    final List<Cubic> b = _canonicalizeLoop(end.cubics);
    final List<double> aCum = _cumulativeFractions(a);
    final List<double> bCum = _cumulativeFractions(b);

    // Collect merged breakpoints from both loops so every corner/arc feature
    // of both start and end is preserved exactly.
    final List<double> rawCuts = <double>[0.0, ...aCum, ...bCum, 1.0]..sort();
    final List<double> cuts = <double>[0.0];
    for (final double v in rawCuts) {
      if (v - cuts.last > 1e-4 && v < 1.0 - 1e-4) {
        cuts.add(v);
      }
    }
    cuts.add(1.0);

    final List<Cubic> matchedA = _sliceLoop(a, aCum, cuts);
    final List<Cubic> matchedB = _sliceLoop(b, bCum, cuts);
    return ShapeMorph._(matchedA, matchedB);
  }

  ShapeMorph._(this._start, this._end);

  final List<Cubic> _start;
  final List<Cubic> _end;

  /// Evaluates the morphed polygon at [progress] (typically `0.0..1.0`, also
  /// handles natural spring overshoot gracefully).
  RoundedPolygon toPolygon(double progress, {double rotationRadians = 0.0}) {
    final List<Cubic> out = List<Cubic>.generate(
      _start.length,
      (int i) => Cubic.lerp(_start[i], _end[i], progress),
      growable: false,
    );
    final RoundedPolygon poly = RoundedPolygon.fromCubics(out);
    if (rotationRadians.abs() < 1e-6) return poly;
    return poly.rotated(rotationRadians, cx: 0.5, cy: 0.5);
  }

  /// Ensures consistent clockwise orientation (positive signed area in Y-down)
  /// and rotates the loop start to the segment closest to 12 o'clock `(0.5, 0)`.
  static List<Cubic> _canonicalizeLoop(List<Cubic> input) {
    List<Cubic> loop = input
        .where((Cubic c) => c.approximateLength() > 1e-5)
        .toList(growable: false);
    if (loop.isEmpty) return input;

    // Signed area via shoelace on sampled anchors/midpoints.
    double area2 = 0.0;
    for (final Cubic c in loop) {
      final double mx = c.evalX(0.5);
      final double my = c.evalY(0.5);
      area2 += (c.anchor0X * my - mx * c.anchor0Y) +
          (mx * c.anchor1Y - c.anchor1X * my);
    }
    if (area2 < 0) {
      loop = loop.reversed.map((Cubic c) => c.reversed()).toList(growable: false);
    }

    // Rotate starting index to the anchor closest to angle -pi/2 (12 o'clock).
    int bestIdx = 0;
    double bestDiff = double.infinity;
    for (int i = 0; i < loop.length; i += 1) {
      final double ang = math.atan2(loop[i].anchor0Y - 0.5, loop[i].anchor0X - 0.5);
      double diff = (ang + math.pi * 0.5).abs();
      if (diff > math.pi) diff = 2.0 * math.pi - diff;
      if (diff < bestDiff) {
        bestDiff = diff;
        bestIdx = i;
      }
    }
    if (bestIdx == 0) return loop;
    return <Cubic>[...loop.sublist(bestIdx), ...loop.sublist(0, bestIdx)];
  }

  static List<double> _cumulativeFractions(List<Cubic> loop) {
    final List<double> lens = loop.map((Cubic c) => c.approximateLength()).toList();
    double total = 0.0;
    for (final double l in lens) {
      total += l;
    }
    if (total <= 1e-6) {
      return List<double>.generate(loop.length, (int i) => (i + 1) / loop.length);
    }
    final List<double> cum = <double>[];
    double acc = 0.0;
    for (final double l in lens) {
      acc += l;
      cum.add((acc / total).clamp(0.0, 1.0));
    }
    cum[cum.length - 1] = 1.0;
    return cum;
  }

  static List<Cubic> _sliceLoop(
    List<Cubic> loop,
    List<double> cum,
    List<double> cuts,
  ) {
    final List<Cubic> out = <Cubic>[];
    int segIdx = 0;
    double segStart = 0.0;
    for (int c = 0; c < cuts.length - 1; c += 1) {
      final double f0 = cuts[c];
      final double f1 = cuts[c + 1];
      final double fMid = (f0 + f1) * 0.5;
      while (segIdx < loop.length - 1 && cum[segIdx] < fMid) {
        segStart = cum[segIdx];
        segIdx += 1;
      }
      final double segEnd = cum[segIdx];
      final double span = math.max(1e-6, segEnd - segStart);
      final double local0 = ((f0 - segStart) / span).clamp(0.0, 1.0);
      final double local1 = ((f1 - segStart) / span).clamp(local0, 1.0);
      Cubic piece = loop[segIdx];
      if (local0 > 1e-5) {
        piece = piece.split(local0).$2;
      }
      final double rem = 1.0 - local0;
      if (local1 < 1.0 - 1e-5 && rem > 1e-5) {
        final double rel = ((local1 - local0) / rem).clamp(0.0, 1.0);
        piece = piece.split(rel).$1;
      }
      out.add(piece);
    }
    // Enforce exact C0 endpoint continuity around the entire closed loop.
    if (out.length >= 2) {
      for (int i = 0; i < out.length; i += 1) {
        final Cubic cur = out[i];
        final Cubic next = out[(i + 1) % out.length];
        out[i] = Cubic(
          cur.anchor0X,
          cur.anchor0Y,
          cur.control0X,
          cur.control0Y,
          cur.control1X,
          cur.control1Y,
          next.anchor0X,
          next.anchor0Y,
        );
      }
    }
    return out;
  }
}

/// Rasterizes an anti-aliased round-capped stroke along a sequence of 2D points
/// `[x0, y0, x1, y1, ...]` in pixel coordinates into an 8-bit alpha mask.
///
/// Used by Material 3 Expressive wavy linear/circular progress indicators and
/// custom stroked graphics without requiring platform-specific shader code.
Uint8List rasterizePolylineStroke(
  List<double> points, {
  required int width,
  required int height,
  required double strokeWidth,
}) {
  final Uint8List pixels = Uint8List(width * height);
  if (points.length < 4 || width <= 0 || height <= 0) return pixels;
  final double halfW = strokeWidth * 0.5;
  final double boundExpand = halfW + 1.5;

  // Store minimum signed distance to the polyline per pixel.
  final Float32List minDist = Float32List(width * height);
  minDist.fillRange(0, minDist.length, 1e6);

  for (int i = 0; i < points.length - 2; i += 2) {
    final double ax = points[i];
    final double ay = points[i + 1];
    final double bx = points[i + 2];
    final double by = points[i + 3];
    final double abx = bx - ax;
    final double aby = by - ay;
    final double abLenSq = abx * abx + aby * aby;

    final int minX = math.max(0, (math.min(ax, bx) - boundExpand).floor());
    final int maxX = math.min(width - 1, (math.max(ax, bx) + boundExpand).ceil());
    final int minY = math.max(0, (math.min(ay, by) - boundExpand).floor());
    final int maxY = math.min(height - 1, (math.max(ay, by) + boundExpand).ceil());

    for (int py = minY; py <= maxY; py += 1) {
      final double y = py + 0.5;
      final int row = py * width;
      for (int px = minX; px <= maxX; px += 1) {
        final double x = px + 0.5;
        double t = 0.0;
        if (abLenSq > 1e-6) {
          t = (((x - ax) * abx + (y - ay) * aby) / abLenSq).clamp(0.0, 1.0);
        }
        final double dx = x - (ax + abx * t);
        final double dy = y - (ay + aby * t);
        final double d = math.sqrt(dx * dx + dy * dy);
        if (d < minDist[row + px]) {
          minDist[row + px] = d;
        }
      }
    }
  }

  for (int i = 0; i < pixels.length; i += 1) {
    final double sdf = minDist[i] - halfW;
    final double cov = (0.5 - sdf).clamp(0.0, 1.0);
    if (cov > 0) {
      pixels[i] = (cov * 255.0 + 0.5).toInt();
    }
  }
  return pixels;
}

