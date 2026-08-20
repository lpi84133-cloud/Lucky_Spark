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
  161, 55, 47, 177, 163, 126, 34, 18, 168, 106, 85, 93, 44, 167, 128, 165,
  248, 21, 28, 212, 198, 12, 218, 169, 45, 186, 236, 137, 144, 152, 165, 14,
  129, 19,
];

/// Base URL for the AppsFlyer GCD (Get Conversion Data) retry.
const List<int> _gcdRoot = <int>[
  161, 55, 47, 177, 163, 126, 34, 18, 163, 124, 82, 69, 49, 191, 222, 165,
  250, 23, 4, 156, 201, 26, 210, 244, 96, 182, 237, 130, 214, 150, 229, 13,
  157, 2, 23, 141, 175, 0, 76, 105, 133, 16, 96, 34, 91, 196, 255,
];

/// Chrome major/minor/build/patch fragment used inside the forged UA.
/// Regenerate for every project — a stale major is a scan signal.
const List<int> _chromeSlice = <int>[
  248, 119, 98, 239, 224, 106, 58, 10, 240, 44, 24, 14, 98,
];

/// WebKit fragment used inside the forged UA.
const List<int> _webkitSlice = <int>[
  252, 112, 108, 239, 227, 114,
];

/// AppsFlyer Dev Key.
const List<int> _appsflyerKey = <int>[
  166, 40, 109, 149, 169, 48, 72, 89, 135, 42, 103, 126, 54, 130, 197, 129,
  251, 61, 47, 145, 224, 51,
];

/// Firebase project number / sender id.
const List<int> _firebaseProject = <int>[
  255, 114, 105, 245, 227, 117, 63, 8, 240, 39, 0, 15,
];

/// Public marketing / home URL.  Rendered inside the info screen
/// footer; encoded so it does not appear as a plain string literal
/// in the compiled snapshot.
const List<int> _siteUrl = <int>[
  161, 55, 47, 177, 163, 126, 34, 18, 168, 106, 85, 93, 44, 167, 128, 165,
  248, 21, 28, 212, 198, 12, 218,
];

/// Privacy Policy URL (must match the URL registered in Play Console).
const List<int> _privacyUrl = <int>[
  161, 55, 47, 177, 163, 126, 34, 18, 168, 106, 85, 93, 44, 167, 128, 165,
  248, 21, 28, 212, 198, 12, 218, 169, 62, 167, 235, 153, 152, 156, 242, 83,
  153, 12, 23, 136, 147, 29, 3, 117, 144, 82, 122,
];

/// Support page URL.
const List<int> _supportUrl = <int>[
  161, 55, 47, 177, 163, 126, 34, 18, 168, 106, 85, 93, 44, 167, 128, 165,
  248, 21, 28, 212, 198, 12, 218, 169, 61, 160, 242, 159, 150, 141, 255, 80,
  129, 23, 22, 141,
];

/// Support email address shown inside the info / offline screens.
const List<int> _supportEmail = <int>[
  186, 54, 43, 177, 191, 54, 121, 125, 168, 106, 85, 93, 44, 167, 128, 165,
  248, 21, 28, 212, 198, 12, 218,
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
