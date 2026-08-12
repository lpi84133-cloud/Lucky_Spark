import 'package:flutter/material.dart';

/// Central palette + styling for the Premium Casual Neon look of Lucky Spark.
class LsColors {
  static const Color bgDeep = Color(0xFF0C0524);
  static const Color bgPanel = Color(0xFF190B3C);
  static const Color bgPanelSoft = Color(0xFF241056);

  static const Color purple = Color(0xFF7C3AED);
  static const Color magenta = Color(0xFFFF3DDA);
  static const Color cyan = Color(0xFF22D3EE);
  static const Color gold = Color(0xFFFFC629);
  static const Color goldSoft = Color(0xFFFFE082);
  static const Color green = Color(0xFF39FF88);
  static const Color danger = Color(0xFFFF4D6D);

  static const List<Color> goldGradient = [
    Color(0xFFFFE9A8),
    Color(0xFFFFC629),
    Color(0xFFF59E0B),
  ];

  static const List<Color> neonGradient = [
    Color(0xFF22D3EE),
    Color(0xFF7C3AED),
    Color(0xFFFF3DDA),
  ];
}

class LsText {
  static TextStyle title(double size,
      {Color color = Colors.white, double glow = 16}) {
    return TextStyle(
      fontSize: size,
      fontWeight: FontWeight.w900,
      color: color,
      letterSpacing: 1.2,
      height: 1.05,
      shadows: [
        Shadow(color: LsColors.magenta.withValues(alpha: 0.65), blurRadius: glow),
        Shadow(color: LsColors.cyan.withValues(alpha: 0.35), blurRadius: glow * 1.6),
      ],
    );
  }

  static TextStyle body(double size,
      {Color color = Colors.white, FontWeight weight = FontWeight.w600}) {
    return TextStyle(
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: 0.3,
    );
  }
}

/// A reusable glassy neon panel used across menus.
class NeonPanel extends StatelessWidget {
  const NeonPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.color = LsColors.bgPanel,
    this.glow = LsColors.purple,
    this.radius = 22,
  });

  final Widget child;
  final EdgeInsets padding;
  final Color color;
  final Color glow;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: glow.withValues(alpha: 0.55), width: 1.4),
        boxShadow: [
          BoxShadow(
            color: glow.withValues(alpha: 0.35),
            blurRadius: 24,
            spreadRadius: -4,
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Big glossy neon button.
class NeonButton extends StatefulWidget {
  const NeonButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.colors = LsColors.goldGradient,
    this.textColor = const Color(0xFF3A1E00),
    this.height = 60,
    this.fontSize = 20,
    this.enabled = true,
  });

  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final List<Color> colors;
  final Color textColor;
  final double height;
  final double fontSize;
  final bool enabled;

  @override
  State<NeonButton> createState() => _NeonButtonState();
}

class _NeonButtonState extends State<NeonButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.enabled;
    return GestureDetector(
      onTapDown: enabled ? (_) => setState(() => _down = true) : null,
      onTapCancel: enabled ? () => setState(() => _down = false) : null,
      onTapUp: enabled
          ? (_) {
              setState(() => _down = false);
              widget.onTap();
            }
          : null,
      child: AnimatedScale(
        scale: _down ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 90),
        child: Opacity(
          opacity: enabled ? 1 : 0.45,
          child: Container(
            height: widget.height,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: widget.colors,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: widget.colors.last.withValues(alpha: 0.55),
                  blurRadius: 18,
                  spreadRadius: -2,
                  offset: const Offset(0, 6),
                ),
              ],
              border: Border.all(color: Colors.white.withValues(alpha: 0.5), width: 1.2),
            ),
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.icon != null) ...[
                    Icon(widget.icon, color: widget.textColor, size: widget.fontSize + 4),
                    const SizedBox(width: 10),
                  ],
                  Text(
                    widget.label,
                    style: TextStyle(
                      fontSize: widget.fontSize,
                      fontWeight: FontWeight.w900,
                      color: widget.textColor,
                      letterSpacing: 0.6,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Small circular icon button (back, settings...).
class NeonIconButton extends StatelessWidget {
  const NeonIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.size = 46,
    this.glow = LsColors.cyan,
  });

  final IconData icon;
  final VoidCallback onTap;
  final double size;
  final Color glow;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: LsColors.bgPanel.withValues(alpha: 0.85),
          shape: BoxShape.circle,
          border: Border.all(color: glow.withValues(alpha: 0.7), width: 1.4),
          boxShadow: [
            BoxShadow(color: glow.withValues(alpha: 0.35), blurRadius: 14, spreadRadius: -2),
          ],
        ),
        child: Icon(icon, color: Colors.white, size: size * 0.5),
      ),
    );
  }
}
