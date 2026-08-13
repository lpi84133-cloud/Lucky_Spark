import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';

// ============================================================
// NetSensor — connectivity probe
// ============================================================
// `isReachable()` does a real DNS lookup so captive portals / limited
// networks (Wi-Fi is "up" but the internet gate is not) are treated as
// offline. Timeout is set to 7 s because DNS through a healthy VPN
// tunnel can be sluggish, and a lower value falsely flips to offline
// (see .cursor/rules/gray_part_pitfalls.md §3).
// ============================================================

const Set<ConnectivityResult> _reachableStates = <ConnectivityResult>{
  ConnectivityResult.wifi,
  ConnectivityResult.mobile,
  ConnectivityResult.ethernet,
  ConnectivityResult.vpn,
  ConnectivityResult.bluetooth,
  ConnectivityResult.other,
};

class NetSensor {
  NetSensor({Connectivity? connectivity})
      : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  Future<bool> isReachable() async {
    final List<ConnectivityResult> states =
        await _connectivity.checkConnectivity();
    if (!states.any(_reachableStates.contains)) return false;

    try {
      final List<InternetAddress> probe = await InternetAddress.lookup(
        'cloudflare.com',
      ).timeout(const Duration(seconds: 7));
      return probe.isNotEmpty && probe.first.rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Stream<List<ConnectivityResult>> get changes =>
      _connectivity.onConnectivityChanged;
}
