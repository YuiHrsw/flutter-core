library;

abstract interface class ReadableSignal<T> {
  T get value;

  void attach(SignalObserver observer);

  void detach(SignalObserver observer);
}

abstract interface class SignalObserver {
  void trackSignal(ReadableSignal<Object?> signal);

  void markNeedsBuild();
}

SignalObserver? activeSignalObserver;

class Signal<T> implements ReadableSignal<T> {
  Signal(this._value);

  T _value;
  final Set<SignalObserver> _observers = <SignalObserver>{};

  @override
  T get value {
    activeSignalObserver?.trackSignal(this);
    return _value;
  }

  set value(T next) {
    if (next == _value) return;
    _value = next;
    final listeners = _observers.toList(growable: false);
    for (final listener in listeners) {
      listener.markNeedsBuild();
    }
  }

  void update(T Function(T current) transform) {
    value = transform(value);
  }

  @override
  void attach(SignalObserver observer) {
    _observers.add(observer);
  }

  @override
  void detach(SignalObserver observer) {
    _observers.remove(observer);
  }
}
