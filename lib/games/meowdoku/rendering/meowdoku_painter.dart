import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../core/app_theme.dart';
import '../logic/meowdoku_engine.dart';
import '../models/meowdoku_types.dart';
import 'meow_cat.dart';

export 'meow_cat.dart';

/// Cozy night-time palette shared by all Meowdoku screens.
class MeowColors {
  static const night = Color(0xFF241638);
  static const plum = Color(0xFF38234F);
  static const plumLight = Color(0xFF54376F);
  static const cream = Color(0xFFFFF3E0);
  static const ink = Color(0xFF33203F);
  static const honey = Color(0xFFFFD166);
  static const mint = Color(0xFF7FDDAE);
  static const sky = Color(0xFF84CBF7);
  static const rose = Color(0xFFFF8FA8);
  static const lilac = Color(0xFFC3A4F7);
  static const alert = Color(0xFFE8325A);
}

const List<Color> kMeowRegionColors = [
  Color(0xFFF98DA5), // strawberry
  Color(0xFF6FC1F6), // sky
  Color(0xFF7BD69B), // mint
  Color(0xFFFFD968), // butter
  Color(0xFFB596F0), // lilac
  Color(0xFFFFA061), // apricot
  Color(0xFF58CEC9), // lagoon
];

/// Heart for the lives; [broken] adds a crack.
void drawMeowHeart(Canvas canvas, Offset c, double r, Color color, {bool broken = false}) {
  final path = Path()
    ..moveTo(c.dx, c.dy + r * 0.92)
    ..cubicTo(c.dx - r * 1.5, c.dy - r * 0.1, c.dx - r * 0.85, c.dy - r * 1.2, c.dx, c.dy - r * 0.42)
    ..cubicTo(c.dx + r * 0.85, c.dy - r * 1.2, c.dx + r * 1.5, c.dy - r * 0.1, c.dx, c.dy + r * 0.92)
    ..close();
  canvas.drawPath(path, Paint()..color = color);
  if (broken) {
    canvas.drawPath(
      Path()
        ..moveTo(c.dx, c.dy - r * 0.45)
        ..lineTo(c.dx - r * 0.22, c.dy - r * 0.1)
        ..lineTo(c.dx + r * 0.2, c.dy + r * 0.18)
        ..lineTo(c.dx - r * 0.05, c.dy + r * 0.85),
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = r * 0.17,
    );
  } else {
    canvas.drawOval(
      Rect.fromCenter(center: c + Offset(-r * 0.42, -r * 0.38), width: r * 0.36, height: r * 0.26),
      Paint()..color = Colors.white.withValues(alpha: 0.55 * color.a),
    );
  }
}

/// Quiet bedroom wall at night. Fully static, so it is painted only once.
class MeowBackdropPainter extends CustomPainter {
  const MeowBackdropPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF2A1A45), Color(0xFF452A5C), Color(0xFF5A3560)],
        ).createShader(rect),
    );

    // Wallpaper paws
    final paw = Colors.white.withValues(alpha: 0.035);
    const step = 74.0;
    for (var row = 0; row * step < size.height + step; row++) {
      for (var col = 0; col * step < size.width + step; col++) {
        canvas.save();
        canvas.translate(col * step + (row.isOdd ? step / 2 : 0), row * step + 20);
        canvas.rotate((row + col).isEven ? -0.3 : 0.3);
        drawMeowPaw(canvas, Offset.zero, 13, paw);
        canvas.restore();
      }
    }

    // Warm lamp light from both upper corners, darker towards the floor
    for (final x in [0.0, size.width]) {
      final c = Offset(x, size.height * 0.1);
      final r = size.height * 0.9;
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = RadialGradient(
            colors: [const Color(0xFFFFB870).withValues(alpha: 0.26), const Color(0x00FFB870)],
          ).createShader(Rect.fromCircle(center: c, radius: r)),
      );
    }

    // Wooden floor
    final floor = Rect.fromLTRB(0, size.height * 0.9, size.width, size.height);
    canvas.drawRect(
      floor,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF7A4A44), Color(0xFF4E2D3A)],
        ).createShader(floor),
    );
    canvas.drawRect(Rect.fromLTWH(0, floor.top - 7, size.width, 7), Paint()..color = const Color(0xFF8C5D78));
    final plank = Paint()
      ..color = const Color(0xFF3A2030).withValues(alpha: 0.45)
      ..strokeWidth = 2;
    for (var x = 60.0; x < size.width; x += 150) {
      canvas.drawLine(Offset(x, floor.top), Offset(x + (x - size.width / 2) * 0.12, size.height), plank);
    }
  }

  @override
  bool shouldRepaint(covariant MeowBackdropPainter oldDelegate) => false;
}

