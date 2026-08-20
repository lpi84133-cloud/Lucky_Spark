// ignore_for_file: avoid_print
// ============================================================
// Lucky Spark — secret packer
// ============================================================
// Encodes plaintext secrets into byte arrays that mirror the codec
// in `lib/veil/codec.dart`. Run with:
//
//     dart run tool/secret_packer.dart
//
// then paste the printed `const <int>[…]` bodies into the matching
// slots inside `lib/atlas/packed_strings.dart`.
//
// ⚠️ Always invoke via `dart run` — a PowerShell port overflows int
//    values at 32 bits on Windows and corrupts the encoded output.
//
// The salts / word count / tap distances below MUST match the ones
// in `lib/veil/codec.dart`. Any drift breaks decoding at runtime.
// ============================================================

const int _saltA = 0x71B4D5A03F5FE29C;
const int _saltB = 0x09B4D8BA13F72E5C;
const int _wordCount = 40;
const int _tapStride = 13;
const int _tapOffset = 7;

List<int> _buildTable() {
  final List<int> out = List<int>.filled(_wordCount, 0);
  int x = _saltA ^ _saltB;
  // Must mirror `lib/veil/codec.dart` exactly.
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

final List<int> _table = _buildTable();

List<int> pack(String plain) {
  final List<int> bytes = plain.codeUnits;
  final List<int> out = List<int>.filled(bytes.length, 0);
  for (int i = 0; i < bytes.length; i++) {
    final int tap1 = _table[i % _wordCount];
    final int tap2 = _table[(i * _tapStride + _tapOffset) % _wordCount];
    out[i] = (bytes[i] ^ tap1 ^ tap2) & 0xFF;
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

  // Chrome / WebKit slices used inside the forged UA. Format:
  // `150.0.<build>.<patch>` for Chrome, `<major>.<minor>` for WebKit.
  // Wipe back to empty right after a pack run.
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
