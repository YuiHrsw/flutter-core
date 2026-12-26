part of 'main.dart';

/// Reactive locale flag (`true` = Simplified Chinese, `false` = English).
/// Reading [_t] inside any widget's `build()` automatically subscribes it to
/// live language toggles.
final Signal<bool> _galleryZh = Signal<bool>(true);

String _t(String zh, String en) => _galleryZh.value ? zh : en;
