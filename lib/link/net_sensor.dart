import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';

// ============================================================
// NetSensor — connectivity probe
// ============================================================
// `isReachable()` does a real DNS lookup so captive portals / limited
// networks (Wi-Fi is "up" but the internet path is not) are treated as
// offline. The 6 s timeout leaves enough headroom for a slow VPN
// tunnel while still failing fast on the truly-broken case.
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
        'www.iana.org',
      ).timeout(const Duration(seconds: 6));
      return probe.isNotEmpty && probe.first.rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Stream<List<ConnectivityResult>> get changes =>
      _connectivity.onConnectivityChanged;
}
