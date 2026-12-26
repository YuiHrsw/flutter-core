library;

import '../core/color.dart';
import '../core/geometry.dart';
import '../core/widget.dart';
import '../widgets/basic.dart';
import 'color_scheme.dart';
import 'theme.dart';

enum CardVariant { elevated, filled, outlined }

class Card extends StatelessWidget {
  const Card({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.variant = CardVariant.elevated,
    this.radius = 20,
    this.color,
  });

  final Widget child;
  final EdgeInsets padding;
  final CardVariant variant;
  final double radius;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final MaterialThemeData theme = MaterialTheme.of(context);
    final M3ColorScheme scheme = theme.colorScheme;
    Color fill;
    Color border = Color.transparent;
    double borderWidth = 0;
    switch (variant) {
      case CardVariant.elevated:
        fill = scheme.surfaceContainerLow;
      case CardVariant.filled:
        fill = scheme.surfaceContainerHigh;
      case CardVariant.outlined:
        fill = scheme.surface;
        border = scheme.outlineVariant;
        borderWidth = 1;
    }
    if (color != null) fill = color!;
    return Container(
      color: fill,
      borderRadius: BorderRadius.circular(radius),
      borderColor: border,
      borderWidth: borderWidth,
      padding: padding,
      child: child,
    );
  }
}
