import 'dart:io';

import 'package:flutter/material.dart';

import '../core/audio.dart';
import '../core/game_data.dart';
import '../core/theme.dart';

/// Full-screen neon background with a dark scrim for readability.
class NeonBackground extends StatelessWidget {
  const NeonBackground({
    super.key,
    required this.child,
    this.asset =
        'assets/Lucky_Spark_gameplay_assets/Main_Menu_Background_asset.webp',
    this.scrim = 0.45,
  });

  final Widget child;
  final String asset;
  final double scrim;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LsColors.bgDeep,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(asset, fit: BoxFit.cover),
          Container(color: Colors.black.withValues(alpha: scrim)),
          SafeArea(child: child),
        ],
      ),
    );
  }
}

/// Coin balance pill.
class CoinBalance extends StatelessWidget {
  const CoinBalance({super.key, this.compact = false});
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: GameData.instance,
      builder: (context, _) {
        return Container(
          padding: EdgeInsets.symmetric(
              horizontal: compact ? 10 : 14, vertical: compact ? 6 : 8),
          decoration: BoxDecoration(
            color: LsColors.bgPanel.withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: LsColors.gold.withValues(alpha: 0.7)),
            boxShadow: [
              BoxShadow(
                  color: LsColors.gold.withValues(alpha: 0.25), blurRadius: 14),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.monetization_on,
                  color: LsColors.gold, size: 20),
              const SizedBox(width: 6),
              Text('${GameData.instance.coins}',
                  style: LsText.body(compact ? 14 : 16,
                      weight: FontWeight.w900)),
            ],
          ),
        );
      },
    );
  }
}

/// Standard screen header with a back button and title.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({
    super.key,
    required this.title,
    this.trailing,
    this.onBack,
  });

  final String title;
  final Widget? trailing;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        children: [
          NeonIconButton(
            icon: Icons.arrow_back_ios_new,
            onTap: () {
              Sfx.instance.play(Sfx.menuClose);
              if (onBack != null) {
                onBack!();
              } else {
                Navigator.of(context).pop();
              }
            },
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(title,
                style: LsText.title(24), overflow: TextOverflow.ellipsis),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Round player avatar that falls back to a neon placeholder.
class AvatarCircle extends StatelessWidget {
  const AvatarCircle({super.key, required this.size, this.path});

  final double size;
  final String? path;

  @override
  Widget build(BuildContext context) {
    final file = path == null ? null : File(path!);
    final hasImage = file != null && file.existsSync();
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          colors: [LsColors.cyan, LsColors.purple, LsColors.magenta],
        ),
        boxShadow: [
          BoxShadow(
            color: LsColors.magenta.withValues(alpha: 0.45),
            blurRadius: 16,
            spreadRadius: -2,
          ),
        ],
      ),
      padding: const EdgeInsets.all(3),
      child: ClipOval(
        child: hasImage
            ? Image.file(file, fit: BoxFit.cover, width: size, height: size)
            : Container(
                color: LsColors.bgPanel,
                child: Icon(Icons.person,
                    color: Colors.white70, size: size * 0.55),
              ),
      ),
    );
  }
}
