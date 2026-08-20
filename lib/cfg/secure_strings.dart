import '../cipher/codec.dart';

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

String unlockConfigEndpoint() => reveal(_configEndpoint);

String unlockAppsflyerKey() => reveal(_appsflyerKey);

String unlockFirebaseProject() => reveal(_firebaseProject);

String unlockChromeSlice() => reveal(_chromeSlice);

String unlockWebkitSlice() => reveal(_webkitSlice);

String unlockSiteUrl() => reveal(_siteUrl);

String unlockPrivacyUrl() => reveal(_privacyUrl);

String unlockSupportUrl() => reveal(_supportUrl);

String unlockSupportEmail() => reveal(_supportEmail);

/// Assembles the GCD retry URL for the given app + device identifiers.
/// Returns an empty string if the base URL is not encoded yet — callers
/// must treat that as "GCD retry unavailable, use whatever attribution
/// the SDK already delivered".
String unlockGcdUrl(String appId, String deviceId) {
  final String base = reveal(_gcdRoot);
  if (base.isEmpty) return '';
  return '$base$appId?devkey=${unlockAppsflyerKey()}&device_id=$deviceId';
}
