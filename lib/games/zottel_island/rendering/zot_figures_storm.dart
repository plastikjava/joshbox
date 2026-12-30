import 'dart:math';
import 'package:flutter/material.dart';
import 'zot_brush.dart';
import 'zot_pen.dart';

const _spark = Color(0xFFFFE25E), _metal = Color(0xFF8D97B0);

/// A zigzag around the origin, 2 high.
void boltShape(Canvas c, {Color col = _spark, double edge = 0.12}) =>
    solid(c, polygon(const [Offset(0.12, -1), Offset(-0.56, 0.12), Offset(-0.06, 0.12), Offset(-0.28, 1), Offset(0.56, -0.26), Offset(0.08, -0.26), Offset(0.46, -1)]), col, edge: edge);

void _arm(ZotPen p, Offset from, Offset to, double w, Color col, {double hand = 1.1}) {
  final mid = (from + to) / 2 + Offset((to.dx - from.dx).sign * 0.12, 0.1), path = Path()..moveTo(from.dx, from.dy)..quadraticBezierTo(mid.dx, mid.dy, to.dx, to.dy);
  p.canvas.drawPath(path, line(shade(col, 0.62), w + 0.09));
  p.canvas.drawPath(path, line(col, w));
  ball(p.canvas, to.dx, to.dy, w * hand, w * hand * 0.95, col, edge: 0.045);
}

// --- Birni: a light bulb with a lot of ideas --------------------------------

void drawBirni(ZotPen p) {
  final c = p.canvas, on = 0.6 + p.wave(2) * 0.15 + p.punch * 0.4;
  glow(c, const Offset(0, -0.2), 1.35 + p.punch * 0.4, 1.3 + p.punch * 0.4, const Color(0xFFFFE98A).withValues(alpha: on.clamp(0, 1)));
  p.paw(-0.24, 0.9, 0.17, _metal, toes: false);
  p.paw(0.3, 0.9, 0.17, _metal, toes: false);
  at(c, 0, -p.punch * 0.12, () {
    _arm(p, const Offset(-0.6, 0.1), Offset(-0.92, 0.12 - p.wave(4) * 0.06), 0.13, const Color(0xFFFFD84A));
    _arm(p, const Offset(0.6, 0.1), Offset(0.95 + p.punch * 0.2, 0.05 - p.punch * 0.5), 0.13, const Color(0xFFFFD84A));
    // Glass, then the thread it is screwed in with
    solid(c, Path()..moveTo(-0.36, 0.56)..cubicTo(-0.4, 0.28, -0.82, 0.18, -0.82, -0.32)..cubicTo(-0.82, -1.16, 0.82, -1.16, 0.82, -0.32)..cubicTo(0.82, 0.18, 0.4, 0.28, 0.36, 0.56)..close(), const Color(0xFFFFE55A), edge: 0.065);
    glow(c, const Offset(0, -0.5), 0.6, 0.5, const Color(0xCCFFFFFF));
    final wire = Path()..moveTo(-0.26, -0.62);
    for (var i = 0; i < 4; i++) {
      wire.quadraticBezierTo(-0.2 + i * 0.13, i.isEven ? -0.96 : -0.6, -0.13 + i * 0.13, i.isEven ? -0.84 : -0.68);
    }
    c.drawPath(wire, line(const Color(0xFFFF8A2E), 0.055));
    for (var i = 0; i < 3; i++) {
      bar(c, Rect.fromLTRB(-0.38 + i * 0.04, 0.5 + i * 0.1, 0.38 - i * 0.04, 0.62 + i * 0.1), 0.05, i.isEven ? _metal : tint(_metal, 0.3), edge: 0.04);
    }
    shine(c, -0.52, -0.5, 0.2, 0.09);
    p.eyes(0.06, -0.18, 0.28, 0.21, iris: const Color(0xFFB5651E));
    p.cheeks(0.06, 0.08, 0.5);
    p.mouth(0.08, 0.1, 0.32, open: true, tooth: true);
  }, turn: p.punch * 0.14);
}