/// Twinkling fairy lights along the top edge.
class MeowLightsPainter extends CustomPainter {
  final ValueListenable<double> clock;
  MeowLightsPainter(this.clock) : super(repaint: clock);

  static const _colors = [MeowColors.honey, MeowColors.rose, MeowColors.sky, MeowColors.mint];

  @override
  void paint(Canvas canvas, Size size) {
    const span = 150.0;
    final wire = Paint()
      ..color = const Color(0xFF1C1030)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    var bulb = 0;
    for (var x = -20.0; x < size.width; x += span) {
      canvas.drawPath(
        Path()
          ..moveTo(x, -4)
          ..quadraticBezierTo(x + span / 2, 26, x + span, -4),
        wire,
      );
      for (final t in const [0.2, 0.5, 0.8]) {
        final p = Offset(x + span * t, -4 + 2 * t * (1 - t) * 30 + 4);
        final glow = 0.55 + 0.45 * sin(clock.value * 1.6 + bulb * 1.9);
        final color = _colors[bulb % _colors.length];
        canvas.drawCircle(p, 11, Paint()..color = color.withValues(alpha: 0.20 * glow));
        canvas.drawCircle(p, 4.2, Paint()..color = Color.lerp(color.withValues(alpha: 0.55), Colors.white, glow * 0.45)!);
        bulb++;
      }
    }
  }

  @override
  bool shouldRepaint(covariant MeowLightsPainter oldDelegate) => oldDelegate.clock != clock;
}

void drawMeowPaw(Canvas canvas, Offset c, double r, Color color) {
  final p = Paint()..color = color;
  canvas.drawPath(
    Path()
      ..moveTo(c.dx, c.dy - r * 0.08)
      ..cubicTo(c.dx + r * 0.42, c.dy - r * 0.08, c.dx + r * 0.72, c.dy + r * 0.68, c.dx + r * 0.34, c.dy + r * 0.74)
      ..quadraticBezierTo(c.dx, c.dy + r * 0.62, c.dx - r * 0.34, c.dy + r * 0.74)
      ..cubicTo(c.dx - r * 0.72, c.dy + r * 0.68, c.dx - r * 0.42, c.dy - r * 0.08, c.dx, c.dy - r * 0.08)
      ..close(),
    p,
  );
  for (final (dx, dy) in const [(-0.70, -0.08), (-0.27, -0.50), (0.27, -0.50), (0.70, -0.08)]) {
    canvas.drawOval(Rect.fromCenter(center: c + Offset(dx * r, dy * r), width: r * 0.36, height: r * 0.48), p);
  }
}

