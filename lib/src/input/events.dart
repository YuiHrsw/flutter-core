library;

import '../core/geometry.dart';
import '../platform/platform.dart';

class PointerEvent {
  const PointerEvent({
    required this.position,
    required this.localPosition,
    required this.modifiers,
  });

  final Offset position;
  final Offset localPosition;
  final int modifiers;
}

class ScrollEvent {
  const ScrollEvent({
    required this.position,
    required this.deltaX,
    required this.deltaY,
    required this.modifiers,
  });

  final Offset position;
  final double deltaX;
  final double deltaY;
  final int modifiers;
}

class KeyEvent {
  const KeyEvent({
    required this.key,
    this.character = '',
    required this.modifiers,
    required this.isRepeat,
  });

  final String key;
  final String character;
  final int modifiers;
  final bool isRepeat;

  bool get shiftPressed => modifiers & kModifierShift != 0;
  bool get controlPressed => modifiers & kModifierControl != 0;
  bool get altPressed => modifiers & kModifierAlt != 0;
  bool get metaPressed => modifiers & kModifierMeta != 0;

  bool get primaryPressed =>
      platformBackend.usesCommandAsPrimary ? metaPressed : controlPressed;
}

class SingleActivator {
  const SingleActivator(
    this.keys, {
    this.primary = false,
    this.shift = false,
    this.alt = false,
    this.control = false,
    this.meta = false,
  });

  final Set<String> keys;
  final bool primary;
  final bool shift;
  final bool alt;
  final bool control;
  final bool meta;

  bool matches(KeyEvent event) {
    if (!keys.contains(event.key)) return false;
    final bool useCmd = platformBackend.usesCommandAsPrimary;
    final bool expectedMeta = meta || (primary && useCmd);
    final bool expectedControl = control || (primary && !useCmd);
    return event.metaPressed == expectedMeta &&
        event.controlPressed == expectedControl &&
        event.altPressed == alt &&
        event.shiftPressed == shift;
  }
}
