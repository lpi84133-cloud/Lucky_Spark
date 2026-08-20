import 'package:flutter/material.dart';

import 'atlas/app_atlas.dart';
import 'bridge/notice_bus.dart';
import 'bridge/link_sense.dart';
import 'bridge/local_crate.dart';
import 'bridge/remote_catalog.dart';
import 'bridge/session_beacon.dart';
import 'heart/theme.dart';
import 'wake/wake_conductor.dart';

/// Root MaterialApp for Lucky Spark. Owns the long-lived subsystem
/// instances and hands them to the conductor. The title is sourced
/// from [AppAtlas] so a single edit propagates to the store listing,
/// Android label and this widget together.
class LuckySparkApp extends StatelessWidget {
  const LuckySparkApp({
    super.key,
    required this.crate,
    required this.linkProbe,
    required this.beacon,
    required this.catalog,
    required this.alerts,
  });

  final LocalCrate crate;
  final LinkSense linkProbe;
  final SessionBeacon beacon;
  final RemoteCatalog catalog;
  final NoticeBus alerts;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppAtlas.displayName,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: LsColors.bgDeep,
        colorScheme: ColorScheme.fromSeed(
          seedColor: LsColors.purple,
          brightness: Brightness.dark,
        ),
        fontFamily: 'Roboto',
      ),
      home: WakeConductor(
        crate: crate,
        linkProbe: linkProbe,
        beacon: beacon,
        catalog: catalog,
        alerts: alerts,
      ),
    );
  }
}
