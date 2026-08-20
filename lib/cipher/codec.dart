import 'dart:typed_data';

// ============================================================
// Lucky Spark — string codec
// ============================================================
// Sensitive strings (config endpoint, attribution key, messaging id,
// user-agent fragments, public URLs) never live as plaintext literals
// in the built APK. They are stored as pre-encoded byte lists produced
// by `tool/secret_packer.dart` and rebuilt at runtime by [reveal].
//
// Scheme: FNV-1a hash of the seed → LCG (Numerical Recipes constants)
// keystream, XORed byte-wise with each character's positional index.
// The seed, cycle length AND keystream algorithm are unique to this
// project — do not port them into any other app.
// ============================================================

// Project-unique 16-char opaque ASCII token. Not derivable from the
// theme, product name or bundle id (grep-safe).
const String _seed = 'Kv7@nZ4wPq9Rt2Xj';

// Cycle length of the keystream. Different from every other project.
const int _cycle = 48;

Uint8List _forgeStream() {
  // FNV-1a 32-bit hash of the seed's code units seeds the generator.
  int hash = 0x811C9DC5;
  for (final int c in _seed.codeUnits) {
    hash = (hash ^ c) & 0xFFFFFFFF;
    hash = (hash * 0x01000193) & 0xFFFFFFFF;
  }

  // LCG needs a non-zero seed state to avoid the fixed-point at 0.
  int state = hash == 0 ? 0x7B39F2A1 : hash;
  final Uint8List out = Uint8List(_cycle);
  for (int i = 0; i < _cycle; i++) {
    // Numerical Recipes LCG: (state * 1664525 + 1013904223) mod 2^32.
    // Deterministic and cheap; the high byte carries the most entropy.
    state = (state * 1664525 + 1013904223) & 0xFFFFFFFF;
    out[i] = (state >> 24) & 0xFF;
  }
  return out;
}

final Uint8List _stream = _forgeStream();

/// Decodes a byte list produced by the packer back into its original
/// plaintext form. Empty input yields an empty string; callers use that
/// as the "not yet configured" signal and gracefully skip online mode.
String reveal(List<int> packed) {
  if (packed.isEmpty) return '';
  final Uint8List raw = Uint8List(packed.length);
  for (int i = 0; i < packed.length; i++) {
    raw[i] = (packed[i] ^ _stream[i % _cycle] ^ (i & 0xFF)) & 0xFF;
  }
  return String.fromCharCodes(raw);
}
