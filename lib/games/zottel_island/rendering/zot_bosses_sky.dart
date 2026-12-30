import 'dart:math';
import 'package:flutter/material.dart';
import '../models/zot_species.dart';
import 'zot_brush.dart';
import 'zot_figures_storm.dart' show boltShape;
import 'zot_pen.dart';

/// Donnerkauz: a huge owl that nobody lets sleep. [high] means it is up in
/// the clouds where nothing reaches it.
void drawOwl(ZotPen p, bool high) {
  final c = p.canvas, hit = p.punch, joy = p.mood == ZotMood.joy;
  const col = Color(0xFF6A5AA8), belly = Color(0xFFE6DCFF);
  if (high) c.translate(0, -0.28 + p.wave(2) * 0.05);
  void wing(double s) => at(c, s * 0.78, -0.35, () {
        for (final (i, len) in const [1.25, 1.15, 1.0, 0.8].indexed) {
          at(c, 0, i * 0.14, () => solid(c, Path()..moveTo(-0.1, -0.14)..cubicTo(len * 0.5, -0.32, len * 0.95, -0.2, len, 0.1)..cubicTo(len * 0.7, 0.2, len * 0.3, 0.2, -0.1, 0.16)..close(), i.isEven ? shade(col, 0.12) : tint(col, 0.1), edge: 0.055), turn: 0.35 + i * 0.28);
        }
        at(c, 0.62, 0.0, () => boltShape(c), sx: 0.2, turn: 0.9);
      }, sx: s, sy: 1, turn: s * (-(high ? 0.75 : 0.0) - hit * 0.9 - (joy ? 0.7 : 0) + p.wave(high ? 6 : 2, s) * 0.07));
  wing(-1);
  wing(1);
  for (final x in const [-0.36, 0.36]) {
    for (final dx in const [-0.15, 0.0, 0.15]) {
      ball(c, x + dx, 0.9, 0.1, 0.13, const Color(0xFFFFB02E), edge: 0.045);
    }
  }
  at(c, 0, 0, () {
    // Ears like lightning
    for (final s in const [-1.0, 1.0]) {
      at(c, s * 0.72, -1.05, () => solid(c, polygon(const [Offset(-0.34, 0.4), Offset(-0.05, -0.1), Offset(-0.22, -0.14), Offset(0.3, -0.72), Offset(0.12, -0.2), Offset(0.3, -0.16), Offset(0.24, 0.42)]), const Color(0xFFFFD84A), edge: 0.06), sx: s, sy: 1);
    }
    solid(c, Path()..moveTo(-0.96, 0.1)..cubicTo(-1.08, -1.4, 1.08, -1.4, 0.96, 0.1)..cubicTo(0.96, 1.12, -0.96, 1.12, -0.96, 0.1)..close(), col, edge: 0.075);
    solid(c, Path()..moveTo(-0.62, 0.3)..quadraticBezierTo(0, -0.1, 0.62, 0.3)..cubicTo(0.6, 1.0, -0.6, 1.0, -0.62, 0.3)..close(), belly, edge: 0.05);
    for (final (x, y) in const [(-0.3, 0.42), (0.0, 0.36), (0.3, 0.42), (-0.16, 0.62), (0.16, 0.62)]) {
      c.drawArc(Rect.fromCenter(center: Offset(x, y), width: 0.24, height: 0.2), 0.2, pi - 0.4, false, line(const Color(0xFF9A88D0), 0.05));
    }
    for (final s in const [-1.0, 1.0]) {
      final o = Offset(s * 0.4, -0.38);
      for (var i = 0; i < 14; i++) {
        final a = i * pi / 7;
        ball(c, o.dx + cos(a) * 0.38, o.dy + sin(a) * 0.38, 0.1, 0.1, tint(col, 0.35), edge: 0);
      }
      c.drawCircle(o, 0.38, fill(belly));
    }
    p.eyes(0, -0.38, 0.4, 0.29, iris: const Color(0xFFFFB81E), brow: 0.8);
    final open = hit * 0.2 + (joy ? 0.14 : 0.02) + p.wave(4).abs() * 0.03;
    solid(c, polygon([const Offset(-0.12, -0.08), const Offset(0.12, -0.08), Offset(0, 0.16 + open)]), const Color(0xFFE08A1E), edge: 0.045);
    solid(c, polygon(const [Offset(-0.18, -0.18), Offset(0.18, -0.18), Offset(0.02, 0.12)]), const Color(0xFFFFC23E), edge: 0.05);
    // A night cap that slipped to the side
    at(c, 0.06, -1.02, () {
      solid(c, Path()..moveTo(-0.44, 0.1)..quadraticBezierTo(-0.2, -0.6, 0.4, -0.46)..quadraticBezierTo(0.86, -0.3, 0.8, 0.1)..quadraticBezierTo(0.62, -0.18, 0.44, 0.1)..close(), const Color(0xFF55B8FF), edge: 0.05);
      bar(c, const Rect.fromLTRB(-0.52, 0.0, 0.52, 0.18), 0.09, Colors.white, edge: 0.045);
      ball(c, 0.8, 0.16, 0.13, 0.13, Colors.white, edge: 0.045);
    }, turn: 0.06 + p.wave(4) * 0.04 + hit * 0.2);
  }, sx: 1 + p.wave(2) * 0.012);
  if (hit > 0) {
    for (final s in const [-1.0, 1.0]) {
      at(c, s * 1.5, -0.7, () => boltShape(c), sx: 0.5 * hit + 0.02, turn: -s * 0.4);
    }
  }
  if (!high) return;
  for (final (x, y, r, k) in const [(-0.95, 0.8, 0.62, 0.0), (0.95, 0.8, 0.62, 2.0), (0.0, 0.92, 0.85, 4.0)]) {
    solid(c, fluff(r, r * 0.5, 9, bump: 0.2).shift(Offset(x + p.wave(2, k) * 0.05, y)), Color.lerp(const Color(0xFFB9C2F0), Colors.white, k / 6)!, edge: 0.055);
  }
}

