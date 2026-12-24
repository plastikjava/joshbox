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

  CandyParticle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.maxLife,
    required this.radius,
    required this.color,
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
  ActiveBeam({required this.horizontal, required this.index, required this.color, this.maxLife = 0.28})
      : life = maxLife;
}

class ActiveShockwave {
  final GridPos pos;
  double life;
  final double maxLife;
  ActiveShockwave({required this.pos, this.maxLife = 0.35}) : life = maxLife;
}

class ActiveRainbowRay {
  final GridPos from;
  final GridPos to;
  double life;
  final double maxLife;
  ActiveRainbowRay({required this.from, required this.to, this.maxLife = 0.32}) : life = maxLife;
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
  final List<Color> gemColors;

  const CandyThemePalette({
    required this.boardBg,
    required this.cellA,
    required this.cellB,
    required this.border,
    required this.gemColors,
  });

  static CandyThemePalette of(CandyThemeId id) {
    switch (id) {
      case CandyThemeId.sweets:
        return const CandyThemePalette(
          boardBg: Color(0xFF281238),
          cellA: Color(0xFF391C4F),
          cellB: Color(0xFF311644),
          border: Color(0xFFFF66B2),
          gemColors: [
            Color(0xFFFF3B6B), // red heart
            Color(0xFF2CD3FF), // blue drop
            Color(0xFF43F07A), // green clover
            Color(0xFFFFD83B), // yellow star
            Color(0xFFBE6BFF), // purple diamond
            Color(0xFFFF8C2E), // orange sun/moon
          ],
        );
      case CandyThemeId.space:
        return const CandyThemePalette(
          boardBg: Color(0xFF0A1432),
          cellA: Color(0xFF12214E),
          cellB: Color(0xFF0E1B40),
          border: Color(0xFF3CE8FF),
          gemColors: [
            Color(0xFFFF5277),
            Color(0xFF35E3FF),
            Color(0xFF4CF5A1),
            Color(0xFFFFDF57),
            Color(0xFFB775FF),
            Color(0xFFFF963E),
          ],
        );
      case CandyThemeId.dinos:
        return const CandyThemePalette(
          boardBg: Color(0xFF102A1E),
          cellA: Color(0xFF193C2C),
          cellB: Color(0xFF143325),
          border: Color(0xFF6EF27E),
          gemColors: [
            Color(0xFFFF5B5B),
            Color(0xFF36C5FF),
            Color(0xFF60F06E),
            Color(0xFFFFD742),
            Color(0xFFC47BFF),
            Color(0xFFFF9538),
          ],
        );
      case CandyThemeId.gems:
        return const CandyThemePalette(
          boardBg: Color(0xFF181134),
          cellA: Color(0xFF261C4F),
          cellB: Color(0xFF201744),
          border: Color(0xFFFFD24A),
          gemColors: [
            Color(0xFFFF3666),
            Color(0xFF28C8FF),
            Color(0xFF38EE9A),
            Color(0xFFFFE042),
            Color(0xFFC264FF),
            Color(0xFFFF922B),
          ],
        );
    }
  }
}

