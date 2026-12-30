import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'zot_brush.dart';

Paint blurred(Color c, double sigma, [double? stroke]) {
  final p = Paint()
    ..color = c
    ..maskFilter = MaskFilter.blur(BlurStyle.normal, sigma);
  if (stroke != null) {
    p
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
  }
  return p;
}

/// Something that stands on the ground. Drawn from the back to the front
/// together with the figures.
typedef ZotProp = ({double y, void Function(Canvas) draw});

/// Lush meadow. Units: 1 is about the width of the hero.
class MeadowGround {
  final Size size;
  final List<Offset> path;
  final Offset pond;
  final int seed;
  final double pondScale;
  const MeadowGround(this.size, this.path, this.pond, {this.seed = 5, this.pondScale = 1});

  static const _light = Color(0xFFB9EC6E), _mid = Color(0xFF84D158), _dark = Color(0xFF55B14C);

  Path get _way {
    final w = Path()..moveTo(path.first.dx, path.first.dy);
    for (var i = 1; i < path.length - 1; i++) {
      final m = (path[i] + path[i + 1]) / 2;
      w.quadraticBezierTo(path[i].dx, path[i].dy, m.dx, m.dy);
    }
    return w..lineTo(path.last.dx, path.last.dy);
  }

  void paint(Canvas canvas) {
    final rng = Random(seed), field = Offset.zero & size;
    double r(double a, double b) => a + rng.nextDouble() * (b - a);
    Offset any() => Offset(r(0, size.width), r(0, size.height));
    canvas.drawRect(field, Paint()..shader = ui.Gradient.radial(Offset(size.width * 0.35, size.height * 0.3), size.width * 0.85, [_light, _mid, _dark], const [0, 0.5, 1]));
    for (var i = 0; i < 44; i++) {
      canvas.drawOval(Rect.fromCenter(center: any(), width: r(1.5, 4.5), height: r(0.7, 1.8)), blurred((i.isEven ? _dark : _light).withValues(alpha: 0.38), 0.3));
    }
    for (var i = 0; i < size.width * size.height * 8; i++) {
      final o = any(), h = r(0.08, 0.2), c = Color.lerp(_light, _dark, rng.nextDouble())!;
      canvas.drawLine(o, o + Offset(r(-0.06, 0.06), -h), line(i % 5 == 0 ? tint(c, 0.3) : shade(c, 0.1), 0.035));
    }
    // Sandy way
    final way = _way;
    canvas.drawPath(way.shift(const Offset(0, 0.1)), blurred(const Color(0x66285A28), 0.12, 1.5));
    canvas.drawPath(way, line(const Color(0xFFB98B52), 1.36));
    canvas.drawPath(way, line(const Color(0xFFEFD29B), 1.22));
    canvas.drawPath(way.shift(const Offset(0, -0.06)), line(const Color(0xFFFAE6B8), 0.85));
    final m = way.computeMetrics().first;
    for (var d = 0.0; d < m.length; d += 0.13) {
      final t = m.getTangentForOffset(d)!;
      final side = Offset(-t.vector.dy, t.vector.dx);
      canvas.drawCircle(t.position + side * r(-0.5, 0.5), r(0.02, 0.055), fill(rng.nextBool() ? const Color(0x88B98B52) : const Color(0xAAFFFFFF)));
      for (final s in const [-1.0, 1.0]) {
        final o = t.position + side * (s * r(0.6, 0.72));
        canvas.drawLine(o, o + Offset(r(-0.07, 0.07), -r(0.12, 0.26)), line(rng.nextBool() ? _dark : _mid, 0.05));
      }
    }
    _pond(canvas, rng);
    // Flowers in groups
    for (var g = 0; g < size.width * size.height / 7; g++) {
      final center = any();
      if (_near(m, center) < 0.9 || _inPond(center, 1.25)) continue;
      final c = const [Colors.white, Color(0xFFFFB3D1), Color(0xFFC9A6FF), Color(0xFFFFE25E)][g % 4];
      for (var i = 0; i < 4; i++) {
        final o = center + Offset(r(-0.5, 0.5), r(-0.32, 0.32));
        if (_inPond(o, 1.15)) continue;
        canvas.drawLine(o, o + const Offset(0, 0.14), line(const Color(0xFF3D8F3E), 0.035));
        daisy(canvas, o.dx, o.dy, r(0.08, 0.13), c, r(0, 1));
      }
    }
  }

