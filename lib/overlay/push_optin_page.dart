import 'package:flutter/material.dart';

import '../cfg/spark_hub.dart';
import '../link/net_sensor.dart';
import '../link/spark_pushes.dart';
import '../link/spark_vault.dart';
import 'ls_shell_assets.dart';
import 'pill_button.dart';
import 'spark_portal.dart';

/// Push opt-in promo shown once before the portal on the online path.
/// Uses the project's dedicated Notifications artwork (orientation-
/// aware). Accept triggers the OS permission dialog; Skip arms a
/// cooldown. Either way the user proceeds to the content portal.
///
/// Both actions render as real gradient pills (Accept + Skip) — never
/// a text link — so both options carry the same visual weight and the
/// user's choice is a genuine decision rather than a nudge.
///
/// Landscape does NOT use SafeArea (side notches would push the button
/// column off centre). Layout is horizontally centred and anchored as
/// a fraction of screen height.
class PushOptInPage extends StatefulWidget {
  const PushOptInPage({
    super.key,
    required this.vault,
    required this.pushes,
    required this.netSensor,
    required this.overlayUrl,
  });

  final SparkVault vault;
  final LsPushCenter pushes;
  final NetSensor netSensor;
  final String overlayUrl;

  @override
  State<PushOptInPage> createState() => _PushOptInPageState();
}

class _PushOptInPageState extends State<PushOptInPage> {
  @override
  void initState() {
    super.initState();
    // Same contract as SparkPortal.onLink: a warm tap arriving while
    // this screen is up must open the push URL in-app, not wait until
    // Accept/Skip. SparkPortal.initState overwrites this handler.
    widget.pushes.onUrlIntent = (String url) {
      if (!mounted) return;
      _openPortal(url);
    };
  }

  Future<void> _accept() async {
    final bool granted = await widget.pushes.requestPermission();
    if (!granted) {
      await widget.vault.writeInviteCooldown(_cooldownDeadline());
    }
    if (mounted) _openPortal(widget.overlayUrl);
  }

  Future<void> _skip() async {
    await widget.vault.writeInviteCooldown(_cooldownDeadline());
    if (mounted) _openPortal(widget.overlayUrl);
  }

  int _cooldownDeadline() =>
      DateTime.now().millisecondsSinceEpoch ~/ 1000 +
      LsHub.pushOptInCooldown;

  void _openPortal(String url) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => SparkPortal(
          destination: url,
          vault: widget.vault,
          pushes: widget.pushes,
          netSensor: widget.netSensor,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Size size = MediaQuery.of(context).size;
    final bool landscape =
        MediaQuery.of(context).orientation == Orientation.landscape;
    final String bg = landscape
        ? LsShellAssets.horizontalNotifications
        : LsShellAssets.verticalNotifications;

    final double buttonWidth = landscape
        ? (size.width * 0.32).clamp(220.0, 380.0)
        : (size.width * 0.72).clamp(220.0, 420.0);

    final double bottomOffset =
        landscape ? size.height * 0.08 : size.height * 0.07;

    return Scaffold(
      backgroundColor: const Color(0xFF0C0524),
      body: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          Image.asset(
            bg,
            fit: BoxFit.cover,
            width: size.width,
            height: size.height,
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.center,
                end: Alignment.bottomCenter,
                colors: <Color>[Colors.transparent, Color(0x99000000)],
              ),
            ),
          ),
          // Horizontal centre. NO SafeArea in landscape — otherwise a
          // side cutout offsets the whole column horizontally and both
          // buttons look tilted relative to the artwork.
          Positioned(
            left: 0,
            right: 0,
            bottom: bottomOffset,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: <Widget>[
                  SizedBox(
                    width: buttonWidth,
                    child: LsPillButton(
                      label: 'Accept',
                      icon: Icons.notifications_active_rounded,
                      compact: landscape,
                      onTap: _accept,
                    ),
                  ),
                  SizedBox(height: landscape ? 10 : 14),
                  SizedBox(
                    width: buttonWidth,
                    child: LsGhostPillButton(
                      label: 'Skip',
                      compact: landscape,
                      onTap: _skip,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
