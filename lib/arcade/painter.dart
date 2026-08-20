import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../heart/sprites.dart';
import 'engine.dart';

/// Renders the 2.5D perspective runner using cached sprites.
class GamePainter extends CustomPainter {
  GamePainter({
    required this.engine,
    required this.bg,
    required this.skin,
    required Listenable repaint,
  }) : super(repaint: repaint);

  final GameEngine engine;
  final ui.Image bg;
  final int skin;
  final Sprites s = Sprites.instance;

  // Perspective anchors (fractions of height).
  static const double _horizon = 0.17;
  static const double _playerY = 0.80;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Screen shake.
    if (engine.shake > 0) {
      final rng = Random(engine.time.hashCode);
      final mag = engine.shake * 7;
      canvas.translate((rng.nextDouble() - 0.5) * mag,
          (rng.nextDouble() - 0.5) * mag);
    }

    _drawBackground(canvas, size);
    _drawRoad(canvas, size);

    // Sort objects far -> near for correct overlap.
    final objs = List<GameObject>.from(engine.objects)
      ..sort((a, b) => a.z.compareTo(b.z));
    for (final o in objs) {
      _drawObject(canvas, size, o);
    }

    _drawPlayer(canvas, size);
    _drawEffects(canvas, size);

    // Burst vignette.
    if (engine.bursting) {
      final p = Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.transparent,
            const Color(0xFFFFC629).withValues(alpha: 0.18),
          ],
          stops: const [0.6, 1.0],
        ).createShader(Rect.fromLTWH(0, 0, w, h));
      canvas.drawRect(Rect.fromLTWH(0, 0, w, h), p);
    }
  }

  // ---- projection ----
  double _p(double z) => pow(z.clamp(0, 1.2), 1.7).toDouble();

  double _yAt(double z, Size size) {
    final hy = size.height * _horizon;
    final py = size.height * _playerY;
    return hy + (py - hy) * _p(z);
  }

  double _scaleAt(double z) => 0.16 + 0.92 * _p(z);

  double _laneGap(double z, Size size) => size.width * 0.30 * _scaleAt(z);

  double _xAt(double lane, double z, Size size) =>
      size.width / 2 + (lane - 1) * _laneGap(z, size);

  void _drawBackground(Canvas canvas, Size size) {
    // Cover-crop the source so the artwork keeps its aspect ratio.
    final iw = bg.width.toDouble();
    final ih = bg.height.toDouble();
    final targetAspect = size.width / size.height;
    double sw = iw;
    double sh = ih;
    if (iw / ih > targetAspect) {
      sw = ih * targetAspect;
    } else {
      sh = iw / targetAspect;
    }
    final src = Rect.fromLTWH((iw - sw) / 2, (ih - sh) / 2, sw, sh);
    final dst = Rect.fromLTWH(0, 0, size.width, size.height);
    final paint = Paint()..filterQuality = FilterQuality.medium;
    canvas.drawImageRect(bg, src, dst, paint);
    // darken lower area for readability
    final grad = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.black.withValues(alpha: 0.0),
          Colors.black.withValues(alpha: 0.28),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), grad);
  }

  void _drawRoad(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final topY = _yAt(0, size);
    final botY = _yAt(1, size);
    final topHalf = _laneGap(0, size) * 1.5;
    final botHalf = _laneGap(1, size) * 1.5;

    // Road surface trapezoid.
    final path = Path()
      ..moveTo(cx - topHalf, topY)
      ..lineTo(cx + topHalf, topY)
      ..lineTo(cx + botHalf, botY)
      ..lineTo(cx - botHalf, botY)
      ..close();
    final surface = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          const Color(0xFF120A2E).withValues(alpha: 0.35),
          const Color(0xFF241056).withValues(alpha: 0.65),
        ],
      ).createShader(Rect.fromLTWH(cx - botHalf, topY, botHalf * 2, botY - topY));
    canvas.drawPath(path, surface);

    // Neon edges.
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = const Color(0xFF22D3EE).withValues(alpha: 0.75)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
    canvas.drawLine(Offset(cx - topHalf, topY), Offset(cx - botHalf, botY), edge);
    final edge2 = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = const Color(0xFFFF3DDA).withValues(alpha: 0.75)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
    canvas.drawLine(Offset(cx + topHalf, topY), Offset(cx + botHalf, botY), edge2);

    // Lane divider lines.
    for (final l in [0.5, 1.5]) {
      final linePaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = Colors.white.withValues(alpha: 0.18);
      canvas.drawLine(
        Offset(_xAt(l, 0, size), topY),
        Offset(_xAt(l, 1, size), botY),
        linePaint,
      );
    }

    // Moving rungs to convey speed.
    final scroll = (engine.distance * 0.02) % 1.0;
    for (int i = 0; i < 14; i++) {
      final z = ((i / 14.0) + scroll) % 1.0;
      final y = _yAt(z, size);
      final half = _laneGap(z, size) * 1.5;
      final a = (0.05 + 0.22 * _p(z)).clamp(0.0, 1.0);
      final rung = Paint()
        ..color = const Color(0xFF7C3AED).withValues(alpha: a)
        ..strokeWidth = 1 + 2 * _p(z);
      canvas.drawLine(Offset(cx - half, y), Offset(cx + half, y), rung);
    }
  }

  void _drawSprite(Canvas canvas, Sprite sprite, Offset center, double width,
      {double rotation = 0, double opacity = 1}) {
    final aspect = sprite.aspect;
    final hgt = width / aspect;
    final dst = Rect.fromCenter(center: center, width: width, height: hgt);
    final paint = Paint()
      ..filterQuality = FilterQuality.medium
      ..color = Colors.white.withValues(alpha: opacity.clamp(0, 1));
    if (rotation != 0) {
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(rotation);
      canvas.translate(-center.dx, -center.dy);
      canvas.drawImageRect(sprite.image, sprite.src, dst, paint);
      canvas.restore();
    } else {
      canvas.drawImageRect(sprite.image, sprite.src, dst, paint);
    }
  }

  void _glow(Canvas canvas, Offset c, double r, Color color, double alpha) {
    final p = Paint()
      ..shader = RadialGradient(
        colors: [color.withValues(alpha: alpha), color.withValues(alpha: 0)],
      ).createShader(Rect.fromCircle(center: c, radius: r));
    canvas.drawCircle(c, r, p);
  }

  void _drawObject(Canvas canvas, Size size, GameObject o) {
    final effLane = o.lane + o.laneOffset;
    final z = o.z;
    final x = _xAt(effLane, z, size);
    final y = _yAt(z, size);
    final sc = _scaleAt(z);
    double baseW = size.width * 0.20 * sc;

    double opacity = 1;
    if (o.collected) {
      opacity = (1 - o.popT).clamp(0, 1);
      baseW *= 1 + o.popT * 0.6;
    }
    // fade in near horizon
    if (z < 0.1) opacity *= (z / 0.1);

    Sprite sprite;
    Color glowC = const Color(0xFFFFC629);
    switch (o.kind) {
      case ObjKind.coin:
        sprite = s.coin();
        baseW = size.width * 0.14 * sc;
        break;
      case ObjKind.clover:
        sprite = s.clover();
        glowC = const Color(0xFF39FF88);
        baseW = size.width * 0.16 * sc;
        break;
      case ObjKind.star:
        sprite = s.star(o.variant);
        glowC = const Color(0xFF22D3EE);
        baseW = size.width * 0.15 * sc;
        break;
      case ObjKind.crystal:
        sprite = s.crystal(o.variant);
        glowC = const Color(0xFF7C3AED);
        baseW = size.width * 0.15 * sc;
        break;
      case ObjKind.fruit:
        sprite = s.fruit(o.variant);
        glowC = const Color(0xFFFF3DDA);
        baseW = size.width * 0.14 * sc;
        break;
      case ObjKind.berry:
        sprite = s.berry(o.variant);
        glowC = const Color(0xFFFF3DDA);
        baseW = size.width * 0.13 * sc;
        break;
      case ObjKind.rLetter:
        sprite = s.rLetter();
        glowC = const Color(0xFFFFC629);
        baseW = size.width * 0.15 * sc;
        break;
      case ObjKind.ring:
        sprite = s.ring();
        glowC = const Color(0xFFFF3DDA);
        baseW = size.width * 0.30 * sc;
        break;
      case ObjKind.magnet:
        sprite = s.magnet();
        glowC = const Color(0xFFFFC629);
        baseW = size.width * 0.16 * sc;
        break;
      case ObjKind.shield:
        sprite = s.shield();
        glowC = const Color(0xFF22D3EE);
        baseW = size.width * 0.16 * sc;
        break;
      case ObjKind.boost:
        sprite = s.crystal(2);
        glowC = const Color(0xFF39FF88);
        baseW = size.width * 0.15 * sc;
        break;
      case ObjKind.rush:
        sprite = s.coin();
        glowC = const Color(0xFFFFC629);
        baseW = size.width * 0.15 * sc;
        break;
      case ObjKind.slow:
        sprite = s.crystal(0);
        glowC = const Color(0xFF22D3EE);
        baseW = size.width * 0.15 * sc;
        break;
      case ObjKind.obBarrier:
        sprite = s.barrier(o.variant);
        glowC = const Color(0xFFFF3DDA);
        baseW = size.width * 0.26 * sc;
        break;
      case ObjKind.obRotating:
        sprite = s.rotating(o.variant);
        glowC = const Color(0xFF7C3AED);
        baseW = size.width * 0.26 * sc;
        break;
      case ObjKind.obLaser:
        sprite = s.laser(o.variant);
        glowC = const Color(0xFFFF3DDA);
        baseW = size.width * 0.24 * sc;
        break;
      case ObjKind.obBlock:
        sprite = s.block(o.variant);
        glowC = const Color(0xFF22D3EE);
        baseW = size.width * 0.22 * sc;
        break;
    }

    // Glow behind object.
    if (opacity > 0.05) {
      _glow(canvas, Offset(x, y), baseW * 0.7, glowC, 0.32 * opacity);
    }
    final rot = o.kind == ObjKind.obRotating ? o.spin : 0.0;
    _drawSprite(canvas, sprite, Offset(x, y), baseW,
        rotation: rot, opacity: opacity);
  }

  void _drawPlayer(Canvas canvas, Size size) {
    final z = 1.0;
    final x = _xAt(engine.playerLane, z, size);
    final y = _yAt(z, size);
    final w = size.width * 0.22;
    final bob = sin(engine.time * 6) * 3;
    final center = Offset(x, y + bob);

    // Ground glow.
    _glow(canvas, Offset(x, y + w * 0.35), w * 0.9,
        const Color(0xFFFFC629), 0.35);

    // Burst aura behind.
    if (engine.bursting) {
      final pulse = 1 + sin(engine.time * 14) * 0.06;
      _drawSprite(canvas, s.burst(), center, w * 2.1 * pulse, opacity: 0.9);
    }

    // Player coin.
    final tilt = (engine.targetLane - engine.playerLane) * 0.5;
    _drawSprite(canvas, s.playerCoin(skin), center, w, rotation: tilt);

    // Shield bubble.
    if (engine.shieldActive && !engine.bursting) {
      _drawSprite(canvas, s.shield(), center, w * 1.7, opacity: 0.55);
    }
  }

  void _drawEffects(Canvas canvas, Size size) {
    for (final f in engine.effects) {
      final x = _xAt(f.x, 0.95, size);
      final y = _yAt(0.95, size) - 40 + (1 - f.life) * -30 + f.y;
      final tp = TextPainter(
        text: TextSpan(
          text: f.text,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w900,
            color: Color(f.color).withValues(alpha: f.life.clamp(0, 1)),
            shadows: const [
              Shadow(color: Colors.black54, blurRadius: 6),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(x - tp.width / 2, y));
    }
  }

  @override
  bool shouldRepaint(covariant GamePainter oldDelegate) => true;
}
