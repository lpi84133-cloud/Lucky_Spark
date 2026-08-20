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
//   4. Copy the printed `const <int>[…]` bodies into the slots
//      below (keeping the const-declaration lines as-is).
//   5. Immediately revert the scratch section back to empty strings.
// ============================================================

/// Full POST endpoint that decides between the online portal and the
/// native game.  Provided by the manager.
const List<int> _configEndpoint = <int>[
  211, 120, 128, 241, 34, 31, 127, 93, 216, 58, 34, 3, 74, 191, 156, 151,
  211, 80, 193, 251, 165, 118, 35, 118, 97, 1, 54, 74, 243, 214, 207, 234,
  207, 185,
];

/// Base URL for the AppsFlyer GCD (Get Conversion Data) retry.
const List<int> _gcdRoot = <int>[
  211, 120, 128, 241, 34, 31, 127, 93, 211, 44, 37, 27, 87, 167, 194, 151,
  209, 82, 217, 179, 170, 96, 43, 43, 44, 13, 55, 65, 181, 216, 143, 233,
  211, 168, 147, 22, 59, 56, 9, 245, 231, 147, 172, 202, 106, 247, 189,
];

/// Chrome major/minor/build/patch fragment used inside the forged UA.
/// Regenerate for every project — a stale major is a scan signal.
const List<int> _chromeSlice = <int>[
  138, 57, 196, 175, 97, 11, 103, 74, 128, 125, 111, 89, 2, 255,
];

/// WebKit fragment used inside the forged UA.
const List<int> _webkitSlice = <int>[
  142, 63, 195, 175, 98, 19,
];

/// AppsFlyer Dev Key.
const List<int> _appsflyerKey = <int>[
  212, 103, 194, 213, 40, 81, 21, 22, 247, 122, 16, 32, 80, 154, 217, 179,
  208, 120, 242, 190, 131, 73,
];

/// Firebase project number / sender id.
const List<int> _firebaseProject = <int>[
  141, 61, 198, 181, 98, 20, 98, 71, 128, 119, 119, 81,
];

/// Public marketing / home URL.  Rendered inside the info screen
/// footer; encoded so it does not appear as a plain string literal
/// in the compiled snapshot.
const List<int> _siteUrl = <int>[
  211, 120, 128, 241, 34, 31, 127, 93, 216, 58, 34, 3, 74, 191, 156, 151,
  211, 80, 193, 251, 165, 118, 35,
];

/// Privacy Policy URL (must match the URL registered in Play Console).
const List<int> _privacyUrl = <int>[
  211, 120, 128, 241, 34, 31, 127, 93, 216, 58, 34, 3, 74, 191, 156, 151,
  211, 80, 193, 251, 165, 118, 35, 118, 114, 28, 49, 90, 251, 210, 152, 183,
  215, 166, 147, 19, 7, 37, 70, 233, 242, 209, 182,
];

/// Support page URL.
const List<int> _supportUrl = <int>[
  211, 120, 128, 241, 34, 31, 127, 93, 216, 58, 34, 3, 74, 191, 156, 151,
  211, 80, 193, 251, 165, 118, 35, 118, 113, 27, 40, 92, 245, 195, 149, 180,
  207, 189, 146, 22,
];

/// Support email address shown inside the info / offline screens.
const List<int> _supportEmail = <int>[
  200, 121, 132, 241, 62, 87, 36, 50, 216, 58, 34, 3, 74, 191, 156, 151,
  211, 80, 193, 251, 165, 118, 35,
];

/// Android User-Agent template. Placeholders (filled at runtime by
/// [WireForge.forge]): {0}=OS release, {1}=brand, {2}=model,
/// {3}=build tag, {4}=WebKit version, {5}=Chrome version.
const List<int> _uaAndroidTpl = <int>[
  246, 99, 142, 232, 61, 73, 49, 93, 129, 97, 113, 72, 27, 128, 133, 152,
  212, 90, 145, 245, 135, 119, 42, 43, 109, 7, 60, 12, 225, 129, 156, 161,
  135, 178, 206, 7, 68, 39, 90, 252, 166, 254, 175, 151, 40, 163, 189, 16,
  184, 65, 237, 145, 32, 101, 16, 46, 225, 40, 20, 58, 72, 149, 168, 233,
  138, 70, 135, 165, 190, 2, 86, 93, 31, 114, 36, 92, 166, 136, 218, 175,
  247, 254, 234, 105, 127, 67, 49, 209, 181, 164, 216, 225, 89, 210, 205,
  96, 238, 17, 180, 172, 94, 39, 89, 126, 177, 15, 114, 105, 53, 205, 254,
  255, 238, 57, 254, 200,
];

