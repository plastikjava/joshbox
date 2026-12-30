import 'dart:math';
import 'package:flutter/material.dart';
import '../models/zot_species.dart';
import 'zot_brush.dart';
import 'zot_pen.dart';

const _sand = Color(0xFFF2D08A), _blue = Color(0xFF4DB8F0), _deep = Color(0xFF2B7FD0);

void _fin(Canvas c, double x, double y, double l, double w, double turn, Color col) => at(c, x, y, () {
      solid(c, Path()..moveTo(0, -w * 0.4)..quadraticBezierTo(l * 0.7, -w, l, -w * 0.5)..quadraticBezierTo(l * 0.8, 0, l * 0.96, w * 0.55)..quadraticBezierTo(l * 0.6, w * 0.8, 0, w * 0.4)..close(), col, edge: 0.05);
      for (final k in const [-0.35, 0.05, 0.42]) {
        c.drawLine(Offset(l * 0.25, w * k * 0.7), Offset(l * 0.78, w * k), line(shade(col, 0.3), 0.028));
      }
    }, turn: turn);

// --- Blubbi: a puffer fish that swims in its own bubble ---------------------

void drawBlubbi(ZotPen p) {
  final c = p.canvas, puff = 1 + p.punch * 0.22;
  final bob = p.wave(2) * 0.05;
  at(c, 0, 0.02 + bob, () {
    final r = Rect.fromCircle(center: Offset.zero, radius: 0.94);
    c.drawOval(r, fill(const Color(0x55BFEFFF)));
    _fin(c, -0.5, 0.05, 0.4, 0.3, pi + p.wave(8) * 0.25, const Color(0xFFFFB347));
    at(c, 0, 0.04, () {
      for (var i = 0; i < 16; i++) {
        at(c, 0, 0, () => c.drawPath(polygon(const [Offset(0.52, -0.07), Offset(0.72, 0), Offset(0.52, 0.07)]), fill(const Color(0xFFB8651E))), turn: i * pi / 8 + 0.2);
      }
      ball(c, 0, 0, 0.58, 0.54, const Color(0xFFFFC24A));
      ball(c, 0.06, 0.24, 0.42, 0.27, const Color(0xFFFFF6DA), edge: 0);
      for (final (x, y, s) in const [(-0.3, -0.28, 0.08), (-0.08, -0.4, 0.06), (-0.4, -0.04, 0.06)]) {
        ball(c, x, y, s, s, const Color(0xFFE88A2A), edge: 0);
      }
    }, sx: puff);
    _fin(c, -0.02, 0.24, 0.3, 0.2, pi * 0.62 + p.wave(4) * 0.3, const Color(0xFFFF9A3A));
    leaf(c, 0.02, -0.48, 0.28, 0.2, const Color(0xFFFF9A3A), wide: 0.5);
    p.eyes(0.14, -0.1, 0.25, 0.19, iris: const Color(0xFF2E8FD8), brow: 0.15);
    p.cheeks(0.12, 0.14, 0.4);
    p.mouth(0.17, 0.16, 0.24, open: true);
    c.drawOval(r, line(const Color(0xCCFFFFFF), 0.06));
    c.drawArc(r.deflate(0.08), 0.4, 0.9, false, line(const Color(0x99FFE27A), 0.06));
    c.drawArc(r.deflate(0.08), 2.3, 0.8, false, line(const Color(0x99FF9AD5), 0.06));
    shine(c, -0.52, -0.56, 0.2, 0.09, -0.75, 0.95);
  });
  for (var i = 0; i < 3; i++) {
    final t = (p.time / kZotLoop + i / 3) % 1;
    c.drawCircle(Offset(0.72 + sin(t * 6 + i) * 0.08, 0.3 - t * 1.4), 0.07 * sin(t * pi), line(const Color(0xDDFFFFFF), 0.03));
  }
}

