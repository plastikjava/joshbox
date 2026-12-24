import 'dart:math';
import 'package:flutter/material.dart';
import '../../../core/app_theme.dart';
import '../models/candy_types.dart';

class CandyParticle {
  double x;
  double y;
  double vx;
  double vy;
  double life;
  final double maxLife;
  final double radius;
  final Color color;
  final bool isStar;

  CandyParticle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.maxLife,
    required this.radius,
    required this.color,
    this.isStar = false,
  }) : life = maxLife;
}

class FloatingCallout {
  double x;
  double y;
  double life;
  final double maxLife;
  final String text;
  final Color color;
  final double fontSize;

  FloatingCallout({
    required this.x,
    required this.y,
    required this.maxLife,
    required this.text,
    required this.color,
    this.fontSize = 22,
  }) : life = maxLife;
}

class ActiveBeam {
  final bool horizontal;
  final int index;
  final Color color;
  double life;
  final double maxLife;
  ActiveBeam({required this.horizontal, required this.index, required this.color, this.maxLife = 0.3})
      : life = maxLife;
}

class ActiveShockwave {
  final GridPos pos;
  double life;
  final double maxLife;
  ActiveShockwave({required this.pos, this.maxLife = 0.4}) : life = maxLife;
}

class ActiveRainbowRay {
  final GridPos from;
  final GridPos to;
  double life;
  final double maxLife;
  ActiveRainbowRay({required this.from, required this.to, this.maxLife = 0.34}) : life = maxLife;
}

class VisualTile {
  final CandyTile tile;
  double x; // in cell coordinates
  double y;
  double scale;
  double alpha;

  VisualTile({
    required this.tile,
    required this.x,
    required this.y,
    this.scale = 1.0,
    this.alpha = 1.0,
  });
}

class CandyThemePalette {
  final Color boardBg;
  final Color cellA;
  final Color cellB;
  final Color border;
  final Color frameDark;
  final List<Color> gemColors;

  const CandyThemePalette({
    required this.boardBg,
    required this.cellA,
    required this.cellB,
    required this.border,
    required this.frameDark,
    required this.gemColors,
  });

  static CandyThemePalette of(CandyThemeId id) {
    switch (id) {
      case CandyThemeId.sweets:
        return const CandyThemePalette(
          boardBg: Color(0xFF230E36),
          cellA: Color(0xFF3E1B57),
          cellB: Color(0xFF301346),
          border: Color(0xFFFF66B2),
          frameDark: Color(0xFF5A164F),
          gemColors: [
            Color(0xFFFF2F68), // ruby strawberry heart
            Color(0xFF1FCFFF), // berry splash droplet
            Color(0xFF2DF078), // lime mint cushion
            Color(0xFFFFD832), // lemon star
            Color(0xFFBF60FF), // grape diamond
            Color(0xFFFF8624), // mango hexagon
          ],
        );
      case CandyThemeId.space:
        return const CandyThemePalette(
          boardBg: Color(0xFF08102B),
          cellA: Color(0xFF132456),
          cellB: Color(0xFF0D1A42),
          border: Color(0xFF3CE8FF),
          frameDark: Color(0xFF0C2E59),
          gemColors: [
            Color(0xFFFF4A78),
            Color(0xFF2CE3FF),
            Color(0xFF3CF5A4),
            Color(0xFFFFE04A),
            Color(0xFFB770FF),
            Color(0xFFFF9638),
          ],
        );
      case CandyThemeId.dinos:
        return const CandyThemePalette(
          boardBg: Color(0xFF0B2218),
          cellA: Color(0xFF1A422F),
          cellB: Color(0xFF133325),
          border: Color(0xFF6EF27E),
          frameDark: Color(0xFF153D26),
          gemColors: [
            Color(0xFFFF5252),
            Color(0xFF2FC4FF),
            Color(0xFF5CF266),
            Color(0xFFFFD83D),
            Color(0xFFC473FF),
            Color(0xFFFF9230),
          ],
        );
      case CandyThemeId.gems:
        return const CandyThemePalette(
          boardBg: Color(0xFF120C29),
          cellA: Color(0xFF2A1D5C),
          cellB: Color(0xFF201548),
          border: Color(0xFFFFD24A),
          frameDark: Color(0xFF472C19),
          gemColors: [
            Color(0xFFFF2860),
            Color(0xFF1DC8FF),
            Color(0xFF2AF098),
            Color(0xFFFFE43D),
            Color(0xFFC45CFF),
            Color(0xFFFF8F24),
          ],
        );
    }
  }
}

Color gemColorFor(GemColor c, CandyThemeId theme) =>
    CandyThemePalette.of(theme).gemColors[c.index];

void _drawFourPointStar(Canvas canvas, Offset center, double r, Color color) {
  final p = Path()
    ..moveTo(center.dx, center.dy - r)
    ..quadraticBezierTo(center.dx + r * 0.16, center.dy - r * 0.16, center.dx + r, center.dy)
    ..quadraticBezierTo(center.dx + r * 0.16, center.dy + r * 0.16, center.dx, center.dy + r)
    ..quadraticBezierTo(center.dx - r * 0.16, center.dy + r * 0.16, center.dx - r, center.dy)
    ..quadraticBezierTo(center.dx - r * 0.16, center.dy - r * 0.16, center.dx, center.dy - r)
    ..close();
  canvas.drawPath(p, Paint()..color = color);
}

/// Animated full-screen backdrop customized for each Candy Pop world theme.
class CandyBackdropPainter extends CustomPainter {
  final CandyThemeId theme;
  final double time;