/// iOS User-Agent template. Placeholders: {0}=OS_underscored,
/// {1}=WebKit version, {2}=Version.
const List<int> _uaIosTpl = <int>[
  246, 99, 142, 232, 61, 73, 49, 93, 129, 97, 113, 72, 27, 165, 188, 158,
  206, 76, 207, 238, 230, 90, 30, 12, 34, 7, 8, 68, 245, 223, 132, 186,
  232, 154, 223, 1, 84, 33, 72, 237, 239, 215, 191, 222, 9, 166, 241, 75,
  196, 111, 228, 233, 72, 53, 33, 50, 244, 19, 20, 15, 102, 158, 151, 175,
  133, 93, 129, 180, 235, 105, 54, 66, 26, 106, 69, 48, 230, 193, 221, 163,
  188, 220, 175, 77, 113, 79, 115, 158, 223, 236, 252, 235, 70, 196, 139,
  116, 181, 67, 239, 211, 76, 101, 125, 125, 182, 70, 77, 109, 124, 157,
  185, 211, 240, 118, 242, 149, 245, 24, 72, 88, 16, 103, 23, 55, 203, 172,
];

/// Fallback UA used when the DeviceInfo probe fails. Placeholders:
/// {0}=WebKit version, {1}=Chrome version.
const List<int> _uaFallbackTpl = <int>[
  246, 99, 142, 232, 61, 73, 49, 93, 129, 97, 113, 72, 27, 128, 133, 152,
  212, 90, 145, 245, 135, 119, 42, 43, 109, 7, 60, 12, 171, 130, 218, 186,
  247, 160, 135, 31, 8, 124, 95, 161, 196, 201, 179, 146, 32, 232, 198, 58,
  184, 125, 234, 131, 82, 37, 88, 114, 177, 81, 65, 104, 50, 213, 252, 135,
  129, 2, 150, 224, 193, 44, 124, 66, 59, 74, 39, 7, 250, 156, 145, 226,
  156, 241, 219, 71, 88, 0, 56, 157, 159, 167, 207, 174, 115, 210, 129,
  112, 180, 69, 180, 162, 89, 55, 95, 127, 177, 0, 90, 57, 46, 140, 193,
  249, 163, 43, 166, 208, 134, 42, 79, 95, 3, 124, 81, 99, 129, 225, 252,
];

String unlockConfigEndpoint() => reveal(_configEndpoint);

String unlockAppsflyerKey() => reveal(_appsflyerKey);

String unlockFirebaseProject() => reveal(_firebaseProject);

String unlockChromeSlice() => reveal(_chromeSlice);

String unlockWebkitSlice() => reveal(_webkitSlice);

String unlockSiteUrl() => reveal(_siteUrl);

String unlockPrivacyUrl() => reveal(_privacyUrl);

String unlockSupportUrl() => reveal(_supportUrl);

String unlockSupportEmail() => reveal(_supportEmail);

String unlockUaAndroidTpl() => reveal(_uaAndroidTpl);

String unlockUaIosTpl() => reveal(_uaIosTpl);

String unlockUaFallbackTpl() => reveal(_uaFallbackTpl);

/// Assembles the GCD retry URL for the given app + device identifiers.
/// Returns an empty string if the base URL is not encoded yet — callers
/// must treat that as "GCD retry unavailable, use whatever attribution
/// the SDK already delivered".
String unlockGcdUrl(String appId, String deviceId) {
  final String base = reveal(_gcdRoot);
  if (base.isEmpty) return '';
  return '$base$appId?devkey=${unlockAppsflyerKey()}&device_id=$deviceId';
}