/// A small round whale with a fountain.
void drawBlubberwal(ZotPen p) {
  final c = p.canvas, up = p.punch;
  // Fountain
  for (var i = 0; i < 9; i++) {
    final t = (p.time / kZotLoop * 2 + i / 9) % 1, side = (i % 3 - 1) * 1.0;
    waterDrop(c, -0.06 + side * t * (0.5 + up * 0.4), -0.72 - sin(t * pi) * (0.55 + up * 0.5), 0.09 * (1.1 - t * 0.5));
  }
  at(c, -0.86, 0.36, () {
    solid(c, Path()..moveTo(0.3, 0.3)..cubicTo(-0.2, 0.3, -0.3, -0.2, -0.26, -0.52)..lineTo(0.02, -0.5)..cubicTo(0.02, -0.2, 0.3, -0.1, 0.5, -0.1)..close(), _deep);
    leaf(c, -0.12, -0.44, 0.52, -1.0, _blue, wide: 0.4);
    leaf(c, -0.1, -0.44, 0.52, 0.8, _blue, wide: 0.4);
  }, turn: p.wave(4) * 0.12 - up * 0.3);
  at(c, 0.06, 0.18, () {
    final body = Path()..moveTo(-0.98, 0.1)..cubicTo(-0.95, -0.95, 0.9, -1.15, 1.02, -0.1)..cubicTo(1.08, 0.55, 0.6, 0.8, 0, 0.8)..cubicTo(-0.6, 0.8, -1.0, 0.6, -0.98, 0.1)..close();
    solid(c, body, _blue);
    c.save();
    c.clipPath(body);
    ball(c, 0.25, 0.72, 0.95, 0.46, const Color(0xFFF2FBFF), edge: 0);
    for (var i = 0; i < 6; i++) {
      c.drawLine(Offset(-0.45 + i * 0.24, 0.42), Offset(-0.42 + i * 0.24, 0.85), line(const Color(0xFFB9DDF0), 0.035));
    }
    c.restore();
    c.drawPath(body, line(shade(_blue, 0.62), 0.06));
    shine(c, -0.42, -0.5, 0.22, 0.09, -0.6);
    for (final (x, y, r) in const [(-0.62, -0.16, 0.08), (-0.45, 0.04, 0.05), (-0.7, 0.1, 0.05)]) {
      c.drawCircle(Offset(x, y), r, fill(const Color(0x88D8F4FF)));
    }
    bar(c, const Rect.fromLTRB(-0.24, -0.92, 0.0, -0.78), 0.06, _deep, edge: 0.04);
    p.eyes(0.36, -0.12, 0.3, 0.16, iris: const Color(0xFF1F5FB0), brow: 0.2);
    p.cheeks(0.36, 0.14, 0.48, 0.15);
    p.mouth(0.4, 0.14, 0.44, open: true);
  }, turn: -up * 0.12);
  _fin(c, 0.08, 0.66, 0.52, 0.3, 1.9 + p.wave(4) * 0.2 - up, _deep);
}

// --- Eimerich: a crab with a sand bucket --------------------------------------

void _claw(ZotPen p, double x, double y, double s, double side, Color col) {
  final c = p.canvas, open = 0.35 + p.wave(4, side).abs() * 0.15 + p.punch * 0.5;
  at(c, x, y, () {
    for (final k in const [-1.0, 1.0]) {
      at(c, 0, 0, () => solid(c, Path()..moveTo(-0.12, 0.05)..cubicTo(-0.36, -0.2, -0.24, -0.62, 0.06, -0.66)..cubicTo(-0.02, -0.4, 0.04, -0.2, 0.12, 0.05)..close(), col, edge: 0.06), turn: k * open * 0.5, sx: k, sy: 1);
    }
    ball(c, 0, 0.04, 0.2, 0.17, col);
  }, sx: s);
}

