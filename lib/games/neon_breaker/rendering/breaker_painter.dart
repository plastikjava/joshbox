import 'dart:math';
import 'package:flutter/material.dart';
import '../../../core/app_theme.dart';
import '../logic/breaker_engine.dart';
import '../models/breaker_types.dart';

class BreakerPainter extends CustomPainter {
  final BreakerEngine engine;
  final BreakerSkinId skin;
  final double time;

  BreakerPainter({
    required this.engine,
    required this.skin,
    required this.time,
  });

  static const _brickColors = [
    Color(0xFFFF4D9E),
    Color(0xFF2CF5FF),
    Color(0xFF42F58D),
    Color(0xFFFFD147),
    Color(0xFFB36BFF),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / BreakerEngine.worldW;
    final sy = size.height / BreakerEngine.worldH;

    canvas.save();
    canvas.scale(sx, sy);

    // Arena background
    final bgRect = Rect.fromLTWH(0, 0, BreakerEngine.worldW, BreakerEngine.worldH);
    canvas.drawRect(
      bgRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF090D24), Color(0xFF0E173B), Color(0xFF0A0F28)],
        ).createShader(bgRect),
    );

    // Subtle cyber grid
    final gridPaint = Paint()
      ..color = skin.primary.withValues(alpha: 0.08)
      ..strokeWidth = 1.2;
    for (double x = 0; x <= BreakerEngine.worldW; x += 50) {
      canvas.drawLine(Offset(x, 0), Offset(x, BreakerEngine.worldH), gridPaint);
    }
    for (double y = 0; y <= BreakerEngine.worldH; y += 50) {
      canvas.drawLine(Offset(0, y), Offset(BreakerEngine.worldW, y), gridPaint);
    }

    // Glowing arena frame (left, top, right)
    final wallPaint = Paint()
      ..color = skin.primary.withValues(alpha: 0.85)
      ..strokeWidth = 6
      ..style = PaintingStyle.stroke;
    final framePath = Path()
      ..moveTo(12, BreakerEngine.worldH - 8)
      ..lineTo(12, 12)
      ..lineTo(BreakerEngine.worldW - 12, 12)
      ..lineTo(BreakerEngine.worldW - 12, BreakerEngine.worldH - 8);
    canvas.drawPath(
      framePath,
      Paint()
        ..color = skin.primary.withValues(alpha: 0.28)
        ..strokeWidth = 14
        ..style = PaintingStyle.stroke
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    canvas.drawPath(framePath, wallPaint);

    // Energy shield barrier at bottom
    if (engine.shieldActive) {
      final pulse = 0.65 + 0.35 * sin(time * 8);
      final syLine = BreakerEngine.worldH - 12;
      canvas.drawLine(
        Offset(16, syLine),
        Offset(BreakerEngine.worldW - 16, syLine),
        Paint()
          ..color = AppColors.neonCyan.withValues(alpha: 0.45 * pulse)
          ..strokeWidth = 16
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      );
      canvas.drawLine(
        Offset(16, syLine),
        Offset(BreakerEngine.worldW - 16, syLine),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.85 * pulse)
          ..strokeWidth = 4,
      );
    }

    // Bricks
    for (final br in engine.bricks) {
      if (!br.alive) continue;
      _drawBrick(canvas, br);
    }

    // Boss Robot
    if (engine.boss != null && engine.boss!.alive) {
      _drawBoss(canvas, engine.boss!);
    }

    // Boss hazards
    for (final h in engine.hazards) {
      canvas.drawCircle(
        Offset(h.x, h.y),
        h.radius + 5,
        Paint()..color = const Color(0xFFFF6E2E).withValues(alpha: 0.35),
      );
      canvas.drawCircle(
        Offset(h.x, h.y),
        h.radius,
        Paint()..color = const Color(0xFFFF9800),
      );
      canvas.drawCircle(
        Offset(h.x, h.y),
        h.radius * 0.45,
        Paint()..color = Colors.white,
      );
    }

    // Lasers
    for (final l in engine.lasers) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(l.x, l.y), width: 6, height: 22),
          const Radius.circular(3),
        ),
        Paint()..color = AppColors.neonGold,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(l.x, l.y), width: 3, height: 18),
          const Radius.circular(2),
        ),
        Paint()..color = Colors.white,
      );
    }

    // Falling power-up capsules
    for (final pu in engine.powerUps) {
      _drawPowerUp(canvas, pu);
    }

    // Aim line if docked
    for (final ball in engine.balls) {
      if (ball.docked) {
        final dotPaint = Paint()..color = Colors.white.withValues(alpha: 0.72);
        for (var i = 1; i <= 7; i++) {
          final dist = i * 24.0;
          final dx = ball.x + cos(engine.aimAngle) * dist;
          final dy = ball.y + sin(engine.aimAngle) * dist;
          canvas.drawCircle(Offset(dx, dy), 3.6 - i * 0.3, dotPaint);
        }
      }
    }

    // Paddle
    _drawPaddle(canvas);

    // Balls + trails
    final isFire = engine.fireballTimer > 0;
    for (final ball in engine.balls) {
      for (var i = 0; i < ball.trail.length; i++) {
        final t = (i + 1) / ball.trail.length;
        final pt = ball.trail[i];
        canvas.drawCircle(
          Offset(pt.x, pt.y),
          ball.radius * t * 0.85,
          Paint()
            ..color = (isFire ? const Color(0xFFFF6D00) : skin.secondary)
                .withValues(alpha: t * 0.42),
        );
      }
      // Ball glow
      canvas.drawCircle(
        Offset(ball.x, ball.y),
        ball.radius * 1.55,
        Paint()
          ..color = (isFire ? const Color(0xFFFF5500) : skin.secondary).withValues(alpha: 0.42)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      );
      // Ball core
      canvas.drawCircle(
        Offset(ball.x, ball.y),
        ball.radius,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.3, -0.3),
            colors: isFire
                ? [const Color(0xFFFFF59D), const Color(0xFFFF9800), const Color(0xFFFF3D00)]
                : [Colors.white, skin.secondary, skin.primary],
          ).createShader(Rect.fromCircle(center: Offset(ball.x, ball.y), radius: ball.radius)),
      );
    }

    // Particles
    for (final pt in engine.particles) {
      final t = (pt.life / pt.maxLife).clamp(0.0, 1.0);
      canvas.drawCircle(
        Offset(pt.x, pt.y),
        pt.size * t,
        Paint()..color = Color(pt.colorArgb).withValues(alpha: t),
      );
    }

    canvas.restore();
  }

  void _drawBrick(Canvas canvas, BreakerBrick br) {
    final rect = Rect.fromLTWH(br.x, br.y, br.w, br.h);
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(8));

    Color base;
    switch (br.type) {
      case BrickType.normal:
      case BrickType.moving:
        base = _brickColors[br.colorIndex % _brickColors.length];
        break;
      case BrickType.armored:
        base = br.maxHp >= 3 ? const Color(0xFF5D76B8) : const Color(0xFF7D95C9);
        break;
      case BrickType.tnt:
        base = const Color(0xFFFF542E);
        break;
      case BrickType.metal:
        base = const Color(0xFF8C9BB8);
        break;
      case BrickType.mystery:
        base = const Color(0xFFFFC928);
        break;
    }

    // Subtle neon glow
    if (br.type != BrickType.metal) {
      canvas.drawRRect(
        rrect,
        Paint()
          ..color = base.withValues(alpha: 0.28)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
    }

    // Beveled gradient body
    canvas.drawRRect(
      rrect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(base, Colors.white, 0.32)!,
            base,
            Color.lerp(base, Colors.black, 0.32)!,
          ],
        ).createShader(rect),
    );

    canvas.drawRRect(
      rrect,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.42)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    // Cracks on damaged armored bricks
    if (br.type == BrickType.armored && br.hp < br.maxHp) {
      final cp = Paint()
        ..color = const Color(0xFF0E173B)
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(rect.center + const Offset(-14, -10), rect.center + const Offset(-2, 0), cp);
      canvas.drawLine(rect.center + const Offset(-2, 0), rect.center + const Offset(12, -8), cp);
      canvas.drawLine(rect.center + const Offset(-2, 0), rect.center + const Offset(6, 12), cp);
    }

    // Special icons/labels
    if (br.type == BrickType.tnt) {
      final pulse = 0.8 + 0.2 * sin(time * 9 + br.id);
      _drawBrickLabel(canvas, rect.center, 'TNT', Colors.white.withValues(alpha: pulse), 13);
    } else if (br.type == BrickType.mystery) {
      _drawBrickLabel(canvas, rect.center, '?', const Color(0xFF1A1238), 18);
    } else if (br.type == BrickType.metal) {
      final rv = Paint()..color = const Color(0xFF3E4C66);
      canvas.drawCircle(Offset(rect.left + 8, rect.top + 8), 2.5, rv);
      canvas.drawCircle(Offset(rect.right - 8, rect.top + 8), 2.5, rv);
      canvas.drawCircle(Offset(rect.left + 8, rect.bottom - 8), 2.5, rv);
      canvas.drawCircle(Offset(rect.right - 8, rect.bottom - 8), 2.5, rv);
    } else if (br.type == BrickType.armored) {
      _drawBrickLabel(canvas, rect.center, '${br.hp}', Colors.white.withValues(alpha: 0.9), 13);
    }
  }

  void _drawBrickLabel(Canvas canvas, Offset center, String text, Color color, double size) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(color: color, fontSize: size, fontWeight: FontWeight.w900),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(center.dx - tp.width / 2, center.dy - tp.height / 2));
  }

  void _drawPaddle(Canvas canvas) {
    final w = engine.currentPaddleW;
    final h = BreakerEngine.paddleH;
    final rect = Rect.fromCenter(center: Offset(engine.paddleX, BreakerEngine.paddleY), width: w, height: h);
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(11));

    // Glow
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = skin.primary.withValues(alpha: 0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );

    // Body
    canvas.drawRRect(
      rrect,
      Paint()
        ..shader = LinearGradient(
          colors: [skin.primary, Colors.white, skin.secondary],
          stops: const [0.0, 0.5, 1.0],
        ).createShader(rect),
    );

    // Laser turrets
    if (engine.laserTimer > 0) {
      final tp = Paint()..color = AppColors.neonGold;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(rect.left + 16, rect.top - 7), width: 10, height: 14),
          const Radius.circular(3),
        ),
        tp,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(rect.right - 16, rect.top - 7), width: 10, height: 14),
          const Radius.circular(3),
        ),
        tp,
      );
    }

    // Magnet aura
    if (engine.magnetTimer > 0) {
      canvas.drawArc(
        Rect.fromCenter(center: Offset(engine.paddleX, rect.top), width: w * 0.72, height: 22),
        pi,
        pi,
        false,
        Paint()
          ..color = AppColors.neonPink.withValues(alpha: 0.85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    }
  }

  void _drawBoss(Canvas canvas, BreakerBoss boss) {
    final rect = Rect.fromCenter(center: Offset(boss.x, boss.y), width: boss.w, height: boss.h);
    final flash = boss.flashTimer > 0;

    // Aura
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.inflate(6), const Radius.circular(24)),
      Paint()
        ..color = (flash ? Colors.white : AppColors.neonPink).withValues(alpha: 0.32)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
    );

    // Body
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(20)),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: flash
              ? [Colors.white, Colors.white]
              : [const Color(0xFF45368F), const Color(0xFF211A4C)],
        ).createShader(rect),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(20)),
      Paint()
        ..color = AppColors.neonPink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2,
    );

    // Eyes track the first ball
    final target = engine.balls.isNotEmpty ? Offset(engine.balls.first.x, engine.balls.first.y) : Offset(boss.x, 400);
    for (final side in [-34.0, 34.0]) {
      final ec = Offset(boss.x + side, boss.y - 6);
      canvas.drawCircle(ec, 17, Paint()..color = const Color(0xFF0A0D24));
      final angle = atan2(target.dy - ec.dy, target.dx - ec.dx);
      canvas.drawCircle(
        ec + Offset(cos(angle) * 6, sin(angle) * 6),
        7,
        Paint()..color = AppColors.neonCyan,
      );
    }

    // Angry/cool grin grill
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(boss.x, boss.y + 22), width: 68, height: 14),
        const Radius.circular(6),
      ),
      Paint()..color = const Color(0xFFFF4D9E),
    );

    // HP bar above boss
    final barW = boss.w * 0.92;
    final barRect = Rect.fromCenter(center: Offset(boss.x, rect.top - 16), width: barW, height: 12);
    canvas.drawRRect(
      RRect.fromRectAndRadius(barRect, const Radius.circular(6)),
      Paint()..color = Colors.black54,
    );
    final fillRatio = (boss.hp / boss.maxHp).clamp(0.0, 1.0);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(barRect.left, barRect.top, barRect.width * fillRatio, barRect.height),
        const Radius.circular(6),
      ),
      Paint()
        ..color = Color.lerp(const Color(0xFFFF3B6B), AppColors.neonGreen, fillRatio)!,
    );
  }

  void _drawPowerUp(Canvas canvas, FallingPowerUp pu) {
    final color = switch (pu.type) {
      PowerUpType.multiBall => AppColors.neonCyan,
      PowerUpType.widePaddle => AppColors.neonGreen,
      PowerUpType.fireball => const Color(0xFFFF6D00),
      PowerUpType.laser => AppColors.neonGold,
      PowerUpType.shield => const Color(0xFF3DA5FF),
      PowerUpType.magnet => AppColors.neonPink,
      PowerUpType.slowMo => AppColors.neonPurple,
    };

    final c = Offset(pu.x, pu.y);
    canvas.drawCircle(
      c,
      pu.radius + 5,
      Paint()
        ..color = color.withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawCircle(c, pu.radius, Paint()..color = color);
    canvas.drawCircle(
      c,
      pu.radius,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );
    _drawBrickLabel(canvas, c, pu.type.symbol, AppColors.bgDeep, 15);
  }

  @override
  bool shouldRepaint(covariant BreakerPainter oldDelegate) => true;
}
