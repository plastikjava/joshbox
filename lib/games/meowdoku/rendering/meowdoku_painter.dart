import 'dart:math';
import 'package:flutter/material.dart';
import '../../../core/app_theme.dart';
import '../logic/meowdoku_engine.dart';
import '../models/meowdoku_types.dart';

const List<Color> kMeowRegionColors = [
  Color(0xFFFF9EB5), // strawberry coral
  Color(0xFF72D6FF), // sky breeze
  Color(0xFF78EDB2), // fresh mint
  Color(0xFFFFE175), // butter sunshine
  Color(0xFFC9A0FF), // lilac velvet
  Color(0xFFFFB57A), // warm apricot
  Color(0xFF72EBE2), // lagoon aqua
];

/// Cozy animated aurora & floating paw-print backdrop for Meowdoku.
class MeowBackdropPainter extends CustomPainter {
  final double time;
  MeowBackdropPainter(this.time);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0A2628), Color(0xFF0F403D), Color(0xFF15385A)],
        ).createShader(rect),
    );

    // Warm aurora blobs
    for (final (pos, radius, color) in [
      (Offset(size.width * 0.2, size.height * 0.22), size.width * 0.36, const Color(0xFF38F2A9).withValues(alpha: 0.16)),
      (Offset(size.width * 0.82, size.height * 0.72), size.width * 0.38, const Color(0xFFFFB57A).withValues(alpha: 0.13)),
      (Offset(size.width * 0.76, size.height * 0.18), size.width * 0.28, const Color(0xFF72D6FF).withValues(alpha: 0.16)),
    ]) {
      canvas.drawCircle(
        pos,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: [color, Colors.transparent],
          ).createShader(Rect.fromCircle(center: pos, radius: radius)),
      );
    }

    // Floating soft translucent paw prints
    for (var i = 0; i < 10; i++) {
      final px = ((i * 197.0) % 1000) / 1000 * size.width;
      final py = (1.0 - (((i * 0.16 + time * 0.018) % 1.18) - 0.09)) * size.height;
      final angle = sin(time * 0.5 + i) * 0.35 + (i.isEven ? -0.25 : 0.25);
      canvas.save();
      canvas.translate(px, py);
      canvas.rotate(angle);
      _drawPawPrint(canvas, Offset.zero, 11.0 + (i % 3) * 4.0, Colors.white.withValues(alpha: 0.065));
      canvas.restore();
    }

    // Warm bokeh sparkles
    for (var i = 0; i < 20; i++) {
      final x = ((i * 251.0) % 1000) / 1000 * size.width + sin(time * 0.6 + i) * 10;
      final y = ((i * 389.0) % 1000) / 1000 * size.height;
      final tw = 0.25 + 0.75 * (0.5 + 0.5 * sin(time * 1.9 + i * 1.4));
      canvas.drawCircle(
        Offset(x, y),
        2.5 + (i % 3) * 1.4,
        Paint()..color = const Color(0xFFFFF3C4).withValues(alpha: 0.28 * tw),
      );
    }
  }

  @override
  bool shouldRepaint(covariant MeowBackdropPainter oldDelegate) => oldDelegate.time != time;
}

void _drawPawPrint(Canvas canvas, Offset c, double r, Color color) {
  final p = Paint()..color = color;
  // Main pad
  canvas.drawOval(Rect.fromCenter(center: c + Offset(0, r * 0.28), width: r * 1.1, height: r * 0.85), p);
  // 3 tiny toes
  canvas.drawCircle(c + Offset(-r * 0.52, -r * 0.22), r * 0.27, p);
  canvas.drawCircle(c + Offset(0, -r * 0.44), r * 0.29, p);
  canvas.drawCircle(c + Offset(r * 0.52, -r * 0.22), r * 0.27, p);
}