void _crabLegs(Canvas c, ZotPen p, double w, double top, Color col) {
  for (final s in const [-1.0, 1.0]) {
    for (var i = 0; i < 3; i++) {
      final x = s * (w * 0.45 + i * w * 0.2), l = Path()..moveTo(x * 0.8, top)..quadraticBezierTo(x + s * 0.24, top - 0.02, x + s * 0.2, 0.95 - p.wave(4, i * 2 + s).abs() * 0.03);
      c.drawPath(l, line(shade(col, 0.6), 0.16));
      c.drawPath(l, line(col, 0.09));
    }
  }
}

const _crab = Color(0xFFFF6F52);

void drawEimerich(ZotPen p) {
  final c = p.canvas, lift = p.punch * 0.35;
  _crabLegs(c, p, 0.8, 0.6, _crab);
  // Bucket on its back
  at(c, -0.1, -0.12, () {
    ball(c, 0, -0.42, 0.42, 0.2, _sand, edge: 0.04);
    solid(c, Path()..moveTo(-0.44, -0.44)..lineTo(0.44, -0.44)..lineTo(0.32, 0.3)..lineTo(-0.32, 0.3)..close(), const Color(0xFF35A7F0));
    bar(c, const Rect.fromLTRB(-0.5, -0.52, 0.5, -0.36), 0.07, const Color(0xFF7FD0FF), edge: 0.045);
    solid(c, starPath(const Offset(0, -0.08), 0.17), const Color(0xFFFFE25E), edge: 0.03);
    ball(c, -0.1, -0.6, 0.2, 0.15, _sand, edge: 0.03);
    c.drawLine(const Offset(0.2, -0.5), const Offset(0.3, -0.86), line(const Color(0xFF9A6A3F), 0.05));
    solid(c, polygon(const [Offset(0.3, -0.88), Offset(0.56, -0.78), Offset(0.28, -0.68)]), const Color(0xFFF0433F), edge: 0.03);
  }, turn: -0.1 + p.wave(4) * 0.03);
  for (final s in const [-1.0, 1.0]) {
    final a = Path()..moveTo(s * 0.55, 0.5)..quadraticBezierTo(s * 0.95, 0.45, s * 0.94, 0.12 - lift);
    c.drawPath(a, line(shade(_crab, 0.6), 0.19));
    c.drawPath(a, line(_crab, 0.12));
    _claw(p, s * 0.95, 0.06 - lift, 0.72, s, _crab);
  }
  ball(c, 0, 0.42, 0.74, 0.46, _crab);
  ball(c, 0, 0.62, 0.5, 0.22, const Color(0xFFFFC9A8), edge: 0);
  shine(c, -0.36, 0.16, 0.15, 0.06);
  p.eyes(0.06, 0.24, 0.24, 0.19, iris: const Color(0xFF3F8A6E), brow: 0.3);
  p.cheeks(0.06, 0.5, 0.42);
  p.mouth(0.08, 0.5, 0.3, open: true, tooth: true);
}

