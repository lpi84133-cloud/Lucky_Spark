// ignore_for_file: avoid_print
// ============================================================
// Lucky Spark — secret packer
// ============================================================
// Encodes plaintext secrets into byte arrays that mirror the codec
// in `lib/cipher/codec.dart`. Run with:
//
//     dart run tool/secret_packer.dart
//
// then paste the printed `const <int>[…]` bodies into the matching
// slots inside `lib/cfg/secure_strings.dart`.
//
// ⚠️ Always invoke via `dart run` — a PowerShell port overflows int
//    values at 32 bits on Windows and corrupts the encoded output
//    (symptom: `FormatException: Invalid HTTP header field value`).
//
// The `seed` / `cycle` values below MUST match the ones in
// `lib/cipher/codec.dart`. Any drift breaks decoding at runtime.
// ============================================================

const String seed = 'Lu9-bLxRsPn7Kq2M';
const int cycle = 32;

List<int> _buildStream() {
  int hash = 0x811C9DC5;
  for (final int c in seed.codeUnits) {
    hash = (hash ^ c) & 0xFFFFFFFF;
    hash = (hash * 0x01000193) & 0xFFFFFFFF;
  }
  int state = hash == 0 ? 0x6B79A5F3 : hash;
  final List<int> out = List<int>.filled(cycle, 0);
  for (int i = 0; i < cycle; i++) {
    state ^= (state << 13) & 0xFFFFFFFF;
    state ^= state >> 17;
    state ^= (state << 5) & 0xFFFFFFFF;
    state &= 0xFFFFFFFF;
    out[i] = (state >> 16) & 0xFF;
  }
  return out;
}

final List<int> _stream = _buildStream();

List<int> pack(String plain) {
  final List<int> bytes = plain.codeUnits;
  final List<int> out = List<int>.filled(bytes.length, 0);
  for (int i = 0; i < bytes.length; i++) {
    out[i] = (bytes[i] ^ _stream[i % cycle] ^ (i & 0xFF)) & 0xFF;
  }
  return out;
}

void emit(String label, String plain) {
  if (plain.isEmpty) {
    print('// $label — (empty, fill in later)');
    print('const <int>[];\n');
    return;
  }
  final List<int> packed = pack(plain);
  print('// $label  <= "$plain"');
  print('const <int>[${packed.join(', ')}],\n');
}

void main() {
  // ─── Fill in the plaintext values, then run this script ───

  // Provided by the manager (never commit populated values).
  // Wipe these back to empty strings right after a pack run.
  const String configEndpoint = '';
  const String gcdBase = '';

  // ⚠️ Bump Chrome version for THIS project only. Format: 149.0.<build>.<patch>
  //    build ∈ 7500–7900,  patch ∈ 10–250.  Do NOT reuse across projects.
  //    Wipe back to empty right after a pack run.
  const String chromeVersion = '';
  const String webkitVersion = '';

  // Fill these in once the manager delivers credentials. Do NOT commit
  // populated values — treat this file as a scratch pad and revert the
  // strings back to empty right after pasting the output into
  // `lib/cfg/secure_strings.dart`.
  const String appsflyerKey = '';
  const String firebaseProject = '';

  // Public URLs (kept as encoded bytes so no plaintext ever lands in
  // the compiled binary or in decompiled Dart snapshots). Same rule
  // as the credentials above: fill in only for a pack run, then wipe.
  const String siteUrl = '';
  const String privacyUrl = '';
  const String supportUrl = '';
  const String supportEmail = '';

  print('=== Lucky Spark secret_packer ===\n');
  emit('configEndpoint', configEndpoint);
  emit('gcdBase', gcdBase);
  emit('chromeVersion', chromeVersion);
  emit('webkitVersion', webkitVersion);
  emit('appsflyerKey', appsflyerKey);
  emit('firebaseProject', firebaseProject);
  emit('siteUrl', siteUrl);
  emit('privacyUrl', privacyUrl);
  emit('supportUrl', supportUrl);
  emit('supportEmail', supportEmail);
}
