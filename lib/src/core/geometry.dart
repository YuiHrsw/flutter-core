library;

import 'dart:math' as math;

class Offset {
  const Offset(this.dx, this.dy);

  static const Offset zero = Offset(0, 0);

  final double dx;
  final double dy;

  Offset operator +(Offset other) => Offset(dx + other.dx, dy + other.dy);
  Offset operator -(Offset other) => Offset(dx - other.dx, dy - other.dy);
  Offset operator *(double factor) => Offset(dx * factor, dy * factor);

  @override
  bool operator ==(Object other) =>
      other is Offset && other.dx == dx && other.dy == dy;

  @override
  int get hashCode => Object.hash(dx, dy);

  @override
  String toString() => 'Offset($dx, $dy)';
}

class Size {
  const Size(this.width, this.height);

  static const Size zero = Size(0, 0);

  final double width;
  final double height;

  Offset get center => Offset(width / 2, height / 2);

  @override
  bool operator ==(Object other) =>
      other is Size && other.width == width && other.height == height;

  @override
  int get hashCode => Object.hash(width, height);

  @override
  String toString() => 'Size($width, $height)';
}

class Rect {
  const Rect.fromLTWH(this.left, this.top, this.width, this.height);

  final double left;
  final double top;
  final double width;
  final double height;

  double get right => left + width;
  double get bottom => top + height;
  Offset get topLeft => Offset(left, top);
  Offset get center => Offset(left + width / 2, top + height / 2);

  bool contains(Offset point) =>
      point.dx >= left &&
      point.dx < right &&
      point.dy >= top &&
      point.dy < bottom;

  Rect inflate(double delta) => Rect.fromLTWH(
    left - delta,
    top - delta,
    width + delta * 2,
    height + delta * 2,
  );

  Rect intersect(Rect other) {
    final double l = math.max(left, other.left);
    final double t = math.max(top, other.top);
    final double r = math.min(right, other.right);
    final double b = math.min(bottom, other.bottom);
    if (r <= l || b <= t) return const Rect.fromLTWH(0, 0, 0, 0);
    return Rect.fromLTWH(l, t, r - l, b - t);
  }

  bool get isEmpty => width <= 0 || height <= 0;

  @override
  bool operator ==(Object other) =>
      other is Rect &&
      other.left == left &&
      other.top == top &&
      other.width == width &&
      other.height == height;

  @override
  int get hashCode => Object.hash(left, top, width, height);

  @override
  String toString() => 'Rect.fromLTWH($left, $top, $width, $height)';
}

class EdgeInsets {
  const EdgeInsets.fromLTRB(this.left, this.top, this.right, this.bottom);

  const EdgeInsets.all(double value)
    : left = value,
      top = value,
      right = value,
      bottom = value;

  const EdgeInsets.symmetric({double horizontal = 0, double vertical = 0})
    : left = horizontal,
      right = horizontal,
      top = vertical,
      bottom = vertical;

  const EdgeInsets.only({
    double left = 0,
    double top = 0,
    double right = 0,
    double bottom = 0,
  }) : left = left,
       top = top,
       right = right,
       bottom = bottom;

  static const EdgeInsets zero = EdgeInsets.fromLTRB(0, 0, 0, 0);

  final double left;
  final double top;
  final double right;
  final double bottom;

  double get horizontal => left + right;
  double get vertical => top + bottom;

  @override
  bool operator ==(Object other) =>
      other is EdgeInsets &&
      other.left == left &&
      other.top == top &&
      other.right == right &&
      other.bottom == bottom;

  @override
  int get hashCode => Object.hash(left, top, right, bottom);
}

class BoxConstraints {
  const BoxConstraints({
    this.minWidth = 0,
    this.maxWidth = double.infinity,
    this.minHeight = 0,
    this.maxHeight = double.infinity,
  });

  BoxConstraints.tight(Size size)
    : minWidth = size.width,
      maxWidth = size.width,
      minHeight = size.height,
      maxHeight = size.height;

