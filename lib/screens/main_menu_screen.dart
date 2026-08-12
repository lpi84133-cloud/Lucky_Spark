import 'package:flutter/material.dart';

import '../core/audio.dart';
import '../core/game_data.dart';
import '../core/theme.dart';
import '../widgets/common.dart';
import 'achievements_screen.dart';
import 'cosmetics_screen.dart';
import 'info_screen.dart';
import 'profile_screen.dart';
import 'settings_screen.dart';
import 'shop_screen.dart';
import 'tutorial_screen.dart';
import 'zone_select_screen.dart';

class MainMenuScreen extends StatefulWidget {
  const MainMenuScreen({super.key});

  @override
  State<MainMenuScreen> createState() => _MainMenuScreenState();
}

class _MainMenuScreenState extends State<MainMenuScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _float;

  @override
  void initState() {
    super.initState();
    _float = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _float.dispose();
    super.dispose();
  }

  void _open(Widget page) {
    Sfx.instance.play(Sfx.menuOpen);
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => page))
        .then((_) => setState(() {}));
  }

  @override
  Widget build(BuildContext context) {
    final data = GameData.instance;
    return NeonBackground(
      scrim: 0.35,
      child: AnimatedBuilder(
        animation: data,
        builder: (context, _) {
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => _open(const ProfileScreen()),
                      child: Row(
                        children: [
                          AvatarCircle(size: 46, path: data.avatarPath),
                          const SizedBox(width: 10),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 110),
                            child: Text(
                              data.playerName,
                              overflow: TextOverflow.ellipsis,
                              style: LsText.body(15, weight: FontWeight.w800),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    const CoinBalance(),
                  ],
                ),
              ),
              Expanded(
                child: Center(
                  child: AnimatedBuilder(
                    animation: _float,
                    builder: (context, child) {
                      return Transform.translate(
                        offset: Offset(0, -6 + _float.value * 12),
                        child: child,
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 22),
                      child: Image.asset(
                        'assets/Lucky_Spark_additional_assets/Game_Name.webp',
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(26, 0, 26, 10),
                child: Column(
                  children: [
                    _bestRow(data),
                    const SizedBox(height: 14),
                    NeonButton(
                      label: 'PLAY',
                      icon: Icons.play_arrow_rounded,
                      height: 66,
                      fontSize: 24,
                      onTap: () => _open(const ZoneSelectScreen()),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: NeonButton(
                            label: 'UPGRADES',
                            icon: Icons.trending_up,
                            fontSize: 15,
                            height: 54,
                            colors: const [LsColors.cyan, LsColors.purple],
                            textColor: Colors.white,
                            onTap: () => _open(const ShopScreen()),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: NeonButton(
                            label: 'COINS',
                            icon: Icons.auto_awesome,
                            fontSize: 15,
                            height: 54,
                            colors: const [LsColors.purple, LsColors.magenta],
                            textColor: Colors.white,
                            onTap: () => _open(const CosmeticsScreen()),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _smallAction(Icons.emoji_events, 'Awards',
                            () => _open(const AchievementsScreen())),
                        const SizedBox(width: 14),
                        _smallAction(Icons.settings, 'Settings',
                            () => _open(const SettingsScreen())),
                        const SizedBox(width: 14),
                        _smallAction(Icons.help_outline, 'How to play',
                            () => _open(const TutorialScreen())),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _link('Privacy Policy',
                            () => _open(const InfoScreen(page: InfoPage.privacy))),
                        Text('  •  ',
                            style: LsText.body(12, color: Colors.white38)),
                        _link('Support',
                            () => _open(const InfoScreen(page: InfoPage.support))),
                      ],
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

  Widget _bestRow(GameData data) {
    return NeonPanel(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      glow: LsColors.cyan,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _stat('BEST', '${data.highDistance} m', LsColors.cyan),
          Container(width: 1, height: 26, color: Colors.white24),
          _stat('RUNS', '${data.totalRuns}', LsColors.magenta),
          Container(width: 1, height: 26, color: Colors.white24),
          _stat('STREAK', 'x${data.bestStreak}', LsColors.gold),
        ],
      ),
    );
  }

  Widget _stat(String label, String value, Color color) {
    return Column(
      children: [
        Text(label, style: LsText.body(11, color: Colors.white54)),
        const SizedBox(height: 2),
        Text(value,
            style: LsText.body(16, color: color, weight: FontWeight.w900)),
      ],
    );
  }

  Widget _smallAction(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          NeonIconButton(icon: icon, onTap: onTap, size: 44),
          const SizedBox(height: 4),
          Text(label, style: LsText.body(11, color: Colors.white70)),
        ],
      ),
    );
  }

  Widget _link(String text, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Text(
        text,
        style: LsText.body(12, color: Colors.white60).copyWith(
          decoration: TextDecoration.underline,
          decorationColor: Colors.white38,
        ),
      ),
    );
  }
}
