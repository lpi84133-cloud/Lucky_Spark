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

const String seed = 'Kv7@nZ4wPq9Rt2Xj';
const int cycle = 48;

List<int> _buildStream() {
  int hash = 0x811C9DC5;
  for (final int c in seed.codeUnits) {
    hash = (hash ^ c) & 0xFFFFFFFF;
    hash = (hash * 0x01000193) & 0xFFFFFFFF;
  }
  int state = hash == 0 ? 0x7B39F2A1 : hash;
  final List<int> out = List<int>.filled(cycle, 0);
  for (int i = 0; i < cycle; i++) {
    state = (state * 1664525 + 1013904223) & 0xFFFFFFFF;
    out[i] = (state >> 24) & 0xFF;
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

  // ⚠️ Bump Chrome version for THIS project only. Format: 150.0.<build>.<patch>
  //    build ∈ 7500–7900,  patch ∈ 10–250.  Do NOT reuse across projects.
  //    Wipe back to empty right after a pack run.
  const String chromeVersion = '';
  const String webkitVersion = '';

  // Credentials.  Fill in only for the length of one pack run, then
  // revert to empty strings before committing.
  const String appsflyerKey = '';
  const String firebaseProject = '';

  // Public URLs — encoded through the codec so no plaintext link lands
  // in the compiled snapshot.  Same rule: wipe after packing.
  const String siteUrl = '';
  const String privacyUrl = '';
  const String supportUrl = '';
  const String supportEmail = '';

  // User-Agent templates. Placeholders:
  //   Android:  {0}=OS release, {1}=brand, {2}=model, {3}=build tag,
  //             {4}=WebKit version, {5}=Chrome version
  //   iOS:      {0}=OS_underscored, {1}=WebKit version, {2}=Version
  //   fallback: {0}=WebKit version, {1}=Chrome version
  const String uaAndroidTpl = '';
  const String uaIosTpl = '';
  const String uaFallbackTpl = '';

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
  emit('uaAndroidTpl', uaAndroidTpl);
  emit('uaIosTpl', uaIosTpl);
  emit('uaFallbackTpl', uaFallbackTpl);
}