  BoxConstraints.loose(Size size)
    : minWidth = 0,
      maxWidth = size.width,
      minHeight = 0,
      maxHeight = size.height;

  final double minWidth;
  final double maxWidth;
  final double minHeight;
  final double maxHeight;

  bool get hasBoundedWidth => maxWidth < double.infinity;
  bool get hasBoundedHeight => maxHeight < double.infinity;

  double constrainWidth(double width) =>
      width.clamp(minWidth, math.max(minWidth, maxWidth)).toDouble();

  double constrainHeight(double height) =>
      height.clamp(minHeight, math.max(minHeight, maxHeight)).toDouble();

  Size constrain(Size size) =>
      Size(constrainWidth(size.width), constrainHeight(size.height));

  BoxConstraints loosen() =>
      BoxConstraints(maxWidth: maxWidth, maxHeight: maxHeight);

  BoxConstraints tightenWidth(double width) => BoxConstraints(
    minWidth: width,
    maxWidth: width,
    minHeight: minHeight,
    maxHeight: maxHeight,
  );

  BoxConstraints tightenHeight(double height) => BoxConstraints(
    minWidth: minWidth,
    maxWidth: maxWidth,
    minHeight: height,
    maxHeight: height,
  );

  BoxConstraints deflate(EdgeInsets insets) => BoxConstraints(
    minWidth: math.max(0, minWidth - insets.horizontal),
    maxWidth: hasBoundedWidth
        ? math.max(0, maxWidth - insets.horizontal)
        : double.infinity,
    minHeight: math.max(0, minHeight - insets.vertical),
    maxHeight: hasBoundedHeight
        ? math.max(0, maxHeight - insets.vertical)
        : double.infinity,
  );

  @override
  String toString() =>
      'BoxConstraints(w: $minWidth..$maxWidth, h: $minHeight..$maxHeight)';
}

enum Alignment {
  topLeft(0, 0),
  topCenter(0, 0.5),
  topRight(0, 1),
  centerLeft(0.5, 0),
  center(0.5, 0.5),
  centerRight(0.5, 1),
  bottomLeft(1, 0),
  bottomCenter(1, 0.5),
  bottomRight(1, 1);

  const Alignment(this.verticalFactor, this.horizontalFactor);

  final double verticalFactor;
  final double horizontalFactor;

  Offset align(Size outer, Size inner) => Offset(
    (outer.width - inner.width) * horizontalFactor,
    (outer.height - inner.height) * verticalFactor,
  );
}

class Radius {
  const Radius.circular(this.x) : y = x;

  const Radius.elliptical(this.x, this.y);

  static const Radius zero = Radius.circular(0);

  final double x;
  final double y;

  @override
  bool operator ==(Object other) =>
      other is Radius && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(x, y);
}

class BorderRadius {
  const BorderRadius.all(Radius radius)
    : topLeft = radius,
      topRight = radius,
      bottomRight = radius,
      bottomLeft = radius;

  BorderRadius.circular(double radius)
    : topLeft = Radius.circular(radius),
      topRight = Radius.circular(radius),
      bottomRight = Radius.circular(radius),
      bottomLeft = Radius.circular(radius);

  const BorderRadius.only({
    this.topLeft = Radius.zero,
    this.topRight = Radius.zero,
    this.bottomRight = Radius.zero,
    this.bottomLeft = Radius.zero,
  });

  static const BorderRadius zero = BorderRadius.all(Radius.zero);

  final Radius topLeft;
  final Radius topRight;
  final Radius bottomRight;
  final Radius bottomLeft;

  @override
  bool operator ==(Object other) =>
      other is BorderRadius &&
      other.topLeft == topLeft &&
      other.topRight == topRight &&
      other.bottomRight == bottomRight &&
      other.bottomLeft == bottomLeft;

  @override
  int get hashCode => Object.hash(topLeft, topRight, bottomRight, bottomLeft);
}

enum MainAxisAlignment { start, center, end, spaceBetween }

enum CrossAxisAlignment { start, center, end, stretch }

enum MainAxisSize { min, max }

enum Axis { horizontal, vertical }