/// Outline of all cells of [region], pulled in by [inset] and with rounded corners.
Path _regionPath(List<List<int>> regions, int region, double cell, double inset, double radius) {
  final n = regions.length;
  bool inside(int r, int c) => r >= 0 && r < n && c >= 0 && c < n && regions[r][c] == region;

  // Directed border edges, clockwise around the cells: start corner -> directions
  final edges = <(int, int), List<(int, int)>>{};
  void add(int x, int y, int dx, int dy) => (edges[(x, y)] ??= []).add((dx, dy));
  for (var r = 0; r < n; r++) {
    for (var c = 0; c < n; c++) {
      if (!inside(r, c)) continue;
      if (!inside(r - 1, c)) add(c, r, 1, 0);
      if (!inside(r, c + 1)) add(c + 1, r, 0, 1);
      if (!inside(r + 1, c)) add(c + 1, r + 1, -1, 0);
      if (!inside(r, c - 1)) add(c, r + 1, 0, -1);
    }
  }

  final path = Path();
  while (edges.isNotEmpty) {
    var (x, y) = edges.keys.first;
    final corners = <(Offset, Offset, Offset)>[]; // corner, incoming and outgoing direction
    final start = (x, y);
    final first = edges[start]!.first;
    var dir = first;
    do {
      final out = edges[(x, y)]!;
      out.remove(dir);
      if (out.isEmpty) edges.remove((x, y));
      x += dir.$1;
      y += dir.$2;
      final (int, int) next;
      if ((x, y) == start && !(edges[(x, y)]?.contains((-dir.$2, dir.$1)) ?? false)) {
        next = first;
      } else {
        final options = edges[(x, y)]!;
        // Where two cells touch only diagonally, stay on the current one.
        final turn = (-dir.$2, dir.$1);
        next = options.contains(turn) ? turn : options.first;
      }
      if (next != dir) {
        final a = Offset(dir.$1.toDouble(), dir.$2.toDouble());
        final b = Offset(next.$1.toDouble(), next.$2.toDouble());
        final inward = Offset(-a.dy, a.dx) + Offset(-b.dy, b.dx);
        corners.add((Offset(x * cell, y * cell) + inward * inset, a, b));
      }
      dir = next;
    } while ((x, y) != start || dir != first);

    for (var i = 0; i < corners.length; i++) {
      final (p, a, b) = corners[i];
      final from = p - a * radius;
      final to = p + b * radius;
      i == 0 ? path.moveTo(from.dx, from.dy) : path.lineTo(from.dx, from.dy);
      path.quadraticBezierTo(p.dx, p.dy, to.dx, to.dy);
    }
    path.close();
  }
  return path;
}

void _drawStitches(Canvas canvas, Path path, Color color, double width, double dash) {
  final paint = Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round;
  for (final ui.PathMetric m in path.computeMetrics()) {
    final count = max(1, (m.length / (dash * 2)).round());
    final step = m.length / count;
    for (var i = 0; i < count; i++) {
      canvas.drawPath(m.extractPath(i * step, i * step + step * 0.5), paint);
    }
  }
}

/// Wooden tray with one stitched cushion per color region. Depends only on the
/// level, so it is painted once and not on every animation frame.
class MeowBoardPainter extends CustomPainter {
  /// How far the wooden frame reaches beyond the playing field.
  static const double frame = 11;

  final MeowLevel level;
  const MeowBoardPainter(this.level);

