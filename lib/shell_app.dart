import 'package:flutter/material.dart';

import 'boot/spark_router.dart';
import 'cfg/spark_hub.dart';
import 'core/theme.dart';
import 'link/net_sensor.dart';
import 'link/spark_gateway.dart';
import 'link/spark_pushes.dart';
import 'link/spark_tracker.dart';
import 'link/spark_vault.dart';

/// Root MaterialApp for Lucky Spark. Owns the long-lived bridge
/// instances and hands them to the router. Title is sourced from
/// [LsHub] so a single edit propagates to the store listing / Android
/// label / here in one place.
class SparkShell extends StatelessWidget {
  const SparkShell({
    super.key,
    required this.vault,
    required this.netSensor,
    required this.tracker,
    required this.gateway,
    required this.pushes,
  });

  final SparkVault vault;
  final NetSensor netSensor;
  final SparkTracker tracker;
  final SparkGateway gateway;
  final LsPushCenter pushes;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: LsHub.displayName,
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
      home: SparkRouter(
        vault: vault,
        netSensor: netSensor,
        tracker: tracker,
        gateway: gateway,
        pushes: pushes,
      ),
    );
  }
}
