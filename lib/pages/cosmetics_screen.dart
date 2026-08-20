import 'package:flutter/material.dart';

import '../heart/audio.dart';
import '../heart/game_data.dart';
import '../heart/theme.dart';
import '../bricks/common.dart';

class CosmeticsScreen extends StatefulWidget {
  const CosmeticsScreen({super.key});

  @override
  State<CosmeticsScreen> createState() => _CosmeticsScreenState();
}

class _CosmeticsScreenState extends State<CosmeticsScreen> {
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
              const ScreenHeader(title: 'Your Coin', trailing: CoinBalance()),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Text(
                  'Pick the coin you run with. Cosmetic only — it does not '
                  'change the gameplay balance.',
                  style: LsText.body(13, color: Colors.white60),
                ),
              ),
              const SizedBox(height: 14),
              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 14,
                    crossAxisSpacing: 14,
                    childAspectRatio: 0.78,
                  ),
                  itemCount: GameData.skins.length,
                  itemBuilder: (context, i) {
                    final skin = GameData.skins[i];
                    final owned = data.unlockedSkins.contains(skin.id);
                    final selected = data.selectedSkin == skin.id;
                    return GestureDetector(
                      onTap: () {
                        if (owned) {
                          Sfx.instance.play(Sfx.buttonClick);
                          data.selectSkin(skin.id);
                        } else if (data.buySkin(skin)) {
                          Sfx.instance.play(Sfx.reward);
                        }
                      },
                      child: NeonPanel(
                        glow: selected ? LsColors.gold : LsColors.purple,
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          children: [
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.all(6),
                                child: Image.asset(skin.asset,
                                    fit: BoxFit.contain),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(skin.name,
                                style:
                                    LsText.body(14, weight: FontWeight.w800)),
                            const SizedBox(height: 8),
                            if (selected)
                              _badge('SELECTED', LsColors.gold)
                            else if (owned)
                              _badge('TAP TO USE', LsColors.cyan)
                            else
                              _badge('${skin.price} coins',
                                  data.coins >= skin.price
                                      ? LsColors.green
                                      : LsColors.danger),
                          ],
                        ),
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

  Widget _badge(String text, Color color) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.8)),
      ),
      child: Text(text,
          textAlign: TextAlign.center,
          style: LsText.body(11, color: Colors.white, weight: FontWeight.w800)),
    );
  }
}