  @override
  void paint(Canvas canvas, Size size) {
    final n = level.size;
    final cell = size.width / n;
    final field = Offset.zero & size;

    // Wooden frame
    final outer = RRect.fromRectAndRadius(field.inflate(frame), const Radius.circular(26));
    canvas.drawRRect(
      outer.shift(const Offset(0, 8)),
      Paint()
        ..color = const Color(0xFF120820).withValues(alpha: 0.55)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );
    canvas.drawRRect(
      outer,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFE0A56B), Color(0xFFB87443), Color(0xFF93552F)],
        ).createShader(outer.outerRect),
    );
    canvas.drawRRect(
      outer.deflate(1.5),
      Paint()
        ..color = const Color(0xFFFFDDAE).withValues(alpha: 0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    final inner = RRect.fromRectAndRadius(field.inflate(2), const Radius.circular(19));
    canvas.drawRRect(inner, Paint()..color = const Color(0xFF4A2A35));

    final inset = max(2.5, cell * 0.032);
    final radius = cell * 0.17;
    for (var id = 0; id < n; id++) {
      _drawCushion(canvas, id, cell, inset, radius);
    }
  }

  void _drawCushion(Canvas canvas, int id, double cell, double inset, double radius) {
    final color = kMeowRegionColors[id % kMeowRegionColors.length];
    final dark = Color.lerp(color, MeowColors.ink, 0.42)!;
    final path = _regionPath(level.regions, id, cell, inset, radius);
    final bounds = path.getBounds();
    final lift = max(2.0, cell * 0.035);

    canvas.drawPath(path.shift(Offset(0, lift)), Paint()..color = const Color(0xFF26121F));
    canvas.drawPath(path, Paint()..color = dark);
    final top = path.shift(Offset(0, -lift));
    canvas.drawPath(
      top,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color.lerp(color, Colors.white, 0.24)!, color, Color.lerp(color, dark, 0.14)!],
        ).createShader(bounds),
    );

    canvas.save();
    canvas.clipPath(top);
    _drawFabric(canvas, id, bounds, cell);

    // Soft padding: every cell is a little pillow of its own
    for (var r = 0; r < level.size; r++) {
      for (var c = 0; c < level.size; c++) {
        if (level.regions[r][c] != id) continue;
        final rect = Rect.fromLTWH(c * cell, r * cell - lift, cell, cell);
        canvas.drawRect(
          rect,
          Paint()
            ..shader = RadialGradient(
              center: const Alignment(-0.1, -0.2),
              radius: 0.78,
              colors: [Colors.white.withValues(alpha: 0.20), Colors.white.withValues(alpha: 0), dark.withValues(alpha: 0.20)],
              stops: const [0, 0.6, 1],
            ).createShader(rect),
        );
      }
    }

    // Seams between cells of the same color
    final seam = Paint()
      ..color = dark.withValues(alpha: 0.42)
      ..strokeWidth = max(1.4, cell * 0.016);
    final seamLight = Paint()
      ..color = Colors.white.withValues(alpha: 0.32)
      ..strokeWidth = max(1.2, cell * 0.013);
    final o = seam.strokeWidth;
    for (var r = 0; r < level.size; r++) {
      for (var c = 0; c < level.size; c++) {
        if (level.regions[r][c] != id) continue;
        final x = (c + 1) * cell;
        final y = (r + 1) * cell - lift;
        if (c + 1 < level.size && level.regions[r][c + 1] == id) {
          canvas.drawLine(Offset(x, y - cell), Offset(x, y), seam);
          canvas.drawLine(Offset(x + o, y - cell), Offset(x + o, y), seamLight);
        }
        if (r + 1 < level.size && level.regions[r + 1][c] == id) {
          canvas.drawLine(Offset(x - cell, y), Offset(x, y), seam);
          canvas.drawLine(Offset(x - cell, y + o), Offset(x, y + o), seamLight);
        }
      }
    }

    // Light on the upper edge
    canvas.drawPath(
      top.shift(Offset(0, cell * 0.018)),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.42)
        ..style = PaintingStyle.stroke
        ..strokeWidth = cell * 0.03,
    );
    canvas.restore();

    final stitch = _regionPath(level.regions, id, cell, inset + cell * 0.062, radius * 0.72).shift(Offset(0, -lift));
    _drawStitches(canvas, stitch, Colors.white.withValues(alpha: 0.72), max(1.5, cell * 0.018), cell * 0.055);
  }

  /// A different faint fabric per color, which also helps telling colors apart.
  void _drawFabric(Canvas canvas, int id, Rect b, double cell) {
    final p = Paint()..color = Colors.white.withValues(alpha: 0.17);
    final s = cell / 4;
    switch (id % 7) {
      case 0: // polka dots
      case 3: // small stars
      case 6: // rings
        var odd = false;
        for (var y = b.top + s / 2; y < b.bottom; y += s) {
          for (var x = b.left + (odd ? s : s / 2); x < b.right; x += s) {
            final o = Offset(x, y);
            if (id % 7 == 0) {
              canvas.drawCircle(o, s * 0.15, p);
            } else if (id % 7 == 3) {
              canvas.drawPath(meowStarPath(o, s * 0.24), p);
            } else {
              canvas.drawCircle(
                o,
                s * 0.2,
                Paint()
                  ..color = p.color
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = s * 0.09,
              );
            }
          }
          odd = !odd;
        }
      case 1: // diagonal stripes
      case 4:
        p.strokeWidth = s * 0.34;
        p.color = Colors.white.withValues(alpha: 0.12);
        final h = b.height;
        for (var x = b.left - h; x < b.right + h; x += s) {
          id % 7 == 1
              ? canvas.drawLine(Offset(x, b.bottom), Offset(x + h, b.top), p)
              : canvas.drawLine(Offset(x, b.top), Offset(x + h, b.bottom), p);
        }
      default: // gingham
        p.color = Colors.white.withValues(alpha: 0.11);
        for (var x = b.left; x < b.right; x += s) {
          canvas.drawRect(Rect.fromLTWH(x, b.top, s / 2, b.height), p);
        }
        for (var y = b.top; y < b.bottom; y += s) {
          canvas.drawRect(Rect.fromLTWH(b.left, y, b.width, s / 2), p);
        }
    }
  }

  @override
  bool shouldRepaint(covariant MeowBoardPainter oldDelegate) => oldDelegate.level != level;
}

