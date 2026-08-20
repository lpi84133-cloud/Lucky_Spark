import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Big gradient action button used across the portal-adjacent screens
/// (offline, push-opt-in). Kept visually distinct from the native
/// arcade's `NeonButton` so the portal-adjacent screens have their own
/// identity while still fitting the Lucky Spark neon palette.
///
/// The label uses `height: 1.0` + `crossAxisAlignment.center` explicitly
/// to eliminate baseline drift on Android Roboto vs. iOS SF fallback.
class LsPillButton extends StatefulWidget {
  const LsPillButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.width,
    this.height = 54,
    this.compact = false,
    this.colors = LsColors.goldGradient,
    this.textColor = const Color(0xFF2A1600),
  });

  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final double? width;
  final double height;
  final bool compact;
  final List<Color> colors;
  final Color textColor;

  @override
  State<LsPillButton> createState() => _LsPillButtonState();
}

class _LsPillButtonState extends State<LsPillButton> {
  double _scale = 1.0;

  @override
  Widget build(BuildContext context) {
    final double fontSize = widget.compact ? 15 : 17;

    return GestureDetector(
      onTapDown: (_) => setState(() => _scale = 0.95),
      onTapCancel: () => setState(() => _scale = 1.0),
      onTapUp: (_) {
        setState(() => _scale = 1.0);
        widget.onTap();
      },
      child: AnimatedScale(
        scale: _scale,
        duration: const Duration(milliseconds: 90),
        child: Container(
          width: widget.width,
          height: widget.compact ? 44 : widget.height,
          padding: const EdgeInsets.symmetric(horizontal: 24),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: widget.colors,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.55),
              width: 1.4,
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: widget.colors.last.withValues(alpha: 0.55),
                blurRadius: 18,
                spreadRadius: -2,
                offset: const Offset(0, 5),
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.28),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              if (widget.icon != null) ...<Widget>[
                Icon(widget.icon, color: widget.textColor, size: fontSize + 4),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Text(
                  widget.label,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: widget.textColor,
                    fontSize: fontSize,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.4,
                    height: 1.0,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Alternative gradient palette for the "Skip" button on the push-opt-in
/// screen. Same gradient family as the primary button so the two never
/// feel like a real button + a text link — keeping the two options
/// visually equal-weight.
class LsGhostPillButton extends StatelessWidget {
  const LsGhostPillButton({
    super.key,
    required this.label,
    required this.onTap,
    this.width,
    this.height = 54,
    this.compact = false,
  });

  final String label;
  final VoidCallback onTap;
  final double? width;
  final double height;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return LsPillButton(
      label: label,
      onTap: onTap,
      width: width,
      height: height,
      compact: compact,
      // Deep-neon palette — darker cousin of the gold gradient, keeps
      // 4.5:1 contrast against the artwork's brightest region.
      colors: const <Color>[
        Color(0xFF3B1E7D),
        Color(0xFF7C3AED),
        Color(0xFFFF3DDA),
      ],
      textColor: Colors.white,
    );
  }
}
