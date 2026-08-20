import '../veil/codec.dart';

// ============================================================
// Lucky Spark — encoded endpoints, credentials & public URLs
// ============================================================
// Every value below is a keystream-encoded byte list produced by
// `dart run tool/secret_packer.dart`.  Plaintext MUST NEVER appear
// in this file — that would defeat the whole point of the codec.
//
// ⚠️ Initial state
// ----------------
// Arrays that ship empty return "" from `reveal()`.  The router and
// tracker treat an empty endpoint as "run offline / native only"
// so the app still boots before the operator provides keys.
//
// Populate them like this:
//   1. Gather the plaintext values (endpoint, dev key, project id,
//      public URLs).
//   2. Paste them into the scratch section at the top of
//      `tool/secret_packer.dart`.
//   3. Run:  dart run tool/secret_packer.dart
//   4. Copy the printed `const <int>[…]` bodies into the fields
//      below (keeping the const-declaration lines as-is).
//   5. Immediately revert the scratch section back to empty strings.
// ============================================================

/// Full POST endpoint that decides between the online portal and the
/// native game. Provided by the manager.
const List<int> _configEndpoint = <int>[
  16, 112, 129, 120, 233, 201, 26, 251, 51, 99, 169, 123, 197, 238, 50, 194,
  177, 196, 207, 152, 249, 120, 68, 119, 241, 238, 139, 77, 104, 1, 71, 218,
  38, 43,
];

/// Base URL for the AppsFlyer GCD (Get Conversion Data) retry.
const List<int> _gcdRoot = <int>[
  16, 112, 129, 120, 233, 201, 26, 251, 56, 117, 174, 99, 216, 246, 108, 194,
  179, 198, 215, 208, 246, 110, 76, 42, 188, 226, 138, 70, 46, 15, 7, 217,
  58, 58, 12, 210, 155, 149, 203, 152, 25, 43, 131, 60, 180, 195, 26,
];

/// Chrome major/minor/build/patch fragment used inside the forged UA.
/// Regenerate for every project — a stale major is a scan signal.
const List<int> _chromeSlice = <int>[
  73, 49, 197, 38, 170, 221, 2, 236, 107, 36, 228, 33, 141, 174,
];

/// WebKit fragment used inside the forged UA.
const List<int> _webkitSlice = <int>[
  77, 55, 194, 38, 169, 197,
];

/// AppsFlyer Dev Key.
const List<int> _appsflyerKey = <int>[
  23, 111, 195, 92, 227, 135, 112, 176, 28, 35, 155, 88, 223, 203, 119, 230,
  178, 236, 252, 221, 223, 71,
];

/// Firebase project number / sender id.
const List<int> _firebaseProject = <int>[
  78, 53, 199, 60, 169, 194, 7, 225, 107, 46, 252, 41,
];

/// Public marketing / home URL. Rendered inside the info screen
/// footer; encoded so it does not appear as a plain string literal
/// in the compiled snapshot.
const List<int> _siteUrl = <int>[
  16, 112, 129, 120, 233, 201, 26, 251, 51, 99, 169, 123, 197, 238, 50, 194,
  177, 196, 207, 152, 249, 120, 68,
];

/// Privacy Policy URL (must match the URL registered in Play Console).
const List<int> _privacyUrl = <int>[
  16, 112, 129, 120, 233, 201, 26, 251, 51, 99, 169, 123, 197, 238, 50, 194,
  177, 196, 207, 152, 249, 120, 68, 119, 226, 243, 140, 93, 96, 5, 16, 135,
  62, 52, 12, 215, 167, 136, 132, 132, 12, 105, 153,
];

/// Support page URL.
const List<int> _supportUrl = <int>[
  16, 112, 129, 120, 233, 201, 26, 251, 51, 99, 169, 123, 197, 238, 50, 194,
  177, 196, 207, 152, 249, 120, 68, 119, 225, 244, 149, 91, 110, 20, 29, 132,
  38, 47, 13, 210,
];

/// Support email address shown inside the info / offline screens.
const List<int> _supportEmail = <int>[
  11, 113, 133, 120, 245, 129, 65, 148, 51, 99, 169, 123, 197, 238, 50, 194,
  177, 196, 207, 152, 249, 120, 68,
];

