import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:appsflyer_sdk/appsflyer_sdk.dart';
import 'package:flutter/foundation.dart';

import '../atlas/app_atlas.dart';
import '../atlas/secure_strings.dart';
import 'wire_forge.dart';

// ============================================================
// SessionBeacon — AppsFlyer attribution + deep links
// ============================================================
// Collects the install-conversion payload, deep-link click event and
// app-open attribution, then folds them into the config request body.
//
// Organic false-positive guard: AppsFlyer occasionally reports
// `af_status: "Organic"` on the first conversion callback for genuinely
// paid installs. When that happens we wait a few seconds and query the
// GCD endpoint directly to obtain the real attribution.
//
// When no AppsFlyer key is configured yet, the subsystem short-circuits:
// the install-data future completes immediately with an empty map so
// the boot pipeline does not stall waiting for callbacks that will
// never fire.
// ============================================================

class SessionBeacon {
  AppsflyerSdk? _sdk;

  Map<String, dynamic>? _installFacts;
  Map<String, dynamic>? _deepLinkFacts;
  Map<String, dynamic>? _reopenFacts;

  final Completer<Map<String, dynamic>> _installReady =
      Completer<Map<String, dynamic>>();
  final Completer<void> _deepLinkReady = Completer<void>();

  bool _lit = false;

  /// Boots the SDK and wires all three attribution callbacks. Safe to
  /// call multiple times; only the first call has any effect.
  Future<void> spark() async {
    if (_lit) return;
    _lit = true;

    final String devKey = AppAtlas.attributionDevKey;
    if (devKey.isEmpty) {
      // Nothing to attribute against — unblock the boot flow immediately.
      _closeInstall(<String, dynamic>{});
      _closeDeepLink();
      return;
    }

    final AppsFlyerOptions opts = AppsFlyerOptions(
      afDevKey: devKey,
      appId: AppAtlas.storeNumericId,
      showDebug: kDebugMode,
      timeToWaitForATTUserAuthorization: 10,
    );

    final AppsflyerSdk sdk = AppsflyerSdk(opts);
    _sdk = sdk;

    sdk.onInstallConversionData((dynamic raw) async {
      final Map<String, dynamic> data = _unwrap(raw);
      if (kDebugMode) {
        debugPrint('[SessionBeacon] install: ${jsonEncode(data)}');
      }
      final String? status = data['af_status']?.toString();

      // Guard: if af_status is absent the SDK is still mid-resolution
      // (e.g. Play Integrity token not yet acquired, or a premature callback
      // fired before the attribution server responded). Silently ignore and
      // wait for the next callback that carries real attribution.
      if (status == null || status.isEmpty) {
        if (kDebugMode) {
          debugPrint('[SessionBeacon] install callback without af_status — '
              'ignoring, awaiting real attribution');
        }
        return;
      }

      if (status == 'Organic') {
        // Organic false-positive guard: the SDK occasionally fires "Organic"
        // for paid installs on first run. Wait briefly, then fetch from GCD.
        await Future<void>.delayed(
          Duration(seconds: AppAtlas.organicRecheckDelay),
        );
        final Map<String, dynamic>? fresh = await _gcdRecheck();
        _installFacts = fresh ?? data;
      } else {
        _installFacts = data;
      }
      _closeInstall(_installFacts ?? <String, dynamic>{});
    });

    sdk.onAppOpenAttribution((dynamic raw) {
      _reopenFacts = _unwrap(raw);
    });

    sdk.onDeepLinking((DeepLinkResult result) {
      final Map<String, dynamic>? click = result.deepLink?.clickEvent;
      if (click != null) {
        _deepLinkFacts = Map<String, dynamic>.from(click);
      }
      _closeDeepLink();
    });

    try {
      await sdk.initSdk(
        registerConversionDataCallback: true,
        registerOnAppOpenAttributionCallback: true,
        registerOnDeepLinkingCallback: true,
      );
    } catch (_) {
      _closeInstall(<String, dynamic>{});
      _closeDeepLink();
    }
  }

