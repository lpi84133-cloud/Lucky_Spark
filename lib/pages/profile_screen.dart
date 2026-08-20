import 'package:flutter/material.dart';

import '../heart/audio.dart';
import '../heart/game_data.dart';
import '../heart/theme.dart';
import '../bricks/common.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _editName(BuildContext context) async {
    final controller =
        TextEditingController(text: GameData.instance.playerName);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: LsColors.bgPanel,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Player name',
            style: LsText.body(18, weight: FontWeight.w900)),
        content: TextField(
          controller: controller,
          maxLength: 16,
          style: LsText.body(16),
          decoration: InputDecoration(
            counterStyle: LsText.body(11, color: Colors.white38),
            enabledBorder: const UnderlineInputBorder(
                borderSide: BorderSide(color: Colors.white24)),
            focusedBorder: const UnderlineInputBorder(
                borderSide: BorderSide(color: LsColors.cyan)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('Cancel', style: LsText.body(14, color: Colors.white60)),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text),
            child: Text('Save', style: LsText.body(14, color: LsColors.gold)),
          ),
        ],
      ),
    );
    if (result != null) {
      GameData.instance.setPlayerName(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = GameData.instance;
    return NeonBackground(
      scrim: 0.5,
      child: AnimatedBuilder(
        animation: data,
        builder: (context, _) {
          return Column(
            children: [
              const ScreenHeader(title: 'Profile', trailing: CoinBalance()),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(22, 8, 22, 28),
                  children: [
                    Center(
                      child: AvatarCircle(size: 96),
                    ),
                    const SizedBox(height: 16),
                    Center(
                      child: GestureDetector(
                        onTap: () {
                          Sfx.instance.play(Sfx.menuOpen);
                          _editName(context);
                        },
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(data.playerName, style: LsText.title(26)),
                            const SizedBox(width: 8),
                            const Icon(Icons.edit,
                                size: 18, color: Colors.white54),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    NeonPanel(
                      glow: LsColors.cyan,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Career',
                              style:
                                  LsText.body(16, weight: FontWeight.w900)),
                          const SizedBox(height: 10),
                          _row('Best distance', '${data.highDistance} m'),
                          _row('Runs completed', '${data.totalRuns}'),
                          _row('Coins earned', '${data.totalCoinsCollected}'),
                          _row('Best Spark Streak', 'x${data.bestStreak}'),
                          _row('Awards',
                              '${data.unlockedAchievements.length}/${data.achievements.length}'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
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