/// Carries a whole sand castle.
void drawBurgkrabbe(ZotPen p) {
  final c = p.canvas, lift = p.punch * 0.45;
  const red = Color(0xFFE4533F);
  _crabLegs(c, p, 1.1, 0.62, red);
  at(c, 0, 0.2, () {
    void tower(double x, double w, double h, Color flag) {
      bar(c, Rect.fromLTRB(x - w, -h, x + w, 0.1), 0.05, _sand, edge: 0.05);
      for (final k in const [-1.0, 0.0, 1.0]) {
        bar(c, Rect.fromLTRB(x + k * w * 0.72 - w * 0.26, -h - 0.16, x + k * w * 0.72 + w * 0.26, -h + 0.05), 0.02, _sand, edge: 0.045);
      }
      bar(c, Rect.fromLTRB(x - 0.07, -h + 0.18, x + 0.07, -h + 0.42), 0.07, const Color(0xFF8A5A35), edge: 0);
      c.drawLine(Offset(x, -h - 0.12), Offset(x, -h - 0.5), line(const Color(0xFF9A6A3F), 0.045));
      final wind = p.wave(4, x * 3) * 0.05;
      solid(c, Path()..moveTo(x, -h - 0.5)..quadraticBezierTo(x + 0.16, -h - 0.5 + wind, x + 0.3, -h - 0.38 + wind)..lineTo(x, -h - 0.26)..close(), flag, edge: 0.03);
    }

    tower(-0.62, 0.22, 0.62, const Color(0xFF35A7F0));
    tower(0.62, 0.22, 0.62, const Color(0xFFFFD23E));
    tower(0, 0.3, 0.92, const Color(0xFFF0433F));
    bar(c, const Rect.fromLTRB(-0.86, -0.3, 0.86, 0.14), 0.08, tint(_sand, 0.15), edge: 0.05);
    final rng = Random(3);
    for (var i = 0; i < 26; i++) {
      c.drawCircle(Offset(rng.nextDouble() * 1.6 - 0.8, rng.nextDouble() * 0.8 - 0.75), 0.018, fill(const Color(0x88B98B52)));
    }
    ball(c, -0.5, -0.08, 0.1, 0.09, const Color(0xFFFFB3D1), edge: 0.03);
    solid(c, starPath(const Offset(0.5, -0.08), 0.13), const Color(0xFFFF9A5A), edge: 0.03);
  }, sy: 1 - p.punch * 0.06, sx: 1);
  for (final s in const [-1.0, 1.0]) {
    final a = Path()..moveTo(s * 0.7, 0.5)..quadraticBezierTo(s * 1.2, 0.5, s * 1.18, 0.0 - lift);
    c.drawPath(a, line(shade(red, 0.6), 0.25));
    c.drawPath(a, line(red, 0.17));
    _claw(p, s * 1.18, -0.06 - lift, 1.05, s, red);
  }
  ball(c, 0, 0.44, 0.96, 0.5, red);
  ball(c, 0, 0.68, 0.64, 0.22, const Color(0xFFFFC9A8), edge: 0);
  shine(c, -0.5, 0.16, 0.18, 0.07);
  p.eyes(0.08, 0.28, 0.27, 0.19, iris: const Color(0xFFE0A02A), brow: 0.6);
  p.mouth(0.1, 0.54, 0.42, open: true, tooth: true);
}

// --- Quietschi: a rubber duck with a wild look ------------------------------

const _duck = Color(0xFFFFD42E), _beak = Color(0xFFFF8A2E);

void _duckBody(ZotPen p) {
  final c = p.canvas;
  solid(c, Path()..moveTo(-0.72, 0.1)..cubicTo(-1.12, 0.0, -1.12, -0.24, -0.94, -0.36)..cubicTo(-0.8, -0.1, -0.5, -0.06, -0.2, 0.0)..cubicTo(0.4, 0.0, 0.8, 0.2, 0.76, 0.5)..cubicTo(0.74, 0.9, 0.3, 1.0, -0.06, 1.0)..cubicTo(-0.6, 1.0, -0.98, 0.7, -0.72, 0.1)..close(), _duck);
  c.drawArc(const Rect.fromLTRB(-0.72, 0.2, 0.66, 0.92), 0.5, 1.9, false, line(const Color(0x66E89A1E), 0.06));
  at(c, -0.3, 0.36, () {
    solid(c, Path()..moveTo(0.3, -0.16)..cubicTo(-0.1, -0.3, -0.5, -0.14, -0.56, 0.1)..cubicTo(-0.36, 0.1, -0.34, 0.2, -0.28, 0.24)..cubicTo(0.0, 0.34, 0.36, 0.2, 0.3, -0.16)..close(), shade(_duck, 0.08));
  }, turn: -p.wave(8).abs() * 0.12 + p.punch * 0.9);
}