/// Everything that moves on the board: cats, marks, hints and confetti.
class MeowdokuPainter extends CustomPainter {
  static const double _popSeconds = 0.55;

  final MeowdokuEngine engine;
  final MeowSkinId skin;
  final ValueListenable<double> clock;
  final MeowHint? activeHint;

  /// Clock time at which each cat was placed, for the landing animation.
  final Map<MeowPos, double> placedAt;

  /// Clock time at which the puzzle was solved.
  final double wonAt;

  /// Clock time at which the last heart was lost.
  final double wrongAt;

  MeowdokuPainter({
    required this.engine,
    required this.skin,
    required this.clock,
    required this.activeHint,
    required this.placedAt,
    this.wonAt = 0,
    this.wrongAt = 0,
  }) : super(repaint: clock);

  @override
  void paint(Canvas canvas, Size size) {
    final time = clock.value;
    final n = engine.size;
    final cell = size.width / n;
    final conflicts = engine.getConflicts();
    final wrong = engine.wrongCat;
    final conflictCells = {?wrong, for (final cf in conflicts) ...[cf.a, cf.b]};

    RRect cellShape(MeowPos p) => RRect.fromRectAndRadius(
          Rect.fromLTWH(p.c * cell, p.r * cell - cell * 0.035, cell, cell).deflate(cell * 0.075),
          Radius.circular(cell * 0.16),
        );

    for (final p in conflictCells) {
      final pulse = 0.5 + 0.5 * sin(time * 8);
      canvas.drawRRect(cellShape(p), Paint()..color = MeowColors.alert.withValues(alpha: 0.38 + 0.2 * pulse));
    }

    final hint = activeHint;
    if (hint != null) {
      final pulse = 0.5 + 0.5 * sin(time * 5);
      final color = hint.isCorrection ? MeowColors.alert : const Color(0xFFFFF0A8);
      final shape = cellShape(hint.target);
      canvas.drawRRect(shape, Paint()..color = color.withValues(alpha: 0.35 + 0.3 * pulse));
      canvas.drawRRect(
        shape.inflate(pulse * cell * 0.02),
        Paint()
          ..color = hint.isCorrection ? MeowColors.alert : Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = max(3, cell * 0.04),
      );
    }

    for (var r = 0; r < n; r++) {
      for (var c = 0; c < n; c++) {
        final center = Offset((c + 0.5) * cell, (r + 0.5) * cell - cell * 0.03);
        switch (engine.grid[r][c]) {
          case CellMark.cross:
            _drawCross(canvas, center, cell);
          case CellMark.empty:
            if (engine.isAutoBlocked(r, c)) {
              // Paw print pressed into the fabric
              drawMeowPaw(canvas, center + Offset(0, cell * 0.014), cell * 0.17, Colors.white.withValues(alpha: 0.40));
              drawMeowPaw(canvas, center, cell * 0.17, MeowColors.ink.withValues(alpha: 0.34));
            }
          case CellMark.cat:
            _drawCat(canvas, MeowPos(r, c), center, cell, time, conflictCells.contains(MeowPos(r, c)));
        }
      }
    }

    // Yarn thread between cats that break a rule
    for (final cf in conflicts) {
      final a = Offset((cf.a.c + 0.5) * cell, (cf.a.r + 0.86) * cell);
      final b = Offset((cf.b.c + 0.5) * cell, (cf.b.r + 0.86) * cell);
      final d = b - a;
      final mid = (a + b) / 2 + Offset(-d.dy, d.dx) / max(1, d.distance) * cell * 0.22;
      final yarn = Path()
        ..moveTo(a.dx, a.dy)
        ..quadraticBezierTo(mid.dx, mid.dy, b.dx, b.dy);
      final stroke = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;
      canvas.drawPath(yarn, stroke..color = Colors.white..strokeWidth = max(6, cell * 0.075));
      canvas.drawPath(yarn, stroke..color = MeowColors.alert..strokeWidth = max(3, cell * 0.042));
      canvas.drawCircle(a, cell * 0.05, Paint()..color = MeowColors.alert);
      canvas.drawCircle(b, cell * 0.05, Paint()..color = MeowColors.alert);
    }

    if (wrong != null) _drawWrong(canvas, size, wrong, cell, time - wrongAt);
    if (engine.won) _drawConfetti(canvas, size, time - wonAt);
  }