/// A lantern that walks around at night.
void drawLaterno(ZotPen p) {
  final c = p.canvas, hit = p.punch;
  const iron = Color(0xFF4F5C86);
  glow(c, const Offset(0, 0), 1.9 + hit * 0.3, 1.7 + hit * 0.3, Color.fromRGBO(255, 225, 110, 0.6 + p.wave(2) * 0.1));
  p.leg(-0.36, 0.6, 0.24, iron);
  p.leg(0.34, 0.6, 0.24, iron);
  _arm(p, const Offset(-0.8, 0.0), Offset(-1.2, 0.3 - p.wave(4) * 0.05), 0.2, iron);
  at(c, 0, 0.02, () {
    c.drawArc(Rect.fromCircle(center: const Offset(0, -1.18), radius: 0.24), pi, pi, false, line(shade(iron, 0.5), 0.15));
    c.drawArc(Rect.fromCircle(center: const Offset(0, -1.18), radius: 0.24), pi, pi, false, line(iron, 0.08));
    // Glass with the light inside
    bar(c, const Rect.fromLTRB(-0.78, -0.72, 0.78, 0.62), 0.2, const Color(0xFFFFE676), edge: 0.06);
    glow(c, const Offset(0, -0.1), 0.75, 0.7, const Color(0xCCFFFFFF));
    for (final x in const [-0.74, 0.74]) {
      bar(c, Rect.fromLTRB(x - 0.09, -0.74, x + 0.09, 0.64), 0.05, iron, edge: 0.05);
    }
    solid(c, Path()..moveTo(-1.02, -0.62)..lineTo(-0.5, -1.08)..quadraticBezierTo(0, -1.24, 0.5, -1.08)..lineTo(1.02, -0.62)..close(), iron, edge: 0.07);
    c.drawPath(Path()..moveTo(-0.72, -0.76)..lineTo(-0.44, -0.98), line(tint(iron, 0.5), 0.07));
    bar(c, const Rect.fromLTRB(-0.96, 0.52, 0.96, 0.78), 0.1, iron, edge: 0.06);
    for (final x in const [-0.6, 0.0, 0.6]) {
      ball(c, x, 0.65, 0.06, 0.06, const Color(0xFFFFCB24), edge: 0.025);
    }
    shine(c, -0.5, -0.4, 0.14, 0.07);
    p.eyes(0.08, -0.16, 0.3, 0.21, iris: const Color(0xFF3E6FD0), brow: 0.55);
    p.cheeks(0.08, 0.14, 0.5);
    p.mouth(0.1, 0.16, 0.4, open: true, tooth: true);
  }, turn: p.wave(2) * 0.03 + hit * 0.12);
  _arm(p, const Offset(0.8, 0.0), Offset(1.22 + hit * 0.25, 0.25 - hit * 0.9), 0.2, iron);
  if (hit > 0) at(c, 1.5, -0.8, () => boltShape(c), sx: 0.36 * hit + 0.05, turn: 0.4);
}

// --- Wolki: a little cloud with hiccups -------------------------------------

void drawWolki(ZotPen p) {
  final c = p.canvas;
  const col = Color(0xFFAFBBEA);
  for (final (x, h) in const [(-0.36, 0.26), (0.06, 0.34), (0.44, 0.24)]) {
    at(c, x, 0.68 + p.wave(4, x * 5) * 0.03, () => boltShape(c), sx: h * (1 + p.punch * 0.5), turn: x * 0.3);
  }
  at(c, 0, 0.02 - p.punch * 0.15, () {
    for (final s in const [-1.0, 1.0]) {
      solid(c, fluff(0.24, 0.2, 7, bump: 0.25).shift(Offset(s * 0.86, 0.12 - (s > 0 ? p.punch * 0.4 : 0) + p.wave(4, s) * 0.03)), col, edge: 0.05);
    }
    solid(c, fluff(0.84, 0.6, 9, bump: 0.2).shift(const Offset(0, -0.02)), col, edge: 0.065);
    solid(c, fluff(0.4, 0.3, 7, bump: 0.25).shift(const Offset(-0.2, -0.62)), tint(col, 0.15), edge: 0.055);
    c.drawPath(fluff(0.6, 0.42, 8, bump: 0.15).shift(const Offset(0.02, -0.16)), fill(tint(col, 0.22)));
    shine(c, -0.46, -0.3, 0.17, 0.08);
    p.eyes(0.06, -0.08, 0.28, 0.21, iris: const Color(0xFF8A5AE0));
    p.cheeks(0.06, 0.18, 0.48);
    p.mouth(0.09, 0.2, 0.3, open: true);
  }, turn: p.punch * 0.15);
}

