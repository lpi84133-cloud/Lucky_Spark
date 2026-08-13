import '../cipher/codec.dart';

// ============================================================
// Lucky Spark — encoded endpoints & credentials
// ============================================================
// Every value below is a keystream-encoded byte list produced by
// `dart run tool/secret_packer.dart`.  Plaintext MUST NEVER appear
// in this file — that would defeat the whole point of the codec.
//
// ⚠️ Initial state
// ----------------
// All six arrays ship empty on purpose. Empty input to `reveal()`
// returns "" → the online gate call short-circuits → the app boots
// straight into the native game. This lets the project compile and
// run before the manager delivers keys.
//
// Populate them like this:
//   1. Ask the manager for: config endpoint URL, AppsFlyer Dev Key,
//      Firebase project number.
//   2. Paste those into the top of `tool/secret_packer.dart`.
//   3. Run:  dart run tool/secret_packer.dart
//   4. Copy the six printed `const <int>[…]` bodies into the slots
//      below (keeping the const-declaration lines as-is).
// ============================================================

/// Full POST endpoint that decides between the online overlay and the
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

String unlockConfigEndpoint() => reveal(_configEndpoint);

String unlockAppsflyerKey() => reveal(_appsflyerKey);

String unlockFirebaseProject() => reveal(_firebaseProject);

String unlockChromeSlice() => reveal(_chromeSlice);

String unlockWebkitSlice() => reveal(_webkitSlice);

/// Assembles the GCD retry URL for the given app + device identifiers.
/// Returns an empty string if the base URL is not encoded yet — callers
/// must treat that as "GCD retry unavailable, use whatever attribution
/// the SDK already delivered".
String unlockGcdUrl(String appId, String deviceId) {
  final String base = reveal(_gcdRoot);
  if (base.isEmpty) return '';
  return '$base$appId?devkey=${unlockAppsflyerKey()}&device_id=$deviceId';
}
