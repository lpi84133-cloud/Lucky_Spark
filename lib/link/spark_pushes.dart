import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'spark_http.dart';
import 'spark_vault.dart';

// ============================================================
// LsPushCenter — Firebase Messaging + local-notification presenter
// ============================================================
// Cold-start taps (app was killed): the URL is stashed and consumed
// on the next boot pass. Warm taps (app in background / foreground):
// the URL is delivered live via [onUrlIntent] without persistence,
// because push URLs are one-time — on the very next launch the app
// must use the standard config URL, not the push URL (TZ §24).
//
// Android notification channel id MUST match the manifest meta-data
// `default_notification_channel_id`. The small icon references the
// dedicated flame drawable in res/drawable/ic_notification.xml —
// never the launcher icon.
// ============================================================

const String _kChannelId = 'luckyspark_alerts';
const String _kChannelName = 'Lucky Spark Updates';
const String _kSmallIcon = '@drawable/ic_notification';

@pragma('vm:entry-point')
Future<void> _fcmBackgroundStub(RemoteMessage message) async {
  // The OS renders the tray notification itself; the tap is handled on
  // resume (warm) or boot (cold) — nothing to do in this isolate.
}

class LsPushCenter {
  LsPushCenter(this._vault);

  final SparkVault _vault;
  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();
  FirebaseMessaging? _fm;
  String? _token;
  String? _coldUrl;
  bool _ready = false;

  /// Warm push delivery — loaded straight into the overlay WebView.
  void Function(String url)? onUrlIntent;

  /// Fired when FCM rotates the token — the router uses this to re-post
  /// the gate request so the backend can target this device.
  void Function(String token)? onTokenSwapped;

  String? get token => _token;

  /// Holds a push URL in memory (and persists it in the background).
  /// Used for cold-start taps and for warm taps that arrive before the
  /// WebView has subscribed to [onUrlIntent] (loading / opt-in screens).
  void holdIncoming(String url) {
    if (url.isEmpty) return;
    _coldUrl = url;
    unawaited(_vault.stashPendingUrl(url));
  }

  /// In-memory cold-start URL. The router must read this BEFORE any
  /// SecureStorage round-trip — encrypted I/O can stall for minutes on
  /// a process spawned from a notification tap.
  String? takeColdUrl() {
    final String? url = _coldUrl;
    _coldUrl = null;
    return url;
  }