/// A thunder cloud in a bad mood that is only played.
void drawGrummelwolk(ZotPen p) {
  final c = p.canvas, hit = p.punch;
  const col = Color(0xFF7480BE);
  for (final (x, h, k) in const [(-0.62, 0.38, 0.0), (-0.12, 0.5, 2.0), (0.42, 0.42, 4.0)]) {
    glow(c, Offset(x, 0.72), 0.34, 0.4, Color.fromRGBO(255, 240, 130, 0.35 + p.wave(6, k).abs() * 0.4));
    at(c, x, 0.7, () => boltShape(c), sx: h * (1 + hit * 0.3), turn: x * 0.25);
  }
  void fist(double s) => solid(c, fluff(0.34, 0.3, 7, bump: 0.24).shift(Offset(s * (1.14 + (s > 0 ? hit * 0.3 : 0)), 0.18 - (s > 0 ? hit * 0.55 : 0) + p.wave(2, s) * 0.05)), shade(col, 0.08), edge: 0.06);
  fist(-1);
  for (final (x, y, rx, ry) in const [(-0.62, -0.56, 0.46, 0.4), (0.62, -0.5, 0.46, 0.4), (0.0, -0.84, 0.6, 0.48)]) {
    solid(c, fluff(rx, ry, 8, bump: 0.22).shift(Offset(x, y)), tint(col, 0.08), edge: 0.06);
  }
  solid(c, fluff(1.12, 0.74, 11, bump: 0.15).shift(const Offset(0, -0.12)), col, edge: 0.07);
  c.drawPath(fluff(0.78, 0.5, 9, bump: 0.13).shift(const Offset(0.04, -0.24)), fill(tint(col, 0.18)));
  shine(c, -0.3, -0.98, 0.2, 0.08);
  p.eyes(0.08, -0.3, 0.32, 0.23, iris: const Color(0xFFE0A21E), brow: 0.85);
  for (final s in const [-1.0, 1.0]) {
    solid(c, fluff(0.22, 0.08, 6, bump: 0.3).shift(Offset(0.08 + s * 0.34, -0.66 - (s > 0 ? 0.02 : 0))), const Color(0xFF4A5490), edge: 0.035);
  }
  p.cheeks(0.08, 0.02, 0.58, 0.15);
  p.mouth(0.12, 0.04, 0.42, open: true, tooth: true);
  fist(1);
}

// --- Kribbli: an eel that tickles -------------------------------------------

const _eel = Color(0xFF2FB8A8);

void _eelBody(Canvas c, Path path, double w, Color col) {
  final m = path.computeMetrics().first;
  for (final (extra, pass) in const [(0.055, 0), (0.0, 1), (0.0, 2)]) {
    for (var i = 0; i <= 44; i++) {
      final k = i / 44, o = m.getTangentForOffset(m.length * k)!, r = w * (0.25 + 0.75 * min(1, k * 1.9)) / 2;
      if (pass < 2) c.drawCircle(o.position, r + extra, fill(pass == 0 ? shade(col, 0.62) : col));
      if (pass == 2 && i % 7 == 3) {
        final n = Offset(-o.vector.dy, o.vector.dx) * r * 0.75;
        c.drawLine(o.position - n, o.position + n, line(_spark, r * 0.42));
      }
    }
  }
}

void _feeler(ZotPen p, double x, double y, double s, double h) {
  final c = p.canvas, tip = Offset(x + s * h * 0.6, y - h + p.wave(4, s) * 0.04);
  final path = Path()..moveTo(x, y)..quadraticBezierTo(x + s * h * 0.1, y - h * 0.9, tip.dx, tip.dy);
  c.drawPath(path, line(shade(_eel, 0.62), 0.12));
  c.drawPath(path, line(_eel, 0.06));
  glow(c, tip, 0.3 + p.punch * 0.3, 0.3 + p.punch * 0.3, const Color(0xBBFFF3A0));
  ball(c, tip.dx, tip.dy, 0.1, 0.1, _spark, edge: 0.035);
}