  CandyBackdropPainter(this.theme, this.time);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    switch (theme) {
      case CandyThemeId.sweets:
        canvas.drawRect(
          rect,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF3E114D), Color(0xFF701E63), Color(0xFF2B1045)],
            ).createShader(rect),
        );
        // Warm cotton-candy glow clouds
        _drawBlob(canvas, Offset(size.width * 0.18, size.height * 0.22), size.width * 0.34,
            const Color(0xFFFF6EB4).withValues(alpha: 0.22));
        _drawBlob(canvas, Offset(size.width * 0.84, size.height * 0.78), size.width * 0.38,
            const Color(0xFFFFB74D).withValues(alpha: 0.18));
        _drawBlob(canvas, Offset(size.width * 0.75, size.height * 0.16), size.width * 0.25,
            const Color(0xFF7C4DFF).withValues(alpha: 0.22));
        // Floating glossy sugar bubbles
        for (var i = 0; i < 14; i++) {
          final bx = ((i * 173.0) % 1000) / 1000 * size.width;
          final by = (1.0 - (((i * 0.13 + time * (0.025 + (i % 4) * 0.006)) % 1.15) - 0.07)) * size.height;
          final br = 10.0 + (i % 5) * 6.5;
          final c = Offset(bx + sin(time * 0.9 + i) * 14, by);
          final col = i.isEven ? const Color(0xFFFF9AD2) : const Color(0xFFFFE57F);
          canvas.drawCircle(c, br, Paint()..color = col.withValues(alpha: 0.11));
          canvas.drawCircle(
            c + Offset(-br * 0.3, -br * 0.3),
            br * 0.26,
            Paint()..color = Colors.white.withValues(alpha: 0.28),
          );
        }
        _drawTwinkles(canvas, size, 24, const Color(0xFFFFF3B0));
        break;

      case CandyThemeId.space:
        canvas.drawRect(
          rect,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF060B22), Color(0xFF102052), Color(0xFF1F1247)],
            ).createShader(rect),
        );
        _drawBlob(canvas, Offset(size.width * 0.22, size.height * 0.3), size.width * 0.36,
            const Color(0xFF2CF5FF).withValues(alpha: 0.18));
        _drawBlob(canvas, Offset(size.width * 0.82, size.height * 0.68), size.width * 0.38,
            const Color(0xFFB36BFF).withValues(alpha: 0.22));
        // Ringed planet drifting gently in top-right
        final pc = Offset(size.width * 0.86, size.height * 0.2 + sin(time * 0.6) * 8);
        final pr = min(size.width, size.height) * 0.085;
        canvas.save();
        canvas.translate(pc.dx, pc.dy);
        canvas.rotate(-0.28);
        canvas.drawOval(
          Rect.fromCenter(center: Offset.zero, width: pr * 2.9, height: pr * 0.68),
          Paint()
            ..color = const Color(0xFF7BE9FF).withValues(alpha: 0.32)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 6,
        );
        canvas.restore();
        canvas.drawCircle(
          pc,
          pr,
          Paint()
            ..shader = const RadialGradient(
              center: Alignment(-0.35, -0.35),
              colors: [Color(0xFF9DF8FF), Color(0xFF3E63D9), Color(0xFF1A154C)],
            ).createShader(Rect.fromCircle(center: pc, radius: pr)),
        );
        _drawTwinkles(canvas, size, 48, Colors.white);
        // Occasional shooting star
        final sCycle = time % 5.0;
        if (sCycle < 0.65) {
          final t = sCycle / 0.65;
          final sx = size.width * (0.15 + t * 0.45);
          final sy = size.height * (0.08 + t * 0.28);
          canvas.drawLine(
            Offset(sx - 56, sy - 34),
            Offset(sx, sy),
            Paint()
              ..shader = LinearGradient(
                colors: [Colors.white.withValues(alpha: 0.0), Colors.white.withValues(alpha: 0.85 * (1 - t))],
              ).createShader(Rect.fromPoints(Offset(sx - 56, sy - 34), Offset(sx, sy)))
              ..strokeWidth = 2.6
              ..strokeCap = StrokeCap.round,
          );
        }
        break;

      case CandyThemeId.dinos:
        canvas.drawRect(
          rect,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF12362C), Color(0xFF1A523B), Color(0xFF0B241C)],
            ).createShader(rect),
        );
        _drawBlob(canvas, Offset(size.width * 0.25, size.height * 0.2), size.width * 0.4,
            const Color(0xFF6EF27E).withValues(alpha: 0.16));
        _drawBlob(canvas, Offset(size.width * 0.8, size.height * 0.72), size.width * 0.34,
            const Color(0xFFFFB74D).withValues(alpha: 0.14));
        // Soft jungle hills silhouette
        final hill1 = Path()
          ..moveTo(0, size.height)
          ..quadraticBezierTo(size.width * 0.22, size.height * 0.68, size.width * 0.48, size.height * 0.84)
          ..quadraticBezierTo(size.width * 0.78, size.height * 0.96, size.width, size.height * 0.7)
          ..lineTo(size.width, size.height)
          ..close();
        canvas.drawPath(hill1, Paint()..color = const Color(0xFF092118).withValues(alpha: 0.65));
        // Glowing drifting fireflies
        for (var i = 0; i < 20; i++) {
          final fx = ((i * 211.0) % 1000) / 1000 * size.width + sin(time * 0.8 + i) * 18;
          final fy = ((i * 337.0) % 1000) / 1000 * size.height + cos(time * 0.7 + i * 1.4) * 14;
          final pulse = 0.25 + 0.75 * (0.5 + 0.5 * sin(time * 2.5 + i * 2));
          final r = 3.0 + (i % 3) * 1.8;
          canvas.drawCircle(
            Offset(fx, fy),
            r * 3.0,
            Paint()..color = const Color(0xFFD4FF6E).withValues(alpha: 0.12 * pulse),
          );
          canvas.drawCircle(
            Offset(fx, fy),
            r,
            Paint()..color = const Color(0xFFFFF59D).withValues(alpha: 0.75 * pulse),
          );
        }
        break;

      case CandyThemeId.gems:
        canvas.drawRect(
          rect,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF140D33), Color(0xFF2B1B5E), Color(0xFF170B32)],
            ).createShader(rect),
        );
        // Diagonal crystal light shafts (god rays)
        for (var i = 0; i < 4; i++) {
          final shift = sin(time * 0.3 + i) * 18;
          final baseX = size.width * (0.14 + i * 0.24) + shift;
          final ray = Path()
            ..moveTo(baseX, 0)
            ..lineTo(baseX + 75, 0)
            ..lineTo(baseX - 90, size.height)
            ..lineTo(baseX - 180, size.height)
            ..close();
          canvas.drawPath(
            ray,
            Paint()
              ..shader = LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  const Color(0xFFFFE082).withValues(alpha: 0.08),
                  const Color(0xFFB388FF).withValues(alpha: 0.0),
                ],
              ).createShader(rect),
          );
        }
        _drawBlob(canvas, Offset(size.width * 0.15, size.height * 0.8), size.width * 0.36,
            const Color(0xFFFFD24A).withValues(alpha: 0.16));
        _drawBlob(canvas, Offset(size.width * 0.85, size.height * 0.2), size.width * 0.34,
            const Color(0xFF28C8FF).withValues(alpha: 0.16));
        _drawTwinkles(canvas, size, 32, const Color(0xFFFFE8A3));
        break;
    }
  }

  void _drawBlob(Canvas canvas, Offset center, double radius, Color color) {
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: [color, color.withValues(alpha: 0.0)],
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );
  }

  void _drawTwinkles(Canvas canvas, Size size, int count, Color color) {
    for (var i = 0; i < count; i++) {
      final sx = ((i * 197.3) % 1000) / 1000 * size.width;
      final sy = ((i * 353.7) % 1000) / 1000 * size.height;
      final tw = 0.25 + 0.75 * (0.5 + 0.5 * sin(time * (1.8 + (i % 3) * 0.8) + i * 1.3));
      final r = (i % 5 == 0) ? 5.2 : 2.0;
      if (i % 5 == 0) {
        _drawFourPointStar(canvas, Offset(sx, sy), r * tw, color.withValues(alpha: tw * 0.8));
      } else {
        canvas.drawCircle(Offset(sx, sy), r, Paint()..color = color.withValues(alpha: tw * 0.7));
      }
    }
  }

  @override
  bool shouldRepaint(covariant CandyBackdropPainter oldDelegate) =>
      oldDelegate.theme != theme || oldDelegate.time != time;
}

