import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:http/http.dart' as http;

import '../cfg/secure_strings.dart';

// ============================================================
// SparkHttp — HTTP client wearing a real device User-Agent
// ============================================================
// Outbound requests (gate POST, GCD retry, push image fetch) and the
// WebView all share ONE UA string that mimics a real Chrome on the
// user's device. Flutter's default `Dart/x.x` UA would instantly
// cluster the app with every other unmodified Flutter build.
//
// Chrome / WebKit fragments come from the codec so plaintext version
// strings never appear in the compiled binary.
// ============================================================

class SparkHttp extends http.BaseClient {
  final http.Client _delegate = http.Client();
  String _agent = 'Mozilla/5.0';

  String get userAgent => _agent;

  /// Reads real device info and assembles the UA. Must be awaited before
  /// any bridge is created (they all read `userAgent` on their first call).
  Future<void> forge() async {
    final String chrome = _coalesce(unlockChromeSlice(), '149.0.7743.87');
    final String webkit = _coalesce(unlockWebkitSlice(), '537.36');

    try {
      final DeviceInfoPlugin probe = DeviceInfoPlugin();
      if (Platform.isAndroid) {
        final AndroidDeviceInfo info = await probe.androidInfo;
        final String tag = info.display.isNotEmpty ? info.display : info.id;
        _agent = 'Mozilla/5.0 (Linux; Android ${info.version.release}; '
            '${info.brand} ${info.model} Build/$tag) '
            'AppleWebKit/$webkit (KHTML, like Gecko) '
            'Chrome/$chrome Mobile Safari/$webkit';
      } else if (Platform.isIOS) {
        final IosDeviceInfo info = await probe.iosInfo;
        final String osTag = info.systemVersion.replaceAll('.', '_');
        _agent = 'Mozilla/5.0 (iPhone; CPU iPhone OS $osTag like Mac OS X) '
            'AppleWebKit/$webkit (KHTML, like Gecko) '
            'Version/${info.systemVersion} Mobile/15E148 Safari/$webkit';
      }
    } catch (_) {
      // Fallback: still a plausible real-device string, no Flutter marker.
      _agent = 'Mozilla/5.0 (Linux; Android 13; Pixel 7 Build/TQ3A.230805.001) '
          'AppleWebKit/$webkit (KHTML, like Gecko) '
          'Chrome/$chrome Mobile Safari/$webkit';
    }
  }

  static String _coalesce(String value, String fallback) =>
      value.isNotEmpty ? value : fallback;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    request.headers.putIfAbsent('User-Agent', () => _agent);
    return _delegate.send(request);
  }

  @override
  void close() => _delegate.close();
}

/// Shared HTTP client used by every online bridge.
final SparkHttp sparkHttp = SparkHttp();