void _bill(ZotPen p, double x, double y, double s) {
  final c = p.canvas, open = (p.punch * 0.5 + (p.mood == ZotMood.joy ? 0.25 : 0.08)) * s;
  solid(c, Path()..moveTo(x - 0.26 * s, y + 0.02)..quadraticBezierTo(x + 0.1 * s, y + 0.3 * s + open, x + 0.42 * s, y + 0.06 + open * 0.8)..lineTo(x, y)..close(), shade(_beak, 0.25), edge: 0.05);
  solid(c, Path()..moveTo(x - 0.3 * s, y + 0.04)..cubicTo(x - 0.2 * s, y - 0.2 * s, x + 0.16 * s, y - 0.2 * s, x + 0.3 * s, y - 0.06 * s)..cubicTo(x + 0.46 * s, y - 0.12 * s, x + 0.54 * s, y + 0.02, x + 0.42 * s, y + 0.08 * s)..quadraticBezierTo(x + 0.06, y + 0.14 * s, x - 0.3 * s, y + 0.04)..close(), _beak, edge: 0.05);
}

void drawQuietschi(ZotPen p) {
  final c = p.canvas;
  _duckBody(p);
  at(c, 0.22 + p.punch * 0.16, -0.32, () {
    // Wild tuft
    for (final (a, h) in const [(-0.7, 0.34), (-0.2, 0.46), (0.35, 0.38)]) {
      leaf(c, -0.06, -0.44, h, a + p.wave(4) * 0.06, _duck, wide: 0.3);
    }
    ball(c, 0, 0, 0.56, 0.52, _duck);
    shine(c, -0.24, -0.28, 0.14, 0.06);
    p.eyes(0.1, -0.08, 0.23, 0.2, iris: const Color(0xFFD0402E), brow: 0.8);
    p.cheeks(0.08, 0.18, 0.42);
    _bill(p, 0.18, 0.2, 0.9);
  }, turn: p.wave(4) * 0.05);
}

void drawKaeptn(ZotPen p) {
  final c = p.canvas;
  c.save();
  c.translate(-0.08, -0.16);
  c.scale(1.16);
  _duckBody(p);
  c.restore();
  // Neckerchief
  solid(c, polygon(const [Offset(-0.24, 0.0), Offset(0.72, 0.02), Offset(0.36, 0.46)]), const Color(0xFFF0433F));
  for (final o in const [Offset(0.12, 0.1), Offset(0.42, 0.12), Offset(0.3, 0.26)]) {
    c.drawCircle(o, 0.045, fill(Colors.white));
  }
  at(c, 0.24 + p.punch * 0.18, -0.44, () {
    ball(c, 0, 0, 0.62, 0.56, _duck);
    p.eyes(0.12, -0.02, 0.25, 0.18, iris: const Color(0xFF2E7BD8), brow: 0.65);
    p.cheeks(0.1, 0.24, 0.46);
    _bill(p, 0.2, 0.26, 1);
    // Captain's hat
    at(c, 0.0, -0.4, () {
      solid(c, Path()..moveTo(-0.6, -0.04)..cubicTo(-0.86, -0.4, -0.5, -0.62, 0, -0.62)..cubicTo(0.5, -0.62, 0.86, -0.4, 0.6, -0.04)..close(), Colors.white);
      bar(c, const Rect.fromLTRB(-0.6, -0.14, 0.62, 0.06), 0.06, const Color(0xFF274B8F));
      solid(c, Path()..moveTo(-0.3, 0.06)..quadraticBezierTo(0.3, -0.02, 0.74, 0.08)..quadraticBezierTo(0.4, 0.26, -0.3, 0.06)..close(), const Color(0xFF1D2C52), edge: 0.04);
      // Anchor
      final gold = line(const Color(0xFFFFC62E), 0.055);
      c.drawLine(const Offset(0.02, -0.5), const Offset(0.02, -0.2), gold);
      c.drawLine(const Offset(-0.08, -0.42), const Offset(0.12, -0.42), gold);
      c.drawArc(const Rect.fromLTRB(-0.12, -0.42, 0.16, -0.18), 0.2, pi - 0.4, false, gold);
    }, turn: -0.08 + p.punch * 0.2);
  }, turn: p.wave(2) * 0.04);
}