void drawGemShape(
  Canvas canvas, {
  required Offset center,
  required double radius,
  required GemColor gemColor,
  required CandyThemeId theme,
  SpecialType special = SpecialType.none,
  bool isTreasure = false,
  double time = 0,
}) {
  if (isTreasure) {
    _drawCrownTreasure(canvas, center, radius, time);
    return;
  }

  if (special == SpecialType.rainbow) {
    _drawRainbowStar(canvas, center, radius, time);
    return;
  }

  if (special == SpecialType.bomb) {
    _drawCartoonBomb(canvas, center, radius, gemColorFor(gemColor, theme), time);
    return;
  }

  final color = gemColorFor(gemColor, theme);
  final darker = Color.lerp(color, const Color(0xFF0A0518), 0.42)!;
  final lighter = Color.lerp(color, Colors.white, 0.52)!;
  final rimBounce = Color.lerp(color, Colors.white, 0.65)!;

  // Ambient drop shadow (slightly soft & rich)
  canvas.drawCircle(
    center + Offset(0, radius * 0.2),
    radius * 0.86,
    Paint()
      ..shader = RadialGradient(
        colors: [Colors.black.withValues(alpha: 0.42), Colors.transparent],
      ).createShader(Rect.fromCircle(center: center + Offset(0, radius * 0.2), radius: radius * 0.9)),
  );

  // Subtle colored inner glow behind shape
  canvas.drawCircle(
    center,
    radius * 1.06,
    Paint()
      ..shader = RadialGradient(
        colors: [color.withValues(alpha: 0.28), Colors.transparent],
      ).createShader(Rect.fromCircle(center: center, radius: radius * 1.06)),
  );

  // Main glossy 3D gradient fill
  final fillPaint = Paint()
    ..shader = RadialGradient(
      center: const Alignment(-0.34, -0.38),
      radius: 1.08,
      colors: [lighter, color, darker],
      stops: const [0.0, 0.52, 1.0],
    ).createShader(Rect.fromCircle(center: center, radius: radius));
  _paintBaseShape(canvas, center, radius, gemColor, fillPaint);

  // Theme-specific artisan craft inside the gem
  if (theme == CandyThemeId.gems) {
    // Crisp inner cut facet highlight
    _paintBaseShape(
      canvas,
      center + Offset(0, -radius * 0.04),
      radius * 0.58,
      gemColor,
      Paint()..color = Colors.white.withValues(alpha: 0.22),
    );
    _paintBaseShape(
      canvas,
      center + Offset(0, -radius * 0.04),
      radius * 0.58,
      gemColor,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.48)
        ..style = PaintingStyle.stroke
        ..strokeWidth = max(1.0, radius * 0.055),
    );
  } else if (theme == CandyThemeId.dinos) {
    // Cute organic egg speckles
    final sp = Paint()..color = Colors.white.withValues(alpha: 0.34);
    canvas.drawCircle(center + Offset(radius * 0.28, radius * 0.14), radius * 0.15, sp);
    canvas.drawCircle(center + Offset(-radius * 0.22, radius * 0.32), radius * 0.11, sp);
  } else if (theme == CandyThemeId.space) {
    // Tiny orbital ring across center
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-0.32);
    canvas.drawArc(
      Rect.fromCenter(center: Offset.zero, width: radius * 1.95, height: radius * 0.62),
      0.1,
      pi - 0.2,
      false,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = max(1.2, radius * 0.08)
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();
  }

  // Bottom bounce rim light (gives genuine 3D candy/glass volume!)
  canvas.drawArc(
    Rect.fromCircle(center: center, radius: radius * 0.72),
    0.45,
    pi - 0.9,
    false,
    Paint()
      ..color = rimBounce.withValues(alpha: 0.38)
      ..style = PaintingStyle.stroke
      ..strokeWidth = max(1.4, radius * 0.1)
      ..strokeCap = StrokeCap.round,
  );

  // Crisp outer rim
  final rimPaint = Paint()
    ..color = Colors.white.withValues(alpha: 0.52)
    ..style = PaintingStyle.stroke
    ..strokeWidth = max(1.1, radius * 0.075);
  _paintBaseShape(canvas, center, radius * 0.97, gemColor, rimPaint);

  // Curved primary specular gloss + sugar pinpoint dot
  canvas.save();
  canvas.translate(center.dx - radius * 0.24, center.dy - radius * 0.3);
  canvas.rotate(-0.48);
  canvas.drawOval(
    Rect.fromCenter(center: Offset.zero, width: radius * 0.52, height: radius * 0.24),
    Paint()..color = Colors.white.withValues(alpha: 0.72),
  );
  canvas.restore();
  canvas.drawCircle(
    center + Offset(-radius * 0.02, -radius * 0.44),
    radius * 0.08,
    Paint()..color = Colors.white.withValues(alpha: 0.85),
  );

  // Periodic twinkle glint on gems
  final glintPhase = (time * 1.4 + gemColor.index * 1.1) % 4.2;
  if (glintPhase < 0.45) {
    final g = sin((glintPhase / 0.45) * pi);
    _drawFourPointStar(
      canvas,
      center + Offset(radius * 0.36, -radius * 0.32),
      radius * 0.3 * g,
      Colors.white.withValues(alpha: 0.92 * g),
    );
  }

  // Striped special energy overlay
  if (special == SpecialType.stripedH || special == SpecialType.stripedV) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    if (special == SpecialType.stripedV) canvas.rotate(pi / 2);
    final pulse = 0.82 + 0.18 * sin(time * 11);
    final glowP = Paint()
      ..color = Colors.white.withValues(alpha: 0.45 * pulse)
      ..strokeWidth = radius * 0.28
      ..strokeCap = StrokeCap.round;
    final coreP = Paint()
      ..color = Colors.white.withValues(alpha: 0.96)
      ..strokeWidth = radius * 0.14
      ..strokeCap = StrokeCap.round;
    for (final yOff in [-radius * 0.24, radius * 0.24]) {
      canvas.drawLine(Offset(-radius * 0.72, yOff), Offset(radius * 0.72, yOff), glowP);
      canvas.drawLine(Offset(-radius * 0.72, yOff), Offset(radius * 0.72, yOff), coreP);
    }
    // Crisp directional chevron arrows
    final arrow = Path()
      ..moveTo(-radius * 1.06, 0)
      ..lineTo(-radius * 0.66, -radius * 0.24)
      ..lineTo(-radius * 0.66, radius * 0.24)
      ..close()
      ..moveTo(radius * 1.06, 0)
      ..lineTo(radius * 0.66, -radius * 0.24)
      ..lineTo(radius * 0.66, radius * 0.24)
      ..close();
    canvas.drawPath(arrow, Paint()..color = Colors.white);
    canvas.drawPath(
      arrow,
      Paint()
        ..color = darker
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    canvas.restore();
  }
}