void drawKribbli(ZotPen p) {
  final c = p.canvas, sway = p.wave(4) * 0.05;
  solid(c, Path()..moveTo(-0.8, 0.45)..cubicTo(-1.2, 0.2 + sway, -1.16, -0.1, -0.86, 0.06)..quadraticBezierTo(-0.7, 0.2, -0.8, 0.45)..close(), _spark, edge: 0.05);
  _eelBody(c, Path()..moveTo(-0.86, 0.3 + sway)..cubicTo(-0.7, 1.05, -0.1, 0.9, 0.0, 0.72)..cubicTo(0.2, 0.5, 0.1, 0.2, 0.12, 0.05), 0.46, _eel);
  at(c, 0.14 + p.punch * 0.25, -0.12, () {
    _feeler(p, -0.2, -0.5, -1, 0.34);
    _feeler(p, 0.24, -0.5, 1, 0.34);
    for (final s in const [-1.0, 1.0]) {
      solid(c, Path()..moveTo(s * 0.56, -0.12)..quadraticBezierTo(s * 0.96, -0.32 + sway, s * 0.9, 0.06)..quadraticBezierTo(s * 0.9, 0.3, s * 0.54, 0.24)..close(), _spark, edge: 0.045);
    }
    ball(c, 0, 0, 0.64, 0.58, _eel);
    ball(c, 0.06, 0.18, 0.46, 0.34, const Color(0xFFD5FAE8), edge: 0);
    shine(c, -0.32, -0.3, 0.14, 0.06);
    p.eyes(0.08, -0.08, 0.25, 0.2, iris: const Color(0xFFE08A1E));
    p.cheeks(0.08, 0.16, 0.42);
    p.mouth(0.1, 0.17, 0.3, open: true, tooth: true);
  }, turn: p.punch * 0.2 + sway * 0.6);
}

/// Long, fast and always under power.
void drawKribbelaal(ZotPen p) {
  final c = p.canvas, sway = p.wave(4) * 0.07, hit = p.punch;
  const col = Color(0xFF1F96A8);
  glow(c, const Offset(0, 0.2), 1.6, 1.2, Color.fromRGBO(255, 240, 130, 0.3 + hit * 0.5));
  solid(c, Path()..moveTo(-1.2, 0.2)..cubicTo(-1.75, -0.05 + sway, -1.7, -0.6, -1.26, -0.4)..quadraticBezierTo(-1.0, -0.2, -1.02, 0.16)..close(), _spark, edge: 0.055);
  // Comb along the back
  for (final (x, y, a) in const [(-0.98, 0.5, -1.1), (-0.52, 0.42, -0.2), (-0.1, 0.36, 0.1)]) {
    at(c, x, y, () => solid(c, polygon(const [Offset(-0.18, 0.1), Offset(0, -0.38), Offset(0.18, 0.1)]), _spark, edge: 0.045), turn: a);
  }
  _eelBody(c, Path()..moveTo(-1.22, 0.02 + sway)..cubicTo(-1.3, 1.0, -0.7, 0.86, -0.4, 0.72)..cubicTo(0.0, 0.52, 0.9, 1.1, 0.72, 0.42)..cubicTo(0.6, 0.1, 0.2, 0.1, 0.24, -0.3), 0.62, col);
  at(c, 0.3 + hit * 0.3, -0.48, () {
    _feeler(p, -0.3, -0.6, -1, 0.5);
    _feeler(p, 0.32, -0.6, 1, 0.5);
    for (final s in const [-1.0, 1.0]) {
      solid(c, Path()..moveTo(s * 0.7, -0.24)..lineTo(s * 1.24, -0.5 + sway)..lineTo(s * 1.06, -0.08)..lineTo(s * 1.24, 0.2 + sway)..lineTo(s * 0.98, 0.24)..lineTo(s * 0.92, 0.5)..lineTo(s * 0.6, 0.36)..close(), _spark, edge: 0.05);
    }
    ball(c, 0, 0, 0.82, 0.72, col, edge: 0.07);
    ball(c, 0.07, 0.22, 0.6, 0.42, const Color(0xFFD5FAF0), edge: 0);
    shine(c, -0.42, -0.38, 0.18, 0.08);
    at(c, 0.04, -0.5, () => boltShape(c, edge: 0.1), sx: 0.17);
    p.eyes(0.1, -0.08, 0.31, 0.22, iris: const Color(0xFFE08A1E), brow: 0.65);
    p.cheeks(0.1, 0.2, 0.55);
    p.mouth(0.13, 0.22, 0.44, open: true, tooth: true);
  }, turn: hit * 0.2 + sway * 0.5);
}