/// Brockosaurus: loud, big, and very proud of his rocks. [hidden] behind them.
void drawRex(ZotPen p, bool hidden) {
  final c = p.canvas, hit = p.punch, joy = p.mood == ZotMood.joy;
  const col = Color(0xFF7E9A52), stone = Color(0xFF8B8494), belly = Color(0xFFEADFA8);
  // Tail with a club of stone
  solid(c, Path()..moveTo(0.5, 0.3)..cubicTo(1.1, 0.8, 1.5, 0.6, 1.55, -0.1 + p.wave(4) * 0.08)..cubicTo(1.3, 0.2, 1.0, 0.1, 0.6, -0.2)..close(), col, edge: 0.065);
  ball(c, 1.55, -0.2 + p.wave(4) * 0.08, 0.26, 0.24, stone, edge: 0.055);
  for (final (x, y, a) in const [(0.78, -0.46, 0.9), (0.92, -0.05, 1.25), (0.62, -0.86, 0.6)]) {
    at(c, x, y, () => solid(c, polygon(const [Offset(-0.26, 0.16), Offset(0, -0.42), Offset(0.26, 0.16)]), stone, edge: 0.055), turn: a);
  }
  for (final x in const [-0.5, 0.42]) {
    bar(c, Rect.fromLTRB(x - 0.28, 0.35, x + 0.28, 0.98), 0.24, shade(col, 0.1), edge: 0.06);
    for (final dx in const [-0.18, 0.0, 0.18]) {
      ball(c, x + dx - 0.05, 0.93, 0.09, 0.08, const Color(0xFFFFF3D0), edge: 0.035);
    }
  }
  solid(c, Path()..moveTo(-0.82, 0.3)..cubicTo(-0.95, -0.8, 0.95, -0.8, 0.86, 0.3)..cubicTo(0.84, 0.92, -0.8, 0.92, -0.82, 0.3)..close(), col, edge: 0.075);
  solid(c, Path()..moveTo(-0.6, 0.0)..cubicTo(-0.4, -0.3, 0.3, -0.3, 0.42, 0.1)..cubicTo(0.46, 0.8, -0.5, 0.82, -0.6, 0.0)..close(), belly, edge: 0.045);
  for (final y in const [0.18, 0.36, 0.54]) {
    c.drawArc(Rect.fromCenter(center: Offset(-0.08, y), width: 0.8, height: 0.2), 0.3, pi - 0.6, false, line(const Color(0xFFC9B878), 0.05));
  }
  // Arms, much too short
  for (final (x, k) in const [(-0.72, 0.0), (0.3, 1.0)]) {
    at(c, x, 0.02, () {
      bar(c, const Rect.fromLTRB(-0.36, -0.09, 0.06, 0.1), 0.09, col, edge: 0.05);
      ball(c, -0.36, 0, 0.12, 0.11, col, edge: 0.045);
    }, turn: (joy ? 0.9 : 0.1) + p.wave(6, k) * 0.14 + hit * 0.7);
  }
  at(c, -0.16 - hit * 0.2, -0.66, () {
    final open = 0.12 + p.wave(4).abs() * 0.04 + hit * 0.3 + (joy ? 0.12 : 0);
    // Lower jaw, then the mouth, then the head
    solid(c, Path()..moveTo(0.5, 0.2)..lineTo(-0.72, 0.3 + open)..cubicTo(-1.0, 0.5 + open, -0.7, 0.66 + open, -0.3, 0.6 + open)..quadraticBezierTo(0.5, 0.6, 0.62, 0.2)..close(), shade(col, 0.08), edge: 0.06);
    solid(c, polygon([const Offset(0.4, 0.14), const Offset(-0.86, 0.14), Offset(-0.76, 0.34 + open), Offset(0.1, 0.4 + open * 0.6)]), const Color(0xFF7A2440), edge: 0.03);
    ball(c, -0.4, 0.33 + open, 0.32, 0.1, const Color(0xFFFF7F9E), edge: 0);
    for (final x in const [-0.8, -0.6, -0.4, -0.2, 0.0]) {
      c.drawPath(polygon([Offset(x - 0.07, 0.12), Offset(x + 0.09, 0.12), Offset(x, 0.3)]), fill(Colors.white));
    }
    solid(c, Path()..moveTo(0.74, 0.22)..cubicTo(0.96, -0.86, -0.34, -0.98, -0.52, -0.42)..cubicTo(-1.0, -0.44, -1.2, -0.08, -1.0, 0.18)..quadraticBezierTo(-0.2, 0.26, 0.74, 0.22)..close(), col, edge: 0.075);
    for (final (x, y) in const [(-0.94, -0.16), (-0.76, -0.22)]) {
      c.drawOval(Rect.fromCenter(center: Offset(x, y), width: 0.09, height: 0.07), fill(kInk));
    }
    for (final (x, y, r) in const [(0.5, -0.42, 0.1), (0.62, -0.18, 0.08), (0.34, -0.62, 0.08)]) {
      ball(c, x, y, r, r * 0.8, shade(col, 0.22), edge: 0);
    }
    shine(c, -0.1, -0.68, 0.16, 0.06);
    p.eyes(-0.08, -0.24, 0.3, 0.22, iris: const Color(0xFFFF9A1E), brow: 0.8);
    // Crown of rocks
    for (final (x, y, r, a) in const [(-0.28, -0.74, 0.2, 0.2), (0.06, -0.86, 0.27, 0.8), (0.42, -0.74, 0.22, 1.5)]) {
      solid(c, polygon([for (var i = 0; i < 6; i++) Offset(x, y) + Offset.fromDirection(a + i * pi / 3, r * (i.isEven ? 1 : 0.85))]), stone, edge: 0.055);
    }
    at(c, 0.34, -0.62, () => leaf(c, 0, 0, 0.4, 0.5, const Color(0xFF6FC24A), wide: 0.5));
  }, turn: hit * 0.12 + p.wave(2) * 0.02);
  if (!hidden) return;
  for (final (x, y, r) in const [(-1.05, 0.62, 0.42), (0.95, 0.66, 0.38), (-0.36, 0.6, 0.48), (0.34, 0.66, 0.42)]) {
    solid(c, polygon([for (var i = 0; i < 7; i++) Offset(x, y) + Offset.fromDirection(x + i * 2 * pi / 7, r * (i.isEven ? 1 : 0.88))]), shade(stone, (x * 5 % 1).abs() * 0.12), edge: 0.06);
    c.drawPath(Path()..moveTo(x - r * 0.4, y - r * 0.3)..lineTo(x, y - r * 0.1)..lineTo(x + r * 0.1, y + r * 0.4), line(const Color(0xFF5F5868), 0.05));
  }
}