void _paintBaseShape(Canvas canvas, Offset c, double r, GemColor color, Paint paint) {
  switch (color) {
    case GemColor.red: // Juicy Heart
      final p = Path();
      p.moveTo(c.dx, c.dy + r * 0.84);
      p.cubicTo(c.dx - r * 1.18, c.dy + r * 0.18, c.dx - r * 0.96, c.dy - r * 0.96, c.dx, c.dy - r * 0.3);
      p.cubicTo(c.dx + r * 0.96, c.dy - r * 0.96, c.dx + r * 1.18, c.dy + r * 0.18, c.dx, c.dy + r * 0.84);
      canvas.drawPath(p, paint);
      break;
    case GemColor.blue: // Plump Droplet
      final p = Path();
      p.moveTo(c.dx, c.dy - r * 0.96);
      p.cubicTo(c.dx + r * 0.98, c.dy - r * 0.04, c.dx + r * 0.94, c.dy + r * 0.92, c.dx, c.dy + r * 0.92);
      p.cubicTo(c.dx - r * 0.94, c.dy + r * 0.92, c.dx - r * 0.98, c.dy - r * 0.04, c.dx, c.dy - r * 0.96);
      canvas.drawPath(p, paint);
      break;
    case GemColor.green: // Pillowy Emerald Cushion
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: c, width: r * 1.66, height: r * 1.66),
          Radius.circular(r * 0.44),
        ),
        paint,
      );
      break;
    case GemColor.yellow: // Plump 5-Point Star
      final p = Path();
      for (var i = 0; i < 10; i++) {
        final a = -pi / 2 + i * pi / 5;
        final rad = i.isEven ? r * 1.03 : r * 0.54;
        final x = c.dx + cos(a) * rad;
        final y = c.dy + sin(a) * rad;
        if (i == 0) {
          p.moveTo(x, y);
        } else {
          p.lineTo(x, y);
        }
      }
      p.close();
      canvas.drawPath(p, paint);
      break;
    case GemColor.purple: // Brilliant Diamond
      final p = Path()
        ..moveTo(c.dx, c.dy - r * 0.98)
        ..lineTo(c.dx + r * 0.88, c.dy)
        ..lineTo(c.dx, c.dy + r * 0.98)
        ..lineTo(c.dx - r * 0.88, c.dy)
        ..close();
      canvas.drawPath(p, paint);
      break;
    case GemColor.orange: // Hexagonal Honey Gem
      final p = Path();
      for (var i = 0; i < 6; i++) {
        final a = -pi / 2 + i * pi / 3;
        final x = c.dx + cos(a) * r * 0.95;
        final y = c.dy + sin(a) * r * 0.95;
        if (i == 0) {
          p.moveTo(x, y);
        } else {
          p.lineTo(x, y);
        }
      }
      p.close();
      canvas.drawPath(p, paint);
      break;
  }
}