  /// Waits up to [seconds] for the install-conversion callback.
  Future<Map<String, dynamic>> awaitInstallData({int seconds = 30}) {
    return _installReady.future.timeout(
      Duration(seconds: seconds),
      onTimeout: () => <String, dynamic>{},
    );
  }

  /// Waits up to 5 s for the deep-link callback.
  Future<void> awaitDeepLink() {
    return _deepLinkReady.future
        .timeout(const Duration(seconds: 5), onTimeout: () {});
  }

  Future<String?> deviceUid() async {
    if (_sdk == null) return null;
    try {
      return await _sdk!.getAppsFlyerUID();
    } catch (_) {
      return null;
    }
  }

  /// Builds the merged config request body used to negotiate the
  /// live-events channel.
  ///
  /// Composition order matters — the install-conversion payload wins
  /// on collisions, then deep-link, then reopen attribution, and
  /// finally the device-side fields overwrite anything the SDK sent:
  ///   1. install-conversion payload as-is
  ///   2. deep-link click event (putIfAbsent)
  ///   3. re-open attribution (putIfAbsent)
  ///   4. device-side fields (overwrite)
  Future<Map<String, dynamic>> composeBody({
    required String locale,
    String? pushToken,
  }) async {
    final Map<String, dynamic> body = <String, dynamic>{};

    if (_installFacts != null) body.addAll(_installFacts!);
    _deepLinkFacts?.forEach(
      (String k, dynamic v) => body.putIfAbsent(k, () => v),
    );
    _reopenFacts?.forEach(
      (String k, dynamic v) => body.putIfAbsent(k, () => v),
    );

    body['af_id'] = await deviceUid() ?? '';
    body['bundle_id'] = AppAtlas.packageId;
    body['os'] = Platform.isAndroid ? 'Android' : 'iOS';
    body['store_id'] = AppAtlas.marketId;
    body['locale'] = locale;

    // If FCM is not ready, omit BOTH keys — never send empty strings.
    // The token-refresh callback re-POSTs the full body later.
    if (pushToken != null && pushToken.isNotEmpty) {
      body['push_token'] = pushToken;
      final String projectId = AppAtlas.messagingProjectId;
      if (projectId.isNotEmpty) {
        body['firebase_project_id'] = projectId;
      }
    }

    if (kDebugMode) {
      debugPrint('[SessionBeacon] config body: ${jsonEncode(body)}');
    }
    return body;
  }

  Future<Map<String, dynamic>?> _gcdRecheck() async {
    try {
      final String? id = await deviceUid();
      if (id == null) return null;
      final String appId =
          Platform.isIOS ? AppAtlas.storeNumericId : AppAtlas.packageId;
      final String url = unlockGcdUrl(appId, id);
      if (url.isEmpty) return null;

      final response = await wireForge.get(
        Uri.parse(url),
        headers: <String, String>{
          'authorization': 'Bearer ${AppAtlas.attributionDevKey}',
        },
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        if (kDebugMode) {
          debugPrint('[SessionBeacon] GCD retry: ${response.body}');
        }
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
    } catch (_) {}
    return null;
  }

  void _closeInstall(Map<String, dynamic> data) {
    if (!_installReady.isCompleted) _installReady.complete(data);
  }

  void _closeDeepLink() {
    if (!_deepLinkReady.isCompleted) _deepLinkReady.complete();
  }

  static Map<String, dynamic> _unwrap(dynamic raw) {
    if (raw is! Map) return <String, dynamic>{};
    final dynamic inner = raw['payload'] ?? raw['data'] ?? raw;
    if (inner is Map) {
      return inner.map(
        (dynamic k, dynamic v) => MapEntry<String, dynamic>(k.toString(), v),
      );
    }
    return <String, dynamic>{};
  }
}
