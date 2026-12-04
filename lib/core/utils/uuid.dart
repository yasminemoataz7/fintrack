import 'dart:math';

final _random = Random.secure();

/// Random UUID (version 4), e.g. "3f2b8c1e-9a4d-4c2e-8f1a-0b6d5e7c9a12".
/// Rows get their id on the phone so they can be created offline.
String uuidV4() {
  final b = List<int>.generate(16, (_) => _random.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40; // version 4
  b[8] = (b[8] & 0x3f) | 0x80; // variant 1
  final hex = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-'
      '${hex.substring(16, 20)}-${hex.substring(20)}';
}
