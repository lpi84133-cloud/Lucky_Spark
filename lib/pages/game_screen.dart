import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../heart/audio.dart';
import '../heart/game_data.dart';
import '../heart/sprites.dart';
import '../heart/theme.dart';
import '../arcade/engine.dart';
import '../arcade/painter.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.zone});
  final ZoneDef zone;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin {
  late GameEngine _engine;
  late final Ticker _ticker;
  final ValueNotifier<int> _frame = ValueNotifier(0);
  Duration _last = Duration.zero;
  bool _over = false;

  @override
  void initState() {
    super.initState();
    _engine = _createEngine();
    _ticker = createTicker(_onTick)..start();
  }

  GameEngine _createEngine() {
    final engine = GameEngine(zone: widget.zone)..start();
    engine.onGameOver = _handleGameOver;
    return engine;
  }

  void _onTick(Duration elapsed) {
    final dt = _last == Duration.zero
        ? 0.0
        : (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    if (_engine.phase == GamePhase.running) {
      _engine.update(dt);
    }
    _frame.value++;
  }

  void _handleGameOver() {
    if (_over) return;
    setState(() => _over = true);
  }

  @override
  void dispose() {
    _ticker.dispose();
    _frame.dispose();
    super.dispose();
  }

  void _onDragEnd(DragEndDetails d) {
    final v = d.primaryVelocity ?? 0;
    if (v < -80) {
      _engine.moveLeft();
    } else if (v > 80) {
      _engine.moveRight();
    }
  }

  void _onTapUp(TapUpDetails d, Size size) {
    if (d.localPosition.dx < size.width / 2) {
      _engine.moveLeft();
    } else {
      _engine.moveRight();
    }
  }

  @override
  Widget build(BuildContext context) {
    final bg = Sprites.instance.background(widget.zone.background);
    return Scaffold(
      backgroundColor: LsColors.bgDeep,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(constraints.maxWidth, constraints.maxHeight);
          return Stack(
            children: [
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onHorizontalDragEnd: _onDragEnd,
                  onTapUp: (d) => _onTapUp(d, size),
                  child: CustomPaint(
                    painter: GamePainter(
                      engine: _engine,
                      bg: bg,
                      skin: GameData.instance.selectedSkin,
                      repaint: _frame,
                    ),
                    size: size,
                  ),
                ),
              ),
              _buildHud(),
              if (_engine.phase == GamePhase.paused) _buildPause(),
              if (_over) _buildGameOver(),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHud() {
    return SafeArea(
      child: AnimatedBuilder(
        animation: _frame,
        builder: (context, _) {
          return Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    _statChip(Icons.social_distance,
                        '${_engine.distance.floor()} m', LsColors.cyan),
                    const SizedBox(width: 8),
                    _statChip(Icons.monetization_on, '${_engine.runCoins.floor()}',
                        LsColors.gold),
                    const Spacer(),
                    _statChip(Icons.local_fire_department, 'x${_engine.streak}',
                        LsColors.magenta),
                    const SizedBox(width: 8),
                    NeonIconButton(
                      icon: Icons.pause,
                      glow: LsColors.gold,
                      onTap: () {
                        Sfx.instance.play(Sfx.menuOpen);
                        setState(_engine.pause);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _chargeBar(),
                _powerRow(),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _statChip(IconData icon, String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: LsColors.bgPanel.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.6)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 6),
          Text(text, style: LsText.body(15, weight: FontWeight.w800)),
        ],
      ),
    );
  }

  Widget _chargeBar() {
    final c = _engine.charge.clamp(0.0, 1.0);
    final burst = _engine.bursting;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.bolt, color: LsColors.gold, size: 16),
            const SizedBox(width: 4),
            Text(burst ? 'LUCKY BURST!' : 'Lucky Charge',
                style: LsText.body(12,
                    color: burst ? LsColors.gold : Colors.white70)),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Stack(
            children: [
              Container(
                height: 14,
                color: Colors.black.withValues(alpha: 0.45),
              ),
              FractionallySizedBox(
                widthFactor: burst
                    ? (_engine.burstTimer /
                            (5 + GameData.instance.burstDurationBonus))
                        .clamp(0.0, 1.0)
                    : c,
                child: Container(
                  height: 14,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: burst
                          ? const [LsColors.gold, LsColors.goldSoft]
                          : const [LsColors.purple, LsColors.magenta, LsColors.gold],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: LsColors.gold.withValues(alpha: 0.6),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _powerRow() {
    final chips = <Widget>[];
    void add(String label, double timer, Color c) {
      if (timer > 0) {
        chips.add(Container(
          margin: const EdgeInsets.only(right: 6, top: 8),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: c.withValues(alpha: 0.22),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: c),
          ),
          child: Text('$label ${timer.ceil()}s',
              style: LsText.body(11, color: Colors.white)),
        ));
      }
    }

    if (_engine.hasShield) {
      chips.add(Container(
        margin: const EdgeInsets.only(right: 6, top: 8),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: LsColors.cyan.withValues(alpha: 0.22),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: LsColors.cyan),
        ),
        child: Text('SHIELD', style: LsText.body(11, color: Colors.white)),
      ));
    }
    add('MAGNET', _engine.magnetTimer, LsColors.gold);
    add('SHIELD', _engine.shieldTimer, LsColors.cyan);
    add('BOOST', _engine.boostTimer, LsColors.green);
    add('RUSH', _engine.rushTimer, LsColors.gold);
    add('SLOW', _engine.slowTimer, LsColors.cyan);
    return Wrap(children: chips);
  }

  Widget _buildPause() {
    return _overlay(
      title: 'Paused',
      children: [
        NeonButton(
          label: 'Resume',
          icon: Icons.play_arrow,
          colors: LsColors.goldGradient,
          onTap: () {
            Sfx.instance.play(Sfx.menuClose);
            setState(_engine.resume);
          },
        ),
        const SizedBox(height: 12),
        NeonButton(
          label: 'Restart',
          icon: Icons.refresh,
          colors: const [LsColors.cyan, LsColors.purple],
          textColor: Colors.white,
          onTap: _restart,
        ),
        const SizedBox(height: 12),
        NeonButton(
          label: 'Main Menu',
          icon: Icons.home,
          colors: const [LsColors.purple, LsColors.magenta],
          textColor: Colors.white,
          onTap: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }

  Widget _buildGameOver() {
    final reward = _engine.finalReward;
    return _overlay(
      title: 'Run Over',
      children: [
        _resultRow('Distance', '${_engine.distance.floor()} m'),
        _resultRow('Coins earned', '$reward'),
        _resultRow('Best streak', 'x${_engine.bestStreakThisRun}'),
        _resultRow('Lucky Bursts', '${_engine.burstsThisRun}'),
        if (_engine.newBest)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text('NEW BEST!',
                style: LsText.title(20, color: LsColors.gold)),
          ),
        const SizedBox(height: 18),
        NeonButton(
          label: 'Play Again',
          icon: Icons.replay,
          onTap: _restart,
        ),
        const SizedBox(height: 12),
        NeonButton(
          label: 'Main Menu',
          icon: Icons.home,
          colors: const [LsColors.purple, LsColors.magenta],
          textColor: Colors.white,
          onTap: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }

  Widget _resultRow(String k, String v) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(k, style: LsText.body(15, color: Colors.white70)),
          Text(v, style: LsText.body(16, weight: FontWeight.w800)),
        ],
      ),
    );
  }

  void _restart() {
    Sfx.instance.play(Sfx.buttonClick);
    setState(() {
      _over = false;
      _last = Duration.zero;
      _engine.onGameOver = null;
      _engine = _createEngine();
    });
  }

  Widget _overlay({required String title, required List<Widget> children}) {
    return Positioned.fill(
      child: Container(
        color: Colors.black.withValues(alpha: 0.62),
        child: Center(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: NeonPanel(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(title, style: LsText.title(30)),
                    const SizedBox(height: 18),
                    ...children,
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
