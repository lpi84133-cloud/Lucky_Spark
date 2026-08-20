import 'package:flutter/material.dart';

import '../heart/audio.dart';
import '../heart/game_data.dart';
import '../heart/theme.dart';
import '../bricks/common.dart';
import 'info_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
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
              const ScreenHeader(title: 'Settings'),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(18, 6, 18, 24),
                  children: [
                    NeonPanel(
                      glow: LsColors.cyan,
                      child: Column(
                        children: [
                          _toggle(
                            'Sound effects',
                            'Coin pickups, Lucky Burst, collisions.',
                            data.soundOn,
                            (v) {
                              data.setSound(v);
                              if (v) Sfx.instance.play(Sfx.buttonClick);
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    NeonPanel(
                      glow: LsColors.purple,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('About',
                              style: LsText.body(16, weight: FontWeight.w900)),
                          const SizedBox(height: 10),
                          _linkRow('Privacy Policy', Icons.privacy_tip_outlined,
                              () {
                            Sfx.instance.play(Sfx.menuOpen);
                            Navigator.of(context).push(MaterialPageRoute(
                              builder: (_) =>
                                  const InfoScreen(page: InfoPage.privacy),
                            ));
                          }),
                          _linkRow('Support', Icons.support_agent, () {
                            Sfx.instance.play(Sfx.menuOpen);
                            Navigator.of(context).push(MaterialPageRoute(
                              builder: (_) =>
                                  const InfoScreen(page: InfoPage.support),
                            ));
                          }),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Version',
                                  style: LsText.body(13,
                                      color: Colors.white60)),
                              Text('1.0.0',
                                  style: LsText.body(13,
                                      weight: FontWeight.w700)),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    NeonPanel(
                      glow: LsColors.danger,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Progress',
                              style: LsText.body(16, weight: FontWeight.w900)),
                          const SizedBox(height: 6),
                          Text(
                            'Resets coins, upgrades, records and awards stored '
                            'on this device.',
                            style: LsText.body(12, color: Colors.white60),
                          ),
                          const SizedBox(height: 12),
                          NeonButton(
                            label: 'RESET PROGRESS',
                            icon: Icons.restart_alt,
                            height: 48,
                            fontSize: 15,
                            colors: const [Color(0xFFFF7A8A), LsColors.danger],
                            textColor: Colors.white,
                            onTap: _confirmReset,
                          ),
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

  Widget _toggle(
      String title, String subtitle, bool value, ValueChanged<bool> onChanged) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: LsText.body(15, weight: FontWeight.w800)),
              const SizedBox(height: 2),
              Text(subtitle, style: LsText.body(12, color: Colors.white54)),
            ],
          ),
        ),
        Switch(
          value: value,
          onChanged: onChanged,
          activeThumbColor: LsColors.gold,
          activeTrackColor: LsColors.gold.withValues(alpha: 0.4),
        ),
      ],
    );
  }

  Widget _linkRow(String label, IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 11),
        child: Row(
          children: [
            Icon(icon, size: 20, color: LsColors.cyan),
            const SizedBox(width: 12),
            Expanded(
                child: Text(label,
                    style: LsText.body(14, weight: FontWeight.w700))),
            const Icon(Icons.chevron_right, color: Colors.white38),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmReset() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: LsColors.bgPanel,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20)),
        title: Text('Reset progress?',
            style: LsText.body(18, weight: FontWeight.w900)),
        content: Text(
          'All coins, upgrades, records and awards will be erased. '
          'This cannot be undone.',
          style: LsText.body(14, color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child:
                Text('Cancel', style: LsText.body(14, color: Colors.white60)),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child:
                Text('Reset', style: LsText.body(14, color: LsColors.danger)),
          ),
        ],
      ),
    );
    if (ok == true) {
      await GameData.instance.resetProgress();
      if (mounted) setState(() {});
    }
  }
}