// --- Sumsi: a bee that collects sparks --------------------------------------

const _honey = Color(0xFFFFC533), _stripe = Color(0xFF4A3558);

void _beeWing(ZotPen p, double x, double y, double s, double r, double turn) => at(p.canvas, x, y, () {
      final c = p.canvas, f = Path()..moveTo(0, 0)..cubicTo(-0.5, -0.4, -0.42, -1.15, 0.05, -1.1)..cubicTo(0.5, -1.0, 0.4, -0.35, 0, 0)..close();
      c.drawPath(f, fill(const Color(0xCCDDF4FF)));
      c.drawPath(f, line(const Color(0xFF6C8FC0), 0.05));
      c.drawPath(Path()..moveTo(0, -0.1)..lineTo(0.04, -0.8)..moveTo(0.02, -0.5)..lineTo(-0.2, -0.76), line(const Color(0x996C8FC0), 0.035));
    }, sx: s * r, sy: r, turn: turn + p.wave(14, x) * 0.16);

void _beeBody(Canvas c, double x, double y, double rx, double ry) {
  ball(c, x, y, rx, ry, _honey);
  c.save();
  c.clipPath(Path()..addOval(Rect.fromCenter(center: Offset(x, y), width: rx * 2, height: ry * 2)));
  for (final k in const [-0.62, -0.05, 0.5]) {
    c.drawArc(Rect.fromCenter(center: Offset(x + rx * k, y), width: rx * 0.5, height: ry * 2.3), -pi / 2, pi, false, line(_stripe, rx * 0.24));
  }
  c.restore();
  c.drawOval(Rect.fromCenter(center: Offset(x, y), width: rx * 2, height: ry * 2), line(shade(_honey, 0.62), 0.06));
}

void _beeFeeler(ZotPen p, double x, double y, double s, double h) {
  final c = p.canvas, tip = Offset(x + s * h * 0.5, y - h + p.wave(4, s) * 0.03);
  c.drawPath(Path()..moveTo(x, y)..quadraticBezierTo(x, y - h, tip.dx, tip.dy), line(_stripe, 0.06));
  at(c, tip.dx, tip.dy, () => boltShape(c), sx: 0.13, turn: s * 0.5);
}

void drawSumsi(ZotPen p) {
  final c = p.canvas;
  _beeWing(p, -0.22, 0.0, -1, 0.86, 0.2);
  at(c, -1.02 - p.punch * 0.1, 0.42, () => boltShape(c), sx: 0.25 + p.punch * 0.14, turn: 1.9);
  _beeBody(c, -0.42, 0.34, 0.54, 0.44);
  for (final x in const [-0.5, -0.2]) {
    p.paw(x, 0.86, 0.11, _stripe, toes: false);
  }
  _beeWing(p, -0.12, 0.02, 1, 0.8, -0.5);
  at(c, 0.3 + p.punch * 0.2, -0.04, () {
    _beeFeeler(p, -0.16, -0.46, -1, 0.34);
    _beeFeeler(p, 0.2, -0.46, 1, 0.34);
    ball(c, 0, 0, 0.6, 0.56, _honey);
    ball(c, 0.08, 0.1, 0.45, 0.38, const Color(0xFFFFF0C0), edge: 0);
    shine(c, -0.32, -0.3, 0.13, 0.06);
    p.eyes(0.08, -0.04, 0.24, 0.2, iris: const Color(0xFF6A4FD0));
    p.cheeks(0.08, 0.2, 0.4);
    p.mouth(0.1, 0.2, 0.28, open: true);
  }, turn: p.punch * 0.2);
}

