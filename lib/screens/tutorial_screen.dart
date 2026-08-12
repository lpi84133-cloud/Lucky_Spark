import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../widgets/common.dart';

class _Rule {
  const _Rule(this.asset, this.title, this.text, this.color);
  final String asset;
  final String title;
  final String text;
  final Color color;
}

const String _gp = 'assets/Lucky_Spark_gameplay_assets/';

class TutorialScreen extends StatelessWidget {
  const TutorialScreen({super.key});

  static const List<_Rule> _rules = [
    _Rule(
      '${_gp}Main_Golden_Coin_asset.webp',
      'Your golden coin',
      'The coin runs forward on its own. Swipe left or right — or tap the left '
          'and right side of the screen — to change lane.',
      LsColors.gold,
    ),
    _Rule(
      '${_gp}Golden_Coin_Set_asset.webp',
      'Collect coins',
      'Coins are the currency you spend on permanent upgrades between runs.',
      LsColors.gold,
    ),
    _Rule(
      '${_gp}Four_Leaf_Clover_asset.webp',
      'Clover, stars and crystals',
      'Special pickups fill the Lucky Charge bar. Crystals give the biggest '
          'boost, but they sit on the risky lanes.',
      LsColors.green,
    ),
    _Rule(
      '${_gp}Lucky_Burst_Effect_asset.webp',
      'Lucky Burst',
      'A full Lucky Charge bar triggers Lucky Burst: you become invincible, '
          'coins are pulled toward you and weak obstacles shatter for bonus '
          'coins.',
      LsColors.magenta,
    ),
    _Rule(
      '${_gp}Brand_R_Letter_asset.webp',
      'The R symbol',
      'Grabbing the R grants a protective shield that absorbs one collision.',
      LsColors.purple,
    ),
    _Rule(
      '${_gp}Neon_Barrier_Set_asset.webp',
      'Avoid the obstacles',
      'Barriers, energy blocks, rotating blades and lasers end your run on '
          'contact — unless a shield or Lucky Burst is active.',
      LsColors.danger,
    ),
    _Rule(
      '${_gp}Neon_Energy_Ring_asset.webp',
      'Spark Streak',
      'Dodging obstacles, passing energy rings and grabbing pickups build your '
          'Spark Streak, which multiplies the coins you earn. A crash resets it.',
      LsColors.cyan,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return NeonBackground(
      asset: '${_gp}Neon_Garden_Background_asset.webp',
      scrim: 0.62,
      child: Column(
        children: [
          const ScreenHeader(title: 'How to play'),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(18, 6, 18, 24),
              itemCount: _rules.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, i) {
                final r = _rules[i];
                return NeonPanel(
                  glow: r.color,
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 62,
                        height: 62,
                        child: Image.asset(r.asset, fit: BoxFit.contain),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(r.title,
                                style: LsText.body(16,
                                    weight: FontWeight.w900, color: r.color)),
                            const SizedBox(height: 5),
                            Text(r.text,
                                style: LsText.body(13,
                                    color: Colors.white70,
                                    weight: FontWeight.w500)),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