  double _near(ui.PathMetric m, Offset o) {
    var best = 99.0;
    for (var d = 0.0; d < m.length; d += 0.4) {
      best = min(best, (m.getTangentForOffset(d)!.position - o).distance);
    }
    return best;
  }

  Size get _pondSize => const Size(2.1, 1.15) * pondScale;
  bool _inPond(Offset o, double k) => pow((o.dx - pond.dx) / (_pondSize.width * k), 2) + pow((o.dy - pond.dy) / (_pondSize.height * k), 2) < 1;

  void _pond(Canvas canvas, Random rng) {
    Path shape(double k) => fluff(_pondSize.width * k, _pondSize.height * k, 9, bump: 0.07).shift(pond);
    canvas.drawPath(shape(1.1), fill(const Color(0xFF6A8F3C)));
    canvas.drawPath(shape(1.05), fill(const Color(0xFFEED9A2)));
    final water = shape(0.97), b = water.getBounds();
    canvas.drawPath(water, vertical(b, const Color(0xFF2C8FDC), const Color(0xFF6FD8F7)));
    canvas.save();
    canvas.clipPath(water);
    canvas.drawPath(water.shift(const Offset(0, 0.16)), line(const Color(0x88FFFFFF), 0.06));
    for (var i = 0; i < 14; i++) {
      final o = pond + Offset((rng.nextDouble() - 0.5) * 3.4 * pondScale, (rng.nextDouble() - 0.5) * 1.8 * pondScale), w = 0.2 + rng.nextDouble() * 0.4;
      canvas.drawPath(Path()..moveTo(o.dx, o.dy)..quadraticBezierTo(o.dx + w / 2, o.dy - 0.08, o.dx + w, o.dy), line(const Color(0x99E6FBFF), 0.045));
    }
    canvas.restore();
    for (final (dx, dy, r) in const [(-1.1, 0.3, 0.3), (-0.6, 0.55, 0.22), (1.0, -0.35, 0.28)]) {
      final o = pond + Offset(dx, dy) * pondScale;
      final pad = Path()..moveTo(o.dx, o.dy)..arcTo(Rect.fromCenter(center: o, width: r * 2, height: r * 1.3), 0.4, 2 * pi - 0.7, false)..close();
      canvas.drawPath(pad.shift(const Offset(0, 0.04)), fill(const Color(0x66103A6A)));
      solid(canvas, pad, const Color(0xFF5FBF4A), edge: 0.035);
      if (r > 0.25) daisy(canvas, o.dx - 0.05, o.dy - 0.08, 0.16, const Color(0xFFFFB3D1));
    }
    for (final (dx, dy) in const [(-1.95, -0.25), (-1.8, -0.45), (1.9, 0.35), (2.05, 0.15)]) {
      final o = pond + Offset(dx, dy) * pondScale;
      canvas.drawLine(o, o + const Offset(0.04, -0.8), line(const Color(0xFF3D8F3E), 0.06));
      bar(canvas, Rect.fromLTWH(o.dx - 0.04, o.dy - 0.98, 0.16, 0.36), 0.08, const Color(0xFF8A5530), edge: 0.03);
    }
  }
}