/// Draws a kawaii storybook vector cat customized for [skin].
void drawMeowCat(
  Canvas canvas, {
  required Offset center,
  required double radius,
  required MeowSkinId skin,
  bool isConflict = false,
  bool happy = false,
  bool blink = false,
}) {
  final primary = isConflict
      ? const Color(0xFFFF5E73)
      : (skin == MeowSkinId.calico ? const Color(0xFFFFF4E3) : skin.primary);
  final furDark = isConflict
      ? const Color(0xFFD62845)
      : Color.lerp(primary, const Color(0xFF422820), 0.24)!;
  final earInner = isConflict ? const Color(0xFFFFCBD3) : const Color(0xFFFFA8BF);

  final headCenter = center + Offset(0, radius * 0.08);
  final r = radius * 0.78;

  // Ambient soft cushion shadow
  canvas.drawOval(
    Rect.fromCenter(center: headCenter + Offset(0, r * 0.56), width: r * 1.72, height: r * 0.72),
    Paint()..color = Colors.black.withValues(alpha: 0.2),
  );

  // Cute ears with soft curved tips
  final leftEar = Path()
    ..moveTo(headCenter.dx - r * 0.86, headCenter.dy - r * 0.06)
    ..quadraticBezierTo(headCenter.dx - r * 0.9, headCenter.dy - r * 1.05, headCenter.dx - r * 0.7, headCenter.dy - r * 1.15)
    ..quadraticBezierTo(headCenter.dx - r * 0.45, headCenter.dy - r * 1.0, headCenter.dx - r * 0.14, headCenter.dy - r * 0.68)
    ..close();
  final rightEar = Path()
    ..moveTo(headCenter.dx + r * 0.86, headCenter.dy - r * 0.06)
    ..quadraticBezierTo(headCenter.dx + r * 0.9, headCenter.dy - r * 1.05, headCenter.dx + r * 0.7, headCenter.dy - r * 1.15)
    ..quadraticBezierTo(headCenter.dx + r * 0.45, headCenter.dy - r * 1.0, headCenter.dx + r * 0.14, headCenter.dy - r * 0.68)
    ..close();
  canvas.drawPath(leftEar, Paint()..color = skin == MeowSkinId.calico && !isConflict ? const Color(0xFFFF9F45) : primary);
  canvas.drawPath(rightEar, Paint()..color = skin == MeowSkinId.calico && !isConflict ? const Color(0xFF5D4037) : primary);

  // Inner pink ears
  canvas.drawPath(
    Path()
      ..moveTo(headCenter.dx - r * 0.68, headCenter.dy - r * 0.24)
      ..lineTo(headCenter.dx - r * 0.62, headCenter.dy - r * 0.88)
      ..lineTo(headCenter.dx - r * 0.24, headCenter.dy - r * 0.6)
      ..close(),
    Paint()..color = earInner,
  );
  canvas.drawPath(
    Path()
      ..moveTo(headCenter.dx + r * 0.68, headCenter.dy - r * 0.24)
      ..lineTo(headCenter.dx + r * 0.62, headCenter.dy - r * 0.88)
      ..lineTo(headCenter.dx + r * 0.24, headCenter.dy - r * 0.6)
      ..close(),
    Paint()..color = earInner,
  );

  // Ninja headband ribbon tails fluttering behind head
  if (skin == MeowSkinId.ninjaCat && !isConflict) {
    final ribbon = Path()
      ..moveTo(headCenter.dx + r * 0.62, headCenter.dy - r * 0.34)
      ..quadraticBezierTo(headCenter.dx + r * 1.2, headCenter.dy - r * 0.56, headCenter.dx + r * 1.18, headCenter.dy - r * 0.12)
      ..lineTo(headCenter.dx + r * 0.72, headCenter.dy - r * 0.16)
      ..close();
    canvas.drawPath(ribbon, Paint()..color = const Color(0xFF10203A));
  }

  // Fluffy head with 3D fur gradient
  final headRect = Rect.fromCenter(center: headCenter, width: r * 1.94, height: r * 1.66);
  canvas.drawOval(
    headRect,
    Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.25, -0.4),
        radius: 1.05,
        colors: [Color.lerp(primary, Colors.white, 0.38)!, primary, furDark],
      ).createShader(headRect),
  );

  // Fluffy cheek tufts
  canvas.drawCircle(headCenter + Offset(-r * 0.82, r * 0.22), r * 0.24, Paint()..color = primary);
  canvas.drawCircle(headCenter + Offset(r * 0.82, r * 0.22), r * 0.24, Paint()..color = primary);

  // Calico patches + red collar with golden bell
  if (skin == MeowSkinId.calico && !isConflict) {
    canvas.drawOval(
      Rect.fromCenter(center: headCenter + Offset(-r * 0.45, -r * 0.46), width: r * 0.72, height: r * 0.52),
      Paint()..color = const Color(0xFFFF9F45).withValues(alpha: 0.9),
    );
    canvas.drawOval(
      Rect.fromCenter(center: headCenter + Offset(r * 0.5, -r * 0.36), width: r * 0.58, height: r * 0.46),
      Paint()..color = const Color(0xFF5D4037).withValues(alpha: 0.82),
    );
  } else if (skin == MeowSkinId.tiger && !isConflict) {
    final stripe = Paint()
      ..color = const Color(0xFF542300).withValues(alpha: 0.65)
      ..strokeWidth = max(1.6, r * 0.11)
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(headCenter + Offset(-r * 0.22, -r * 0.7), headCenter + Offset(-r * 0.15, -r * 0.38), stripe);
    canvas.drawLine(headCenter + Offset(0, -r * 0.76), headCenter + Offset(0, -r * 0.38), stripe);
    canvas.drawLine(headCenter + Offset(r * 0.22, -r * 0.7), headCenter + Offset(r * 0.15, -r * 0.38), stripe);
    // Cream muzzle patch
    canvas.drawOval(
      Rect.fromCenter(center: headCenter + Offset(0, r * 0.32), width: r * 0.92, height: r * 0.56),
      Paint()..color = const Color(0xFFFFF3DC).withValues(alpha: 0.88),
    );
  } else if (skin == MeowSkinId.ninjaCat && !isConflict) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: headCenter + Offset(0, -r * 0.34), width: r * 1.82, height: r * 0.3),
        Radius.circular(r * 0.1),
      ),
      Paint()..color = const Color(0xFF10203A),
    );
    canvas.drawCircle(headCenter + Offset(0, -r * 0.34), r * 0.15, Paint()..color = skin.secondary);
    canvas.drawCircle(headCenter + Offset(0, -r * 0.34), r * 0.08, Paint()..color = Colors.white);
  }

  // Crisp soft outline around head
  canvas.drawOval(
    headRect,
    Paint()
      ..color = Colors.white.withValues(alpha: 0.82)
      ..style = PaintingStyle.stroke
      ..strokeWidth = max(1.4, r * 0.08),
  );

  // Rosy cheeks
  final cheekPaint = Paint()..color = const Color(0xFFFF7AA2).withValues(alpha: 0.52);
  canvas.drawOval(Rect.fromCenter(center: headCenter + Offset(-r * 0.54, r * 0.2), width: r * 0.34, height: r * 0.2), cheekPaint);
  canvas.drawOval(Rect.fromCenter(center: headCenter + Offset(r * 0.54, r * 0.2), width: r * 0.34, height: r * 0.2), cheekPaint);

  // Expressive glossy storybook eyes
  const eyeColor = Color(0xFF1C1730);
  final eyeStroke = Paint()
    ..color = eyeColor
    ..style = PaintingStyle.stroke
    ..strokeWidth = max(1.6, r * 0.115)
    ..strokeCap = StrokeCap.round;

  if (happy) {
    for (final ex in [-r * 0.35, r * 0.35]) {
      canvas.drawArc(
        Rect.fromCenter(center: headCenter + Offset(ex, -r * 0.02), width: r * 0.34, height: r * 0.28),
        pi,
        pi,
        false,
        eyeStroke,
      );
    }
  } else if (blink) {
    canvas.drawLine(headCenter + Offset(-r * 0.48, -r * 0.03), headCenter + Offset(-r * 0.22, -r * 0.03), eyeStroke);
    canvas.drawLine(headCenter + Offset(r * 0.22, -r * 0.03), headCenter + Offset(r * 0.48, -r * 0.03), eyeStroke);
  } else {
    final irisBottom = skin == MeowSkinId.tiger
        ? const Color(0xFF42F58D)
        : (skin == MeowSkinId.spaceCat ? const Color(0xFF2CF5FF) : const Color(0xFF7B61FF));
    for (final ex in [-r * 0.35, r * 0.35]) {
      final ec = headCenter + Offset(ex, -r * 0.04);
      canvas.drawCircle(ec, r * 0.19, Paint()..color = eyeColor);
      canvas.drawArc(
        Rect.fromCircle(center: ec, radius: r * 0.14),
        0.35,
        pi - 0.7,
        false,
        Paint()
          ..color = irisBottom.withValues(alpha: 0.72)
          ..style = PaintingStyle.stroke
          ..strokeWidth = max(1.2, r * 0.07)
          ..strokeCap = StrokeCap.round,
      );
      // Double sparkle highlights!
      canvas.drawCircle(ec + Offset(-r * 0.06, -r * 0.07), r * 0.075, Paint()..color = Colors.white);
      canvas.drawCircle(ec + Offset(r * 0.07, r * 0.05), r * 0.035, Paint()..color = Colors.white.withValues(alpha: 0.85));
    }
  }

  // Cute pink triangle nose + smile
  final nose = Path()
    ..moveTo(headCenter.dx - r * 0.12, headCenter.dy + r * 0.11)
    ..lineTo(headCenter.dx + r * 0.12, headCenter.dy + r * 0.11)
    ..lineTo(headCenter.dx, headCenter.dy + r * 0.24)
    ..close();
  canvas.drawPath(nose, Paint()..color = const Color(0xFFFF4D82));

  if (isConflict) {
    canvas.drawCircle(headCenter + Offset(0, r * 0.42), r * 0.13, Paint()..color = eyeColor);
  } else {
    final mStroke = Paint()
      ..color = eyeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = max(1.2, r * 0.08)
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(Rect.fromCenter(center: headCenter + Offset(-r * 0.13, r * 0.28), width: r * 0.26, height: r * 0.2), 0, pi, false, mStroke);
    canvas.drawArc(Rect.fromCenter(center: headCenter + Offset(r * 0.13, r * 0.28), width: r * 0.26, height: r * 0.2), 0, pi, false, mStroke);
  }

  // Delicate whiskers
  final wh = Paint()
    ..color = eyeColor.withValues(alpha: 0.65)
    ..strokeWidth = max(1.0, r * 0.058)
    ..strokeCap = StrokeCap.round;
  canvas.drawLine(headCenter + Offset(-r * 0.56, r * 0.1), headCenter + Offset(-r * 0.98, r * 0.0), wh);
  canvas.drawLine(headCenter + Offset(-r * 0.56, r * 0.24), headCenter + Offset(-r * 0.98, r * 0.3), wh);
  canvas.drawLine(headCenter + Offset(r * 0.56, r * 0.1), headCenter + Offset(r * 0.98, r * 0.0), wh);
  canvas.drawLine(headCenter + Offset(r * 0.56, r * 0.24), headCenter + Offset(r * 0.98, r * 0.3), wh);

  // Cute tiny paws peeking at bottom edge + golden bell for Calico
  for (final px in [-r * 0.42, r * 0.42]) {
    final pawC = headCenter + Offset(px, r * 0.78);
    canvas.drawOval(Rect.fromCenter(center: pawC, width: r * 0.38, height: r * 0.24), Paint()..color = primary);
    canvas.drawOval(
      Rect.fromCenter(center: pawC, width: r * 0.38, height: r * 0.24),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = max(1.0, r * 0.055),
    );
  }
  if (skin == MeowSkinId.calico && !isConflict) {
    final bellC = headCenter + Offset(0, r * 0.78);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: bellC + Offset(0, -r * 0.04), width: r * 0.72, height: r * 0.16),
        Radius.circular(r * 0.06),
      ),
      Paint()..color = const Color(0xFFFF3B6B),
    );
    canvas.drawCircle(bellC, r * 0.16, Paint()..color = const Color(0xFFFFD83D));
    canvas.drawCircle(bellC + Offset(-r * 0.04, -r * 0.04), r * 0.05, Paint()..color = Colors.white);
  }

  // Glossy astronaut glass bubble helmet for Astro-Katze
  if (skin == MeowSkinId.spaceCat && !isConflict) {
    final bubbleRect = Rect.fromCenter(center: headCenter, width: r * 2.18, height: r * 1.94);
    canvas.drawOval(
      bubbleRect,
      Paint()..color = const Color(0xFF9DF8FF).withValues(alpha: 0.14),
    );
    canvas.drawOval(
      bubbleRect,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.65)
        ..style = PaintingStyle.stroke
        ..strokeWidth = max(1.5, r * 0.085),
    );
    canvas.drawArc(
      bubbleRect.deflate(r * 0.14),
      -pi * 0.85,
      pi * 0.35,
      false,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.72)
        ..style = PaintingStyle.stroke
        ..strokeWidth = max(1.5, r * 0.09)
        ..strokeCap = StrokeCap.round,
    );
  }
}

