import 'package:flutter/material.dart';

import '../heart/audio.dart';
import '../heart/game_data.dart';
import '../heart/theme.dart';
import '../bricks/common.dart';
import 'game_screen.dart';

class ZoneSelectScreen extends StatelessWidget {
  const ZoneSelectScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final data = GameData.instance;
    return NeonBackground(
      asset:
          'assets/Lucky_Spark_gameplay_assets/Challenge_Background_asset.webp',
      scrim: 0.55,
      child: Column(
        children: [
          const ScreenHeader(title: 'Select Zone', trailing: CoinBalance()),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Text(
              'Each zone raises the speed, the obstacle density and the rewards.',
              style: LsText.body(13, color: Colors.white60),
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(18, 6, 18, 24),
              itemCount: GameData.zones.length,
              separatorBuilder: (_, _) => const SizedBox(height: 14),
              itemBuilder: (context, i) {
                final zone = GameData.zones[i];
                final unlocked = data.isZoneUnlocked(zone);
                return _ZoneCard(
                  zone: zone,
                  unlocked: unlocked,
                  best: data.highDistance,
                  onTap: () {
                    if (!unlocked) return;
                    Sfx.instance.play(Sfx.portal);
                    Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => GameScreen(zone: zone),
                    ));
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ZoneCard extends StatelessWidget {
  const _ZoneCard({
    required this.zone,
    required this.unlocked,
    required this.best,
    required this.onTap,
  });

  final ZoneDef zone;
  final bool unlocked;
  final int best;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tint = Color(zone.tint);
    return GestureDetector(
      onTap: onTap,
      child: Opacity(
        opacity: unlocked ? 1 : 0.62,
        child: Container(
          height: 132,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: tint.withValues(alpha: 0.7), width: 1.5),
            boxShadow: [
              BoxShadow(
                  color: tint.withValues(alpha: 0.3),
                  blurRadius: 20,
                  spreadRadius: -6),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(zone.background, fit: BoxFit.cover),
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      Colors.black.withValues(alpha: 0.78),
                      Colors.black.withValues(alpha: 0.25),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(zone.name, style: LsText.title(21, glow: 10)),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              _tag('Speed x${zone.speedScale}', tint),
                              const SizedBox(width: 6),
                              _tag('Density x${zone.densityScale}', tint),
                            ],
                          ),
                          const SizedBox(height: 8),
                          if (!unlocked)
                            Row(
                              children: [
                                const Icon(Icons.lock,
                                    size: 14, color: Colors.white70),
                                const SizedBox(width: 5),
                                Text(
                                  'Reach ${zone.unlockDistance} m to unlock '
                                  '(best $best m)',
                                  style: LsText.body(11,
                                      color: Colors.white70),
                                ),
                              ],
                            )
                          else
                            Text('Tap to start a run',
                                style: LsText.body(12, color: tint)),
                        ],
                      ),
                    ),
                    Icon(
                      unlocked ? Icons.play_circle_fill : Icons.lock_outline,
                      color: unlocked ? tint : Colors.white54,
                      size: 44,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tag(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.6)),
      ),
      child: Text(text, style: LsText.body(10, color: Colors.white)),
    );
  }
}