Color gemColorFor(GemColor c, CandyThemeId theme) =>
    CandyThemePalette.of(theme).gemColors[c.index];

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
  final darker = Color.lerp(color, Colors.black, 0.35)!;
  final lighter = Color.lerp(color, Colors.white, 0.45)!;

  // Drop shadow
  final shadowOffset = Offset(0, radius * 0.14);
  final shadowPaint = Paint()..color = Colors.black.withValues(alpha: 0.32);
  _paintBaseShape(canvas, center + shadowOffset, radius * 0.96, gemColor, shadowPaint);

  // Main glossy gradient fill
  final fillPaint = Paint()
    ..shader = RadialGradient(
      center: const Alignment(-0.32, -0.35),
      radius: 1.05,
      colors: [lighter, color, darker],
      stops: const [0.0, 0.55, 1.0],
    ).createShader(Rect.fromCircle(center: center, radius: radius));
  _paintBaseShape(canvas, center, radius, gemColor, fillPaint);

  // Crisp subtle rim
  final rimPaint = Paint()
    ..color = Colors.white.withValues(alpha: 0.38)
    ..style = PaintingStyle.stroke
    ..strokeWidth = radius * 0.08;
  _paintBaseShape(canvas, center, radius * 0.96, gemColor, rimPaint);

  // Specular highlight
  canvas.drawOval(
    Rect.fromCenter(
      center: center + Offset(-radius * 0.24, -radius * 0.28),
      width: radius * 0.46,
      height: radius * 0.24,
    ),
    Paint()..color = Colors.white.withValues(alpha: 0.6),
  );

  // Special overlays
  if (special == SpecialType.stripedH || special == SpecialType.stripedV) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    if (special == SpecialType.stripedV) canvas.rotate(pi / 2);
    final sp = Paint()
      ..color = Colors.white.withValues(alpha: 0.92)
      ..strokeWidth = radius * 0.16
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(-radius * 0.72, -radius * 0.22), Offset(radius * 0.72, -radius * 0.22), sp);
    canvas.drawLine(Offset(-radius * 0.72, radius * 0.22), Offset(radius * 0.72, radius * 0.22), sp);
    // Tiny directional arrow tips
    final tip = Path()
      ..moveTo(-radius * 0.98, 0)
      ..lineTo(-radius * 0.68, -radius * 0.18)
      ..lineTo(-radius * 0.68, radius * 0.18)
      ..close()
      ..moveTo(radius * 0.98, 0)
      ..lineTo(radius * 0.68, -radius * 0.18)
      ..lineTo(radius * 0.68, radius * 0.18)
      ..close();
    canvas.drawPath(tip, Paint()..color = Colors.white);
    canvas.restore();
  }
}

void _drawCartoonBomb(Canvas canvas, Offset c, double r, Color color, double time) {
  final pulse = 1.0 + 0.07 * sin(time * 10);
  final bodyCenter = c + Offset(0, r * 0.1);
  final br = r * 0.86 * pulse;

  // Glowing aura ring
  canvas.drawCircle(
    bodyCenter,
    br * 1.24,
    Paint()
      ..color = color.withValues(alpha: 0.42)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
  );

  // Drop shadow
  canvas.drawCircle(
    bodyCenter + Offset(0, r * 0.12),
    br,
    Paint()..color = Colors.black.withValues(alpha: 0.36),
  );

  // Glossy bomb sphere tinted with gem color
  final bodyColor = Color.lerp(const Color(0xFF1F233A), color, 0.55)!;
  final bodyLight = Color.lerp(color, Colors.white, 0.45)!;
  final bodyDark = Color.lerp(const Color(0xFF0E101D), color, 0.22)!;
  canvas.drawCircle(
    bodyCenter,
    br,
    Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.35, -0.35),
        radius: 1.05,
        colors: [bodyLight, bodyColor, bodyDark],
        stops: const [0.0, 0.45, 1.0],
      ).createShader(Rect.fromCircle(center: bodyCenter, radius: br)),
  );
  canvas.drawCircle(
    bodyCenter,
    br,
    Paint()
      ..color = Colors.white.withValues(alpha: 0.65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.08,
  );

  // Highlight oval
  canvas.drawOval(
    Rect.fromCenter(
      center: bodyCenter + Offset(-br * 0.3, -br * 0.3),
      width: br * 0.44,
      height: br * 0.22,
    ),
    Paint()..color = Colors.white.withValues(alpha: 0.62),
  );

  // Metallic collar cap
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: bodyCenter + Offset(0, -br * 0.88),
        width: br * 0.56,
        height: br * 0.28,
      ),
      Radius.circular(r * 0.08),
    ),
    Paint()..color = const Color(0xFFCBD4E8),
  );

  // Curved fuse
  final fuseStart = bodyCenter + Offset(0, -br * 0.96);
  final fuseEnd = bodyCenter + Offset(br * 0.52, -br * 1.24);
  final fusePath = Path()
    ..moveTo(fuseStart.dx, fuseStart.dy)
    ..quadraticBezierTo(
      bodyCenter.dx + br * 0.1,
      bodyCenter.dy - br * 1.38,
      fuseEnd.dx,
      fuseEnd.dy,
    );
  canvas.drawPath(
    fusePath,
    Paint()
      ..color = const Color(0xFFD6B98C)
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.11
      ..strokeCap = StrokeCap.round,
  );

  // Flickering spark star
  final sparkScale = 0.8 + 0.38 * sin(time * 22).abs();
  final sr = r * 0.34 * sparkScale;
  final sp = Path();
  for (var i = 0; i < 8; i++) {
    final a = i * pi / 4 + time * 4;
    final rad = i.isEven ? sr : sr * 0.42;
    final x = fuseEnd.dx + cos(a) * rad;
    final y = fuseEnd.dy + sin(a) * rad;
    if (i == 0) {
      sp.moveTo(x, y);
    } else {
      sp.lineTo(x, y);
    }
  }
  sp.close();
  canvas.drawPath(sp, Paint()..color = const Color(0xFFFF8C2E));
  canvas.drawCircle(fuseEnd, sr * 0.42, Paint()..color = const Color(0xFFFFF59D));
}