class MeowdokuPainter extends CustomPainter {
  final MeowdokuEngine engine;
  final MeowSkinId skin;
  final double time;
  final MeowHint? activeHint;

  MeowdokuPainter({
    required this.engine,
    required this.skin,
    required this.time,
    required this.activeHint,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final n = engine.size;
    final cell = size.width / n;
    final conflicts = engine.getConflicts();
    final conflictCells = <MeowPos>{};
    for (final cf in conflicts) {
      conflictCells.add(cf.a);
      conflictCells.add(cf.b);
    }

    // Outer tactile board drop shadow & warm cream bezel
    final boardRect = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(20));
    canvas.drawRRect(
      boardRect.shift(const Offset(0, 5)),
      Paint()..color = Colors.black.withValues(alpha: 0.42),
    );

    canvas.save();
    canvas.clipRRect(boardRect);

    // 1. Tactile color regions with subtle unique micro-patterns
    for (var r = 0; r < n; r++) {
      for (var c = 0; c < n; c++) {
        final regId = engine.level.regions[r][c];
        final baseColor = kMeowRegionColors[regId % kMeowRegionColors.length];
        final rect = Rect.fromLTWH(c * cell, r * cell, cell, cell);
        canvas.drawRect(
          rect,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.lerp(baseColor, Colors.white, 0.2)!,
                baseColor,
                Color.lerp(baseColor, Colors.black, 0.09)!,
              ],
            ).createShader(rect),
        );

        // Very subtle unique pattern per region (keeps board crisp & charming)
        final patPaint = Paint()..color = Colors.white.withValues(alpha: 0.16);
        final patMod = regId % 3;
        if (patMod == 0) {
          // Mini soft polka dots
          canvas.drawCircle(Offset(rect.left + cell * 0.25, rect.top + cell * 0.25), cell * 0.045, patPaint);
          canvas.drawCircle(Offset(rect.right - cell * 0.25, rect.bottom - cell * 0.25), cell * 0.045, patPaint);
        } else if (patMod == 1) {
          // Subtle diagonal sheen line
          canvas.save();
          canvas.clipRect(rect);
          canvas.drawLine(
            Offset(rect.left, rect.bottom),
            Offset(rect.right, rect.top),
            Paint()
              ..color = Colors.white.withValues(alpha: 0.11)
              ..strokeWidth = cell * 0.08,
          );
          canvas.restore();
        } else {
          // Tiny corner diamond dot
          final d = rect.center + Offset(-cell * 0.28, -cell * 0.28);
          canvas.drawCircle(d, cell * 0.04, patPaint);
          canvas.drawCircle(rect.center + Offset(cell * 0.28, cell * 0.28), cell * 0.04, patPaint);
        }

        // Conflict cell pulse
        if (conflictCells.contains(MeowPos(r, c))) {
          final pulse = 0.28 + 0.16 * sin(time * 10);
          canvas.drawRect(rect, Paint()..color = const Color(0xFFFF1744).withValues(alpha: pulse));
        }

        // Hint cell golden glow
        if (activeHint != null && activeHint!.target == MeowPos(r, c)) {
          final pulse = 0.5 + 0.5 * sin(time * 7);
          final hr = RRect.fromRectAndRadius(rect.deflate(3.5), const Radius.circular(11));
          canvas.drawRRect(
            hr,
            Paint()
              ..color = (activeHint!.isCorrection ? const Color(0xFFFF4D6D) : AppColors.neonGold)
                  .withValues(alpha: 0.3 + 0.25 * pulse),
          );
          canvas.drawRRect(
            hr,
            Paint()
              ..color = activeHint!.isCorrection ? const Color(0xFFFF4D6D) : AppColors.neonGold
              ..style = PaintingStyle.stroke
              ..strokeWidth = 4,
          );
        }
      }
    }

    // 2. Thin subtle inner grid lines
    final thinLine = Paint()
      ..color = const Color(0xFF1A213C).withValues(alpha: 0.2)
      ..strokeWidth = 1.4;
    for (var i = 1; i < n; i++) {
      canvas.drawLine(Offset(i * cell, 0), Offset(i * cell, size.height), thinLine);
      canvas.drawLine(Offset(0, i * cell), Offset(size.width, i * cell), thinLine);
    }

    // 3. Bold storybook borders between different color regions
    final boldLine = Paint()
      ..color = const Color(0xFF1C203D)
      ..strokeWidth = max(3.6, cell * 0.07)
      ..strokeCap = StrokeCap.round;
    for (var r = 0; r < n; r++) {
      for (var c = 0; c < n; c++) {
        final reg = engine.level.regions[r][c];
        if (c < n - 1 && engine.level.regions[r][c + 1] != reg) {
          final x = (c + 1) * cell;
          canvas.drawLine(Offset(x, r * cell), Offset(x, (r + 1) * cell), boldLine);
        }
        if (r < n - 1 && engine.level.regions[r + 1][c] != reg) {
          final y = (r + 1) * cell;
          canvas.drawLine(Offset(c * cell, y), Offset((c + 1) * cell, y), boldLine);
        }
      }
    }

    // 4. Marks: Manual X, cute mini Paw-dots for Auto-X, and Kawaii Cats!
    for (var r = 0; r < n; r++) {
      for (var c = 0; c < n; c++) {
        final center = Offset((c + 0.5) * cell, (r + 0.5) * cell);
        final mark = engine.grid[r][c];
        if (mark == CellMark.cross) {
          // Subtle shadow + crisp rounded ink cross
          _drawCross(canvas, center + const Offset(0, 1.5), cell * 0.2, Colors.white.withValues(alpha: 0.45), strokeWidth: max(3.0, cell * 0.08));
          _drawCross(canvas, center, cell * 0.2, const Color(0xFF1C203D), strokeWidth: max(2.8, cell * 0.072));
        } else if (mark == CellMark.empty && engine.isAutoBlocked(r, c)) {
          _drawPawPrint(
            canvas,
            center,
            cell * 0.145,
            const Color(0xFF1C203D).withValues(alpha: 0.26),
          );
        } else if (mark == CellMark.cat) {
          final isConf = conflictCells.contains(MeowPos(r, c));
          final bob = engine.won ? sin(time * 8 + c) * cell * 0.065 : 0.0;
          final shake = isConf ? sin(time * 28) * cell * 0.035 : 0.0;
          final blink = !engine.won && !isConf && ((time + r * 1.7 + c * 2.9) % 4.4) < 0.16;
          drawMeowCat(
            canvas,
            center: center + Offset(shake, bob),
            radius: cell * 0.44,
            skin: skin,
            isConflict: isConf,
            happy: engine.won,
            blink: blink,
          );
        }
      }
    }

    // 5. Conflict connecting lines
    for (final cf in conflicts) {
      final p1 = Offset((cf.a.c + 0.5) * cell, (cf.a.r + 0.5) * cell);
      final p2 = Offset((cf.b.c + 0.5) * cell, (cf.b.r + 0.5) * cell);
      canvas.drawLine(
        p1,
        p2,
        Paint()
          ..color = const Color(0xFFFF1744).withValues(alpha: 0.8)
          ..strokeWidth = 3.8
          ..strokeCap = StrokeCap.round,
      );
    }

    // 6. Celebratory confetti sparkles when won!
    if (engine.won) {
      const confColors = [
        AppColors.neonGold,
        AppColors.neonPink,
        AppColors.neonCyan,
        AppColors.neonGreen,
        Colors.white,
      ];
      for (var i = 0; i < 24; i++) {
        final cx = ((i * 197.0) % 1000) / 1000 * size.width;
        final cy = ((time * 95 + i * 73) % (size.height + 40)) - 20;
        final sway = sin(time * 4 + i) * 14;
        canvas.drawCircle(
          Offset(cx + sway, cy),
          4.5 + (i % 3) * 2.0,
          Paint()..color = confColors[i % confColors.length].withValues(alpha: 0.9),
        );
      }
    }

    canvas.restore();

    // Warm cream storybook outer border
    canvas.drawRRect(
      boardRect,
      Paint()
        ..color = const Color(0xFFFFF8EB).withValues(alpha: 0.92)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.2,
    );
  }

  void _drawCross(Canvas canvas, Offset c, double half, Color color, {required double strokeWidth}) {
    final p = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(c + Offset(-half, -half), c + Offset(half, half), p);
    canvas.drawLine(c + Offset(half, -half), c + Offset(-half, half), p);
  }

  @override
  bool shouldRepaint(covariant MeowdokuPainter oldDelegate) => true;
}