ZotProp appleTree(double x, double y, double s, {int seed = 1}) => (
      y: y,
      draw: (c) => at(c, x, y, () {
            glow(c, const Offset(0.1, 0), 1.25, 0.38, const Color(0x88203818));
            solid(c, Path()..moveTo(-0.2, -0.9)..cubicTo(-0.12, -0.4, -0.2, -0.1, -0.42, 0.06)..quadraticBezierTo(0, 0.16, 0.42, 0.06)..cubicTo(0.2, -0.1, 0.12, -0.4, 0.2, -0.9)..close(), const Color(0xFF9A6A3F), edge: 0.05);
            c.drawLine(const Offset(-0.05, -0.6), const Offset(-0.08, -0.15), line(const Color(0xFF6B4427), 0.04));
            for (final (dx, dy, r, col) in const [(-0.55, -1.25, 0.62, Color(0xFF3F9E45)), (0.58, -1.25, 0.62, Color(0xFF3F9E45)), (0.0, -1.35, 0.78, Color(0xFF55B649)), (-0.2, -1.85, 0.58, Color(0xFF6FCB4F)), (0.3, -1.75, 0.5, Color(0xFF7FD657))]) {
              solid(c, fluff(r, r * 0.82, 11, bump: 0.12, turn: dx).shift(Offset(dx, dy)), col, edge: 0.05);
            }
            final rng = Random(seed);
            for (var i = 0; i < 30; i++) {
              final a = rng.nextDouble() * 2 * pi, k = sqrt(rng.nextDouble());
              final o = Offset(cos(a) * 0.95 * k, -1.5 + sin(a) * 0.72 * k);
              c.drawArc(Rect.fromCenter(center: o, width: 0.17, height: 0.13), pi, pi, false, line(i.isEven ? const Color(0x99D6F58A) : const Color(0x77266E38), 0.035));
            }
            for (final (dx, dy) in const [(-0.6, -1.15), (0.1, -1.2), (0.62, -1.4), (-0.25, -1.75), (0.35, -1.95)]) {
              ball(c, dx, dy, 0.12, 0.12, const Color(0xFFF0433F), edge: 0.03);
              shine(c, dx - 0.04, dy - 0.04, 0.03, 0.02);
            }
          }, sx: s),
    );

ZotProp berryBush(double x, double y, double s, {bool full = true}) => (
      y: y,
      draw: (c) => at(c, x, y, () {
            glow(c, const Offset(0.05, -0.02), 0.85, 0.24, const Color(0x88203818));
            for (final (dx, dy, r, col) in const [(-0.36, -0.28, 0.36, Color(0xFF3F9E45)), (0.38, -0.28, 0.36, Color(0xFF3F9E45)), (0.0, -0.42, 0.46, Color(0xFF5FBF4A))]) {
              solid(c, fluff(r, r * 0.84, 9, bump: 0.14).shift(Offset(dx, dy)), col, edge: 0.045);
            }
            for (final (dx, dy) in const [(-0.42, -0.3), (-0.12, -0.56), (0.18, -0.36), (0.46, -0.34), (-0.1, -0.2)]) {
              if (!full) continue;
              glow(c, Offset(dx, dy), 0.2, 0.2, const Color(0x99FFD0F0));
              berry(c, Offset(dx, dy), 0.1);
            }
          }, sx: s),
    );

void berry(Canvas c, Offset o, double r) {
  for (final (dx, dy) in const [(-0.55, 0.1), (0.55, 0.1), (0.0, 0.65), (0.0, -0.4)]) {
    ball(c, o.dx + dx * r, o.dy + dy * r, r * 0.72, r * 0.72, const Color(0xFFE0409A), edge: r * 0.18);
    c.drawCircle(o + Offset(dx * r - r * 0.22, dy * r - r * 0.24), r * 0.17, fill(const Color(0xDDFFFFFF)));
  }
  leaf(c, o.dx, o.dy - r * 0.8, r * 1.1, 0.9, const Color(0xFF5CC24A), wide: 0.5);
}

/// Grass so high that figures stand up to the hips in it.
ZotProp tallGrass(double x, double y, double w, {double time = 0, int seed = 1}) => (
      y: y,
      draw: (c) {
        final rng = Random(seed);
        final n = (w * 11).round();
        for (var i = 0; i < n; i++) {
          final dx = x - w / 2 + w * i / n + rng.nextDouble() * 0.08, h = 0.42 + rng.nextDouble() * 0.3;
          final lean = (rng.nextDouble() - 0.5) * 0.3 + sin(time * 2 + dx * 2) * 0.06, dy = y + rng.nextDouble() * 0.12;
          final col = const [Color(0xFF3F9E45), Color(0xFF57B94A), Color(0xFF7FD657), Color(0xFF2F8A44)][rng.nextInt(4)];
          c.drawPath(
            Path()..moveTo(dx - 0.06, dy)..quadraticBezierTo(dx - 0.04, dy - h * 0.6, dx + lean, dy - h)..quadraticBezierTo(dx + 0.08, dy - h * 0.5, dx + 0.07, dy)..close(),
            fill(col),
          );
        }
      },
    );

