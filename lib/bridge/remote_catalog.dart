import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../atlas/app_atlas.dart';
import '../kind/event_pass.dart';
import 'local_crate.dart';
import 'wire_forge.dart';

// ============================================================
// RemoteCatalog — posts the attribution body, reads the event pass
// ============================================================
// Sends the merged attribution + device body to the config endpoint,
// caches an allowed URL locally so future launches can fall back to
// it when the network is flaky, and returns a failure pass on any
// error (missing endpoint, non-200 status, socket timeout).
// ============================================================

class RemoteCatalog {
  RemoteCatalog(this._crate);

  final LocalCrate _crate;

  Future<EventPass> fetch(Map<String, dynamic> body) async {
    final String endpoint = AppAtlas.catalogEndpoint;
    if (endpoint.isEmpty) {
      return EventPass.failure('no-endpoint');
    }

    if (kDebugMode) {
      debugPrint('[RemoteCatalog] POST $endpoint');
      debugPrint('[RemoteCatalog] body: ${jsonEncode(body)}');
    }

    try {
      final response = await wireForge
          .post(
            Uri.parse(endpoint),
            headers: const <String, String>{
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 15));

      if (kDebugMode) {
        debugPrint(
          '[RemoteCatalog] ← ${response.statusCode} '
          '${response.body.length > 300 ? '${response.body.substring(0, 300)}…' : response.body}',
        );
      }

      if (response.statusCode != 200) {
        return EventPass.failure('http-${response.statusCode}');
      }

      final Map<String, dynamic> payload =
          jsonDecode(response.body) as Map<String, dynamic>;
      final EventPass pass = EventPass.fromJson(payload);

      if (pass.allowed && pass.hasDestination) {
        await _crate.writeSavedUrl(pass.destination!);
        if (pass.expiresAt != null) {
          await _crate.writeExpires(pass.expiresAt!);
        }
      }
      return pass;
    } catch (e) {
      return EventPass.failure(e.toString());
    }
  }
}
