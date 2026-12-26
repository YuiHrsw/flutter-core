library;

import 'dart:async';

typedef FrameTickCallback = void Function(Duration elapsed);

/// Unified frame ticker scheduler shared by all animations.
///
/// - In normal desktop mode, runs a single synchronized 120Hz/60Hz timer only
///   while at least one ticker is active (zero idle wakeups).
/// - In headless/agent mode, switches to deterministic manual stepping via
///   [advance], allowing exact inspection of any animation frame.
class FrameScheduler {
  FrameScheduler._();

  static final FrameScheduler instance = FrameScheduler._();

  final Set<Ticker> _active = <Ticker>{};
  Timer? _timer;
  final Stopwatch _watch = Stopwatch();
  bool _manualClock = false;
  int _manualMicroseconds = 0;

  bool get hasActiveTickers => _active.isNotEmpty;
  bool get isManualClock => _manualClock;

  Duration get now => _manualClock
      ? Duration(microseconds: _manualMicroseconds)
      : _watch.elapsed;

  void enableManualClock() {
    _manualClock = true;
    _manualMicroseconds = 0;
    _timer?.cancel();
    _timer = null;
  }

  void disableManualClock() {
    _manualClock = false;
    if (_active.isNotEmpty) _ensureRunning();
  }

  /// Deterministically advances the virtual clock and ticks all active tickers.
  void advance(Duration delta) {
    if (!_manualClock) {
      throw StateError('FrameScheduler.advance requires manual clock mode.');
    }
    _manualMicroseconds += delta.inMicroseconds;
    _tickAll(Duration(microseconds: _manualMicroseconds));
  }

  void _attach(Ticker ticker) {
    if (!_manualClock && !_watch.isRunning) {
      _watch.start();
    }
    _active.add(ticker);
    if (!_manualClock) _ensureRunning();
  }

  void _detach(Ticker ticker) {
    _active.remove(ticker);
    if (_active.isEmpty) {
      _timer?.cancel();
      _timer = null;
    }
  }

  void _ensureRunning() {
    if (_timer != null) return;
    _timer = Timer.periodic(const Duration(milliseconds: 8), (Timer timer) {
      if (_active.isEmpty) {
        timer.cancel();
        if (identical(_timer, timer)) _timer = null;
        return;
      }
      _tickAll(_watch.elapsed);
    });
  }

  void _tickAll(Duration current) {
    final List<Ticker> snapshot = _active.toList(growable: false);
    for (final Ticker ticker in snapshot) {
      if (ticker.isActive) {
        ticker._tick(current);
      }
    }
  }

  void resetForTesting() {
    for (final Ticker t in _active.toList(growable: false)) {
      t.stop();
    }
    _active.clear();
    _timer?.cancel();
    _timer = null;
    _manualMicroseconds = 0;
  }
}

class Ticker {
  Ticker(this._onTick);

  final FrameTickCallback _onTick;
  bool _active = false;
  Duration _startTime = Duration.zero;

  bool get isActive => _active;

  void start() {
    if (_active) return;
    _active = true;
    _startTime = FrameScheduler.instance.now;
    FrameScheduler.instance._attach(this);
  }

  void stop() {
    if (!_active) return;
    _active = false;
    FrameScheduler.instance._detach(this);
  }

  void _tick(Duration now) {
    final Duration elapsed = now - _startTime;
    _onTick(elapsed.isNegative ? Duration.zero : elapsed);
  }

  void dispose() {
    stop();
  }
}
