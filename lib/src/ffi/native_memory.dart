library;

import 'dart:ffi';

final DynamicLibrary _libc = DynamicLibrary.process();

final Pointer<Void> Function(int count, int size) _calloc = _libc
    .lookupFunction<
      Pointer<Void> Function(IntPtr, IntPtr),
      Pointer<Void> Function(int, int)
    >('calloc');

final void Function(Pointer<Void> pointer) _free = _libc
    .lookupFunction<Void Function(Pointer<Void>), void Function(Pointer<Void>)>(
      'free',
    );

Pointer<Uint8> allocateUint8(int count) => _allocate(count, 1).cast<Uint8>();

Pointer<Uint16> allocateUint16(int count) =>
    _allocate(count, sizeOf<Uint16>()).cast<Uint16>();

Pointer<Float> allocateFloat(int count) =>
    _allocate(count, sizeOf<Float>()).cast<Float>();

Pointer<T> allocateStruct<T extends NativeType>(int byteSize) =>
    _allocate(1, byteSize).cast<T>();

Pointer<Void> _allocate(int count, int elementSize) {
  final Pointer<Void> memory = _calloc(count, elementSize);
  if (memory == nullptr) {
    throw StateError('Native allocation failed for $count items of $elementSize bytes.');
  }
  return memory;
}

void release(Pointer<Void> pointer) {
  if (pointer != nullptr) _free(pointer);
}
