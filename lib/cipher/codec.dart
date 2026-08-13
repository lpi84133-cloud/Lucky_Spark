import 'dart:typed_data';

// ============================================================
// Lucky Spark — string codec
// ============================================================
// Sensitive strings (config endpoint, attribution key, messaging id,
// user-agent fragments) never live as plaintext literals in the built
// APK. They are stored as pre-encoded byte lists produced by
// `tool/secret_packer.dart` and rebuilt at runtime by [reveal].
//
// The scheme is FNV-1a → xorshift32 keystream, XORed with each byte's
// positional index. The seed and stream length below are unique to this
// project — do not port them into any other app in the portfolio.
// ============================================================

// Project-unique 16-char opaque ASCII token. Not derivable from the
// theme, product name, or bundle id (grep-safe).
const String _seed = 'Lu9-bLxRsPn7Kq2M';

// Cycle length of the keystream. Different from every other project.
const int _cycle = 32;

Uint8List _forgeStream() {
  // FNV-1a 32-bit hash over the seed's code units.
  int hash = 0x811C9DC5;
  for (final int c in _seed.codeUnits) {
    hash = (hash ^ c) & 0xFFFFFFFF;
    hash = (hash * 0x01000193) & 0xFFFFFFFF;
  }

  // Xorshift32 needs a non-zero seed state.
  int state = hash == 0 ? 0x6B79A5F3 : hash;
  final Uint8List out = Uint8List(_cycle);
  for (int i = 0; i < _cycle; i++) {
    state ^= (state << 13) & 0xFFFFFFFF;
    state ^= state >> 17;
    state ^= (state << 5) & 0xFFFFFFFF;
    state &= 0xFFFFFFFF;
    // Take the high byte — the low byte has the most predictable
    // structure so it makes for a weaker keystream.
    out[i] = (state >> 16) & 0xFF;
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
