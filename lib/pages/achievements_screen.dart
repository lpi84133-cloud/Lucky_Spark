import 'package:flutter/material.dart';

import '../heart/game_data.dart';
import '../heart/theme.dart';
import '../bricks/common.dart';

class AchievementsScreen extends StatelessWidget {
  const AchievementsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final data = GameData.instance;
    return NeonBackground(
      asset:
          'assets/Lucky_Spark_gameplay_assets/Run_Result_Background_asset.webp',
      scrim: 0.6,
      child: Column(
        children: [
          const ScreenHeader(title: 'Awards & Stats', trailing: CoinBalance()),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 6, 18, 24),
              children: [
                NeonPanel(
                  glow: LsColors.cyan,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Player Statistics',
                          style: LsText.body(16, weight: FontWeight.w900)),
                      const SizedBox(height: 12),
                      _row('Best distance', '${data.highDistance} m'),
                      _row('Total runs', '${data.totalRuns}'),
                      _row('Total distance', '${data.totalDistanceTravelled} m'),
                      _row('Coins earned', '${data.totalCoinsCollected}'),
                      _row('Best Spark Streak', 'x${data.bestStreak}'),
                      _row('Lucky Bursts', '${data.totalBursts}'),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text('Achievements',
                    style: LsText.body(16, weight: FontWeight.w900)),
                const SizedBox(height: 10),
                ...data.achievements.map((a) {
                  final unlocked = data.unlockedAchievements.contains(a.id);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: NeonPanel(
                      glow: unlocked ? LsColors.gold : LsColors.purple,
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: (unlocked
                                      ? LsColors.gold
                                      : Colors.white24)
                                  .withValues(alpha: 0.25),
                              border: Border.all(
                                color: unlocked
                                    ? LsColors.gold
                                    : Colors.white30,
                              ),
                            ),
                            child: Icon(
                              unlocked ? Icons.emoji_events : Icons.lock,
                              color: unlocked ? LsColors.gold : Colors.white54,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(a.title,
                                    style: LsText.body(15,
                                        weight: FontWeight.w800,
                                        color: unlocked
                                            ? Colors.white
                                            : Colors.white70)),
                                const SizedBox(height: 2),
                                Text(a.description,
                                    style: LsText.body(12,
                                        color: Colors.white54)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(String k, String v) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(k, style: LsText.body(13, color: Colors.white60)),
          Text(v, style: LsText.body(14, weight: FontWeight.w800)),
        ],
      ),
    );
  }
}