  /// Red flash around the board and a broken heart rising from the wrong cell.
  void _drawWrong(Canvas canvas, Size size, MeowPos p, double cell, double t) {
    final flash = (1 - t / 0.9).clamp(0.0, 1.0);
    if (flash > 0) {
      canvas.drawRRect(
        RRect.fromRectAndRadius((Offset.zero & size).deflate(6), const Radius.circular(18)),
        Paint()
          ..color = MeowColors.alert.withValues(alpha: flash)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 14,
      );
    }
    final pop = Curves.easeOutBack.transform((t / 0.35).clamp(0.0, 1.0));
    final rise = Curves.easeOut.transform((t / 1.4).clamp(0.0, 1.0));
    final top = cell * 0.25;
    final y = max(top, (p.r + 0.35) * cell - rise * cell * 0.45);
    final x = ((p.c + 0.82) * cell).clamp(top, size.width - top).toDouble();
    drawMeowHeart(canvas, Offset(x, y), cell * 0.25 * pop, Colors.white);
    drawMeowHeart(canvas, Offset(x, y), cell * 0.2 * pop, MeowColors.alert, broken: true);
  }

  void _drawCat(Canvas canvas, MeowPos p, Offset center, double cell, double time, bool conflict) {
    final seed = p.r * 1.7 + p.c * 2.9;
    var sx = 1.0;
    var sy = 1.0 + 0.012 * sin(time * 2.2 + seed); // breathing
    var lift = 0.0;

    final placed = placedAt[p];
    if (placed != null && time - placed < _popSeconds) {
      final t = ((time - placed) / _popSeconds).clamp(0.0, 1.0);
      final e = Curves.elasticOut.transform(t);
      sy = 0.35 + 0.65 * e;
      sx = 1.35 - 0.35 * e;
    }
    if (engine.won) {
      // Jump one after the other
      final hop = max(0.0, sin((time - wonAt) * 6.5 - p.r * 0.7));
      lift = hop * cell * 0.12;
      sy += hop * 0.05;
    }

    canvas.save();
    canvas.translate(center.dx + (conflict ? sin(time * 26) * cell * 0.018 : 0), center.dy + cell * 0.40 - lift);
    canvas.scale(sx, sy);
    drawMeowCat(
      canvas,
      center: Offset(0, -cell * 0.40),
      radius: cell * 0.42,
      skin: skin,
      isConflict: conflict,
      happy: engine.won,
      blink: !conflict && (time + seed) % 4.4 < 0.16,
      body: true,
      tailSwing: sin(time * (engine.won ? 7 : 1.8) + seed),
    );
    canvas.restore();
  }

  void _drawCross(Canvas canvas, Offset c, double cell) {
    final half = cell * 0.15;
    void cross(Offset o, Color color, double width) {
      final p = Paint()
        ..color = color
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(o + Offset(-half, -half), o + Offset(half, half), p);
      canvas.drawLine(o + Offset(half, -half), o + Offset(-half, half), p);
    }

    cross(c + Offset(0, cell * 0.025), MeowColors.ink.withValues(alpha: 0.35), cell * 0.12);
    cross(c, MeowColors.cream, cell * 0.12);
    cross(c, MeowColors.ink, cell * 0.06);
  }

  void _drawConfetti(Canvas canvas, Size size, double t) {
    const colors = [MeowColors.honey, MeowColors.rose, MeowColors.sky, MeowColors.mint, Colors.white];
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(18)));
    for (var i = 0; i < 34; i++) {
      final x = ((i * 197.0) % 1000) / 1000 * size.width + sin(t * 3 + i) * 14;
      final y = t * (230 + (i % 5) * 40) - ((i * 73.0) % 420) * 0.6;
      if (y < -20) continue;
      final color = Paint()..color = colors[i % colors.length];
      canvas.save();
      canvas.translate(x, y % (size.height + 40) - 20);
      canvas.rotate(t * 2.4 + i);
      switch (i % 3) {
        case 0:
          canvas.drawPath(meowStarPath(Offset.zero, 11), color);
        case 1:
          drawMeowPaw(canvas, Offset.zero, 10, color.color);
        default:
          canvas.drawRRect(
            RRect.fromRectAndRadius(const Rect.fromLTRB(-7, -4, 7, 4), const Radius.circular(2)),
            color,
          );
      }
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant MeowdokuPainter oldDelegate) => true;
}

