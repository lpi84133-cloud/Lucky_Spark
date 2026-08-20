import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../core/audio.dart';
import '../core/game_data.dart';
import '../core/sprites.dart';
import '../core/theme.dart';
import '../link/net_sensor.dart';
import '../link/spark_gateway.dart';
import '../link/spark_pushes.dart';
import '../link/spark_tracker.dart';
import '../link/spark_vault.dart';
import '../overlay/ls_shell_assets.dart';
import '../overlay/offline_page.dart';
import '../overlay/push_optin_page.dart';
import '../overlay/spark_portal.dart';
import '../screens/main_menu_screen.dart';
import '../spec/boot_mode.dart';
import '../spec/gate_verdict.dart';

// ============================================================
// SparkRouter — single entry point after Flutter starts
// ============================================================
// Runs the boot state machine that decides between the native
// arcade and the live-events portal:
//
//   BootMode.pending → first launch
//     • offline?           → NoWifiPage (frame ONE, no splash flicker)
//     • events allowed     → PushOptInPage → SparkPortal
//     • events unavailable → preload game assets → MainMenuScreen
//
//   BootMode.overlay → returning "online" user
//     • pending push URL wins over everything
//     • offline?             → NoWifiPage
//     • events allowed       → SparkPortal (new URL)
//     • events lookup failed → SparkPortal (last-known-good cached URL)
//     • no cache             → NoWifiPage
//
//   BootMode.game    → returning "native" user
//     • load game assets → MainMenuScreen (no network needed)
//
// The progress bar and Loading… caption are the visual heartbeat: they
// start at 0, only ever increase, and hit 1.0 at the exact frame the
// next route is pushed.
// ============================================================

class SparkRouter extends StatefulWidget {
  const SparkRouter({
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
  State<SparkRouter> createState() => _SparkRouterState();
}

class _SparkRouterState extends State<SparkRouter>
    with TickerProviderStateMixin {
  double _target = 0.02;
  double _shown = 0.02;
  String _stage = 'Starting up';
  bool _navigated = false;

  late final Ticker _ticker;
  late final AnimationController _dots;
  Duration _lastFrame = Duration.zero;

  @override
  void initState() {
    super.initState();
    _dots = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
    _ticker = createTicker(_onFrame)..start();
    widget.pushes.onTokenSwapped = _repostGateOnTokenSwap;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(precacheImage(
        const AssetImage(LsShellAssets.verticalLoading), context));
      unawaited(precacheImage(
        const AssetImage(LsShellAssets.horizontalLoading), context));
    });
    // Kick the pipeline off in initState (not after the first frame):
    // a post-frame delay stacked with a hung FCM getToken() previously
    // made cold-start push taps sit on the loading screen for minutes.
    _drive();
  }

  @override
  void dispose() {
    widget.pushes.onTokenSwapped = null;
    _ticker.dispose();
    _dots.dispose();
    super.dispose();
  }

  void _onFrame(Duration elapsed) {
    final double dt = _lastFrame == Duration.zero
        ? 0.0
        : (elapsed - _lastFrame).inMicroseconds / 1e6;
    _lastFrame = elapsed;
    if (_shown < _target) {
      // Never overshoot the real progress; catch up with a smooth curve.
      final double step = max(0.22, (_target - _shown) * 4.0) * dt;
      _shown = min(_target, _shown + step);
      if (mounted) setState(() {});
    }
  }

  void _bump(double v, [String? stage]) {
    if (!mounted) return;
    setState(() {
      _target = v.clamp(0.0, 1.0);
      if (stage != null) _stage = stage;
    });
  }

  Future<void> _drainProgressTo(double target) async {
    _bump(target);
    final DateTime deadline =
        DateTime.now().add(const Duration(milliseconds: 800));
    while (_shown < _target - 0.005) {
      if (DateTime.now().isAfter(deadline)) {
        _shown = _target;
        if (mounted) setState(() {});
        break;
      }
      await Future<void>.delayed(const Duration(milliseconds: 16));
      if (!mounted) return;
    }
  }

  Future<void> _settle() =>
      Future<void>.delayed(const Duration(milliseconds: 350));

  // ────────────────────────────────────────────────────────────
  // Boot pipeline
  // ────────────────────────────────────────────────────────────

  Future<void> _drive() async {
    _bump(0.05, 'Preparing');

    // Catch warm taps that land while this loading screen is still up.
    // SparkPortal / _openOverlay overwrite the listener later.
    widget.pushes.onUrlIntent = widget.pushes.holdIncoming;

    // Push subsystem is best-effort; failure never blocks boot.
    await widget.pushes.ignite();
    _bump(0.15);

    final BootMode mode = widget.vault.readMode();
    switch (mode) {
      case BootMode.game:
        await _runNative(from: 0.2);
        break;
      case BootMode.overlay:
        await _runOverlayReturning();
        break;
      case BootMode.pending:
        await _runFirstLaunch();
        break;
    }
  }