void _drawCartoonBomb(Canvas canvas, Offset c, double r, Color color, double time) {
  final pulse = 1.0 + 0.08 * sin(time * 10);
  final bodyCenter = c + Offset(0, r * 0.12);
  final br = r * 0.88 * pulse;

  // Fast radial glow halo (no heavy blur!)
  canvas.drawCircle(
    bodyCenter,
    br * 1.4,
    Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFFFF8C2E).withValues(alpha: 0.45),
          color.withValues(alpha: 0.2),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: bodyCenter, radius: br * 1.4)),
  );

  // Drop shadow
  canvas.drawCircle(
    bodyCenter + Offset(0, r * 0.15),
    br,
    Paint()..color = Colors.black.withValues(alpha: 0.4),
  );

  // 3D glossy colored bomb sphere
  final bodyColor = Color.lerp(const Color(0xFF1D223B), color, 0.56)!;
  final bodyLight = Color.lerp(color, Colors.white, 0.55)!;
  final bodyDark = Color.lerp(const Color(0xFF0A0C18), color, 0.18)!;
  canvas.drawCircle(
    bodyCenter,
    br,
    Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.36, -0.36),
        radius: 1.06,
        colors: [bodyLight, bodyColor, bodyDark],
        stops: const [0.0, 0.46, 1.0],
      ).createShader(Rect.fromCircle(center: bodyCenter, radius: br)),
  );

  // Glowing core pulse icon inside bomb
  final coreGlow = 0.55 + 0.45 * sin(time * 14);
  canvas.drawCircle(
    bodyCenter,
    br * 0.4,
    Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFFFFF59D).withValues(alpha: 0.65 * coreGlow),
          const Color(0xFFFF6D00).withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromCircle(center: bodyCenter, radius: br * 0.4)),
  );

  canvas.drawCircle(
    bodyCenter,
    br,
    Paint()
      ..color = Colors.white.withValues(alpha: 0.68)
      ..style = PaintingStyle.stroke
      ..strokeWidth = max(1.2, r * 0.08),
  );

  // Specular curved gloss
  canvas.save();
  canvas.translate(bodyCenter.dx - br * 0.3, bodyCenter.dy - br * 0.3);
  canvas.rotate(-0.55);
  canvas.drawOval(
    Rect.fromCenter(center: Offset.zero, width: br * 0.5, height: br * 0.24),
    Paint()..color = Colors.white.withValues(alpha: 0.7),
  );
  canvas.restore();

  // Metallic collar cap with mini rivets
  final collar = Rect.fromCenter(
    center: bodyCenter + Offset(0, -br * 0.88),
    width: br * 0.6,
    height: br * 0.3,
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(collar, Radius.circular(r * 0.08)),
    Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF8C97B2), Color(0xFFEBF0FA), Color(0xFF6B7591)],
      ).createShader(collar),
  );

  // Curved woven fuse
  final fuseStart = bodyCenter + Offset(0, -br * 0.98);
  final fuseEnd = bodyCenter + Offset(br * 0.56, -br * 1.28);
  final fusePath = Path()
    ..moveTo(fuseStart.dx, fuseStart.dy)
    ..quadraticBezierTo(bodyCenter.dx + br * 0.14, bodyCenter.dy - br * 1.44, fuseEnd.dx, fuseEnd.dy);
  canvas.drawPath(
    fusePath,
    Paint()
      ..color = const Color(0xFFD9B684)
      ..style = PaintingStyle.stroke
      ..strokeWidth = max(1.6, r * 0.11)
      ..strokeCap = StrokeCap.round,
  );

  // Animated bright spark star + micro sparks
  final sparkScale = 0.82 + 0.36 * sin(time * 24).abs();
  canvas.drawCircle(
    fuseEnd,
    r * 0.52 * sparkScale,
    Paint()
      ..shader = RadialGradient(
        colors: [const Color(0xFFFFF59D).withValues(alpha: 0.9), const Color(0xFFFF6D00).withValues(alpha: 0.0)],
      ).createShader(Rect.fromCircle(center: fuseEnd, radius: r * 0.52 * sparkScale)),
  );
  _drawFourPointStar(canvas, fuseEnd, r * 0.42 * sparkScale, const Color(0xFFFF9800));
  _drawFourPointStar(canvas, fuseEnd, r * 0.24 * sparkScale, Colors.white);
  // 2 tiny flying sparks
  for (var i = 0; i < 2; i++) {
    final spT = (time * 3.5 + i * 0.5) % 1.0;
    final a = -0.8 + i * 1.3;
    canvas.drawCircle(
      fuseEnd + Offset(cos(a) * r * 0.55 * spT, sin(a) * r * 0.55 * spT),
      r * 0.08 * (1 - spT),
      Paint()..color = const Color(0xFFFFE57F).withValues(alpha: 1 - spT),
    );
  }
}

