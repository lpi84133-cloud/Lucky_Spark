import 'legal_links.dart';
import 'secure_strings.dart';

// ============================================================
// LsHub — single access point for app-wide constants
// ============================================================
// Identity fields are plain literals; endpoints and credentials
// resolve lazily through the codec so plaintext never lands in the
// compiled binary.
//
// If any of the identity fields below change, remember to update in
// lock-step:
//   • android/app/build.gradle.kts → applicationId + namespace
//   • android/app/src/main/kotlin/com/luckyspark/luckysparkgame/…
//   • android/app/src/main/AndroidManifest.xml → android:label
//   • android/app/google-services.json → package_name (Firebase)
// ============================================================

class LsHub {
  LsHub._();

  // ── Identity ──
  static const String packageId = 'com.luckyspark.luckysparkgame';
  static const String marketId = 'com.luckyspark.luckysparkgame';
  static const String displayName = 'Lucky Spark';

  /// iOS-only App Store numeric id (unused here).
  static const String storeNumericId = '';

  // ── Lazy-resolved endpoints & credentials ──
  static String get gateEndpoint => unlockConfigEndpoint();
  static String get appsflyerKey => unlockAppsflyerKey();
  static String get firebaseProject => unlockFirebaseProject();

  // ── Public URLs (safe as plain strings) ──
  static const String siteUrl = kSiteHome;
  static const String privacyUrl = kPrivacyPolicyUrl;
  static const String supportUrl = kSupportUrl;

  // ── Timing knobs ──

  /// Push-invite screen re-appearance interval after Skip / user-cancelled
  /// permission (3 days, per TZ §"Push permission").
  static const int pushOptInCooldown = 3 * 24 * 60 * 60;

  /// Delay before re-fetching attribution when the first AppsFlyer
  /// callback reports a (possibly false) `Organic` status.
  static const int organicRecheckDelay = 5;
}