/// Night window with the player's cat on the sill, cheering along.
class MeowWindowPainter extends CustomPainter {
  final MeowSkinId skin;
  final ValueListenable<double> clock;
  final bool worried;
  final bool happy;

  MeowWindowPainter({required this.skin, required this.clock, required this.worried, required this.happy})
      : super(repaint: clock);

  @override
  void paint(Canvas canvas, Size size) {
    final time = clock.value;
    final sill = size.height - 16;
    final frame = RRect.fromRectAndCorners(
      Rect.fromLTRB(10, 0, size.width - 10, sill),
      topLeft: const Radius.circular(60),
      topRight: const Radius.circular(60),
    );
    canvas.drawRRect(frame, Paint()..color = const Color(0xFFC98B5B));
    final glass = frame.deflate(7);
    canvas.drawRRect(
      glass,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1B2A66), Color(0xFF4A56A8), Color(0xFFB57BB5)],
        ).createShader(glass.outerRect),
    );

    canvas.save();
    canvas.clipRRect(glass);
    final moon = Offset(size.width * 0.70, sill * 0.24);
    canvas.drawCircle(moon, 26, Paint()..color = const Color(0xFFFFF1C2).withValues(alpha: 0.18));
    canvas.drawCircle(moon, 17, Paint()..color = const Color(0xFFFFF1C2));
    canvas.drawCircle(moon + const Offset(-5, -3), 3.4, Paint()..color = const Color(0xFFEBD79A));
    canvas.drawCircle(moon + const Offset(5, 6), 2.4, Paint()..color = const Color(0xFFEBD79A));
    for (var i = 0; i < 9; i++) {
      final p = Offset(24 + (i * 61.0) % (size.width - 48), 16 + (i * 37.0) % (sill * 0.5));
      if ((p - moon).distance < 28) continue;
      final tw = 0.35 + 0.65 * (0.5 + 0.5 * sin(time * 2 + i * 2.1));
      canvas.drawPath(meowStarPath(p, 3.6), Paint()..color = Colors.white.withValues(alpha: tw));
    }
    canvas.restore();

    canvas.drawLine(
      Offset(size.width / 2, 4),
      Offset(size.width / 2, sill),
      Paint()
        ..color = const Color(0xFFC98B5B)
        ..strokeWidth = 5,
    );
    final board = RRect.fromRectAndRadius(Rect.fromLTRB(0, sill - 3, size.width, sill + 11), const Radius.circular(6));
    canvas.drawRRect(board.shift(const Offset(0, 4)), Paint()..color = const Color(0xFF6B3E2A));
    canvas.drawRRect(board, Paint()..color = const Color(0xFFE0A56B));

    final r = min(size.width * 0.36, sill * 0.40);
    final hop = happy ? sin(time * 7).abs() * 9 : 0.0;
    drawMeowCat(
      canvas,
      center: Offset(size.width / 2, sill - r * 0.99 - hop),
      radius: r,
      skin: skin,
      isConflict: worried,
      happy: happy,
      blink: !worried && time % 3.9 < 0.16,
      body: true,
      tailSwing: sin(time * (happy ? 7 : 1.5)),
    );
  }

  @override
  bool shouldRepaint(covariant MeowWindowPainter oldDelegate) =>
      oldDelegate.skin != skin || oldDelegate.worried != worried || oldDelegate.happy != happy;
}

/// Dashed seam just inside a rounded tile.
class MeowStitchPainter extends CustomPainter {
  final Color color;
  const MeowStitchPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final shape = RRect.fromRectAndRadius((Offset.zero & size).deflate(6), const Radius.circular(17));
    _drawStitches(canvas, Path()..addRRect(shape), color, 1.8, 5);
  }

  @override
  bool shouldRepaint(covariant MeowStitchPainter oldDelegate) => oldDelegate.color != color;
}