void _paintBaseShape(Canvas canvas, Offset c, double r, GemColor color, Paint paint) {
  switch (color) {
    case GemColor.red: // Heart
      final p = Path();
      p.moveTo(c.dx, c.dy + r * 0.82);
      p.cubicTo(c.dx - r * 1.15, c.dy + r * 0.18, c.dx - r * 0.95, c.dy - r * 0.95, c.dx, c.dy - r * 0.32);
      p.cubicTo(c.dx + r * 0.95, c.dy - r * 0.95, c.dx + r * 1.15, c.dy + r * 0.18, c.dx, c.dy + r * 0.82);
      canvas.drawPath(p, paint);
      break;
    case GemColor.blue: // Droplet
      final p = Path();
      p.moveTo(c.dx, c.dy - r * 0.95);
      p.cubicTo(c.dx + r * 0.95, c.dy - r * 0.05, c.dx + r * 0.92, c.dy + r * 0.92, c.dx, c.dy + r * 0.9);
      p.cubicTo(c.dx - r * 0.92, c.dy + r * 0.92, c.dx - r * 0.95, c.dy - r * 0.05, c.dx, c.dy - r * 0.95);
      canvas.drawPath(p, paint);
      break;
    case GemColor.green: // Rounded square / emerald cushion
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: c, width: r * 1.62, height: r * 1.62),
          Radius.circular(r * 0.42),
        ),
        paint,
      );
      break;
    case GemColor.yellow: // 5-point Star
      final p = Path();
      for (var i = 0; i < 10; i++) {
        final a = -pi / 2 + i * pi / 5;
        final rad = i.isEven ? r * 1.0 : r * 0.5;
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
    case GemColor.purple: // Diamond
      final p = Path()
        ..moveTo(c.dx, c.dy - r * 0.96)
        ..lineTo(c.dx + r * 0.86, c.dy)
        ..lineTo(c.dx, c.dy + r * 0.96)
        ..lineTo(c.dx - r * 0.86, c.dy)
        ..close();
      canvas.drawPath(p, paint);
      break;
    case GemColor.orange: // Hexagon pill
      final p = Path();
      for (var i = 0; i < 6; i++) {
        final a = -pi / 2 + i * pi / 3;
        final x = c.dx + cos(a) * r * 0.94;
        final y = c.dy + sin(a) * r * 0.94;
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

void _drawRainbowStar(Canvas canvas, Offset c, double r, double time) {
  canvas.save();
  canvas.translate(c.dx, c.dy);
  canvas.rotate(time * 1.6);

  // Outer glow
  canvas.drawCircle(
    Offset.zero,
    r * 1.05,
    Paint()
      ..color = Colors.white.withValues(alpha: 0.3)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
  );

  // Dark glossy core ball
  canvas.drawCircle(Offset.zero, r * 0.88, Paint()..color = const Color(0xFF1E1A3C));

  const ringColors = [
    Color(0xFFFF3B6B),
    Color(0xFFFF8C2E),
    Color(0xFFFFE042),
    Color(0xFF42F58D),
    Color(0xFF2CF5FF),
    Color(0xFFB36BFF),
  ];
  for (var i = 0; i < 6; i++) {
    final a = i * pi / 3;
    final pos = Offset(cos(a) * r * 0.56, sin(a) * r * 0.56);
    canvas.drawCircle(pos, r * 0.25, Paint()..color = ringColors[i]);
  }
  canvas.drawCircle(Offset.zero, r * 0.28, Paint()..color = Colors.white);
  canvas.restore();
}

void _drawCrownTreasure(Canvas canvas, Offset c, double r, double time) {
  final bob = sin(time * 4) * r * 0.08;
  final cc = c + Offset(0, bob);

  // Aura
  canvas.drawCircle(
    cc,
    r * 0.96,
    Paint()
      ..color = AppColors.neonGold.withValues(alpha: 0.32)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
  );

  final p = Path()
    ..moveTo(cc.dx - r * 0.78, cc.dy + r * 0.52)
    ..lineTo(cc.dx - r * 0.88, cc.dy - r * 0.35)
    ..lineTo(cc.dx - r * 0.35, cc.dy + r * 0.05)
    ..lineTo(cc.dx, cc.dy - r * 0.72)
    ..lineTo(cc.dx + r * 0.35, cc.dy + r * 0.05)
    ..lineTo(cc.dx + r * 0.88, cc.dy - r * 0.35)
    ..lineTo(cc.dx + r * 0.78, cc.dy + r * 0.52)
    ..close();

  canvas.drawPath(
    p,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFFF3A1), Color(0xFFFFC824), Color(0xFFE68A00)],
      ).createShader(Rect.fromCircle(center: cc, radius: r)),
  );
  canvas.drawPath(
    p,
    Paint()
      ..color = Colors.white.withValues(alpha: 0.8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.09,
  );
  // Gems on crown
  canvas.drawCircle(cc + Offset(0, r * 0.18), r * 0.15, Paint()..color = const Color(0xFFFF3B6B));
  canvas.drawCircle(cc + Offset(-r * 0.42, r * 0.24), r * 0.1, Paint()..color = const Color(0xFF2CF5FF));
  canvas.drawCircle(cc + Offset(r * 0.42, r * 0.24), r * 0.1, Paint()..color = const Color(0xFF42F58D));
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

    // Outer board rounded panel
    final boardRect = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(20));
    canvas.drawRRect(boardRect, Paint()..color = pal.boardBg);
    canvas.save();
    canvas.clipRRect(boardRect);

    // Checkerboard cells & ice layers
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        final rect = Rect.fromLTWH(c * cellW, r * cellH, cellW, cellH);
        canvas.drawRect(rect, Paint()..color = (r + c).isEven ? pal.cellA : pal.cellB);

        final iceLvl = ice[r][c];
        if (iceLvl > 0) {
          final ir = RRect.fromRectAndRadius(rect.deflate(2.5), const Radius.circular(9));
          canvas.drawRRect(
            ir,
            Paint()
              ..color = iceLvl >= 2
                  ? const Color(0xCC9BEFFF)
                  : const Color(0x7882E3FF),
          );
          canvas.drawRRect(
            ir,
            Paint()
              ..color = Colors.white.withValues(alpha: iceLvl >= 2 ? 0.9 : 0.65)
              ..style = PaintingStyle.stroke
              ..strokeWidth = iceLvl >= 2 ? 2.4 : 1.5,
          );
          if (iceLvl == 1) {
            // Cracked line visual
            final cp = Paint()
              ..color = Colors.white.withValues(alpha: 0.7)
              ..strokeWidth = 1.4;
            canvas.drawLine(
              rect.center + Offset(-cell * 0.25, -cell * 0.2),
              rect.center + Offset(cell * 0.1, 0),
              cp,
            );
            canvas.drawLine(
              rect.center + Offset(cell * 0.1, 0),
              rect.center + Offset(cell * 0.26, cell * 0.24),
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
      canvas.drawRRect(sRect, Paint()..color = Colors.white.withValues(alpha: 0.18));
      canvas.drawRRect(
        sRect,
        Paint()
          ..color = AppColors.neonGold
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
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

      // Hint wiggle
      if (hint != null &&
          ((vt.tile.row == hint!.a.r && vt.tile.col == hint!.a.c) ||
              (vt.tile.row == hint!.b.r && vt.tile.col == hint!.b.c))) {
        final w = sin(hintPulse * pi * 6);
        scale *= 1.0 + 0.09 * w.abs();
        dx = w * cell * 0.05;
      }

      if (selected != null && vt.tile.row == selected!.r && vt.tile.col == selected!.c) {
        scale *= 1.1;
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
        radius: cell * 0.37 * scale,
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

    // Rainbow rays
    for (final rr in rainbowRays) {
      final t = (rr.life / rr.maxLife).clamp(0.0, 1.0);
      final p1 = Offset((rr.from.c + 0.5) * cellW, (rr.from.r + 0.5) * cellH);
      final p2 = Offset((rr.to.c + 0.5) * cellW, (rr.to.r + 0.5) * cellH);
      canvas.drawLine(
        p1,
        p2,
        Paint()
          ..color = Colors.white.withValues(alpha: t)
          ..strokeWidth = 6 * t
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
    }

    // Striped beam flashes
    for (final b in beams) {
      final t = (b.life / b.maxLife).clamp(0.0, 1.0);
      final rect = b.horizontal
          ? Rect.fromLTWH(0, b.index * cellH + cellH * (0.5 - 0.34 * t), size.width, cellH * 0.68 * t)
          : Rect.fromLTWH(b.index * cellW + cellW * (0.5 - 0.34 * t), 0, cellW * 0.68 * t, size.height);
      canvas.drawRect(
        rect,
        Paint()..color = b.color.withValues(alpha: 0.72 * t),
      );
      final core = b.horizontal
          ? Rect.fromLTWH(0, b.index * cellH + cellH * (0.5 - 0.14 * t), size.width, cellH * 0.28 * t)
          : Rect.fromLTWH(b.index * cellW + cellW * (0.5 - 0.14 * t), 0, cellW * 0.28 * t, size.height);
      canvas.drawRect(core, Paint()..color = Colors.white.withValues(alpha: t));
    }

    // Bomb shockwaves
    for (final sw in shockwaves) {
      final progress = 1.0 - (sw.life / sw.maxLife).clamp(0.0, 1.0);
      final c = Offset((sw.pos.c + 0.5) * cellW, (sw.pos.r + 0.5) * cellH);
      canvas.drawCircle(
        c,
        cell * (0.4 + progress * 2.2),
        Paint()
          ..color = Colors.white.withValues(alpha: (1 - progress) * 0.9)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 10 * (1 - progress),
      );
    }

    // Particles
    for (final pt in particles) {
      final t = (pt.life / pt.maxLife).clamp(0.0, 1.0);
      canvas.drawCircle(
        Offset(pt.x * cellW, pt.y * cellH),
        pt.radius * t,
        Paint()..color = pt.color.withValues(alpha: t),
      );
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
              Shadow(color: Colors.black.withValues(alpha: t * 0.8), blurRadius: 6, offset: const Offset(0, 2)),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset(fc.x * cellW - tp.width / 2, fc.y * cellH - tp.height / 2),
      );
    }

    canvas.restore();

    // Glowing board border (pulses gold when a booster is armed!)
    final borderColor = armedBooster != null
        ? Color.lerp(AppColors.neonGold, AppColors.neonPink, 0.5 + 0.5 * sin(time * 8))!
        : pal.border.withValues(alpha: 0.78);
    canvas.drawRRect(
      boardRect,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = armedBooster != null ? 4.5 : 3,
    );
  }

  @override
  bool shouldRepaint(covariant CandyBoardPainter oldDelegate) => true;
}
