import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:http/http.dart' as http;

import '../atlas/secure_strings.dart';

// ============================================================
// WireForge — HTTP client wearing a real-device User-Agent
// ============================================================
// Outbound requests (catalog POST, GCD retry, push image fetch) and
// the embedded WebView all share ONE UA string that mimics real
// Chrome on the user's device. Flutter's default `Dart/x.x` UA would
// instantly cluster the app with every other unmodified Flutter build.
//
// UA templates AND the Chrome/WebKit version fragments are all
// codec-encoded in [secure_strings]; nothing about the UA scaffold
// survives as a plaintext literal in the compiled snapshot.
// ============================================================

class WireForge extends http.BaseClient {
  final http.Client _delegate = http.Client();
  String _agent = '';

  String get userAgent => _agent;

  /// Reads real device info and assembles the UA. Must be awaited before
  /// any subsystem is created (they all read `userAgent` on their first
  /// outbound request).
  Future<void> forge() async {
    final String chrome = unlockChromeSlice();
    final String webkit = unlockWebkitSlice();

    try {
      final DeviceInfoPlugin probe = DeviceInfoPlugin();
      if (Platform.isAndroid) {
        final AndroidDeviceInfo info = await probe.androidInfo;
        final String buildTag =
            info.display.isNotEmpty ? info.display : info.id;
        _agent = _format(unlockUaAndroidTpl(), <String>[
          info.version.release,
          info.brand,
          info.model,
          buildTag,
          webkit,
          chrome,
        ]);
      } else if (Platform.isIOS) {
        final IosDeviceInfo info = await probe.iosInfo;
        final String osTag = info.systemVersion.replaceAll('.', '_');
        _agent = _format(unlockUaIosTpl(), <String>[
          osTag,
          webkit,
          info.systemVersion,
        ]);
      }
    } catch (_) {
      // Fallback: still a plausible real-device string, no Flutter marker.
      _agent = _format(unlockUaFallbackTpl(), <String>[webkit, chrome]);
    }
  }

  static String _format(String template, List<String> args) {
    String out = template;
    for (int i = 0; i < args.length; i++) {
      out = out.replaceAll('{$i}', args[i]);
    }
    return out;
  }

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    request.headers.putIfAbsent('User-Agent', () => _agent);
    return _delegate.send(request);
  }

  @override
  void close() => _delegate.close();
}

/// Shared HTTP client used by every online subsystem.
final WireForge wireForge = WireForge();
