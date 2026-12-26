library;

import '../core/color.dart';
import '../core/geometry.dart';
import '../core/widget.dart';
import '../scene/glyph_atlas.dart';
import '../scene/scene.dart';
import 'text.dart';

class IconData {
  const IconData(this.codePoint);

  final int codePoint;
}

abstract final class Icons {
  static const IconData layers = IconData(0xe53b);
  static const IconData palette = IconData(0xe40a);
  static const IconData tune = IconData(0xe429);
  static const IconData window = IconData(0xe069);
  static const IconData sparkles = IconData(0xe65f);
  static const IconData sun = IconData(0xe518);
  static const IconData moon = IconData(0xe51c);
  static const IconData check = IconData(0xe668);
  static const IconData plus = IconData(0xe145);
  static const IconData refresh = IconData(0xe5d5);
  static const IconData arrowRight = IconData(0xe5c8);
  static const IconData grid = IconData(0xe9b0);
  static const IconData bolt = IconData(0xea0b);
  static const IconData info = IconData(0xe88e);
  static const IconData chevronRight = IconData(0xe5cc);
  static const IconData circle = IconData(0xef4a);
  static const IconData dashboard = IconData(0xe871);
  static const IconData textFields = IconData(0xe262);
  static const IconData viewQuilt = IconData(0xe8f1);
  static const IconData arrowBack = IconData(0xe5c4);
  static const IconData alarm = IconData(0xe855);
  static const IconData wifi = IconData(0xe63e);
  static const IconData email = IconData(0xe159);
  static const IconData chat = IconData(0xe0c9);
  static const IconData folder = IconData(0xe2c7);
  static const IconData timer = IconData(0xe425);
  static const IconData hourglass = IconData(0xebff);
  static const IconData stopwatch = IconData(0xe425);
  static const IconData arrowForward = IconData(0xe5c8);
  static const IconData close = IconData(0xe5cd);
  static const IconData moreVert = IconData(0xe5d4);
  static const IconData creditCard = IconData(0xe8a1);
  static const IconData edit = IconData(0xf097);
  static const IconData pause = IconData(0xe034);
  static const IconData playArrow = IconData(0xe037);
  static const IconData search = IconData(0xe8b6);
  static const IconData expandMore = IconData(0xe5cf);
  static const IconData expandLess = IconData(0xe5ce);
  static const IconData star = IconData(0xe838);
  static const IconData favorite = IconData(0xe87d);
  static const IconData share = IconData(0xe80d);
  static const IconData bookmark = IconData(0xe866);
  static const IconData settings = IconData(0xe8b8);
  static const IconData notifications = IconData(0xe7f4);
  static const IconData download = IconData(0xf090);
  static const IconData openInNew = IconData(0xe89e);
  static const IconData contentCopy = IconData(0xe14d);
  static const IconData code = IconData(0xe86f);
  static const IconData link = IconData(0xe157);
  static const IconData menu = IconData(0xe5d2);
}

class Icon extends Widget {
  const Icon(
    this.icon, {
    super.key,
    required this.color,
    this.size = 24,
  });

  final IconData icon;
  final Color color;
  final double size;

  @override
  Node createNode() => IconNode(this);
}

class IconNode extends Node {
  IconNode(Icon widget) : super(widget);

  Icon get _widget => widget as Icon;

  @override
  void layout(BoxConstraints constraints) {
    size = constraints.constrain(Size(_widget.size, _widget.size));
  }

  @override
  void paint(SceneBuilder scene, Offset origin, ClipInfo clip) {
    final GlyphAtlas? atlas = activeGlyphAtlas;
    if (atlas == null) return;
    final Icon w = _widget;
    final placement = atlas.resolveIcon(
      w.icon.codePoint,
      w.size,
      activeDevicePixelRatio,
    );
    if (placement.isEmpty) return;
    final Offset centered = Offset(
      origin.dx + (size.width - placement.width) / 2,
      origin.dy + (size.height - placement.height) / 2,
    );
    scene.addSprite(
      rect: Rect.fromLTWH(
        centered.dx,
        centered.dy,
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