  Future<void> _runFirstLaunch() async {
    // Frame ONE for offline OneLink installs: no attribution await,
    // no splash spinner — go straight to the no-wifi screen.
    if (!await widget.netSensor.isReachable()) {
      _goOffline();
      return;
    }
    _bump(0.3, 'Checking access');

    await widget.tracker.spark();
    // First launch may include a slow Play Integrity token acquisition
    // (~19 s on cold-start) before the conversion HTTP fires. 50 s gives
    // enough headroom while still moving on if attribution truly never arrives.
    await Future.wait<void>(<Future<void>>[
      widget.tracker.awaitInstallData(seconds: 50),
      widget.tracker.awaitDeepLink(),
    ]);
    _bump(0.55);

    final GateVerdict verdict = await _queryGate();

    if (verdict.allowed && verdict.hasDestination) {
      await widget.vault.writeMode(BootMode.overlay);
      await _drainProgressTo(1.0);
      _openOverlay(verdict.destination!);
    } else {
      // Backend said no → this install is a native one forever.
      await widget.vault.writeMode(BootMode.game);
      await _runNative(from: _target);
    }
  }

  Future<void> _runOverlayReturning() async {
    if (!await widget.netSensor.isReachable()) {
      _bump(1.0);
      _goOffline();
      return;
    }
    _bump(0.3, 'Reconnecting');

    // A pending push URL wins over everything else — same as
    // template _resumeWeb() → _toWeb(pending). Invite is decided
    // inside _openOverlay via shouldOfferPushOptIn(), never forced skip.
    final String? pending = await _takePendingPushUrl();
    if (pending != null && pending.isNotEmpty) {
      _bump(1.0);
      await _settle();
      _openOverlay(pending);
      return;
    }

    final String? cached = await widget.vault.readSavedUrl();

    await widget.tracker.spark();
    await Future.wait<void>(<Future<void>>[
      widget.tracker.awaitInstallData(seconds: 10),
      widget.tracker.awaitDeepLink(),
    ]);
    _bump(0.6);

    final GateVerdict verdict = await _queryGate();
    await _drainProgressTo(1.0);

    // A push tap that arrived during AppsFlyer / gate wait still wins.
    final String? latePush = await _takePendingPushUrl();
    if (latePush != null && latePush.isNotEmpty) {
      _openOverlay(latePush);
      return;
    }

    if (verdict.allowed && verdict.hasDestination) {
      // Let shouldOfferPushOptIn() decide — do NOT force-skip.
      // Skipping here is what breaks the 3-day cooldown after "Skip".
      _openOverlay(verdict.destination!);
    } else if (cached != null && cached.isNotEmpty) {
      _openOverlay(cached);
    } else {
      _goOffline();
    }
  }

  Future<void> _runNative({required double from}) async {
    _bump(max(from, 0.2), 'Loading profile');
    await GameData.instance.load();
    _bump(max(from, 0.32));

    _bump(_target, 'Preparing audio');
    await Sfx.instance.init();
    _bump(0.42);

    _bump(_target, 'Loading neon world');
    await Sprites.instance.load(onProgress: (double p) {
      // Sprites is the heaviest phase — spread it across 0.42 → 0.92.
      _bump(0.42 + 0.5 * p);
    });

    _bump(0.94, 'Finishing up');
    const List<String> warmup = <String>[
      LsShellAssets.gameName,
      'assets/Lucky_Spark_gameplay_assets/Main_Menu_Background_asset.webp',
      'assets/Lucky_Spark_gameplay_assets/Shop_Background_asset.webp',
      'assets/Lucky_Spark_gameplay_assets/Challenge_Background_asset.webp',
    ];
    for (int i = 0; i < warmup.length; i++) {
      if (!mounted) return;
      try {
        await precacheImage(AssetImage(warmup[i]), context);
      } catch (_) {}
      _bump(0.94 + 0.06 * ((i + 1) / warmup.length));
    }
    await _drainProgressTo(1.0);
    _openNative();
  }

  Future<String?> _takePendingPushUrl() async {
    final String? live = widget.pushes.takeColdUrl();
    if (live != null && live.isNotEmpty) {
      // holdIncoming() wrote to SecureStorage in the background — delete it
      // so the next normal launch does NOT replay the same push URL.
      unawaited(widget.vault.stashPendingUrl(null));
      return live;
    }
    try {
      return await widget.vault
          .takePendingUrl()
          .timeout(const Duration(seconds: 2));
    } catch (_) {
      return null;
    }
  }

  Future<GateVerdict> _queryGate() async {
    final String locale = Platform.localeName.replaceAll('-', '_');
    final Map<String, dynamic> body = await widget.tracker.composeBody(
      locale: locale,
      pushToken: widget.pushes.token,
    );
    return widget.gateway.query(body);
  }

