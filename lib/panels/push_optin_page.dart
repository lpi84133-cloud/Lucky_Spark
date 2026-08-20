import 'package:flutter/material.dart';

import '../atlas/app_atlas.dart';
import '../bridge/alert_hub.dart';
import '../bridge/link_probe.dart';
import '../bridge/local_crate.dart';
import 'live_event_stage.dart';
import 'pill_button.dart';
import 'scene_assets.dart';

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
    required this.crate,
    required this.alerts,
    required this.linkProbe,
    required this.portalUrl,
  });

  final LocalCrate crate;
  final AlertHub alerts;
  final LinkProbe linkProbe;
  final String portalUrl;

  @override
  State<PushOptInPage> createState() => _PushOptInPageState();
}

class _PushOptInPageState extends State<PushOptInPage> {
  @override
  void initState() {
    super.initState();
    // Same contract as LiveEventStage.onLink: a warm tap arriving while
    // this screen is up must open the push URL in-app, not wait until
    // Accept/Skip. LiveEventStage.initState overwrites this handler.
    widget.alerts.onUrlIntent = (String url) {
      if (!mounted) return;
      _openPortal(url);
    };
  }

  Future<void> _accept() async {
    final bool granted = await widget.alerts.requestPermission();
    if (!granted) {
      await widget.crate.writeInviteCooldown(_cooldownDeadline());
    }
    if (mounted) _openPortal(widget.portalUrl);
  }

  Future<void> _skip() async {
    await widget.crate.writeInviteCooldown(_cooldownDeadline());
    if (mounted) _openPortal(widget.portalUrl);
  }

  int _cooldownDeadline() =>
      DateTime.now().millisecondsSinceEpoch ~/ 1000 +
      AppAtlas.pushOptInCooldown;

  void _openPortal(String url) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => LiveEventStage(
          destination: url,
          crate: widget.crate,
          alerts: widget.alerts,
          linkProbe: widget.linkProbe,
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
        ? SceneAssets.horizontalNotifications
        : SceneAssets.verticalNotifications;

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
                    child: PillButton(
                      label: 'Accept',
                      icon: Icons.notifications_active_rounded,
                      compact: landscape,
                      onTap: _accept,
                    ),
                  ),
                  SizedBox(height: landscape ? 10 : 14),
                  SizedBox(
                    width: buttonWidth,
                    child: GhostPillButton(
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
