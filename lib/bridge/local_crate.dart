import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../kind/wake_mode.dart';

// ============================================================
// LocalCrate — persistence layer (prefs + encrypted storage)
// ============================================================
// Plain flags live in SharedPreferences; URLs live in encrypted
// FlutterSecureStorage. Storage keys are intentionally terse and
// neutral so they don't leak intent when inspected in a prefs dump.
// The key strings stay identical to the previous class so existing
// installs upgrade cleanly with all state preserved.
// ============================================================

class LocalCrate {
  LocalCrate({FlutterSecureStorage? secure})
      : _crypt = secure ?? const FlutterSecureStorage();

  static const String _kMode = 'ls_boot_mode_v2';
  static const String _kSavedUrl = 'ls_url';
  static const String _kExpires = 'ls_exp';
  static const String _kInviteCd = 'ls_invite_cd';
  static const String _kPushOk = 'ls_push_ok';
  static const String _kPushOsDeny = 'ls_push_os_deny';
  static const String _kPendingUrl = 'ls_pending';

  late final SharedPreferences _prefs;
  final FlutterSecureStorage _crypt;

  Future<void> hydrate() async {
    _prefs = await SharedPreferences.getInstance();
  }

  // ── Wake mode ──
  WakeMode readMode() => WakeMode.restore(_prefs.getString(_kMode));

  Future<void> writeMode(WakeMode mode) =>
      _prefs.setString(_kMode, mode.serialize());

  // ── Cached portal URL (encrypted) ──
  Future<String?> readSavedUrl() => _crypt.read(key: _kSavedUrl);

  Future<void> writeSavedUrl(String url) =>
      _crypt.write(key: _kSavedUrl, value: url);

  // ── Expiration timestamp ──
  int? readExpires() => _prefs.getInt(_kExpires);

  Future<void> writeExpires(int unixSeconds) =>
      _prefs.setInt(_kExpires, unixSeconds);

  bool isSavedUrlExpired() {
    final int? ts = readExpires();
    if (ts == null) return true;
    return _nowSeconds() >= ts;
  }

  // ── Push permission state ──
  bool isPushGranted() => _prefs.getBool(_kPushOk) ?? false;

  Future<void> setPushGranted(bool value) =>
      _prefs.setBool(_kPushOk, value);

  /// True once the OS-level permission dialog was denied — after that
  /// Android never shows the dialog again, so re-asking is pointless.
  bool isPushBlockedByOs() => _prefs.getBool(_kPushOsDeny) ?? false;

  Future<void> markPushBlockedByOs() =>
      _prefs.setBool(_kPushOsDeny, true);

  int? readInviteCooldown() => _prefs.getInt(_kInviteCd);

  Future<void> writeInviteCooldown(int unixSeconds) =>
      _prefs.setInt(_kInviteCd, unixSeconds);

  /// Decides whether to show the push-opt-in screen before the portal.
  bool shouldOfferPushOptIn() {
    if (isPushGranted()) return false;
    if (isPushBlockedByOs()) return false;
    final int? until = readInviteCooldown();
    if (until == null) return true;
    return _nowSeconds() >= until;
  }

  // ── One-time push URL (encrypted, consumed on read) ──
  Future<void> stashPendingUrl(String? url) async {
    if (url == null) {
      await _crypt.delete(key: _kPendingUrl);
    } else {
      await _crypt.write(key: _kPendingUrl, value: url);
    }
  }

  Future<String?> takePendingUrl() async {
    final String? url = await _crypt.read(key: _kPendingUrl);
    if (url != null) await _crypt.delete(key: _kPendingUrl);
    return url;
  }

  static int _nowSeconds() =>
      DateTime.now().millisecondsSinceEpoch ~/ 1000;
}