  void _repostGateOnTokenSwap(String token) async {
    final String locale = Platform.localeName.replaceAll('-', '_');
    final Map<String, dynamic> body = await widget.tracker.composeBody(
      locale: locale,
      pushToken: token,
    );
    // Fire-and-forget — the fresh token is now part of the record; the
    // backend can target this device for pushes going forward.
    widget.gateway.query(body);
  }

  // ────────────────────────────────────────────────────────────
  // Routing
  // ────────────────────────────────────────────────────────────

  // Route into the live-events portal: show the push-invite screen
  // if the vault flags a fresh session, otherwise go straight to
  // SparkPortal. No skipInvite flag — pending push URLs take the
  // same path so users always see the invite when it is due.
  void _openOverlay(String url) {
    if (_navigated || !mounted) return;
    _navigated = true;

    if (widget.vault.shouldOfferPushOptIn()) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => PushOptInPage(
            vault: widget.vault,
            pushes: widget.pushes,
            netSensor: widget.netSensor,
            overlayUrl: url,
          ),
        ),
      );
    } else {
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
  }

  Future<void> _openNative() async {
    if (_navigated || !mounted) return;
    _navigated = true;
    // Native mode never opens the portal, even on a later push tap:
    // once the boot machine decided this install is native-only,
    // that decision is permanent.
    widget.pushes.onUrlIntent = null;
    // The native game is portrait-only.
    await SystemChrome.setPreferredOrientations(<DeviceOrientation>[
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 400),
        pageBuilder: (_, Animation<double> a, _) => FadeTransition(
          opacity: a,
          child: const MainMenuScreen(),
        ),
      ),
    );
  }

  void _goOffline() {
    if (_navigated || !mounted) return;
    _navigated = true;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => NoWifiPage(
          onRetryBuild: (_) => SparkRouter(
            vault: widget.vault,
            netSensor: widget.netSensor,
            tracker: widget.tracker,
            gateway: widget.gateway,
            pushes: widget.pushes,
          ),
        ),
      ),
    );
  }

  // ────────────────────────────────────────────────────────────
  // UI
  // ────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LsColors.bgDeep,
      body: OrientationBuilder(
        builder: (BuildContext ctx, Orientation orientation) {
          final bool portrait = orientation == Orientation.portrait;
          return Stack(
            fit: StackFit.expand,
            children: <Widget>[
              // AnimatedSwitcher fades between portrait/landscape
              // backgrounds on rotation instead of snapping abruptly.
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
                child: Image.asset(
                  key: ValueKey<bool>(portrait),
                  portrait
                      ? LsShellAssets.verticalLoading
                      : LsShellAssets.horizontalLoading,
                  fit: BoxFit.cover,
                  alignment: Alignment.center,
                  width: double.infinity,
                  height: double.infinity,
                ),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: <Color>[
                      Colors.transparent,
                      Colors.black.withValues(alpha: portrait ? 0.55 : 0.7),
                    ],
                    stops: const <double>[0.55, 1.0],
                  ),
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: portrait ? 30 : 90,
                    vertical: portrait ? 34 : 18,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: <Widget>[
                      _ProgressStripe(
                        value: _shown,
                        height: portrait ? 20 : 16,
                      ),
                      SizedBox(height: portrait ? 14 : 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          AnimatedBuilder(
                            animation: _dots,
                            builder: (BuildContext c, _) {
                              final int n = (_dots.value * 4).floor() % 4;
                              return Text(
                                '$_stage${'.' * n}',
                                style: LsText.body(
                                  portrait ? 15 : 13,
                                  color: Colors.white70,
                                ),
                              );
                            },
                          ),
                          Text(
                            '${(_shown * 100).floor()}%',
                            style: LsText.body(
                              portrait ? 17 : 15,
                              color: LsColors.gold,
                              weight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Neon progress bar that fills strictly left-to-right, mirrors the
/// palette used elsewhere in Lucky Spark.
class _ProgressStripe extends StatelessWidget {
  const _ProgressStripe({required this.value, required this.height});

  final double value;
  final double height;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext c, BoxConstraints box) {
        final double filled = box.maxWidth * value.clamp(0.0, 1.0);
        return Container(
          height: height,
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(height),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.45),
              width: 1.4,
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: LsColors.purple.withValues(alpha: 0.5),
                blurRadius: 18,
                spreadRadius: -3,
              ),
            ],
          ),
          child: Stack(
            children: <Widget>[
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  width: filled,
                  height: height,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(height),
                    gradient: const LinearGradient(
                      colors: <Color>[
                        LsColors.cyan,
                        LsColors.purple,
                        LsColors.magenta,
                        LsColors.gold,
                      ],
                    ),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: LsColors.gold.withValues(alpha: 0.65),
                        blurRadius: 12,
                      ),
                    ],
                  ),
                ),
              ),
              Align(
                alignment: Alignment.topLeft,
                child: Container(
                  margin: EdgeInsets.symmetric(
                    horizontal: height * 0.3,
                    vertical: height * 0.2,
                  ),
                  width: max(0, filled - height * 0.6),
                  height: height * 0.22,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(height),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
