import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../core/audio.dart';
import '../core/game_data.dart';
import '../core/sprites.dart';
import '../core/theme.dart';
import 'main_menu_screen.dart';

/// Startup screen. The bar is driven by the real initialization work
/// (preferences, audio engine, sprite decoding) — it only reaches 100% once
/// every task has actually finished, and then the menu opens immediately.
class LoadingScreen extends StatefulWidget {
  const LoadingScreen({super.key});

  @override
  State<LoadingScreen> createState() => _LoadingScreenState();
}

class _LoadingScreenState extends State<LoadingScreen>
    with SingleTickerProviderStateMixin {
  static const String _vertical =
      'assets/Lucky_Spark_additional_assets/Vertical_Loading_Screen.webp';
  static const String _horizontal =
      'assets/Lucky_Spark_additional_assets/Horizontal_Loading_Screen.webp';

  // Weight of each initialization stage in the overall progress.
  static const double _wData = 0.06;
  static const double _wAudio = 0.06;
  static const double _wSprites = 0.80;
  static const double _wWarmup = 0.08;

  double _target = 0; // real progress reported by the init pipeline
  double _shown = 0; // smoothed value drawn on screen
  String _stage = 'Starting up';
  bool _initDone = false;
  bool _navigated = false;

  late final Ticker _ticker;
  Duration _last = Duration.zero;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick)..start();
    WidgetsBinding.instance.addPostFrameCallback((_) => _runInit());
  }

  void _tick(Duration elapsed) {
    final dt = _last == Duration.zero
        ? 0.0
        : (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    if (_shown < _target) {
      // Move toward the real value: a steady minimum pace plus catch-up, and
      // never past the actual progress.
      final step = max(0.22, (_target - _shown) * 4.0) * dt;
      _shown = min(_target, _shown + step);
      setState(() {});
    }
    if (_initDone && _shown >= 1.0 && !_navigated) {
      _navigated = true;
      _goToMenu();
    }
  }

  Future<void> _runInit() async {
    // 1. Persistent player data.
    setState(() => _stage = 'Loading profile');
    await GameData.instance.load();
    _report(_wData);

    // 2. Audio engine.
    setState(() => _stage = 'Preparing audio');
    await Sfx.instance.init();
    _report(_wData + _wAudio);

    // 3. Decode every sprite used by the renderer.
    setState(() => _stage = 'Loading neon world');
    await Sprites.instance.load(onProgress: (p) {
      _report(_wData + _wAudio + _wSprites * p);
    });

    // 4. Warm up the images the menus display through the widget tree.
    setState(() => _stage = 'Finishing up');
    const warmup = [
      'assets/Lucky_Spark_additional_assets/Game_Name.webp',
      'assets/Lucky_Spark_gameplay_assets/Main_Menu_Background_asset.webp',
      'assets/Lucky_Spark_gameplay_assets/Shop_Background_asset.webp',
      'assets/Lucky_Spark_gameplay_assets/Challenge_Background_asset.webp',
    ];
    const base = _wData + _wAudio + _wSprites;
    for (var i = 0; i < warmup.length; i++) {
      if (!mounted) return;
      await precacheImage(AssetImage(warmup[i]), context);
      _report(base + _wWarmup * ((i + 1) / warmup.length));
    }
    // Everything is genuinely ready: pin the bar to an exact 100% so rounding
    // of the weights above can never leave it short of the finish.
    _report(1.0);
    _initDone = true;
  }

  void _report(double v) {
    if (!mounted) return;
    setState(() => _target = v.clamp(0.0, 1.0));
  }

  Future<void> _goToMenu() async {
    // The game itself is portrait-only; the loading screen is the one place
    // that supports both orientations.
    await SystemChrome.setPreferredOrientations(
        [DeviceOrientation.portraitUp, DeviceOrientation.portraitDown]);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 450),
        pageBuilder: (_, a, _) => FadeTransition(
          opacity: a,
          child: const MainMenuScreen(),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LsColors.bgDeep,
      body: OrientationBuilder(
        builder: (context, orientation) {
          final portrait = orientation == Orientation.portrait;
          return Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                portrait ? _vertical : _horizontal,
                fit: BoxFit.cover,
                alignment: Alignment.center,
              ),
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: portrait ? 0.55 : 0.7),
                    ],
                    stops: const [0.55, 1.0],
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
                    children: [
                      _ProgressBar(
                        value: _shown,
                        height: portrait ? 20 : 16,
                      ),
                      SizedBox(height: portrait ? 14 : 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _stage,
                            style: LsText.body(portrait ? 15 : 13,
                                color: Colors.white70),
                          ),
                          Text(
                            '${(_shown * 100).floor()}%',
                            style: LsText.body(portrait ? 17 : 15,
                                color: LsColors.gold,
                                weight: FontWeight.w900),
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

/// Neon progress bar that fills strictly from left to right.
class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.value, required this.height});

  final double value;
  final double height;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth;
        final filled = (w * value.clamp(0.0, 1.0));
        return Container(
          height: height,
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(height),
            border: Border.all(
                color: Colors.white.withValues(alpha: 0.45), width: 1.4),
            boxShadow: [
              BoxShadow(
                color: LsColors.purple.withValues(alpha: 0.5),
                blurRadius: 18,
                spreadRadius: -3,
              ),
            ],
          ),
          child: Stack(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  width: filled,
                  height: height,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(height),
                    gradient: const LinearGradient(
                      colors: [
                        LsColors.cyan,
                        LsColors.purple,
                        LsColors.magenta,
                        LsColors.gold,
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: LsColors.gold.withValues(alpha: 0.65),
                        blurRadius: 12,
                      ),
                    ],
                  ),
                ),
              ),
              // Glossy highlight.
              Align(
                alignment: Alignment.topLeft,
                child: Container(
                  margin: EdgeInsets.symmetric(
                      horizontal: height * 0.3, vertical: height * 0.2),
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