/// Schillerdrache: shines in the color of [e], and [heat] from 0 to 3 tells
/// how near his big blow is.
void drawSkyDragon(ZotPen p, ZotElement e, int heat) {
  final c = p.canvas, hit = p.punch, joy = p.mood == ZotMood.joy, h = heat / 3, beat = p.wave(2) * 0.09 + hit * 0.45 + (joy ? 0.3 : 0);
  final col = Color.lerp(e.color, Colors.white, 0.1)!, dark = shade(col, 0.22);
  const belly = Color(0xFFFFF6DC), gold = Color(0xFFFFCB24);
  if (heat > 0) glow(c, const Offset(0, -0.2), 1.7 + h * 0.3, 1.6 + h * 0.3, tint(e.color, 0.2).withValues(alpha: 0.25 + h * 0.5));
  final shake = heat >= 3 ? sin(p.time * 24) * 0.025 : 0.0;
  c.translate(shake, 0);
  const rainbow = [Color(0xFFFF6B6B), Color(0xFFFFB13E), Color(0xFFFFE25E), Color(0xFF7BD65A), Color(0xFF55B8FF), Color(0xFFB07BFF)];
  for (final s in const [-1.0, 1.0]) {
    at(c, s * 0.34, -0.2, () {
      const tips = [Offset(0.42, -1.12), Offset(0.98, -1.12), Offset(1.4, -0.8), Offset(1.56, -0.3), Offset(1.42, 0.16), Offset(1.0, 0.42), Offset(0.5, 0.42)];
      for (var i = 0; i < 6; i++) {
        c.drawPath(Path()..moveTo(0, 0)..lineTo(tips[i].dx, tips[i].dy)..quadraticBezierTo((tips[i].dx + tips[i + 1].dx) * 0.44, (tips[i].dy + tips[i + 1].dy) * 0.44, tips[i + 1].dx, tips[i + 1].dy)..close(), fill(rainbow[i]));
      }
      for (final t in tips) {
        c.drawLine(Offset.zero, t, line(shade(col, 0.55), 0.06));
        ball(c, t.dx, t.dy, 0.06, 0.06, gold, edge: 0.025);
      }
    }, sx: s, sy: 1, turn: -beat * s);
  }
  solid(c, Path()..moveTo(-0.4, 0.5)..cubicTo(-1.0, 1.0, -1.5, 0.8, -1.5, 0.3 + p.wave(4) * 0.07)..cubicTo(-1.2, 0.56, -0.9, 0.3, -0.5, 0.1)..close(), col, edge: 0.065);
  solid(c, starPath(Offset(-1.5, 0.24 + p.wave(4) * 0.07), 0.24), gold, edge: 0.045);
  for (final s in const [-1.0, 1.0]) {
    ball(c, s * 0.44, 0.76, 0.32, 0.25, dark, edge: 0.06);
    for (final dx in const [-0.16, 0.0, 0.16]) {
      ball(c, s * 0.46 + dx, 0.93, 0.07, 0.07, Colors.white, edge: 0.03);
    }
  }
  solid(c, Path()..moveTo(-0.5, -0.3)..cubicTo(-0.98, 0.4, -0.7, 0.94, 0, 0.94)..cubicTo(0.7, 0.94, 0.98, 0.4, 0.5, -0.3)..close(), col, edge: 0.075);
  solid(c, Path()..moveTo(-0.3, -0.2)..cubicTo(-0.6, 0.4, -0.42, 0.84, 0, 0.84)..cubicTo(0.42, 0.84, 0.6, 0.4, 0.3, -0.2)..close(), belly, edge: 0.045);
  for (final y in const [0.2, 0.62]) {
    c.drawArc(Rect.fromCenter(center: Offset(0, y), width: 0.7, height: 0.18), 0.3, pi - 0.6, false, line(const Color(0xFFE0C890), 0.05));
  }
  // The stone on his chest always shows his element
  glow(c, const Offset(0, 0.36), 0.5 + h * 0.3, 0.5 + h * 0.3, tint(e.color, 0.4));
  elementSign(c, e, const Offset(0, 0.36), 0.25 + h * 0.05);
  for (final s in const [-1.0, 1.0]) {
    at(c, s * 0.56, 0.06, () {
      bar(c, const Rect.fromLTRB(-0.11, -0.05, 0.11, 0.4), 0.11, col, edge: 0.05);
      ball(c, 0, 0.42, 0.15, 0.13, col, edge: 0.05);
    }, turn: -s * (0.35 + hit * 1.2 + (joy ? 1.7 : 0) + p.wave(4, s) * 0.05));
  }
  at(c, 0, -0.62, () {
    for (final s in const [-1.0, 1.0]) {
      at(c, s * 0.42, -0.42, () => solid(c, Path()..moveTo(-0.15, 0.12)..cubicTo(-0.16, -0.36, 0.1, -0.56, 0.4, -0.66)..cubicTo(0.3, -0.36, 0.24, -0.1, 0.17, 0.14)..close(), gold, edge: 0.055), sx: s, sy: 1);
      at(c, s * 0.72, 0.0, () => solid(c, polygon(const [Offset(-0.1, -0.2), Offset(0.42, -0.3), Offset(0.24, -0.04), Offset(0.4, 0.14), Offset(-0.1, 0.2)]), dark, edge: 0.05), sx: s, sy: 1);
    }
    ball(c, 0, 0, 0.78, 0.62, col, edge: 0.075);
    for (final (x, y, r) in const [(0.0, -0.46, 0.09), (-0.16, -0.36, 0.06), (0.16, -0.36, 0.06)]) {
      solid(c, starPath(Offset(x, y), r * 1.6), gold, edge: 0.025);
    }
    ball(c, 0, 0.27, 0.58, 0.34, belly, edge: 0.05);
    for (final x in const [-0.13, 0.13]) {
      c.drawCircle(Offset(x, 0.12), 0.045, fill(kInk));
    }
    p.eyes(0, -0.13, 0.34, 0.23, iris: const Color(0xFFB07BFF), brow: 0.75);
    p.cheeks(0, 0.16, 0.6, 0.13);
    p.mouth(0, 0.27, 0.52 + hit * 0.1, open: true, tooth: true);
  }, turn: p.wave(2) * 0.03);
  if (heat > 0) {
    for (var i = 0; i < heat * 2; i++) {
      final a = p.time * 3 + i * pi / heat;
      elementSign(c, e, Offset(cos(a) * 1.5, -0.3 + sin(a) * 1.05), 0.15);
    }
  }
}