  Future<void> ignite() async {
    if (_ready) return;
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      _fm = FirebaseMessaging.instance;
      FirebaseMessaging.onBackgroundMessage(_fcmBackgroundStub);

      await _prepareLocal();
      try {
        await _captureLocalLaunch().timeout(const Duration(seconds: 2));
      } catch (_) {}

      FirebaseMessaging.onMessage.listen(_onForeground);
      FirebaseMessaging.onMessageOpenedApp.listen(_onWarmTap);

      _fm!.onTokenRefresh.listen((String fresh) {
        _token = fresh;
        onTokenSwapped?.call(fresh);
      });

      // Cold-start tap first — getToken() waits on FIS / App Check and
      // can stall for minutes. The template reads getInitialMessage and
      // hands the URL to the router without blocking on the token.
      try {
        final RemoteMessage? initial = await _fm!.getInitialMessage()
            .timeout(const Duration(seconds: 2));
        if (initial != null) _onColdTap(initial);
      } catch (_) {}

      _ready = true;

      // Token is optional on this boot. If it is still null when the
      // config request fires, both keys are omitted; onTokenRefresh
      // re-POSTs the full body later once FCM finally hands out an id.
      unawaited(_pullToken());
    } catch (e) {
      if (kDebugMode) debugPrint('[LsPushCenter] ignite failed: $e');
    }
  }

  Future<void> _pullToken() async {
    if (_fm == null) return;
    try {
      final String? fresh = await _fm!.getToken()
          .timeout(const Duration(seconds: 8));
      if (fresh == null || fresh.isEmpty) return;
      _token = fresh;
      onTokenSwapped?.call(fresh);
    } catch (_) {}
  }

  /// Cold start from a tray entry that flutter_local_notifications
  /// itself posted (foreground FCM → local banner). FCM's
  /// getInitialMessage() is null in that case.
  Future<void> _captureLocalLaunch() async {
    try {
      final NotificationAppLaunchDetails? launch =
          await _local.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp != true) return;
      _ingestPayload(launch!.notificationResponse?.payload);
    } catch (_) {}
  }

  Future<void> _prepareLocal() async {
    const AndroidInitializationSettings androidInit =
        AndroidInitializationSettings(_kSmallIcon);
    const DarwinInitializationSettings iosInit = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    await _local.initialize(
      settings: const InitializationSettings(
        android: androidInit,
        iOS: iosInit,
      ),
      onDidReceiveNotificationResponse: (NotificationResponse r) {
        _ingestPayload(r.payload);
      },
    );

    if (Platform.isAndroid) {
      final AndroidFlutterLocalNotificationsPlugin? androidPlugin = _local
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.createNotificationChannel(
        const AndroidNotificationChannel(
          _kChannelId,
          _kChannelName,
          description: 'Live offers and event updates',
          importance: Importance.high,
        ),
      );
    }
  }

  /// Asks the system for notification permission (Android 13+ dialog).
  /// Records the denied state so the invite screen never loops.
  Future<bool> requestPermission() async {
    if (_fm == null) return false;
    final NotificationSettings settings = await _fm!.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    final AuthorizationStatus status = settings.authorizationStatus;
    final bool granted = status == AuthorizationStatus.authorized ||
        status == AuthorizationStatus.provisional;

    await _vault.setPushGranted(granted);
    if (status == AuthorizationStatus.denied) {
      await _vault.markPushBlockedByOs();
    }
    return granted;
  }

  Future<void> _onForeground(RemoteMessage message) async {
    final RemoteNotification? n = message.notification;
    if (n == null || !Platform.isAndroid) return;

    AndroidNotificationDetails? details;
    final String? imageUrl = n.android?.imageUrl;
    if (imageUrl != null && imageUrl.isNotEmpty) {
      final Uint8List? bytes = await _downloadImage(imageUrl);
      if (bytes != null) {
        details = AndroidNotificationDetails(
          _kChannelId,
          _kChannelName,
          importance: Importance.high,
          priority: Priority.high,
          icon: _kSmallIcon,
          styleInformation: BigPictureStyleInformation(
            ByteArrayAndroidBitmap(bytes),
            largeIcon:
                const DrawableResourceAndroidBitmap('@mipmap/ic_launcher'),
          ),
        );
      }
    }

    details ??= const AndroidNotificationDetails(
      _kChannelId,
      _kChannelName,
      importance: Importance.high,
      priority: Priority.high,
      icon: _kSmallIcon,
    );

    await _local.show(
      id: n.hashCode,
      title: n.title,
      body: n.body,
      notificationDetails: NotificationDetails(android: details),
      payload: message.data.isNotEmpty ? jsonEncode(message.data) : null,
    );
  }

  void _onColdTap(RemoteMessage message) {
    final String? url = _urlOf(message.data);
    if (kDebugMode) {
      debugPrint('[LsPushCenter] cold tap url: $url '
          '| data keys: ${message.data.keys.toList()}');
    }
    if (url != null) holdIncoming(url);
  }

  void _onWarmTap(RemoteMessage message) {
    final String? url = _urlOf(message.data);
    if (kDebugMode) {
      debugPrint('[LsPushCenter] warm tap url: $url '
          '| data keys: ${message.data.keys.toList()}');
    }
    if (url == null) return;
    // Guide: warm taps deliver live, they are NOT persisted — but only
    // once a WebView (or the router) is listening. If the tap lands
    // during boot / opt-in, nobody is subscribed yet, so we hold the
    // URL the same way a cold tap does and let the router consume it.
    if (onUrlIntent != null) {
      onUrlIntent!(url);
    } else {
      holdIncoming(url);
    }
  }

  void _ingestPayload(String? payload) {
    if (payload == null || payload.isEmpty) return;
    try {
      final Map<String, dynamic> data =
          jsonDecode(payload) as Map<String, dynamic>;
      final String? url = _urlOf(data);
      if (url == null) return;
      if (onUrlIntent != null) {
        onUrlIntent!(url);
      } else {
        holdIncoming(url);
      }
    } catch (_) {}
  }

  /// Contract with the backend: the destination lives in `data.url`.
  /// The extra keys are fallbacks — some Firebase Console banner
  /// payloads put the same link under `link` or `deeplink` instead.
  static String? _urlOf(Map<String, dynamic> data) {
    for (final String key in const <String>['url', 'link', 'deeplink']) {
      final Object? raw = data[key];
      if (raw is String && raw.trim().isNotEmpty) return raw.trim();
    }
    return null;
  }

  Future<Uint8List?> _downloadImage(String url) async {
    try {
      final res = await sparkHttp
          .get(Uri.parse(url))
          .timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) return res.bodyBytes;
    } catch (_) {}
    return null;
  }
}
