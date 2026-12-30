import 'dart:math';
import 'package:flutter/material.dart';
import '../../balloon_gang/rendering/gang_brush.dart';
import '../models/zot_species.dart';

export '../../balloon_gang/rendering/gang_brush.dart';

const kInk = Color(0xFF33224A);

/// Cloud, moss or fur: an oval with [n] round bumps, centered at the origin.
Path fluff(double rx, double ry, int n, {double bump = 0.16, double turn = 0}) {
  Offset p(double a, double k) => Offset(cos(a) * rx * k, sin(a) * ry * k);
  final path = Path();
  for (var i = 0; i < n; i++) {
    final a = turn + i * 2 * pi / n, b = turn + (i + 1) * 2 * pi / n;
    if (i == 0) path.moveTo(p(a, 1).dx, p(a, 1).dy);
    final c1 = p(a + (b - a) * 0.12, 1 + bump * 1.5), c2 = p(b - (b - a) * 0.12, 1 + bump * 1.5), e = p(b, 1);
    path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, e.dx, e.dy);
  }
  return path..close();
}

/// A leaf of length [h] that points up from the origin.
void leaf(Canvas canvas, double x, double y, double h, double turn, Color c, {double wide = 0.34}) => at(canvas, x, y, () {
      final w = h * wide;
      solid(
        canvas,
        Path()
          ..moveTo(0, 0)
          ..cubicTo(-w * 1.5, -h * 0.25, -w * 1.1, -h * 0.75, 0, -h)
          ..cubicTo(w * 1.1, -h * 0.75, w * 1.5, -h * 0.25, 0, 0)
          ..close(),
        c,
        edge: 0.045,
      );
      canvas.drawLine(Offset(0, -h * 0.08), Offset(0, -h * 0.8), line(shade(c, 0.32), 0.03));
      for (final k in const [0.3, 0.52]) {
        canvas.drawLine(Offset(0, -h * k), Offset(w * 0.5, -h * (k + 0.15)), line(shade(c, 0.28), 0.02));
        canvas.drawLine(Offset(0, -h * k), Offset(-w * 0.5, -h * (k + 0.15)), line(shade(c, 0.28), 0.02));
      }
    }, turn: turn);

/// A flame of height [h] that burns up from the origin.
void flame(Canvas canvas, double x, double y, double h, double time, {double turn = 0, bool halo = true}) {
  if (halo) glow(canvas, Offset(x, y - h * 0.45), h * 1.05, h * 1.05, const Color(0x88FF9A2E));
  at(canvas, x, y, () {
    Path tongue(double k, double lean) => Path()
      ..moveTo(0, 0)
      ..cubicTo(-h * 0.5 * k, -h * 0.02, -h * 0.46 * k, -h * 0.5 * k, -h * 0.16 * k + lean * 0.5, -h * 0.66 * k)
      ..cubicTo(-h * 0.12 * k, -h * 0.5 * k, -h * 0.02 * k, -h * 0.6 * k, lean, -h * k)
      ..cubicTo(h * 0.16 * k, -h * 0.72 * k, h * 0.56 * k, -h * 0.4 * k, 0, 0)
      ..close();
    final lean = sin(time * 6) * h * 0.09;
    final outer = tongue(1, lean);
    canvas.drawPath(outer, vertical(Rect.fromLTRB(-h, -h, h, 0), const Color(0xFFFF4B2B), const Color(0xFFFF8A1F)));
    canvas.drawPath(outer, line(const Color(0xFFB8261E), 0.035));
    canvas.drawPath(tongue(0.72, lean * 0.6), fill(const Color(0xFFFFB52B)));
    canvas.drawPath(tongue(0.42, lean * 0.3), fill(const Color(0xFFFFF3A8)));
  }, turn: turn);
}

Path dropPath(double r) => Path()
  ..moveTo(0, -r * 1.5)
  ..cubicTo(r * 0.3, -r * 0.9, r, -r * 0.4, r, r * 0.15)
  ..arcToPoint(Offset(-r, r * 0.15), radius: Radius.circular(r))
  ..cubicTo(-r, -r * 0.4, -r * 0.3, -r * 0.9, 0, -r * 1.5)
  ..close();