// --- Ananasel: a donkey with pineapple hair ---------------------------------

const _donkey = Color(0xFFC9B28C), _pine = Color(0xFFF2B53A), _crown = Color(0xFF4FAE4A);

void _pineCrown(ZotPen p, double x, double y, double s) {
  for (final (a, h) in const [(-1.0, 0.44), (1.0, 0.44), (-0.6, 0.58), (0.6, 0.58), (-0.22, 0.7), (0.24, 0.68)]) {
    leaf(p.canvas, x + a * 0.12 * s, y, h * s, a + p.wave(4, a) * 0.05, a.abs() > 0.5 ? shade(_crown, 0.12) : _crown, wide: 0.24);
  }
}

void _pinePattern(Canvas c, Path shape, double step) {
  c.save();
  c.clipPath(shape);
  final r = shape.getBounds();
  for (var d = -r.height; d < r.width + r.height; d += step) {
    c.drawLine(Offset(r.left + d, r.top), Offset(r.left + d - r.height, r.bottom), line(const Color(0xAAB06A1E), 0.035));
    c.drawLine(Offset(r.left + d - r.height, r.top), Offset(r.left + d, r.bottom), line(const Color(0xAAB06A1E), 0.035));
  }
  c.restore();
}

void drawAnanasel(ZotPen p) {
  final c = p.canvas;
  final tail = Path()..moveTo(-0.55, 0.4)..quadraticBezierTo(-0.9, 0.4, -0.92 + p.wave(4) * 0.08, 0.7);
  c.drawPath(tail, line(shade(_donkey, 0.6), 0.13));
  c.drawPath(tail, line(_donkey, 0.07));
  leaf(c, -0.92 + p.wave(4) * 0.08, 0.62, 0.3, pi, _crown);
  p.leg(-0.38, 0.6, 0.2, shade(_donkey, 0.16), pawColor: const Color(0xFF6B4A3A));
  p.leg(0.14, 0.6, 0.2, shade(_donkey, 0.16), pawColor: const Color(0xFF6B4A3A));
  ball(c, -0.12, 0.46, 0.52, 0.36, _donkey);
  p.leg(-0.24, 0.66, 0.21, _donkey, pawColor: const Color(0xFF6B4A3A));
  p.leg(0.3, 0.64, 0.21, _donkey, pawColor: const Color(0xFF6B4A3A));
  at(c, 0.2 + p.punch * 0.18, -0.18, () {
    for (final s in const [-1.0, 1.0]) {
      at(c, s * 0.34, -0.3, () {
        ball(c, 0, -0.3, 0.15, 0.38, _donkey);
        ball(c, 0.01, -0.28, 0.075, 0.27, const Color(0xFFF7C9B8), edge: 0);
      }, turn: s * 0.6 + p.wave(4, s) * 0.08);
    }
    _pineCrown(p, 0.02, -0.52, 0.86);
    final top = fluff(0.34, 0.24, 9, bump: 0.08).shift(const Offset(0.02, -0.42));
    solid(c, top, _pine, edge: 0.05);
    _pinePattern(c, top, 0.17);
    ball(c, 0, 0, 0.5, 0.47, _donkey);
    ball(c, 0.12, 0.26, 0.4, 0.26, const Color(0xFFFFF0D8), edge: 0.04);
    shine(c, -0.24, -0.22, 0.11, 0.05);
    p.eyes(0.08, -0.06, 0.22, 0.16, iris: const Color(0xFF7A4323));
    for (final x in const [0.04, 0.26]) {
      c.drawOval(Rect.fromCenter(center: Offset(x, 0.18), width: 0.05, height: 0.08), fill(const Color(0xFF8A5A4A)));
    }
    p.mouth(0.15, 0.28, 0.32, open: true);
    p.cheeks(0.06, 0.12, 0.38, 0.1);
  }, turn: p.wave(2) * 0.04 + p.punch * 0.14);
}