void _drawRainbowStar(Canvas canvas, Offset c, double r, double time) {
  canvas.save();
  canvas.translate(c.dx, c.dy);

  // Radiant prismatic halo
  canvas.drawCircle(
    Offset.zero,
    r * 1.38,
    Paint()
      ..shader = RadialGradient(
        colors: [
          Colors.white.withValues(alpha: 0.5),
          const Color(0xFFB36BFF).withValues(alpha: 0.25),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: r * 1.38)),
  );

  canvas.rotate(time * 1.9);

  // Glossy dark crystal core sphere
  canvas.drawCircle(
    Offset.zero,
    r * 0.92,
    Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.3, -0.3),
        colors: [Color(0xFF4F468A), Color(0xFF1A143B), Color(0xFF0A061C)],
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: r * 0.92)),
  );

  const ringColors = [
    Color(0xFFFF2F68),
    Color(0xFFFF8C2E),
    Color(0xFFFFE042),
    Color(0xFF2CF58D),
    Color(0xFF2CF5FF),
    Color(0xFFC264FF),
  ];
  for (var i = 0; i < 6; i++) {
    final a = i * pi / 3;
    final pos = Offset(cos(a) * r * 0.55, sin(a) * r * 0.55);
    canvas.drawCircle(
      pos,
      r * 0.28,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.3, -0.3),
          colors: [Colors.white, ringColors[i]],
        ).createShader(Rect.fromCircle(center: pos, radius: r * 0.28)),
    );
  }
  _drawFourPointStar(canvas, Offset.zero, r * 0.44, Colors.white);
  canvas.restore();
}

void _drawCrownTreasure(Canvas canvas, Offset c, double r, double time) {
  final bob = sin(time * 4.2) * r * 0.08;
  final cc = c + Offset(0, bob);

  // Warm golden aura
  canvas.drawCircle(
    cc,
    r * 1.32,
    Paint()
      ..shader = RadialGradient(
        colors: [AppColors.neonGold.withValues(alpha: 0.52), Colors.transparent],
      ).createShader(Rect.fromCircle(center: cc, radius: r * 1.32)),
  );

  // Shadow
  final p = Path()
    ..moveTo(cc.dx - r * 0.8, cc.dy + r * 0.54)
    ..lineTo(cc.dx - r * 0.92, cc.dy - r * 0.36)
    ..lineTo(cc.dx - r * 0.36, cc.dy + r * 0.06)
    ..lineTo(cc.dx, cc.dy - r * 0.78)
    ..lineTo(cc.dx + r * 0.36, cc.dy + r * 0.06)
    ..lineTo(cc.dx + r * 0.92, cc.dy - r * 0.36)
    ..lineTo(cc.dx + r * 0.8, cc.dy + r * 0.54)
    ..close();

  canvas.drawPath(
    p,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFFFF8B8), Color(0xFFFFCE29), Color(0xFFE07F00), Color(0xFFFFE57F)],
      ).createShader(Rect.fromCircle(center: cc, radius: r)),
  );
  canvas.drawPath(
    p,
    Paint()
      ..color = Colors.white.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = max(1.4, r * 0.085),
  );
  // Tip pearls
  canvas.drawCircle(cc + Offset(-r * 0.92, -r * 0.36), r * 0.12, Paint()..color = const Color(0xFFFFF8C4));
  canvas.drawCircle(cc + Offset(0, -r * 0.78), r * 0.15, Paint()..color = Colors.white);
  canvas.drawCircle(cc + Offset(r * 0.92, -r * 0.36), r * 0.12, Paint()..color = const Color(0xFFFFF8C4));
  // Jewels
  canvas.drawCircle(cc + Offset(0, r * 0.2), r * 0.17, Paint()..color = const Color(0xFFFF2F68));
  canvas.drawCircle(cc + Offset(-r * 0.44, r * 0.25), r * 0.11, Paint()..color = const Color(0xFF2CF5FF));
  canvas.drawCircle(cc + Offset(r * 0.44, r * 0.25), r * 0.11, Paint()..color = const Color(0xFF42F58D));
  // Twinkle star
  _drawFourPointStar(
    canvas,
    cc + Offset(r * 0.62, -r * 0.62),
    r * (0.2 + 0.12 * sin(time * 7).abs()),
    Colors.white,
  );
}

class CandyBoardPainter extends CustomPainter {
  final int rows;
  final int cols;
  final List<List<int>> ice;
  final List<VisualTile> tiles;
  final CandyThemeId theme;
  final GridPos? selected;
  final HintMove? hint;
  final double hintPulse;
  final double time;
  final List<CandyParticle> particles;
  final List<ActiveBeam> beams;
  final List<ActiveShockwave> shockwaves;
  final List<ActiveRainbowRay> rainbowRays;
  final List<FloatingCallout> callouts;
  final CandyBoosterType? armedBooster;

