import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../cfg/spark_hub.dart';
import '../spec/gate_verdict.dart';
import 'spark_http.dart';
import 'spark_vault.dart';

// ============================================================
// SparkGateway — posts the attribution body, reads the verdict
// ============================================================
// Sends the merged attribution + device body to the config endpoint,
// caches an allowed URL locally so future launches can fall back to
// it when the network is flaky, and returns a failure verdict on any
// error (missing endpoint, non-200 status, socket timeout).
// ============================================================

class SparkGateway {
  SparkGateway(this._vault);

  final SparkVault _vault;

  Future<GateVerdict> query(Map<String, dynamic> body) async {
    final String endpoint = LsHub.gateEndpoint;
    if (endpoint.isEmpty) {
      return GateVerdict.failure('no-endpoint');
    }

    if (kDebugMode) {
      debugPrint('[SparkGateway] POST $endpoint');
      debugPrint('[SparkGateway] body: ${jsonEncode(body)}');
    }

    try {
      final response = await sparkHttp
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
          '[SparkGateway] ← ${response.statusCode} '
          '${response.body.length > 300 ? '${response.body.substring(0, 300)}…' : response.body}',
        );
      }

      if (response.statusCode != 200) {
        return GateVerdict.failure('http-${response.statusCode}');
      }

      final Map<String, dynamic> payload =
          jsonDecode(response.body) as Map<String, dynamic>;
      final GateVerdict verdict = GateVerdict.fromJson(payload);

      if (verdict.allowed && verdict.hasDestination) {
        await _vault.writeSavedUrl(verdict.destination!);
        if (verdict.expiresAt != null) {
          await _vault.writeExpires(verdict.expiresAt!);
        }
      }
      return verdict;
    } catch (e) {
      return GateVerdict.failure(e.toString());
    }
  }
}
