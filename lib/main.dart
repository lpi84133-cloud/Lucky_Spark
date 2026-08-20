import 'dart:async';

import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/theme.dart';
import 'link/net_sensor.dart';
import 'link/spark_gateway.dart';
import 'link/spark_http.dart';
import 'link/spark_pushes.dart';
import 'link/spark_tracker.dart';
import 'link/spark_vault.dart';
import 'shell_app.dart';

// ============================================================
// Lucky Spark — bootstrap
// ============================================================
// Wiring order (do NOT change lightly — the router reads primed state
// from every subsystem below on the first frame):
//
//   1. WidgetsFlutterBinding — mandatory before any plugin call.
//   2. Firebase + AppCheck — best-effort; failure leaves the app in
//      offline / native mode gracefully (google-services.json is a
//      requirement for live push, but its absence must not crash boot).
//   3. Orientation whitelist — all four values so the router, offline,
//      push-opt-in and overlay screens rotate freely. The native game
//      re-locks to portrait inside SparkRouter._openNative.
//   4. sparkHttp.forge() — assembles the real-device UA used by both
//      the live-events HTTP client AND the embedded WebView. The UA
//      is generated once here and reused everywhere so requests from
//      the two transports stay indistinguishable.
//   5. vault.hydrate() — reads SharedPreferences into memory so the
//      first frame of the router can decide the route synchronously
//      without an async gap on the launch background.
//   6. Bridges are constructed but not ignited here — SparkRouter
//      calls `pushes.ignite()` and `tracker.spark()` at the right 
//      moments inside its own state machine.
// ============================================================

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp();
    // Do not await App Check — Play Integrity can stall for minutes on
    // a cold start from a notification tap and would freeze the native
    // splash before runApp. Activation continues in the background.
    unawaited(FirebaseAppCheck.instance.activate(
      providerAndroid: kDebugMode
          ? const AndroidDebugProvider()
          : const AndroidPlayIntegrityProvider(),
    ));
  } catch (_) {
    // Firebase / App Check failure is non-fatal: push subsystem simply
    // stays dormant (LsPushCenter.ignite() also guards with try/catch)
    // and the rest of the boot pipeline continues unaffected.
  }

  await SystemChrome.setPreferredOrientations(DeviceOrientation.values);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: LsColors.bgDeep,
    systemNavigationBarIconBrightness: Brightness.light,
  ));

  await sparkHttp.forge();

  final SparkVault vault = SparkVault();
  await vault.hydrate();

  final NetSensor netSensor = NetSensor();
  final SparkTracker tracker = SparkTracker();
  final SparkGateway gateway = SparkGateway(vault);
  final LsPushCenter pushes = LsPushCenter(vault);

  runApp(SparkShell(
    vault: vault,
    netSensor: netSensor,
    tracker: tracker,
    gateway: gateway,
    pushes: pushes,
  ));
}
