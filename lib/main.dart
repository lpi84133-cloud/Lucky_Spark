import 'dart:async';

import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'bridge/notice_bus.dart';
import 'bridge/link_sense.dart';
import 'bridge/local_crate.dart';
import 'bridge/remote_catalog.dart';
import 'bridge/session_beacon.dart';
import 'bridge/wire_forge.dart';
import 'heart/theme.dart';
import 'lucky_spark_app.dart';

// ============================================================
// Lucky Spark — bootstrap
// ============================================================
// Wiring order (do NOT change lightly — the conductor reads primed
// state from every subsystem below on the first frame):
//
//   1. WidgetsFlutterBinding — mandatory before any plugin call.
//   2. Firebase + AppCheck — best-effort; failure leaves the app in
//      offline / native mode gracefully (google-services.json is a
//      requirement for live push, but its absence must not crash boot).
//   3. Orientation whitelist — all four values so the conductor,
//      offline, push-opt-in and portal screens rotate freely. The
//      native arcade re-locks to portrait inside
//      WakeConductor._openNative.
//   4. wireForge.forge() — assembles the real-device UA used by both
//      the live-events HTTP client AND the embedded WebView. The UA
//      is generated once here and reused everywhere so requests from
//      the two transports stay indistinguishable.
//   5. crate.hydrate() — reads SharedPreferences into memory so the
//      first frame of the conductor can decide the route synchronously
//      without an async gap on the launch background.
//   6. Subsystems are constructed but not ignited here — the
//      WakeConductor calls `alerts.ignite()` and `beacon.spark()` at
//      the right moments inside its own state machine.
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
    // Firebase / App Check failure is non-fatal: the push subsystem
    // stays dormant (NoticeBus.ignite() also guards with try/catch)
    // and the rest of the boot pipeline continues unaffected.
  }

  await SystemChrome.setPreferredOrientations(DeviceOrientation.values);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: LsColors.bgDeep,
    systemNavigationBarIconBrightness: Brightness.light,
  ));

  await wireForge.forge();

  final LocalCrate crate = LocalCrate();
  await crate.hydrate();

  final LinkSense linkProbe = LinkSense();
  final SessionBeacon beacon = SessionBeacon();
  final RemoteCatalog catalog = RemoteCatalog(crate);
  final NoticeBus alerts = NoticeBus(crate);

  runApp(LuckySparkApp(
    crate: crate,
    linkProbe: linkProbe,
    beacon: beacon,
    catalog: catalog,
    alerts: alerts,
  ));
}