/// Hums like an engine.
void drawBrummblitz(ZotPen p) {
  final c = p.canvas, hit = p.punch;
  for (final (r, a) in const [(1.3, 0.1), (1.0, -0.5)]) {
    _beeWing(p, -0.3, -0.12, -1, r, a);
  }
  at(c, -1.45 - hit * 0.15, 0.36, () => boltShape(c), sx: 0.42 + hit * 0.2, turn: 1.85);
  _beeBody(c, -0.56, 0.28, 0.8, 0.62);
  for (final (r, a) in const [(1.25, -0.35), (0.95, 0.25)]) {
    _beeWing(p, -0.18, -0.1, 1, r, a);
  }
  solid(c, fluff(0.44, 0.42, 9, bump: 0.16).shift(const Offset(0.08, 0.2)), const Color(0xFFFFF0C0), edge: 0.05);
  _arm(p, const Offset(0.2, 0.42), Offset(0.62 + hit * 0.4, 0.66 - hit * 0.6), 0.14, _stripe, hand: 1.25);
  at(c, 0.42 + hit * 0.25, -0.34, () {
    _beeFeeler(p, -0.24, -0.6, -1, 0.44);
    _beeFeeler(p, 0.28, -0.6, 1, 0.44);
    ball(c, 0, 0, 0.76, 0.7, _honey, edge: 0.065);
    ball(c, 0.1, 0.12, 0.58, 0.48, const Color(0xFFFFF0C0), edge: 0);
    // Flying goggles
    bar(c, const Rect.fromLTRB(-0.72, -0.5, 0.74, -0.36), 0.06, const Color(0xFF8A5530), edge: 0.045);
    for (final x in const [-0.14, 0.32]) {
      ball(c, x, -0.46, 0.2, 0.17, const Color(0xFF8FE0FF), edge: 0.07);
      shine(c, x - 0.06, -0.52, 0.06, 0.03);
    }
    p.eyes(0.1, 0.02, 0.28, 0.2, iris: const Color(0xFF6A4FD0), brow: 0.6);
    p.cheeks(0.1, 0.26, 0.48);
    p.mouth(0.13, 0.27, 0.36, open: true, tooth: true);
  }, turn: hit * 0.18);
}

// --- Flatti: once a paper kite ----------------------------------------------

void _kiteTail(ZotPen p, Offset from, int n, double step) {
  final c = p.canvas, path = Path()..moveTo(from.dx, from.dy), knots = <Offset>[];
  var o = from;
  for (var i = 1; i <= n; i++) {
    final to = from + Offset(-step * 0.75 * i, step * 0.3 * i + p.wave(4, -i * 0.9) * 0.12);
    path.quadraticBezierTo((o.dx + to.dx) / 2, o.dy + (i.isEven ? 0.1 : -0.1), to.dx, to.dy);
    knots.add(o = to);
  }
  c.drawPath(path, line(const Color(0xFF5A4A66), 0.05));
  for (final (i, k) in knots.indexed) {
    final col = const [Color(0xFFFF6B6B), Color(0xFF55B8FF), Color(0xFF7BD65A)][i % 3];
    solid(c, polygon([k, k + const Offset(-0.2, -0.14), k + const Offset(-0.2, 0.14)]), col, edge: 0.035);
    solid(c, polygon([k, k + const Offset(0.2, -0.14), k + const Offset(0.2, 0.14)]), col, edge: 0.035);
  }
}

