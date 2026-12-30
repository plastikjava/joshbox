import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../core/app_theme.dart';
import '../logic/breaker_engine.dart';
import '../models/breaker_types.dart';

class BreakerPainter extends CustomPainter {
  final BreakerEngine engine;
  final BreakerSkinId skin;
  final ValueListenable<double> clock;

  /// Repaints on every [clock] tick without rebuilding any widgets.
  BreakerPainter({
    required this.engine,
    required this.skin,
    required this.clock,
  }) : super(repaint: clock);

  double get time => clock.value;

  // Text layout and gradients are expensive, so they are built once and reused.
  static final Map<(String, int, double), TextPainter> _labelCache = {};
  static final Map<(int, bool, double, double), Shader> _brickShaderCache = {};

  static const _brickColors = [
    Color(0xFFFF3D8B),
    Color(0xFF1FE8FF),
    Color(0xFF33F084),
    Color(0xFFFFCF36),
    Color(0xFFB566FF),
  ];

  static final List<Offset> _bgStars = List.generate(
    36,
    (i) => Offset(
      ((i * 197.3) % 1000) / 1000 * BreakerEngine.worldW,
      ((i * 293.7) % 1000) / 1000 * (BreakerEngine.worldH * 0.62),
    ),
  );

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / BreakerEngine.worldW;
    final sy = size.height / BreakerEngine.worldH;

    canvas.save();
    canvas.scale(sx, sy);

