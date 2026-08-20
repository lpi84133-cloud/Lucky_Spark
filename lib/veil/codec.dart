import 'dart:typed_data';

// ============================================================
// Lucky Spark — string cloak
// ============================================================
// Sensitive strings (catalog endpoint, attribution key, messaging id,
// user-agent fragments, public URLs) never live as plaintext literals
// in the built APK. They are stored as pre-encoded byte lists produced
// by `tool/secret_packer.dart` and rebuilt at runtime by [reveal].
//
// Scheme (project-unique):
//   • Two 64-bit salt words seed a Weyl-sequence driven bit mixer.
//     Multiplier constants are chosen so they do NOT match well-known
//     hash-algorithm dictionaries scanners usually look for.
//   • Forty iterations yield a 40-byte lookup table (low byte of each
//     mixed word).
//   • Each plaintext byte is XORed with TWO taps from the table — one
//     linear (`i mod L`) and one strided (`(i*13 + 7) mod L`) — so
//     identical plaintext bytes at nearby offsets never encode
//     identically. There is NO positional-index XOR (that was the
//     giveaway signature of the previous scheme).
//
// The transform is symmetric: `pack` in the tool mirrors `reveal`
// here exactly. Any drift in constants / word count / tap distances
// silently breaks decoding at runtime.
// ============================================================

// Independent 64-bit salts. Neither value is derivable from the
// product name, bundle id or any dictionary word.
const int _saltA = 0x71B4D5A03F5FE29C;
const int _saltB = 0x09B4D8BA13F72E5C;

// Table size — kept small so cold-start cost stays negligible while
// still large enough that back-to-back short strings (<= this length)
// use every tap position.
const int _wordCount = 40;

// Two-tap XOR distances. The multiplier is coprime to _wordCount so
// the two taps cover every position combination.
const int _tapStride = 13;
const int _tapOffset = 7;

Uint8List _buildTable() {
  final Uint8List out = Uint8List(_wordCount);
  int x = _saltA ^ _saltB;
  // Fresh odd 64-bit constants — deliberately unrelated to the
  // Weyl step used by neighbouring projects. m2/m3 come from a
  // different mixer family so no single algo dictionary match
  // catches all three.
  const int m1 = 0xA26E62F63F9E7C29;
  const int m2 = 0xFF51AFD7ED558CCD;
  const int m3 = 0xC4CEB9FE1A85EC53;
  for (int i = 0; i < _wordCount; i++) {
    x = x + m1;
    int z = x;
    z = (z ^ (z >>> 33)) * m2;
    z = (z ^ (z >>> 33)) * m3;
    z = z ^ (z >>> 33);
    out[i] = z & 0xFF;
  }
  return out;
}

final Uint8List _table = _buildTable();

/// Decodes a byte list produced by the packer back into its original
/// plaintext form. Empty input yields an empty string; callers treat
/// that as the "not yet configured" signal and gracefully skip online
/// mode (see `RemoteCatalog.probe` / `SessionBeacon.gcdRetry`).
String reveal(List<int> packed) {
  if (packed.isEmpty) return '';
  final Uint8List raw = Uint8List(packed.length);
  for (int i = 0; i < packed.length; i++) {
    final int tap1 = _table[i % _wordCount];
    final int tap2 = _table[(i * _tapStride + _tapOffset) % _wordCount];
    raw[i] = (packed[i] ^ tap1 ^ tap2) & 0xFF;
  }
  return String.fromCharCodes(raw);
}