/// Android User-Agent template. Placeholders (filled at runtime by
/// [WireForge.forge]): {0}=OS release, {1}=brand, {2}=model,
/// {3}=build tag, {4}=WebKit version, {5}=Chrome version.
const List<int> _uaAndroidTpl = <int>[
  53, 107, 143, 97, 246, 159, 84, 251, 106, 56, 250, 48, 148, 209, 43, 205,
  182, 206, 159, 150, 219, 121, 77, 42, 253, 232, 129, 11, 122, 86, 20, 145,
  110, 32, 81, 195, 228, 138, 152, 145, 88, 70, 128, 97, 246, 151, 26, 175,
  108, 107, 227, 48, 253, 237, 50, 207, 166, 225, 193, 212, 209, 126, 93, 119,
  233, 181, 152, 11, 41, 45, 33, 254, 3, 23, 76, 158, 168, 152, 193, 137,
  88, 67, 144, 107, 241, 156, 28, 244, 28, 126, 184, 127, 209, 248, 109, 216,
  246, 203, 132, 251, 245, 117, 64, 52, 247, 161, 182, 74, 103, 7, 27, 195,
  97, 32, 84, 195,
];

/// iOS User-Agent template. Placeholders: {0}=OS_underscored,
/// {1}=WebKit version, {2}=Version.
const List<int> _uaIosTpl = <int>[
  53, 107, 143, 97, 246, 159, 84, 251, 106, 56, 250, 48, 148, 244, 18, 203,
  172, 216, 193, 141, 186, 84, 121, 13, 178, 232, 181, 67, 110, 8, 12, 138,
  1, 8, 64, 197, 244, 140, 138, 128, 17, 111, 144, 40, 215, 146, 86, 244,
  16, 69, 234, 72, 149, 189, 3, 211, 179, 218, 193, 225, 255, 117, 98, 49,
  230, 174, 158, 26, 124, 70, 65, 225, 6, 15, 45, 242, 232, 209, 198, 133,
  19, 97, 213, 79, 255, 144, 94, 187, 118, 54, 156, 117, 206, 238, 43, 204,
  173, 153, 223, 132, 231, 55, 100, 55, 240, 232, 137, 78, 46, 87, 92, 239,
  127, 111, 88, 158, 151, 144, 204, 141, 10, 109, 218, 115, 171, 142,
];

/// Fallback UA used when the DeviceInfo probe fails. Placeholders:
/// {0}=WebKit version, {1}=Chrome version.
const List<int> _uaFallbackTpl = <int>[
  53, 107, 143, 97, 246, 159, 84, 251, 106, 56, 250, 48, 148, 209, 43, 205,
  182, 206, 159, 150, 219, 121, 77, 42, 253, 232, 129, 11, 48, 85, 82, 138,
  30, 50, 24, 219, 168, 209, 157, 204, 58, 113, 156, 100, 254, 220, 97, 133,
  108, 87, 228, 34, 143, 173, 122, 147, 246, 152, 148, 134, 171, 62, 9, 25,
  226, 241, 137, 78, 86, 3, 11, 225, 39, 47, 79, 197, 244, 140, 138, 196,
  51, 76, 161, 69, 214, 223, 21, 184, 54, 125, 175, 48, 251, 248, 33, 200,
  172, 159, 132, 245, 242, 101, 70, 53, 247, 174, 158, 26, 124, 70, 36, 197,
  44, 50, 12, 219, 228, 162, 203, 138, 25, 118, 156, 39, 225, 195, 72,
];

String peelConfigEndpoint() => reveal(_configEndpoint);

String peelAppsflyerKey() => reveal(_appsflyerKey);

String peelFirebaseProject() => reveal(_firebaseProject);

String peelChromeSlice() => reveal(_chromeSlice);

String peelWebkitSlice() => reveal(_webkitSlice);

String peelSiteUrl() => reveal(_siteUrl);

String peelPrivacyUrl() => reveal(_privacyUrl);

String peelSupportUrl() => reveal(_supportUrl);

String peelSupportEmail() => reveal(_supportEmail);

String peelUaAndroidTpl() => reveal(_uaAndroidTpl);

String peelUaIosTpl() => reveal(_uaIosTpl);

String peelUaFallbackTpl() => reveal(_uaFallbackTpl);

/// Assembles the GCD retry URL for the given app + device identifiers.
/// Returns an empty string if the base URL is not encoded yet — callers
/// must treat that as "GCD retry unavailable, use whatever attribution
/// the SDK already delivered".
String peelGcdUrl(String appId, String deviceId) {
  final String base = reveal(_gcdRoot);
  if (base.isEmpty) return '';
  return '$base$appId?devkey=${peelAppsflyerKey()}&device_id=$deviceId';
}
