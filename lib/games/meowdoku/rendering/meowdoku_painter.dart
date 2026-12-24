import 'dart:math';
import 'package:flutter/material.dart';
import '../../../core/app_theme.dart';
import '../logic/meowdoku_engine.dart';
import '../models/meowdoku_types.dart';

const List<Color> kMeowRegionColors = [
  Color(0xFFFFA5B8), // coral pink
  Color(0xFF7FD7FF), // sky blue
  Color(0xFF83F0B4), // mint green
  Color(0xFFFFE57F), // butter yellow
  Color(0xFFCFA6FF), // soft lavender
  Color(0xFFFFBE85), // warm peach
  Color(0xFF7EF0E6), // aqua
];

/// Draws a cute vector cat customized for [skin].
void drawMeowCat(
  Canvas canvas, {
  required Offset center,
  required double radius,
  required MeowSkinId skin,
  bool isConflict = false,
  bool happy = false,
  bool blink = false,
}) {
  final primary = isConflict ? const Color(0xFFFF5E73) : skin.primary;
  final secondary = skin.secondary;
  final earInner = isConflict ? const Color(0xFFFFC1C9) : Color.lerp(secondary, Colors.white, 0.35)!;

  final headCenter = center + Offset(0, radius * 0.08);
  final r = radius * 0.78;

  // Soft shadow
  canvas.drawCircle(
    headCenter + Offset(0, r * 0.14),
    r * 0.96,
    Paint()..color = Colors.black.withValues(alpha: 0.18),
  );

  // Ears
  final leftEar = Path()
    ..moveTo(headCenter.dx - r * 0.82, headCenter.dy - r * 0.12)
    ..lineTo(headCenter.dx - r * 0.76, headCenter.dy - r * 1.15)
    ..lineTo(headCenter.dx - r * 0.14, headCenter.dy - r * 0.72)
    ..close();
  final rightEar = Path()
    ..moveTo(headCenter.dx + r * 0.82, headCenter.dy - r * 0.12)
    ..lineTo(headCenter.dx + r * 0.76, headCenter.dy - r * 1.15)
    ..lineTo(headCenter.dx + r * 0.14, headCenter.dy - r * 0.72)
    ..close();
  canvas.drawPath(leftEar, Paint()..color = primary);
  canvas.drawPath(rightEar, Paint()..color = primary);

  // Inner ears
  final lIn = Path()
    ..moveTo(headCenter.dx - r * 0.66, headCenter.dy - r * 0.25)
    ..lineTo(headCenter.dx - r * 0.62, headCenter.dy - r * 0.9)
    ..lineTo(headCenter.dx - r * 0.24, headCenter.dy - r * 0.62)
    ..close();
  final rIn = Path()
    ..moveTo(headCenter.dx + r * 0.66, headCenter.dy - r * 0.25)
    ..lineTo(headCenter.dx + r * 0.62, headCenter.dy - r * 0.9)
    ..lineTo(headCenter.dx + r * 0.24, headCenter.dy - r * 0.62)
    ..close();
  canvas.drawPath(lIn, Paint()..color = earInner);
  canvas.drawPath(rIn, Paint()..color = earInner);

  // Head
  canvas.drawOval(
    Rect.fromCenter(center: headCenter, width: r * 1.88, height: r * 1.62),
    Paint()..color = primary,
  );
  canvas.drawOval(
    Rect.fromCenter(center: headCenter, width: r * 1.88, height: r * 1.62),
    Paint()
      ..color = Colors.white.withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = max(1.4, r * 0.08),
  );

  // Skin accents
  if (skin == MeowSkinId.calico && !isConflict) {
    canvas.drawCircle(headCenter + Offset(r * 0.45, -r * 0.35), r * 0.32, Paint()..color = const Color(0xFF4A312C).withValues(alpha: 0.32));
  } else if (skin == MeowSkinId.tiger && !isConflict) {
    final stripe = Paint()
      ..color = const Color(0xFF4D2200).withValues(alpha: 0.55)
      ..strokeWidth = r * 0.1
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(headCenter + Offset(-r * 0.22, -r * 0.68), headCenter + Offset(-r * 0.16, -r * 0.42), stripe);
    canvas.drawLine(headCenter + Offset(0, -r * 0.74), headCenter + Offset(0, -r * 0.44), stripe);
    canvas.drawLine(headCenter + Offset(r * 0.22, -r * 0.68), headCenter + Offset(r * 0.16, -r * 0.42), stripe);
  } else if (skin == MeowSkinId.ninjaCat && !isConflict) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: headCenter + Offset(0, -r * 0.36), width: r * 1.72, height: r * 0.26),
        Radius.circular(r * 0.08),
      ),
      Paint()..color = const Color(0xFF0E1D34),
    );
    canvas.drawCircle(headCenter + Offset(0, -r * 0.36), r * 0.12, Paint()..color = secondary);
  } else if (skin == MeowSkinId.spaceCat && !isConflict) {
    // Glowing space visor glint
    canvas.drawArc(
      Rect.fromCenter(center: headCenter, width: r * 2.08, height: r * 1.84),
      0,
      2 * pi,
      false,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.12,
    );
  }

  // Cheeks
  final cheekPaint = Paint()..color = const Color(0xFFFF7AA2).withValues(alpha: 0.45);
  canvas.drawCircle(headCenter + Offset(-r * 0.52, r * 0.18), r * 0.16, cheekPaint);
  canvas.drawCircle(headCenter + Offset(r * 0.52, r * 0.18), r * 0.16, cheekPaint);

  // Eyes
  const eyeColor = Color(0xFF1D1B32);
  final eyeStroke = Paint()
    ..color = eyeColor
    ..style = PaintingStyle.stroke
    ..strokeWidth = max(1.6, r * 0.11)
    ..strokeCap = StrokeCap.round;

  if (happy) {
    // Happy curved ^_^ eyes
    canvas.drawArc(
      Rect.fromCenter(center: headCenter + Offset(-r * 0.34, -r * 0.02), width: r * 0.32, height: r * 0.28),
      pi,
      pi,
      false,
      eyeStroke,
    );
    canvas.drawArc(
      Rect.fromCenter(center: headCenter + Offset(r * 0.34, -r * 0.02), width: r * 0.32, height: r * 0.28),
      pi,
      pi,
      false,
      eyeStroke,
    );
  } else if (blink) {
    canvas.drawLine(headCenter + Offset(-r * 0.46, -r * 0.04), headCenter + Offset(-r * 0.22, -r * 0.04), eyeStroke);
    canvas.drawLine(headCenter + Offset(r * 0.22, -r * 0.04), headCenter + Offset(r * 0.46, -r * 0.04), eyeStroke);
  } else {
    canvas.drawCircle(headCenter + Offset(-r * 0.34, -r * 0.05), r * 0.15, Paint()..color = eyeColor);
    canvas.drawCircle(headCenter + Offset(r * 0.34, -r * 0.05), r * 0.15, Paint()..color = eyeColor);
    canvas.drawCircle(headCenter + Offset(-r * 0.39, -r * 0.11), r * 0.055, Paint()..color = Colors.white);
    canvas.drawCircle(headCenter + Offset(r * 0.29, -r * 0.11), r * 0.055, Paint()..color = Colors.white);
  }

  // Cute pink triangle nose
  final nose = Path()
    ..moveTo(headCenter.dx - r * 0.12, headCenter.dy + r * 0.12)
    ..lineTo(headCenter.dx + r * 0.12, headCenter.dy + r * 0.12)
    ..lineTo(headCenter.dx, headCenter.dy + r * 0.25)
    ..close();
  canvas.drawPath(nose, Paint()..color = const Color(0xFFFF4D82));

  // Mouth (w smile or surprised O on conflict)
  if (isConflict) {
    canvas.drawCircle(headCenter + Offset(0, r * 0.42), r * 0.14, Paint()..color = eyeColor);
  } else {
    final mStroke = Paint()
      ..color = eyeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = max(1.2, r * 0.08)
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCenter(center: headCenter + Offset(-r * 0.13, r * 0.29), width: r * 0.26, height: r * 0.2),
      0,
      pi,
      false,
      mStroke,
    );
    canvas.drawArc(
      Rect.fromCenter(center: headCenter + Offset(r * 0.13, r * 0.29), width: r * 0.26, height: r * 0.2),
      0,
      pi,
      false,
      mStroke,
    );
  }

  // Whiskers
  final wh = Paint()
    ..color = eyeColor.withValues(alpha: 0.72)
    ..strokeWidth = max(1.0, r * 0.065)
    ..strokeCap = StrokeCap.round;
  canvas.drawLine(headCenter + Offset(-r * 0.56, r * 0.12), headCenter + Offset(-r * 0.96, r * 0.04), wh);
  canvas.drawLine(headCenter + Offset(-r * 0.56, r * 0.26), headCenter + Offset(-r * 0.96, r * 0.3), wh);
  canvas.drawLine(headCenter + Offset(r * 0.56, r * 0.12), headCenter + Offset(r * 0.96, r * 0.04), wh);
  canvas.drawLine(headCenter + Offset(r * 0.56, r * 0.26), headCenter + Offset(r * 0.96, r * 0.3), wh);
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

    final boardRect = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(18));
    canvas.save();
    canvas.clipRRect(boardRect);

    // 1. Region fills
    for (var r = 0; r < n; r++) {
      for (var c = 0; c < n; c++) {
        final regId = engine.level.regions[r][c];
        final baseColor = kMeowRegionColors[regId % kMeowRegionColors.length];
        final rect = Rect.fromLTWH(c * cell, r * cell, cell, cell);
        canvas.drawRect(rect, Paint()..color = baseColor);

        // Soft glossy inner highlight
        canvas.drawRect(
          rect.deflate(cell * 0.05),
          Paint()
            ..color = Colors.white.withValues(alpha: (r + c).isEven ? 0.14 : 0.06),
        );

        // Conflict cell tint
        if (conflictCells.contains(MeowPos(r, c))) {
          final pulse = 0.25 + 0.15 * sin(time * 10);
          canvas.drawRect(rect, Paint()..color = const Color(0xFFFF1744).withValues(alpha: pulse));
        }

        // Hint cell highlight
        if (activeHint != null && activeHint!.target == MeowPos(r, c)) {
          final pulse = 0.5 + 0.5 * sin(time * 7);
          final hr = RRect.fromRectAndRadius(rect.deflate(3), const Radius.circular(10));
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

    // 2. Thin internal grid lines
    final thinLine = Paint()
      ..color = const Color(0xFF1A213C).withValues(alpha: 0.24)
      ..strokeWidth = 1.5;
    for (var i = 1; i < n; i++) {
      canvas.drawLine(Offset(i * cell, 0), Offset(i * cell, size.height), thinLine);
      canvas.drawLine(Offset(0, i * cell), Offset(size.width, i * cell), thinLine);
    }

    // 3. Bold borders between different color regions
    final boldLine = Paint()
      ..color = const Color(0xFF181E3A)
      ..strokeWidth = max(3.5, cell * 0.065)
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

    // 4. Marks (X, auto-X, Cats)
    for (var r = 0; r < n; r++) {
      for (var c = 0; c < n; c++) {
        final center = Offset((c + 0.5) * cell, (r + 0.5) * cell);
        final mark = engine.grid[r][c];
        if (mark == CellMark.cross) {
          _drawCross(canvas, center, cell * 0.2, const Color(0xFF1D2342), strokeWidth: max(2.6, cell * 0.065));
        } else if (mark == CellMark.empty && engine.isAutoBlocked(r, c)) {
          _drawCross(
            canvas,
            center,
            cell * 0.14,
            const Color(0xFF1D2342).withValues(alpha: 0.34),
            strokeWidth: max(1.8, cell * 0.042),
          );
        } else if (mark == CellMark.cat) {
          final isConf = conflictCells.contains(MeowPos(r, c));
          final bob = engine.won ? sin(time * 8 + c) * cell * 0.06 : 0.0;
          final shake = isConf ? sin(time * 28) * cell * 0.035 : 0.0;
          final blink = !engine.won && !isConf && ((time + r * 1.7 + c * 2.9) % 4.5) < 0.16;
          drawMeowCat(
            canvas,
            center: center + Offset(shake, bob),
            radius: cell * 0.43,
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
          ..color = const Color(0xFFFF1744).withValues(alpha: 0.78)
          ..strokeWidth = 3.5
          ..strokeCap = StrokeCap.round,
      );
    }

    canvas.restore();

    // Outer border
    canvas.drawRRect(
      boardRect,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.82)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5,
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