/// A rhino in pineapple armor.
void drawAnanashorn(ZotPen p) {
  final c = p.canvas;
  const hide = Color(0xFFB59A78);
  p.leg(-0.66, 0.42, 0.32, shade(hide, 0.2), pawColor: const Color(0xFF6B4A3A));
  p.leg(0.16, 0.42, 0.32, shade(hide, 0.2), pawColor: const Color(0xFF6B4A3A));
  leaf(c, -1.0, 0.1, 0.46, -1.9 + p.wave(4) * 0.2, _crown);
  final body = fluff(0.88, 0.62, 13, bump: 0.06).shift(const Offset(-0.24, 0.08));
  ball(c, -0.2, 0.3, 0.8, 0.48, hide);
  solid(c, body, _pine, edge: 0.07);
  _pinePattern(c, body, 0.27);
  for (final (x, a) in const [(-0.8, -0.9), (-0.5, -0.5), (-0.16, -0.15)]) {
    leaf(c, x, -0.36 - (x + 0.9) * 0.12, 0.42, a + p.wave(2, x) * 0.05, _crown);
  }
  ball(c, -0.1, 0.62, 0.6, 0.18, hide, edge: 0);
  p.leg(-0.46, 0.58, 0.34, hide, pawColor: const Color(0xFF6B4A3A));
  p.leg(0.4, 0.56, 0.34, hide, pawColor: const Color(0xFF6B4A3A));
  at(c, 0.46 + p.punch * 0.24, -0.1, () {
    leaf(c, -0.32, -0.36, 0.4, -0.6, _crown, wide: 0.42);
    leaf(c, 0.2, -0.44, 0.4, 0.2, _crown, wide: 0.42);
    solid(c, Path()..moveTo(-0.5, -0.1)..cubicTo(-0.44, -0.62, 0.3, -0.62, 0.42, -0.2)..cubicTo(0.86, -0.1, 0.84, 0.5, 0.4, 0.52)..cubicTo(-0.1, 0.6, -0.54, 0.4, -0.5, -0.1)..close(), hide);
    ball(c, 0.4, 0.24, 0.34, 0.24, const Color(0xFFE8D4B4), edge: 0);
    solid(c, Path()..moveTo(0.36, -0.06)..quadraticBezierTo(0.62, -0.3, 0.72, -0.74)..quadraticBezierTo(0.92, -0.3, 0.72, 0.04)..close(), const Color(0xFFFFE9A8));
    solid(c, polygon(const [Offset(0.12, -0.34), Offset(0.28, -0.7), Offset(0.38, -0.26)]), const Color(0xFFFFE9A8), edge: 0.05);
    p.eyes(0.04, -0.08, 0.24, 0.14, iris: const Color(0xFF3F8A2E), brow: 0.75);
    c.drawOval(const Rect.fromLTRB(0.56, 0.14, 0.64, 0.24), fill(const Color(0xFF6B4A3A)));
    p.mouth(0.36, 0.28, 0.34, open: true, tooth: true);
  }, turn: p.punch * 0.24);
}

// --- Poppel: a nervous corn; it pops later ----------------------------------

const _corn = Color(0xFFFFC22E), _popped = Color(0xFFFFF7E0);

