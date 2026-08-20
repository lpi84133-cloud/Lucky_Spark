import 'package:flutter/material.dart';

import '../heart/audio.dart';
import '../heart/game_data.dart';
import '../heart/theme.dart';
import '../bricks/common.dart';

class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key});

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  @override
  Widget build(BuildContext context) {
    final data = GameData.instance;
    return NeonBackground(
      asset: 'assets/Lucky_Spark_gameplay_assets/Shop_Background_asset.webp',
      scrim: 0.55,
      child: AnimatedBuilder(
        animation: data,
        builder: (context, _) {
          return Column(
            children: [
              const ScreenHeader(title: 'Upgrades', trailing: CoinBalance()),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(18, 6, 18, 24),
                  itemCount: GameData.upgrades.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, i) {
                    final u = GameData.upgrades[i];
                    final level = data.levelOf(u.id);
                    final cost = data.upgradeCost(u);
                    final maxed = cost < 0;
                    final affordable = !maxed && data.coins >= cost;
                    return NeonPanel(
                      glow: maxed ? LsColors.gold : LsColors.purple,
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(u.title,
                                    style: LsText.body(17,
                                        weight: FontWeight.w900)),
                              ),
                              Text('Lv $level/${u.maxLevel}',
                                  style: LsText.body(13,
                                      color: LsColors.cyan,
                                      weight: FontWeight.w800)),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(u.description,
                              style: LsText.body(12, color: Colors.white60)),
                          const SizedBox(height: 10),
                          _levelBar(level, u.maxLevel),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  maxed
                                      ? 'Fully upgraded'
                                      : 'Next: +${_fmt(u.perLevel)}${u.suffix}',
                                  style: LsText.body(12,
                                      color: maxed
                                          ? LsColors.gold
                                          : Colors.white70),
                                ),
                              ),
                              SizedBox(
                                width: 132,
                                child: NeonButton(
                                  label: maxed ? 'MAX' : '$cost',
                                  icon: maxed ? null : Icons.monetization_on,
                                  height: 44,
                                  fontSize: 15,
                                  enabled: affordable,
                                  colors: maxed
                                      ? const [
                                          LsColors.goldSoft,
                                          LsColors.gold
                                        ]
                                      : LsColors.goldGradient,
                                  onTap: () {
                                    if (data.buyUpgrade(u)) {
                                      Sfx.instance.play(Sfx.reward);
                                    }
                                  },
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  String _fmt(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toString();

  Widget _levelBar(int level, int maxLevel) {
    return Row(
      children: List.generate(maxLevel, (i) {
        final filled = i < level;
        return Expanded(
          child: Container(
            height: 8,
            margin: EdgeInsets.only(right: i == maxLevel - 1 ? 0 : 4),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
              gradient: filled
                  ? const LinearGradient(
                      colors: [LsColors.cyan, LsColors.magenta])
                  : null,
              color: filled ? null : Colors.white12,
            ),
          ),
        );
      }),
    );
  }
}