void drawFlatti(ZotPen p) {
  final c = p.canvas;
  _kiteTail(p, const Offset(-0.12, 0.72), 3, 0.36);
  at(c, 0.08 + p.punch * 0.2, -0.05, () {
    const top = Offset(0, -0.98), right = Offset(0.82, -0.12), bottom = Offset(0, 0.86), left = Offset(-0.82, -0.12), mid = Offset(0, -0.12);
    for (final (a, b, col) in const [(top, right, Color(0xFFFFD23E)), (right, bottom, Color(0xFFFF9A3A)), (bottom, left, Color(0xFFFFD23E)), (left, top, Color(0xFFFFB12E))]) {
      c.drawPath(polygon([mid, a, b]), fill(col));
    }
    c.drawPath(polygon(const [top, right, bottom, left]), line(const Color(0xFF7A4A1E), 0.075));
    c.drawPath(Path()..moveTo(0, -0.98)..lineTo(0, 0.86)..moveTo(-0.82, -0.12)..lineTo(0.82, -0.12), line(const Color(0x887A4A1E), 0.035));
    ball(c, 0.03, -0.04, 0.5, 0.42, const Color(0xFFFFF3CF), edge: 0.045);
    p.eyes(0.06, -0.12, 0.22, 0.19, iris: const Color(0xFF2E9A8A));
    p.cheeks(0.06, 0.1, 0.36, 0.1);
    p.mouth(0.08, 0.1, 0.26, open: true);
    at(c, 0, -0.76, () => boltShape(c, col: Colors.white), sx: 0.13);
  }, turn: 0.12 + p.wave(2) * 0.08 + p.punch * 0.4);
}

/// A dragon of paper and wind.
void drawSturmdrachen(ZotPen p) {
  final c = p.canvas, hit = p.punch, beat = p.wave(4) * 0.12 + hit * 0.4;
  const col = Color(0xFFF7A62B);
  _kiteTail(p, const Offset(-0.5, 0.56), 4, 0.36);
  for (final s in const [-1.0, 1.0]) {
    at(c, s * 0.24 - 0.1, 0.0, () {
      const a = Offset(0, 0.1), b = Offset(0.5, -1.0), d = Offset(1.36, -0.72), e = Offset(1.0, -0.12), f = Offset(0.62, 0.36);
      c.drawPath(polygon(const [a, b, d]), fill(const Color(0xFF55B8FF)));
      c.drawPath(polygon(const [a, d, e]), fill(const Color(0xFFFFE25E)));
      c.drawPath(polygon(const [a, e, f]), fill(const Color(0xFFFF6B6B)));
      c.drawPath(polygon(const [a, b, d, e, f]), line(const Color(0xFF6A3F2A), 0.075));
      c.drawPath(Path()..moveTo(0, 0.1)..lineTo(1.36, -0.72)..moveTo(0, 0.1)..lineTo(1.0, -0.12), line(const Color(0xAA6A3F2A), 0.045));
    }, sx: s, sy: 1, turn: -beat * s);
  }
  p.paw(-0.24, 0.88, 0.17, shade(col, 0.15));
  p.paw(0.26, 0.88, 0.17, shade(col, 0.15));
  solid(c, Path()..moveTo(-0.44, 0.1)..cubicTo(-0.72, 0.7, -0.4, 0.92, 0.04, 0.9)..cubicTo(0.5, 0.9, 0.66, 0.6, 0.44, 0.1)..close(), col, edge: 0.065);
  for (var i = 0; i < 3; i++) {
    c.drawArc(Rect.fromCenter(center: Offset(0.08, 0.42 + i * 0.14), width: 0.56, height: 0.18), 0.3, pi - 0.6, false, line(const Color(0xFFFFF0C0), 0.075));
  }
  at(c, 0.14 + hit * 0.25, -0.36, () {
    for (final s in const [-1.0, 1.0]) {
      at(c, s * 0.38, -0.42, () => boltShape(c), sx: 0.36, turn: s * 0.5);
    }
    ball(c, 0, 0, 0.68, 0.58, col, edge: 0.065);
    ball(c, 0.16, 0.24, 0.52, 0.32, const Color(0xFFFFF0C0), edge: 0.045);
    for (final x in const [0.08, 0.32]) {
      c.drawCircle(Offset(x, 0.1), 0.035, fill(kInk));
    }
    shine(c, -0.34, -0.3, 0.15, 0.06);
    p.eyes(0.08, -0.14, 0.27, 0.2, iris: const Color(0xFF2E9A8A), brow: 0.65);
    p.mouth(0.2, 0.24, 0.42, open: true, tooth: true);
  }, turn: hit * 0.2);
}