void waterDrop(Canvas canvas, double x, double y, double r, {double turn = 0}) => at(canvas, x, y, () {
      solid(canvas, dropPath(r), const Color(0xFF45B4F7), edge: 0.035);
      shine(canvas, -r * 0.4, r * 0.05, r * 0.16, r * 0.32, 0.3, 0.85);
    }, turn: turn);

void mushroom(Canvas canvas, double x, double y, double s, Color cap, [double turn = 0]) => at(canvas, x, y, () {
      bar(canvas, const Rect.fromLTRB(-0.24, -0.5, 0.24, 0.12), 0.2, const Color(0xFFFFF0D8), edge: 0.09);
      solid(
        canvas,
        Path()
          ..moveTo(-0.75, -0.4)
          ..cubicTo(-0.7, -1.35, 0.7, -1.35, 0.75, -0.4)
          ..quadraticBezierTo(0, -0.16, -0.75, -0.4)
          ..close(),
        cap,
        edge: 0.09,
      );
      for (final (dx, dy, r) in const [(-0.36, -0.66, 0.12), (0.06, -0.9, 0.14), (0.42, -0.6, 0.1)]) {
        canvas.drawCircle(Offset(dx, dy), r, fill(const Color(0xF2FFFFFF)));
      }
    }, turn: turn, sx: s);

/// White flower with a yellow middle, about [r] big.
void daisy(Canvas canvas, double x, double y, double r, [Color c = Colors.white, double turn = 0]) {
  for (var i = 0; i < 7; i++) {
    final o = Offset(x, y) + Offset.fromDirection(turn + i * 2 * pi / 7, r * 0.62);
    canvas.drawCircle(o, r * 0.38, fill(shade(c, 0.18)));
    canvas.drawCircle(o - Offset(0, r * 0.07), r * 0.34, fill(c));
  }
  canvas.drawCircle(Offset(x, y), r * 0.34, fill(const Color(0xFFFFC62E)));
}

/// The sign of an element inside a circle of [r]. Shape and color always match.
void elementSign(Canvas canvas, ZotElement e, Offset o, double r, {bool disc = true}) => at(canvas, o.dx, o.dy, () {
      if (disc) {
        ball(canvas, 0, 0, 1, 1, e.color, edge: 0);
        canvas.drawCircle(Offset.zero, 0.94, line(Colors.white, 0.13));
      }
      switch (e) {
        case ZotElement.fire:
          flame(canvas, 0, 0.62, 1.32, 0, halo: false);
        case ZotElement.leaf:
          leaf(canvas, -0.38, 0.58, 1.36, 0.6, const Color(0xFF9BE35C), wide: 0.38);
        case ZotElement.water:
          waterDrop(canvas, 0, 0.18, 0.5);
        case ZotElement.bolt:
          solid(canvas, polygon(const [Offset(0.1, -0.74), Offset(-0.44, 0.08), Offset(-0.05, 0.08), Offset(-0.22, 0.74), Offset(0.44, -0.2), Offset(0.06, -0.2), Offset(0.36, -0.74)]), const Color(0xFFFFF6A8), edge: 0.08);
        case ZotElement.stone:
          solid(canvas, polygon(const [Offset(-0.6, 0.44), Offset(-0.56, -0.1), Offset(-0.16, -0.52), Offset(0.34, -0.42), Offset(0.62, 0.06), Offset(0.52, 0.46)]), const Color(0xFFD9DCE8), edge: 0.09);
          canvas.drawPath(Path()..moveTo(-0.56, -0.1)..lineTo(-0.06, -0.04)..lineTo(0.34, -0.42)..moveTo(-0.06, -0.04)..lineTo(0.06, 0.44), line(const Color(0xFF8A8FA8), 0.07));
      }
    }, sx: r);

/// One or two elements in the space of one.
void elementPair(Canvas c, List<ZotElement> all, Offset o, double r) {
  if (all.length < 2) return elementSign(c, all.first, o, r);
  elementSign(c, all[0], o + Offset(-r * 0.38, r * 0.3), r * 0.7);
  elementSign(c, all[1], o + Offset(r * 0.38, -r * 0.3), r * 0.7);
}
