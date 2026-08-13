import 'package:flutter/material.dart';

import 'ls_shell_assets.dart';
import 'pill_button.dart';

/// Full-screen "no internet" screen shown whenever connectivity drops.
///
/// Portrait and landscape use dedicated background artwork. The Retry
/// button is a real gradient pill (never a text link) and its width
/// is capped so it doesn't overlap the artwork's illustration or span
/// the entire tablet-wide landscape frame (§18 of the pitfalls).
///
/// Landscape does NOT use SafeArea — safe-area padding would push the
/// button off-centre on devices with a side notch. Instead the layout
/// is horizontally centred and vertically anchored as a fraction of
/// screen height.
class NoWifiPage extends StatefulWidget {
  const NoWifiPage({super.key, required this.onRetryBuild});

  final WidgetBuilder onRetryBuild;

  @override
  State<NoWifiPage> createState() => _NoWifiPageState();
}

class _NoWifiPageState extends State<NoWifiPage> {
  bool _busy = false;

  Future<void> _retry() async {
    if (_busy) return;
    setState(() => _busy = true);
    // Small pause so the spinner is perceivable even on very fast networks.
    await Future<void>.delayed(const Duration(milliseconds: 550));
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: widget.onRetryBuild),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Size size = MediaQuery.of(context).size;
    final bool landscape =
        MediaQuery.of(context).orientation == Orientation.landscape;
    final String bg = landscape
        ? LsShellAssets.horizontalNoWifi
        : LsShellAssets.verticalNoWifi;

    // Width proportions per §18 of the pitfalls: ~70 % portrait,
    // ~35 % landscape (never full-bleed on tablets / wide screens).
    final double buttonWidth = landscape
        ? (size.width * 0.32).clamp(220.0, 380.0)
        : (size.width * 0.72).clamp(220.0, 420.0);

    final double bottomOffset =
        landscape ? size.height * 0.10 : size.height * 0.08;

    final Widget action = _busy
        ? const SizedBox(
            width: 36,
            height: 36,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFFFC629)),
            ),
          )
        : SizedBox(
            width: buttonWidth,
            child: LsPillButton(
              label: 'Retry',
              icon: Icons.refresh_rounded,
              onTap: _retry,
              compact: landscape,
            ),
          );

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
          // Horizontal centre + fixed bottom fraction — NO SafeArea in
          // landscape, so a side notch never shifts the button off axis.
          Positioned(
            left: 0,
            right: 0,
            bottom: bottomOffset,
            child: Center(child: action),
          ),
        ],
      ),
    );
  }
}