ZotProp stone(double x, double y, double s) => (
      y: y,
      draw: (c) => at(c, x, y, () {
            glow(c, const Offset(0.05, 0), 0.62, 0.18, const Color(0x88203818));
            solid(c, Path()..moveTo(-0.5, 0.02)..cubicTo(-0.55, -0.35, -0.2, -0.56, 0.05, -0.52)..cubicTo(0.4, -0.5, 0.56, -0.2, 0.5, 0.02)..quadraticBezierTo(0, 0.12, -0.5, 0.02)..close(), const Color(0xFFB6BECC), edge: 0.05);
            c.drawPath(Path()..moveTo(0.1, -0.4)..lineTo(0.02, -0.22)..lineTo(0.14, -0.1), line(const Color(0xFF7C8598), 0.035));
            solid(c, fluff(0.26, 0.1, 7, bump: 0.25).shift(const Offset(-0.12, -0.44)), const Color(0xFF7CC043), edge: 0.035);
          }, sx: s),
    );

/// The place where the figures rest.
ZotProp campfire(double x, double y, double s, double time) => (
      y: y,
      draw: (c) => at(c, x, y, () {
            glow(c, const Offset(0, -0.2), 1.9, 1.3, Color.fromRGBO(255, 190, 80, 0.5 + sin(time * 6) * 0.06));
            for (var i = 0; i < 9; i++) {
              final a = i * 2 * pi / 9;
              ball(c, cos(a) * 0.62, sin(a) * 0.27, 0.15, 0.11, const Color(0xFFB6BECC), edge: 0.035);
            }
            for (final t in const [-0.35, 0.35]) {
              at(c, 0, -0.03, () {
                bar(c, const Rect.fromLTRB(-0.48, -0.09, 0.48, 0.09), 0.09, const Color(0xFF9A6A3F), edge: 0.04);
                ball(c, 0.46, 0, 0.06, 0.09, const Color(0xFFF3CF92), edge: 0.025);
              }, turn: t);
            }
            flame(c, -0.16, 0, 0.62, time + 1, halo: false);
            flame(c, 0.18, 0, 0.55, time + 2, halo: false);
            flame(c, 0, 0.02, 0.95, time, halo: false);
          }, sx: s),
    );

/// Barrier in front of an area that does not exist yet. [shake] from 0 to 1.
ZotProp barrier(double x, double y, double s, {double shake = 0}) => (
      y: y,
      draw: (c) => at(c, x, y, () {
            glow(c, Offset.zero, 0.5, 1.6, const Color(0x66203818));
            for (final dy in const [-1.1, 0.0, 1.1]) {
              bar(c, Rect.fromLTRB(-0.12, dy - 1.0, 0.12, dy + 0.06), 0.06, const Color(0xFF9A6A3F), edge: 0.045);
            }
            at(c, sin(shake * 30) * 0.08 * (1 - shake), 0, () {
              for (final up in const [0.86, 0.42]) {
                for (var i = 0; i < 6; i++) {
                  final y0 = -1.5 + i * 0.45;
                  bar(c, Rect.fromLTRB(-0.17, y0 - up, 0.17, y0 + 0.45 - up), 0.04, i.isEven ? const Color(0xFFF0483F) : Colors.white, edge: 0.03);
                }
              }
            });
            for (final dy in const [-0.6, 0.75]) {
              solid(c, polygon([Offset(-0.95, dy), Offset(-0.62, dy - 0.75), Offset(-0.5, dy - 0.75), Offset(-0.17, dy)]), const Color(0xFFFF8F2E), edge: 0.04);
              solid(c, polygon([Offset(-0.83, dy - 0.27), Offset(-0.74, dy - 0.48), Offset(-0.38, dy - 0.48), Offset(-0.29, dy - 0.27)]), Colors.white, edge: 0.02);
              bar(c, Rect.fromLTRB(-1.05, dy - 0.05, -0.07, dy + 0.08), 0.05, const Color(0xFFE0702B), edge: 0.035);
            }
          }, sx: s),
    );