    // 1. Synthwave deep sky & horizon glow
    final bgRect = Rect.fromLTWH(0, 0, BreakerEngine.worldW, BreakerEngine.worldH);
    canvas.drawRect(
      bgRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xFF06081A),
            const Color(0xFF0D143B),
            Color.lerp(const Color(0xFF1B1248), skin.secondary, 0.2)!,
            const Color(0xFF090C24),
          ],
          stops: const [0.0, 0.45, 0.72, 1.0],
        ).createShader(bgRect),
    );

    // Ambient twinkling stars in upper sky
    for (var i = 0; i < _bgStars.length; i++) {
      final st = _bgStars[i];
      final tw = 0.2 + 0.8 * (0.5 + 0.5 * sin(time * (1.8 + (i % 3)) + i));
      canvas.drawCircle(st, i % 4 == 0 ? 2.2 : 1.2, Paint()..color = Colors.white.withValues(alpha: tw * 0.65));
    }

    // Horizon sun-glow band behind paddle area
    const horizonY = 395.0;
    canvas.drawRect(
      Rect.fromLTWH(0, horizonY - 90, BreakerEngine.worldW, 180),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.transparent,
            skin.primary.withValues(alpha: 0.14),
            skin.secondary.withValues(alpha: 0.12),
            Colors.transparent,
          ],
        ).createShader(Rect.fromLTWH(0, horizonY - 90, BreakerEngine.worldW, 180)),
    );

    // 2. Subtle 3D perspective synthwave floor grid scrolling toward viewer
    final gridPaint = Paint()
      ..color = skin.primary.withValues(alpha: 0.14)
      ..strokeWidth = 1.4;
    const vx = BreakerEngine.worldW / 2;
    for (var i = -9; i <= 9; i++) {
      final topX = vx + i * 52.0;
      final botX = vx + i * 118.0;
      canvas.drawLine(Offset(topX, horizonY), Offset(botX, BreakerEngine.worldH), gridPaint);
    }
    const numRows = 8;
    final scroll = (time * 0.55) % 1.0;
    for (var i = 0; i < numRows; i++) {
      final t = (i + scroll) / numRows;
      final y = horizonY + pow(t, 1.9).toDouble() * (BreakerEngine.worldH - horizonY);
      canvas.drawLine(
        Offset(12, y),
        Offset(BreakerEngine.worldW - 12, y),
        Paint()
          ..color = skin.primary.withValues(alpha: 0.05 + 0.15 * t)
          ..strokeWidth = 1.0 + t * 0.9,
      );
    }

    // Subtle upper cyber mesh lines
    final upperGrid = Paint()
      ..color = skin.primary.withValues(alpha: 0.045)
      ..strokeWidth = 1.0;
    for (double x = 50; x < BreakerEngine.worldW; x += 50) {
      canvas.drawLine(Offset(x, 12), Offset(x, horizonY), upperGrid);
    }

    // 3. Glowing metallic arena frame with corner LED nodes
    final framePath = Path()
      ..moveTo(12, BreakerEngine.worldH - 8)
      ..lineTo(12, 12)
      ..lineTo(BreakerEngine.worldW - 12, 12)
      ..lineTo(BreakerEngine.worldW - 12, BreakerEngine.worldH - 8);
    canvas.drawPath(
      framePath,
      Paint()
        ..color = skin.primary.withValues(alpha: 0.25)
        ..strokeWidth = 14
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(
      framePath,
      Paint()
        ..color = skin.primary.withValues(alpha: 0.92)
        ..strokeWidth = 5
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(
      framePath,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.7)
        ..strokeWidth = 1.6
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round,
    );
    for (final corner in const [Offset(12, 12), Offset(BreakerEngine.worldW - 12, 12)]) {
      canvas.drawCircle(corner, 7, Paint()..color = skin.primary);
      canvas.drawCircle(corner, 3.5, Paint()..color = Colors.white);
    }

    // 4. Energy Shield Barrier at bottom
    if (engine.shieldActive) {
      final pulse = 0.7 + 0.3 * sin(time * 9);
      const syLine = BreakerEngine.worldH - 12;
      canvas.drawRect(
        Rect.fromLTWH(16, syLine - 12, BreakerEngine.worldW - 32, 24),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.transparent,
              AppColors.neonCyan.withValues(alpha: 0.55 * pulse),
              Colors.transparent,
            ],
          ).createShader(Rect.fromLTWH(16, syLine - 12, BreakerEngine.worldW - 32, 24)),
      );
      canvas.drawLine(
        Offset(16, syLine),
        Offset(BreakerEngine.worldW - 16, syLine),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.95 * pulse)
          ..strokeWidth = 3.5,
      );
    }

    // 5. Bricks
    for (final br in engine.bricks) {
      if (!br.alive) continue;
      canvas.save();
      canvas.translate(br.x, br.y);
      _drawBrick(canvas, br);
      canvas.restore();
    }

    // 6. Boss Robot
    if (engine.boss != null && engine.boss!.alive) {
      _drawBoss(canvas, engine.boss!);
    }

    // 7. Boss Hazards (plasma orbs)
    for (final h in engine.hazards) {
      final c = Offset(h.x, h.y);
      canvas.drawCircle(
        c,
        h.radius * 2.1,
        Paint()
          ..shader = RadialGradient(
            colors: [const Color(0xFFFF6D00).withValues(alpha: 0.55), Colors.transparent],
          ).createShader(Rect.fromCircle(center: c, radius: h.radius * 2.1)),
      );
      canvas.drawCircle(c, h.radius, Paint()..color = const Color(0xFFFF7A26));
      canvas.drawCircle(c, h.radius * 0.52, Paint()..color = const Color(0xFFFFF59D));
    }

    // 8. Twin Laser Bolts
    for (final l in engine.lasers) {
      final glowRect = Rect.fromCenter(center: Offset(l.x, l.y), width: 14, height: 32);
      canvas.drawRRect(
        RRect.fromRectAndRadius(glowRect, const Radius.circular(7)),
        Paint()..color = AppColors.neonGold.withValues(alpha: 0.42),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(l.x, l.y), width: 6, height: 24), const Radius.circular(3)),
        Paint()..color = AppColors.neonGold,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(l.x, l.y), width: 2.8, height: 18), const Radius.circular(1.4)),
        Paint()..color = Colors.white,
      );
    }

    // 9. Power-Up Capsules
    for (final pu in engine.powerUps) {
      _drawPowerUp(canvas, pu);
    }

    // 10. Dotted Aim Guide when docked
    for (final ball in engine.balls) {
      if (ball.docked) {
        for (var i = 1; i <= 8; i++) {
          final dist = i * 24.0;
          final dx = ball.x + cos(engine.aimAngle) * dist;
          final dy = ball.y + sin(engine.aimAngle) * dist;
          final a = (1.0 - i / 10.0) * 0.85;
          canvas.drawCircle(Offset(dx, dy), 4.6 - i * 0.35, Paint()..color = skin.primary.withValues(alpha: a * 0.5));
          canvas.drawCircle(Offset(dx, dy), 2.8 - i * 0.2, Paint()..color = Colors.white.withValues(alpha: a));
        }
      }
    }

    // 11. Hover-Craft Paddle
    _drawPaddle(canvas);

    // 12. Balls + Tapered Comet/Fire Trail
    final isFire = engine.fireballTimer > 0;
    for (final ball in engine.balls) {
      if (ball.trail.length >= 2) {
        for (var i = 0; i < ball.trail.length; i++) {
          final t = (i + 1) / ball.trail.length;
          final pt = ball.trail[i];
          final tc = isFire
              ? Color.lerp(const Color(0xFFFF2E00), const Color(0xFFFFEA61), t)!
              : Color.lerp(skin.primary, skin.secondary, t)!;
          canvas.drawCircle(
            Offset(pt.x, pt.y),
            ball.radius * t * (isFire ? 1.12 : 0.9),
            Paint()..color = tc.withValues(alpha: t * (isFire ? 0.58 : 0.44)),
          );
        }
      }

      final bc = Offset(ball.x, ball.y);
      // Fast radial glow halo
      canvas.drawCircle(
        bc,
        ball.radius * (isFire ? 2.4 : 2.0),
        Paint()
          ..shader = RadialGradient(
            colors: [
              (isFire ? const Color(0xFFFF9800) : skin.secondary).withValues(alpha: 0.65),
              (isFire ? const Color(0xFFFF3D00) : skin.primary).withValues(alpha: 0.22),
              Colors.transparent,
            ],
          ).createShader(Rect.fromCircle(center: bc, radius: ball.radius * (isFire ? 2.4 : 2.0))),
      );
      // Ball core sphere
      canvas.drawCircle(
        bc,
        ball.radius,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.32, -0.35),
            colors: isFire
                ? [Colors.white, const Color(0xFFFFEB3B), const Color(0xFFFF5722)]
                : [Colors.white, skin.secondary, skin.primary],
          ).createShader(Rect.fromCircle(center: bc, radius: ball.radius)),
      );
      canvas.drawCircle(
        bc + Offset(-ball.radius * 0.28, -ball.radius * 0.3),
        ball.radius * 0.28,
        Paint()..color = Colors.white.withValues(alpha: 0.9),
      );
    }

    // 13. Velocity Spark Streak Particles
    for (final pt in engine.particles) {
      final t = (pt.life / pt.maxLife).clamp(0.0, 1.0);
      final p1 = Offset(pt.x, pt.y);
      final p2 = Offset(pt.x - pt.vx * 0.045, pt.y - pt.vy * 0.045);
      canvas.drawLine(
        p1,
        p2,
        Paint()
          ..color = Color(pt.colorArgb).withValues(alpha: t)
          ..strokeWidth = pt.size * 0.72 * t
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawCircle(p1, pt.size * 0.38 * t, Paint()..color = Colors.white.withValues(alpha: t * 0.85));
    }

    canvas.restore();
  }

  static Shader _brickShader(Color base, bool mystery, Rect rect) =>
      _brickShaderCache[(base.toARGB32(), mystery, rect.width, rect.height)] ??= LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: mystery
            ? [const Color(0xFFFFF176), const Color(0xFFFFB300), const Color(0xFFFF4081)]
            : [
                Color.lerp(base, Colors.white, 0.38)!,
                base,
                Color.lerp(base, const Color(0xFF0A0D24), 0.42)!,
              ],
      ).createShader(rect);

  /// Draws [br] with its top left corner at the canvas origin.
  void _drawBrick(Canvas canvas, BreakerBrick br) {
    final rect = Rect.fromLTWH(0, 0, br.w, br.h);
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(8));

    Color base;
    switch (br.type) {
      case BrickType.normal:
      case BrickType.moving:
        base = _brickColors[br.colorIndex % _brickColors.length];
        break;
      case BrickType.armored:
        base = br.maxHp >= 3 ? const Color(0xFF4F69A8) : const Color(0xFF728EC4);
        break;
      case BrickType.tnt:
        base = const Color(0xFFE53935);
        break;
      case BrickType.metal:
        base = const Color(0xFF8B9AB5);
        break;
      case BrickType.mystery:
        base = const Color(0xFFFFC107);
        break;
    }

    // Fast ambient neon halo behind glass brick
    if (br.type != BrickType.metal) {
      canvas.drawRRect(
        rrect.inflate(2.5),
        Paint()..color = base.withValues(alpha: 0.2),
      );
    }

    // Drop shadow
    canvas.drawRRect(
      rrect.shift(const Offset(0, 3)),
      Paint()..color = Colors.black.withValues(alpha: 0.35),
    );

    // Main beveled body
    canvas.drawRRect(
      rrect,
      Paint()..shader = _brickShader(base, br.type == BrickType.mystery, rect),
    );

    // Inner glass neon tube accent
    if (br.type != BrickType.metal && br.type != BrickType.tnt) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect.deflate(4), const Radius.circular(5)),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.22)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
    }

    // Top glossy glass strip
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(rect.left + 4, rect.top + 2.5, rect.width - 8, rect.height * 0.26),
        const Radius.circular(4),
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.28),
    );

    // Animated diagonal sheen sweep on Mystery bricks
    if (br.type == BrickType.mystery) {
      final sweep = ((time * 1.1 + br.id * 0.3) % 1.8) - 0.4;
      final sx = rect.left + rect.width * sweep;
      canvas.save();
      canvas.clipRRect(rrect);
      canvas.drawLine(
        Offset(sx, rect.top - 4),
        Offset(sx - 12, rect.bottom + 4),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.48)
          ..strokeWidth = 8,
      );
      canvas.restore();
    }

    // TNT hazard stripes + molten pulse
    if (br.type == BrickType.tnt) {
      canvas.save();
      canvas.clipRRect(rrect);
      final stripeP = Paint()
        ..color = const Color(0xFF3E0B0B).withValues(alpha: 0.5)
        ..strokeWidth = 6;
      for (double x = rect.left - 12; x < rect.right + 16; x += 14) {
        canvas.drawLine(Offset(x, rect.bottom + 4), Offset(x + 14, rect.top - 4), stripeP);
      }
      final pulse = 0.5 + 0.5 * sin(time * 9 + br.id);
      canvas.drawCircle(
        rect.center,
        rect.width * 0.38,
        Paint()
          ..shader = RadialGradient(
            colors: [const Color(0xFFFFD54F).withValues(alpha: 0.45 * pulse), Colors.transparent],
          ).createShader(rect),
      );
      canvas.restore();
    }

    // Outer crisp rim
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.48)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    // Glowing energy cracks on damaged armored bricks
    if (br.type == BrickType.armored && br.hp < br.maxHp) {
      final crackColor = br.hp == 1 ? const Color(0xFFFF8C2B) : const Color(0xFF2CF5FF);
      final cp = Paint()
        ..color = crackColor
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(rect.center + const Offset(-16, -11), rect.center + const Offset(-2, 0), cp);
      canvas.drawLine(rect.center + const Offset(-2, 0), rect.center + const Offset(14, -9), cp);
      canvas.drawLine(rect.center + const Offset(-2, 0), rect.center + const Offset(7, 13), cp);
    }

    // Icons / Labels
    if (br.type == BrickType.tnt) {
      // Few discrete steps keep the number of cached labels small.
      final pulse = 0.82 + 0.18 * (sin(time * 10 + br.id) * 4).round() / 4;
      _drawBrickLabel(canvas, rect.center, 'TNT', Colors.white.withValues(alpha: pulse), 13.5);
    } else if (br.type == BrickType.mystery) {
      _drawBrickLabel(canvas, rect.center, '?', const Color(0xFF1A1038), 19);
    } else if (br.type == BrickType.metal) {
      final rv = Paint()..color = const Color(0xFF39465E);
      final rvHi = Paint()..color = Colors.white.withValues(alpha: 0.6);
      for (final off in const [Offset(8, 8), Offset(-8, 8), Offset(8, -8), Offset(-8, -8)]) {
        final px = off.dx > 0 ? rect.left + off.dx : rect.right + off.dx;
        final py = off.dy > 0 ? rect.top + off.dy : rect.bottom + off.dy;
        canvas.drawCircle(Offset(px, py), 3.0, rv);
        canvas.drawCircle(Offset(px - 0.8, py - 0.8), 1.0, rvHi);
      }
    } else if (br.type == BrickType.armored) {
      _drawBrickLabel(canvas, rect.center, '${br.hp}', Colors.white, 13.5);
    } else if (br.type == BrickType.moving) {
      _drawBrickLabel(canvas, rect.center, '⇄', Colors.white.withValues(alpha: 0.88), 15);
    }
  }

  void _drawBrickLabel(Canvas canvas, Offset center, String text, Color color, double size) {
    final tp = _labelCache[(text, color.toARGB32(), size)] ??= TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: size,
          fontWeight: FontWeight.w900,
          shadows: const [Shadow(color: Colors.black54, blurRadius: 3, offset: Offset(0, 1))],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(center.dx - tp.width / 2, center.dy - tp.height / 2));
  }

  void _drawPaddle(Canvas canvas) {
    final w = engine.currentPaddleW;
    final h = BreakerEngine.paddleH;
    final cx = engine.paddleX;
    const cy = BreakerEngine.paddleY;
    final rect = Rect.fromCenter(center: Offset(cx, cy), width: w, height: h);
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(11));

    // Thruster underside glow
    final thrust = 0.78 + 0.22 * sin(time * 18);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, cy + h * 0.65), width: w * 0.68 * thrust, height: 18),
      Paint()
        ..shader = RadialGradient(
          colors: [skin.primary.withValues(alpha: 0.55), Colors.transparent],
        ).createShader(Rect.fromCenter(center: Offset(cx, cy + h * 0.65), width: w * 0.68, height: 18)),
    );

    // Metallic hover-craft body
    canvas.drawRRect(
      rrect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white,
            skin.primary,
            Color.lerp(skin.primary, const Color(0xFF0A102B), 0.45)!,
          ],
          stops: const [0.0, 0.35, 1.0],
        ).createShader(rect),
    );

    // Tapered metallic side bumper caps
    final capW = min(24.0, w * 0.16);
    for (final left in [true, false]) {
      final capRect = Rect.fromLTWH(left ? rect.left : rect.right - capW, rect.top, capW, rect.height);
      canvas.drawRRect(
        RRect.fromRectAndRadius(capRect, const Radius.circular(9)),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [skin.secondary, Color.lerp(skin.secondary, Colors.black, 0.35)!],
          ).createShader(capRect),
      );
    }

    // Center pulsing plasma core strip
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, cy + 1), width: w * 0.34, height: h * 0.36),
        const Radius.circular(4),
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.75 + 0.25 * sin(time * 12)),
    );

    canvas.drawRRect(
      rrect,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.78)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    // Hit by a boss: red flicker and sparks as long as the paddle is small
    if (engine.zapTimer > 0) {
      canvas.drawRRect(rrect, Paint()..color = const Color(0xFFFF3B3B).withValues(alpha: 0.35 + 0.25 * sin(time * 22)));
      final seed = (time * 18).floor();
      for (var i = 0; i < 4; i++) {
        final start = Offset(rect.left + w * ((seed * 0.37 + i * 0.27) % 1), rect.top + 2);
        final spark = Path()
          ..moveTo(start.dx, start.dy)
          ..relativeLineTo(-7, -9)
          ..relativeLineTo(12, -4)
          ..relativeLineTo(-6, -11);
        canvas.drawPath(
          spark,
          Paint()
            ..color = i.isEven ? const Color(0xFFFFF176) : const Color(0xFFFF9800)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..strokeJoin = StrokeJoin.round,
        );
      }
    }

    // Twin Laser Cannons
    if (engine.laserTimer > 0) {
      for (final xPos in [rect.left + 16, rect.right - 16]) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(xPos, rect.top - 8), width: 11, height: 18),
            const Radius.circular(3),
          ),
          Paint()
            ..shader = const LinearGradient(
              colors: [Color(0xFF9FB0CC), Colors.white, Color(0xFF6B7B99)],
            ).createShader(Rect.fromCenter(center: Offset(xPos, rect.top - 8), width: 11, height: 18)),
        );
        canvas.drawCircle(Offset(xPos, rect.top - 17), 4.5, Paint()..color = AppColors.neonGold);
        canvas.drawCircle(Offset(xPos, rect.top - 17), 2.2, Paint()..color = Colors.white);
      }
    }

    // Animated Magnet energy arcs
    if (engine.magnetTimer > 0) {
      for (var i = 0; i < 2; i++) {
        final wave = (time * 2.2 + i * 0.5) % 1.0;
        canvas.drawArc(
          Rect.fromCenter(center: Offset(cx, rect.top), width: w * (0.48 + wave * 0.34), height: 14 + wave * 24),
          pi,
          pi,
          false,
          Paint()
            ..color = AppColors.neonPink.withValues(alpha: (1 - wave) * 0.85)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.8,
        );
      }
    }
  }

  /// Frame colour and body of the later bosses.
  static const List<(Color, Color, Color)> _bossLooks = [
    (AppColors.neonPink, Color(0xFF5D4AB8), Color(0xFF2A1E66)),
    (Color(0xFF42F58D), Color(0xFF2F8F6B), Color(0xFF0F4036)),
    (Color(0xFF2CF5FF), Color(0xFF3B7FC4), Color(0xFF143A66)),
    (Color(0xFFFFD147), Color(0xFFB8862F), Color(0xFF5C3A10)),
    (Color(0xFFB36BFF), Color(0xFF7A3FB8), Color(0xFF35135C)),
    (Color(0xFFFF5E2E), Color(0xFFB83A3A), Color(0xFF4F1020)),
  ];

  void _drawBoss(Canvas canvas, BreakerBoss boss) {
    final (glow, bodyTop, bodyMid) = _bossLooks[max(0, engine.level.number ~/ 5 - 5) % _bossLooks.length];
    final hover = sin(time * 3.5) * 4;
    final bc = Offset(boss.x, boss.y + hover);
    final rect = Rect.fromCenter(center: bc, width: boss.w, height: boss.h);
    final flash = boss.flashTimer > 0;
    final damaged = boss.hp / boss.maxHp < 0.5;

    // Thruster flames below boss
    for (final off in const [-52.0, 52.0]) {
      final fLen = 14.0 + 10.0 * sin(time * 24 + off).abs();
      final fPos = Offset(bc.dx + off, rect.bottom - 2);
      final flame = Path()
        ..moveTo(fPos.dx - 11, fPos.dy)
        ..lineTo(fPos.dx, fPos.dy + fLen)
        ..lineTo(fPos.dx + 11, fPos.dy)
        ..close();
      canvas.drawPath(flame, Paint()..color = const Color(0xFFFF6D00));
      canvas.drawPath(
        Path()
          ..moveTo(fPos.dx - 5, fPos.dy)
          ..lineTo(fPos.dx, fPos.dy + fLen * 0.65)
          ..lineTo(fPos.dx + 5, fPos.dy)
          ..close(),
        Paint()..color = const Color(0xFFFFF59D),
      );
    }

    // Back aura glow
    canvas.drawOval(
      rect.inflate(22),
      Paint()
        ..shader = RadialGradient(
          colors: [(flash ? Colors.white : glow).withValues(alpha: 0.36), Colors.transparent],
        ).createShader(rect.inflate(22)),
    );

    // Twin antennas with glowing orbs
    for (final side in const [-46.0, 46.0]) {
      final base = Offset(bc.dx + side, rect.top + 2);
      final tip = Offset(bc.dx + side * 1.16, rect.top - 22);
      canvas.drawLine(base, tip, Paint()..color = const Color(0xFFB5C7EA)..strokeWidth = 4);
      final orbPulse = 0.65 + 0.35 * sin(time * 10 + side);
      canvas.drawCircle(tip, 7 * orbPulse, Paint()..color = AppColors.neonCyan);
      canvas.drawCircle(tip, 3, Paint()..color = Colors.white);
    }

    // Armored shoulder pauldrons
    for (final left in [true, false]) {
      final sx = left ? rect.left - 12 : rect.right - 16;
      final sr = Rect.fromLTWH(sx, rect.top + 12, 28, boss.h - 24);
      canvas.drawRRect(
        RRect.fromRectAndRadius(sr, const Radius.circular(10)),
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF7B6BE0), Color(0xFF281F5C)],
          ).createShader(sr),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(sr, const Radius.circular(10)),
        Paint()
          ..color = AppColors.neonCyan.withValues(alpha: 0.6)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }

    // Main mecha body
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(22)),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: flash
              ? [Colors.white, Colors.white]
              : [bodyTop, bodyMid, const Color(0xFF151038)],
        ).createShader(rect),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(22)),
      Paint()
        ..color = glow
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2,
    );

    // Visor screen
    final visor = Rect.fromCenter(center: bc + const Offset(0, -10), width: boss.w * 0.72, height: 34);
    canvas.drawRRect(
      RRect.fromRectAndRadius(visor, const Radius.circular(12)),
      Paint()..color = const Color(0xFF070A1C),
    );

    // Horns for the later bosses
    if (engine.level.number > 25) {
      for (final side in const [-1.0, 1.0]) {
        final horn = Path()
          ..moveTo(bc.dx + side * 14, rect.top + 3)
          ..lineTo(bc.dx + side * 24, rect.top - 20)
          ..lineTo(bc.dx + side * 34, rect.top + 3)
          ..close();
        canvas.drawPath(horn, Paint()..color = glow);
      }
    }

    // Expressive eyes tracking first ball
    final target = engine.balls.isNotEmpty ? Offset(engine.balls.first.x, engine.balls.first.y) : Offset(bc.dx, 420);
    for (final side in const [-30.0, 30.0]) {
      final ec = Offset(bc.dx + side, bc.dy - 10);
      final angle = atan2(target.dy - ec.dy, target.dx - ec.dx);
      final eyeColor = damaged ? const Color(0xFFFF4D6D) : AppColors.neonCyan;
      canvas.drawCircle(ec, 12, Paint()..color = eyeColor.withValues(alpha: 0.35));
      canvas.drawCircle(ec + Offset(cos(angle) * 4, sin(angle) * 4), 7.5, Paint()..color = eyeColor);
      canvas.drawCircle(ec + Offset(cos(angle) * 4 - 2, sin(angle) * 4 - 2), 2.8, Paint()..color = Colors.white);
    }

    // Chest reactor core + grin grill
    final corePulse = 0.65 + 0.35 * sin(time * 12);
    final corePos = bc + const Offset(0, 22);
    canvas.drawCircle(corePos, 11 * corePulse, Paint()..color = AppColors.neonPink.withValues(alpha: 0.48));
    canvas.drawCircle(corePos, 6.5, Paint()..color = AppColors.neonGold);
    canvas.drawCircle(corePos, 3, Paint()..color = Colors.white);

    // Segmented metallic HP bar above boss
    final barW = boss.w * 1.02;
    final barRect = Rect.fromCenter(center: Offset(bc.dx, rect.top - 34), width: barW, height: 14);
    canvas.drawRRect(
      RRect.fromRectAndRadius(barRect, const Radius.circular(7)),
      Paint()..color = const Color(0xCC070A1C),
    );
    final fillRatio = (boss.hp / boss.maxHp).clamp(0.0, 1.0);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(barRect.left + 2, barRect.top + 2, (barRect.width - 4) * fillRatio, barRect.height - 4),
        const Radius.circular(5),
      ),
      Paint()
        ..shader = LinearGradient(
          colors: [const Color(0xFFFF3B6B), Color.lerp(const Color(0xFFFFD147), AppColors.neonGreen, fillRatio)!],
        ).createShader(barRect),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(barRect, const Radius.circular(7)),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.65)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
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
    final pill = RRect.fromRectAndRadius(
      Rect.fromCenter(center: c, width: pu.radius * 2.55, height: pu.radius * 1.55),
      Radius.circular(pu.radius * 0.8),
    );
    canvas.drawRRect(pill.inflate(4), Paint()..color = color.withValues(alpha: 0.3));
    canvas.drawRRect(
      pill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color.lerp(color, Colors.white, 0.45)!, color, Color.lerp(color, Colors.black, 0.3)!],
        ).createShader(pill.outerRect),
    );
    // Top gloss
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(pill.left + 8, pill.top + 3, pill.width - 16, pill.height * 0.32),
        const Radius.circular(6),
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.5),
    );
    canvas.drawRRect(
      pill,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
    _drawBrickLabel(canvas, c, pu.type.symbol, AppColors.bgDeep, 16);
  }

  @override
  bool shouldRepaint(covariant BreakerPainter oldDelegate) => true;
}