void drawPoppel(ZotPen p) {
  final c = p.canvas, shake = sin(p.time * 24) * 0.018;
  glow(c, const Offset(0, 0.2), 1.05, 1.05, const Color(0x66FF8A2E));
  p.paw(-0.24, 0.9, 0.18, const Color(0xFFE07A1E), toes: false);
  p.paw(0.28, 0.9, 0.18, const Color(0xFFE07A1E), toes: false);
  at(c, shake, 0.12 - p.punch * 0.3, () {
    for (final s in const [-1.0, 1.0]) {
      final a = Path()..moveTo(s * 0.5, 0.2)..quadraticBezierTo(s * 0.82, 0.2, s * 0.76, -0.12 - p.punch * 0.4);
      c.drawPath(a, line(shade(_corn, 0.6), 0.17));
      c.drawPath(a, line(const Color(0xFFF29A2A), 0.1));
    }
    solid(c, Path()..moveTo(0, -0.92)..cubicTo(0.5, -0.8, 0.82, 0.0, 0.62, 0.46)..cubicTo(0.44, 0.78, -0.44, 0.78, -0.62, 0.46)..cubicTo(-0.82, 0.0, -0.5, -0.8, 0, -0.92)..close(), _corn);
    ball(c, 0, 0.5, 0.46, 0.22, const Color(0xFFFFF0B8), edge: 0);
    shine(c, -0.32, -0.38, 0.12, 0.2, 0.4);
    flame(c, 0, -0.82, 0.38 + p.punch * 0.25, p.time);
    p.eyes(0.08, -0.12, 0.25, 0.21, iris: const Color(0xFFC0501E));
    p.cheeks(0.06, 0.18, 0.42);
    p.mouth(0.1, 0.18, 0.28, open: true);
    // Sweat
    final t = (p.time / kZotLoop * 2) % 1;
    waterDrop(c, -0.6 - t * 0.12, -0.5 + t * 0.4, 0.075 * sin(t * pi) + 0.01);
  }, turn: p.punch * 0.3);
}

void drawPopcorno(ZotPen p) {
  final c = p.canvas, pop = p.punch;
  glow(c, const Offset(0, -0.1), 1.45, 1.35, const Color(0x66FF8A2E));
  p.leg(-0.36, 0.5, 0.24, _corn, pawColor: const Color(0xFFE07A1E));
  p.leg(0.36, 0.5, 0.24, _corn, pawColor: const Color(0xFFE07A1E));
  for (var i = 0; i < 6; i++) {
    final t = (p.time / kZotLoop + i / 6) % 1, a = -pi / 2 + (i - 2.5) * 0.42, far = 0.85 + t * (0.6 + pop);
    at(c, cos(a) * far, -0.2 + sin(a) * far + t * t * 0.5, () => _flake(c, 0.13 * sin(t * pi).clamp(0.05, 1)), turn: t * 5 + i);
  }
  void puff(double x, double y, double r, int n) {
    solid(c, fluff(r, r * 0.9, n, bump: 0.26, turn: x).shift(Offset(x, y)), _popped, edge: 0.055);
    c.drawArc(Rect.fromCircle(center: Offset(x, y + r * 0.1), radius: r * 0.5), 0.4, 1.5, false, line(const Color(0xFFF2D9A0), 0.05));
  }

  for (final s in const [-1.0, 1.0]) {
    puff(s * (1.0 + pop * 0.12), 0.02 - pop * 0.35 + p.wave(4, s) * 0.04, 0.26, 6);
  }
  final k = 1 + pop * 0.1;
  for (final (x, y, r) in const [(-0.6, 0.18, 0.42), (0.6, 0.18, 0.42), (-0.5, -0.46, 0.44), (0.5, -0.46, 0.44), (0.0, -0.82, 0.42)]) {
    puff(x * k, y * k, r, 7);
  }
  puff(0, -0.12, 0.74 * k, 10);
  for (final (x, y) in const [(-0.74, -0.14), (0.76, -0.12), (0.3, -0.84), (-0.3, 0.42)]) {
    ball(c, x, y, 0.1, 0.08, _corn, edge: 0.03);
  }
  flame(c, -0.08, -1.06, 0.36 + pop * 0.3, p.time);
  p.eyes(0.08, -0.22, 0.29, 0.2, iris: const Color(0xFFE0632A), brow: 0.5);
  p.cheeks(0.06, 0.08, 0.48, 0.15);
  p.mouth(0.1, 0.08, 0.46, open: true, tooth: true);
}

void _flake(Canvas c, double r) {
  solid(c, fluff(r, r * 0.85, 5, bump: 0.4), _popped, edge: 0.03);
  c.drawCircle(Offset.zero, r * 0.3, fill(const Color(0xFFFFD98A)));
}