  CandyBoardPainter({
    required this.rows,
    required this.cols,
    required this.ice,
    required this.tiles,
    required this.theme,
    required this.selected,
    required this.hint,
    required this.hintPulse,
    required this.time,
    required this.particles,
    required this.beams,
    required this.shockwaves,
    required this.rainbowRays,
    required this.callouts,
    this.armedBooster,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final pal = CandyThemePalette.of(theme);
    final cellW = size.width / cols;
    final cellH = size.height / rows;
    final cell = min(cellW, cellH);

    // Outer deep shadow frame
    final outerRect = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(24));
    canvas.drawRRect(
      outerRect.inflate(3),
      Paint()..color = Colors.black.withValues(alpha: 0.48),
    );
    canvas.drawRRect(outerRect, Paint()..color = pal.boardBg);

    canvas.save();
    canvas.clipRRect(outerRect);

    // Pillowy 3D checkerboard cells & crystalline ice
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        final rect = Rect.fromLTWH(c * cellW, r * cellH, cellW, cellH);
        final cellRect = RRect.fromRectAndRadius(rect.deflate(1.6), const Radius.circular(10));
        final base = (r + c).isEven ? pal.cellA : pal.cellB;
        canvas.drawRRect(
          cellRect,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.lerp(base, Colors.white, 0.08)!,
                base,
                Color.lerp(base, Colors.black, 0.16)!,
              ],
            ).createShader(rect),
        );

        final iceLvl = ice[r][c];
        if (iceLvl > 0) {
          final ir = RRect.fromRectAndRadius(rect.deflate(2.5), const Radius.circular(10));
          canvas.drawRRect(
            ir,
            Paint()
              ..shader = LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: iceLvl >= 2
                    ? [const Color(0xE8D8F9FF), const Color(0xCC7ADFFF), const Color(0xD83BB4E8)]
                    : [const Color(0x98C6F6FF), const Color(0x6E64D8FF)],
              ).createShader(rect),
          );
          // Diagonal crystalline facet sheen
          canvas.drawLine(
            Offset(rect.left + cell * 0.18, rect.top + cell * 0.18),
            Offset(rect.right - cell * 0.35, rect.bottom - cell * 0.35),
            Paint()
              ..color = Colors.white.withValues(alpha: iceLvl >= 2 ? 0.55 : 0.32)
              ..strokeWidth = cell * 0.12
              ..strokeCap = StrokeCap.round,
          );
          canvas.drawRRect(
            ir,
            Paint()
              ..color = Colors.white.withValues(alpha: iceLvl >= 2 ? 0.94 : 0.72)
              ..style = PaintingStyle.stroke
              ..strokeWidth = iceLvl >= 2 ? 2.6 : 1.6,
          );
          if (iceLvl == 1) {
            final cp = Paint()
              ..color = Colors.white.withValues(alpha: 0.88)
              ..strokeWidth = 1.6
              ..strokeCap = StrokeCap.round;
            canvas.drawLine(
              rect.center + Offset(-cell * 0.28, -cell * 0.22),
              rect.center + Offset(cell * 0.06, -cell * 0.02),
              cp,
            );
            canvas.drawLine(
              rect.center + Offset(cell * 0.06, -cell * 0.02),
              rect.center + Offset(cell * 0.28, cell * 0.28),
              cp,
            );
            canvas.drawLine(
              rect.center + Offset(cell * 0.06, -cell * 0.02),
              rect.center + Offset(-cell * 0.16, cell * 0.22),
              cp,
            );
          }
        }
      }
    }

    // Selected cell highlight
    if (selected != null) {
      final sRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(selected!.c * cellW + 2, selected!.r * cellH + 2, cellW - 4, cellH - 4),
        const Radius.circular(12),
      );
      canvas.drawRRect(sRect, Paint()..color = AppColors.neonGold.withValues(alpha: 0.22));
      canvas.drawRRect(
        sRect,
        Paint()
          ..color = AppColors.neonGold
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.2,
      );
    }

    // Draw gems
    for (final vt in tiles) {
      if (vt.alpha <= 0.01 || vt.scale <= 0.01) continue;
      final cx = (vt.x + 0.5) * cellW;
      final cy = (vt.y + 0.5) * cellH;
      var scale = vt.scale;
      var dx = 0.0;
      var dy = 0.0;

      if (hint != null &&
          ((vt.tile.row == hint!.a.r && vt.tile.col == hint!.a.c) ||
              (vt.tile.row == hint!.b.r && vt.tile.col == hint!.b.c))) {
        final w = sin(hintPulse * pi * 6);
        scale *= 1.0 + 0.11 * w.abs();
        dx = w * cell * 0.055;
      }

      if (selected != null && vt.tile.row == selected!.r && vt.tile.col == selected!.c) {
        scale *= 1.12;
      }

      canvas.save();
      if (vt.alpha < 0.99) {
        canvas.saveLayer(
          Rect.fromCenter(center: Offset(cx + dx, cy + dy), width: cell * 1.4, height: cell * 1.4),
          Paint()..color = Colors.white.withValues(alpha: vt.alpha.clamp(0.0, 1.0)),
        );
      }
      drawGemShape(
        canvas,
        center: Offset(cx + dx, cy + dy),
        radius: cell * 0.39 * scale,
        gemColor: vt.tile.color,
        theme: theme,
        special: vt.tile.special,
        isTreasure: vt.tile.isTreasure,
        time: time,
      );
      if (vt.alpha < 0.99) {
        canvas.restore();
      }
      canvas.restore();
    }

    // Jagged electric lightning arcs for Rainbow / Color Zap
    for (final rr in rainbowRays) {
      final t = (rr.life / rr.maxLife).clamp(0.0, 1.0);
      final p1 = Offset((rr.from.c + 0.5) * cellW, (rr.from.r + 0.5) * cellH);
      final p2 = Offset((rr.to.c + 0.5) * cellW, (rr.to.r + 0.5) * cellH);
      final path = Path()..moveTo(p1.dx, p1.dy);
      const segs = 5;
      for (var s = 1; s < segs; s++) {
        final f = s / segs;
        final jx = sin(time * 60 + s * 3.1 + rr.to.r) * cell * 0.22;
        final jy = cos(time * 52 + s * 2.3 + rr.to.c) * cell * 0.22;
        path.lineTo(p1.dx + (p2.dx - p1.dx) * f + jx, p1.dy + (p2.dy - p1.dy) * f + jy);
      }
      path.lineTo(p2.dx, p2.dy);
      canvas.drawPath(
        path,
        Paint()
          ..color = AppColors.neonCyan.withValues(alpha: 0.72 * t)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 9 * t
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
      canvas.drawPath(
        path,
        Paint()
          ..color = Colors.white.withValues(alpha: t)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.5 * t
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }

    // Striped beam flashes (glowing laser tubes)
    for (final b in beams) {
      final t = (b.life / b.maxLife).clamp(0.0, 1.0);
      final rect = b.horizontal
          ? Rect.fromLTWH(0, b.index * cellH + cellH * (0.5 - 0.38 * t), size.width, cellH * 0.76 * t)
          : Rect.fromLTWH(b.index * cellW + cellW * (0.5 - 0.38 * t), 0, cellW * 0.76 * t, size.height);
      canvas.drawRect(rect, Paint()..color = b.color.withValues(alpha: 0.72 * t));
      final core = b.horizontal
          ? Rect.fromLTWH(0, b.index * cellH + cellH * (0.5 - 0.16 * t), size.width, cellH * 0.32 * t)
          : Rect.fromLTWH(b.index * cellW + cellW * (0.5 - 0.16 * t), 0, cellW * 0.32 * t, size.height);
      canvas.drawRect(core, Paint()..color = Colors.white.withValues(alpha: t));
    }

    // Multi-ring bomb shockwaves
    for (final sw in shockwaves) {
      final progress = 1.0 - (sw.life / sw.maxLife).clamp(0.0, 1.0);
      final c = Offset((sw.pos.c + 0.5) * cellW, (sw.pos.r + 0.5) * cellH);
      // Warm flash burst in center
      if (progress < 0.5) {
        final f = 1.0 - progress * 2;
        canvas.drawCircle(
          c,
          cell * (1.2 + progress * 1.4),
          Paint()
            ..shader = RadialGradient(
              colors: [
                const Color(0xFFFFF59D).withValues(alpha: 0.85 * f),
                const Color(0xFFFF6D00).withValues(alpha: 0.45 * f),
                Colors.transparent,
              ],
            ).createShader(Rect.fromCircle(center: c, radius: cell * 2.0)),
        );
      }
      canvas.drawCircle(
        c,
        cell * (0.45 + progress * 2.35),
        Paint()
          ..color = const Color(0xFFFF9800).withValues(alpha: (1 - progress) * 0.85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 12 * (1 - progress),
      );
      canvas.drawCircle(
        c,
        cell * (0.35 + progress * 2.15),
        Paint()
          ..color = Colors.white.withValues(alpha: (1 - progress) * 0.95)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5 * (1 - progress),
      );
    }

    // Particles (stars & glossy droplets)
    for (final pt in particles) {
      final t = (pt.life / pt.maxLife).clamp(0.0, 1.0);
      final pos = Offset(pt.x * cellW, pt.y * cellH);
      if (pt.isStar) {
        _drawFourPointStar(canvas, pos, pt.radius * 1.55 * t, pt.color.withValues(alpha: t));
        _drawFourPointStar(canvas, pos, pt.radius * 0.72 * t, Colors.white.withValues(alpha: t));
      } else {
        canvas.drawCircle(pos, pt.radius * t, Paint()..color = pt.color.withValues(alpha: t));
        canvas.drawCircle(
          pos + Offset(-pt.radius * 0.25 * t, -pt.radius * 0.25 * t),
          pt.radius * 0.35 * t,
          Paint()..color = Colors.white.withValues(alpha: t * 0.7),
        );
      }
    }

    // Floating callouts
    for (final fc in callouts) {
      final t = (fc.life / fc.maxLife).clamp(0.0, 1.0);
      final tp = TextPainter(
        text: TextSpan(
          text: fc.text,
          style: TextStyle(
            color: fc.color.withValues(alpha: t),
            fontSize: fc.fontSize,
            fontWeight: FontWeight.w900,
            shadows: [
              Shadow(color: Colors.black.withValues(alpha: t * 0.85), blurRadius: 8, offset: const Offset(0, 2)),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(fc.x * cellW - tp.width / 2, fc.y * cellH - tp.height / 2));
    }

    canvas.restore();

    // Multi-layer beveled outer border (pulses gold when booster is armed)
    final borderColor = armedBooster != null
        ? Color.lerp(AppColors.neonGold, AppColors.neonPink, 0.5 + 0.5 * sin(time * 8))!
        : pal.border;
    canvas.drawRRect(
      outerRect,
      Paint()
        ..color = borderColor.withValues(alpha: 0.32)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9,
    );
    canvas.drawRRect(
      outerRect,
      Paint()
        ..color = borderColor.withValues(alpha: 0.92)
        ..style = PaintingStyle.stroke
        ..strokeWidth = armedBooster != null ? 4.5 : 3.2,
    );
  }

  @override
  bool shouldRepaint(covariant CandyBoardPainter oldDelegate) => true;
}
