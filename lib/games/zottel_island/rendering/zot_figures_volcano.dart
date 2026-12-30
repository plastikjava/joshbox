import 'dart:math';
import 'package:flutter/material.dart';
import '../models/zot_species.dart';
import 'zot_brush.dart';
import 'zot_pen.dart';

const _coal = Color(0xFF5A4F66), _ember = Color(0xFFFF9A2E);

void _crack(Canvas c, List<Offset> points, double w, double heat) {
  final p = Path()..addPolygon(points, false);
  c.drawPath(p, line(const Color(0xFFFF5A1E), w * 1.7));
  c.drawPath(p, line(Color.lerp(_ember, const Color(0xFFFFF3A8), heat)!, w));
}

// --- Glimmi: a piece of coal with sparks for hair ---------------------------

void drawGlimmi(ZotPen p) {
  final c = p.canvas, heat = 0.4 + p.wave(4) * 0.2 + p.punch * 0.4;
  glow(c, const Offset(0, 0.15), 1.1, 1.05, const Color(0x77FF7A2E));
  p.paw(-0.28, 0.9, 0.19, _coal, toes: false);
  p.paw(0.32, 0.9, 0.19, _coal, toes: false);
  at(c, 0, 0.16 - p.punch * 0.2, () {
    for (final (x, a, h) in const [(-0.34, -0.5, 0.5), (0.34, 0.5, 0.5), (0.0, 0.0, 0.66), (-0.18, -0.22, 0.56), (0.2, 0.24, 0.56)]) {
      flame(c, x, -0.5, h * (1 + p.punch * 0.4), p.time + x, turn: a, halo: false);
    }
    for (final s in const [-1.0, 1.0]) {
      ball(c, s * 0.76, 0.16 - (s > 0 ? p.punch * 0.4 : 0) + p.wave(4, s) * 0.03, 0.17, 0.15, _coal);
    }
    final body = polygon(const [Offset(-0.5, -0.56), Offset(0.1, -0.68), Offset(0.56, -0.44), Offset(0.74, 0.1), Offset(0.52, 0.6), Offset(-0.1, 0.72), Offset(-0.6, 0.52), Offset(-0.74, -0.02)]);
    solid(c, body, _coal, edge: 0.07);
    c.drawPath(polygon(const [Offset(-0.5, -0.56), Offset(0.1, -0.68), Offset(-0.1, -0.36), Offset(-0.56, -0.2)]), fill(const Color(0x44FFFFFF)));
    _crack(c, const [Offset(-0.62, 0.2), Offset(-0.44, 0.3), Offset(-0.46, 0.48)], 0.045, heat);
    _crack(c, const [Offset(0.62, 0.3), Offset(0.48, 0.36), Offset(0.42, 0.54)], 0.045, heat);
    _crack(c, const [Offset(0.3, -0.54), Offset(0.36, -0.38)], 0.04, heat);
    p.eyes(0.06, -0.08, 0.26, 0.2, iris: const Color(0xFFFF8A1E), lid: const Color(0xFFFFD98A));
    p.cheeks(0.06, 0.2, 0.44);
    p.mouth(0.1, 0.2, 0.34, open: true, tooth: true);
  }, turn: p.punch * 0.2);
}

/// A strong fellow of rock with glowing cracks.
void drawGlutbrocken(ZotPen p) {
  final c = p.canvas, heat = 0.45 + p.wave(4) * 0.2 + p.punch * 0.4, hit = p.punch;
  const rock = Color(0xFF6A5A70);
  glow(c, const Offset(0, 0), 1.5, 1.35, const Color(0x77FF6A2E));
  for (final x in const [-0.42, 0.42]) {
    bar(c, Rect.fromLTRB(x - 0.25, 0.4, x + 0.25, 0.98), 0.12, shade(rock, 0.15));
    _crack(c, [Offset(x - 0.08, 0.62), Offset(x + 0.04, 0.74), Offset(x, 0.88)], 0.04, heat);
  }
  void arm(double s) {
    final up = s > 0 ? hit * 1.1 : hit * 0.3;
    at(c, s * 0.84, -0.3, () {
      ball(c, 0, 0, 0.32, 0.3, rock);
      solid(c, polygon([Offset(-0.18, 0.1), Offset(0.2, 0.1), Offset(0.3, 0.72), Offset(-0.24, 0.74)]), rock);
      ball(c, 0.03, 0.8, 0.32, 0.28, shade(rock, 0.1));
      for (final k in const [-0.12, 0.05, 0.2]) {
        c.drawLine(Offset(k, 0.84), Offset(k + 0.02, 1.0), line(shade(rock, 0.55), 0.035));
      }
      _crack(c, const [Offset(-0.02, 0.2), Offset(0.1, 0.36), Offset(0.0, 0.52)], 0.05, heat);
    }, turn: -s * (0.2 + up * 1.4 + p.wave(2) * 0.04));
  }

  arm(-1);
  final body = polygon(const [Offset(-0.7, -0.6), Offset(-0.2, -0.82), Offset(0.34, -0.8), Offset(0.78, -0.52), Offset(0.84, 0.1), Offset(0.56, 0.62), Offset(-0.5, 0.64), Offset(-0.86, 0.08)]);
  solid(c, body, rock, edge: 0.08);
  c.drawPath(polygon(const [Offset(-0.7, -0.6), Offset(-0.2, -0.82), Offset(-0.3, -0.4), Offset(-0.76, -0.2)]), fill(const Color(0x33FFFFFF)));
  _crack(c, const [Offset(-0.7, 0.14), Offset(-0.44, 0.26), Offset(-0.5, 0.46), Offset(-0.3, 0.58)], 0.06, heat);
  _crack(c, const [Offset(0.74, 0.12), Offset(0.52, 0.28), Offset(0.6, 0.44)], 0.06, heat);
  // Fire in the belly
  glow(c, const Offset(0.02, 0.4), 0.4, 0.3, const Color(0xCCFFB52B));
  _crack(c, const [Offset(-0.18, 0.34), Offset(-0.02, 0.44), Offset(0.12, 0.34), Offset(0.24, 0.46)], 0.07, heat);
  at(c, 0.06 + hit * 0.12, -0.66, () {
    for (final (x, a, h) in const [(-0.3, -0.35, 0.46), (0.32, 0.35, 0.46), (0.0, 0.0, 0.62)]) {
      flame(c, x, -0.34, h * (1 + hit * 0.4), p.time + x * 2, turn: a, halo: false);
    }
    solid(c, polygon(const [Offset(-0.5, -0.3), Offset(0, -0.46), Offset(0.5, -0.3), Offset(0.6, 0.18), Offset(0.34, 0.46), Offset(-0.3, 0.46), Offset(-0.58, 0.18)]), tint(rock, 0.1), edge: 0.07);
    bar(c, const Rect.fromLTRB(-0.46, -0.26, 0.54, -0.12), 0.05, shade(rock, 0.2), edge: 0.04);
    p.eyes(0.05, 0.0, 0.24, 0.14, iris: const Color(0xFFFFB02B), brow: 0.8, lid: const Color(0xFFFFD98A));
    p.mouth(0.07, 0.2, 0.4, open: true, tooth: true);
  });
  arm(1);
}

// --- Zündli: an ant with matches for feelers --------------------------------

const _ant = Color(0xFFB8432E);

void _antLegs(ZotPen p, double s, double y) {
  for (final (x, f) in const [(-0.3, -0.52), (-0.02, 0.0), (0.24, 0.5)]) {
    final o = Offset((x + f * 0.55) * s, 0.94 - p.wave(4, x * 9).abs() * 0.03);
    final l = Path()..moveTo(x * s, y)..quadraticBezierTo((x + f * 0.6) * s, y - 0.06, o.dx, o.dy);
    p.canvas.drawPath(l, line(kInk, 0.14));
    p.canvas.drawPath(l, line(const Color(0xFF7A3A3A), 0.07));
    ball(p.canvas, o.dx + 0.03, o.dy, 0.1, 0.07, const Color(0xFF6B2F38), edge: 0.03);
  }
}

void _match(ZotPen p, double x, double y, double h, double turn) => at(p.canvas, x, y, () {
      final c = p.canvas;
      bar(c, Rect.fromLTRB(-0.045, -h, 0.045, 0.04), 0.03, const Color(0xFFF0D29A), edge: 0.035);
      flame(c, 0, -h + 0.02, 0.34 + p.punch * 0.3, p.time + x);
      ball(c, 0, -h, 0.09, 0.1, const Color(0xFFE0302E), edge: 0.03);
    }, turn: turn + p.wave(4, x) * 0.05);

void drawZuendli(ZotPen p) {
  final c = p.canvas;
  _antLegs(p, 1, 0.56);
  ball(c, -0.56, 0.4, 0.42, 0.34, _ant);
  for (final x in const [-0.72, -0.5]) {
    c.drawArc(Rect.fromCenter(center: Offset(x, 0.4), width: 0.18, height: 0.56), -pi / 2, pi, false, line(shade(_ant, 0.35), 0.045));
  }
  shine(c, -0.7, 0.2, 0.12, 0.05);
  ball(c, -0.06, 0.5, 0.26, 0.23, _ant);
  at(c, 0.36 + p.punch * 0.2, 0.0, () {
    _match(p, -0.16, -0.36, 0.42, -0.35);
    _match(p, 0.22, -0.36, 0.42, 0.35);
    ball(c, 0, 0, 0.54, 0.5, _ant);
    ball(c, 0.08, 0.14, 0.38, 0.3, const Color(0xFFFFD0A8), edge: 0);
    shine(c, -0.26, -0.26, 0.12, 0.05);
    p.eyes(0.08, -0.04, 0.22, 0.19, iris: const Color(0xFFE0632A), brow: 0.25);
    p.cheeks(0.08, 0.2, 0.36, 0.11);
    p.mouth(0.12, 0.2, 0.28, open: true, tooth: true);
  }, turn: p.punch * 0.15);
}

/// An ant queen with a burning crown.
void drawFlammeise(ZotPen p) {
  final c = p.canvas;
  const red = Color(0xFFC03A2A);
  _antLegs(p, 1.4, 0.5);
  glow(c, const Offset(-0.82, 0.2), 0.95, 0.85, const Color(0x99FFA02E));
  ball(c, -0.8, 0.22, 0.58, 0.48, red);
  for (final x in const [-1.06, -0.8, -0.54]) {
    c.drawArc(Rect.fromCenter(center: Offset(x, 0.22), width: 0.22, height: 0.8 - (x + 0.8).abs() * 0.7), -pi / 2, pi, false, line(const Color(0xFFFFB52B), 0.07));
  }
  flame(c, -1.3, 0.12, 0.5 + p.punch * 0.4, p.time, turn: -0.9);
  shine(c, -1.0, -0.06, 0.15, 0.06);
  ball(c, -0.12, 0.36, 0.34, 0.32, red);
  for (final s in const [-1.0, 1.0]) {
    final a = Path()..moveTo(0.0, 0.34)..quadraticBezierTo(0.3 + s * 0.12, 0.62, 0.66 + s * 0.1, 0.42 - p.punch * 0.5);
    c.drawPath(a, line(kInk, 0.15));
    c.drawPath(a, line(const Color(0xFF7A3A3A), 0.08));
    ball(c, 0.66 + s * 0.1, 0.4 - p.punch * 0.5, 0.11, 0.1, red, edge: 0.04);
  }
  at(c, 0.32 + p.punch * 0.2, -0.28, () {
    _match(p, -0.3, -0.3, 0.44, -0.75);
    _match(p, 0.36, -0.3, 0.44, 0.75);
    ball(c, 0, 0, 0.64, 0.58, red);
    ball(c, 0.09, 0.17, 0.46, 0.34, const Color(0xFFFFD0A8), edge: 0);
    // Crown
    for (final x in const [-0.26, 0.02, 0.3]) {
      flame(c, x, -0.62, 0.42 + (x == 0.02 ? 0.12 : 0) + p.punch * 0.25, p.time + x * 3, halo: false);
    }
    solid(c, polygon(const [Offset(-0.42, -0.4), Offset(-0.46, -0.78), Offset(-0.2, -0.58), Offset(0.02, -0.86), Offset(0.24, -0.58), Offset(0.5, -0.78), Offset(0.46, -0.4)]), const Color(0xFFFFCB24));
    for (final (x, col) in const [(-0.22, Color(0xFF35A7F0)), (0.02, Color(0xFFF0433F)), (0.26, Color(0xFF58B947))]) {
      ball(c, x, -0.5, 0.06, 0.06, col, edge: 0.025);
    }
    p.eyes(0.1, 0.0, 0.26, 0.18, iris: const Color(0xFFE08A1E), brow: 0.6);
    p.cheeks(0.09, 0.24, 0.42);
    p.mouth(0.13, 0.25, 0.36, open: true, tooth: true);
  }, turn: p.punch * 0.12);
}

// --- Radi: a radish that is always cold -------------------------------------

const _radish = Color(0xFFEF4F86), _green = Color(0xFF5CB944);

void _radishBody(Canvas c, double r) {
  final body = Path()..moveTo(-r * 0.5, -r * 0.92)..cubicTo(-r * 1.25, -r * 0.7, -r * 1.2, r * 0.6, -r * 0.2, r * 0.88)..quadraticBezierTo(0, r * 1.0, r * 0.04, r * 1.24)..quadraticBezierTo(r * 0.12, r * 0.96, r * 0.28, r * 0.86)..cubicTo(r * 1.2, r * 0.6, r * 1.25, -r * 0.7, r * 0.5, -r * 0.92)..quadraticBezierTo(0, -r * 1.06, -r * 0.5, -r * 0.92)..close();
  solid(c, body, _radish);
  c.save();
  c.clipPath(body);
  ball(c, 0, r * 1.0, r * 0.8, r * 0.42, const Color(0xFFFFF2F6), edge: 0);
  c.restore();
  c.drawPath(body, line(shade(_radish, 0.6), 0.06));
  shine(c, -r * 0.5, -r * 0.5, r * 0.2, r * 0.1);
}

void drawRadi(ZotPen p) {
  final c = p.canvas, shiver = sin(p.time * 24) * 0.016;
  p.paw(-0.22, 0.92, 0.16, _green, toes: false);
  p.paw(0.26, 0.92, 0.16, _green, toes: false);
  at(c, shiver, 0.08 - p.punch * 0.15, () {
    for (final (a, h) in const [(-0.85, 0.62), (0.85, 0.62), (-0.3, 0.8), (0.32, 0.78)]) {
      leaf(c, a * 0.1, -0.56, h, a + p.wave(4, a) * 0.05, a.abs() > 0.5 ? shade(_green, 0.1) : _green, wide: 0.4);
    }
    _radishBody(c, 0.68);
    p.eyes(0.08, -0.14, 0.25, 0.2, iris: const Color(0xFF3F8A2E));
    p.cheeks(0.06, 0.12, 0.42);
    p.mouth(0.1, 0.12, 0.26, open: true);
    // Woolly scarf
    final scarf = Path()..moveTo(-0.62, 0.32)..quadraticBezierTo(0, 0.6, 0.64, 0.3);
    c.drawPath(scarf, line(const Color(0xFF1F5E8F), 0.27));
    c.drawPath(scarf, line(const Color(0xFF4DB8F0), 0.2));
    for (final x in const [-0.42, -0.14, 0.14, 0.42]) {
      c.drawLine(Offset(x, 0.36 + (0.4 - x.abs()) * 0.16), Offset(x + 0.03, 0.5 + (0.4 - x.abs()) * 0.16), line(Colors.white, 0.05));
    }
    at(c, 0.36, 0.44, () {
      bar(c, const Rect.fromLTRB(-0.1, 0, 0.1, 0.4), 0.04, const Color(0xFF4DB8F0), edge: 0.045);
      c.drawLine(const Offset(-0.07, 0.24), const Offset(0.07, 0.24), line(Colors.white, 0.05));
    }, turn: -0.3 + p.wave(4) * 0.12 - p.punch);
  }, turn: p.punch * 0.25);
}

/// A dancer in a skirt of leaves.
void drawRadieska(ZotPen p) {
  final c = p.canvas, spin = p.wave(2) * 0.12 + p.punch * 0.5;
  p.leg(-0.2, 0.5, 0.15, tint(_radish, 0.3), pawColor: const Color(0xFFD02E62));
  p.leg(0.22, 0.5, 0.15, tint(_radish, 0.3), pawColor: const Color(0xFFD02E62), lean: 0.12);
  // Arms like a dancer
  for (final s in const [-1.0, 1.0]) {
    final a = Path()..moveTo(s * 0.5, -0.1)..cubicTo(s * 1.0, 0.0, s * 1.16, -0.4, s * (0.86 + p.punch * 0.3), -0.72 + p.wave(4, s) * 0.06);
    c.drawPath(a, line(shade(_green, 0.6), 0.17));
    c.drawPath(a, line(_green, 0.1));
    leaf(c, s * (0.86 + p.punch * 0.3), -0.68 + p.wave(4, s) * 0.06, 0.32, s * 0.4, _green, wide: 0.5);
  }
  at(c, 0, -0.22, () {
    for (final (a, h) in const [(-1.1, 0.6), (1.1, 0.6), (-0.6, 0.78), (0.6, 0.78), (0.0, 0.9)]) {
      leaf(c, a * 0.12, -0.6, h, a + p.wave(4, a) * 0.06, a.abs() > 0.8 ? shade(_green, 0.12) : _green, wide: 0.4);
    }
    _radishBody(c, 0.76);
    daisy(c, 0.4, -0.62, 0.22, const Color(0xFFFFE25E));
    p.eyes(0.08, -0.16, 0.28, 0.2, iris: const Color(0xFF7B4FC9));
    for (final s in const [-1.0, 1.0]) {
      final x = 0.08 + s * 0.28;
      if (p.mood == ZotMood.normal) {
        c.drawLine(Offset(x + s * 0.16, -0.28), Offset(x + s * 0.28, -0.38), line(kInk, 0.045));
      }
    }
    p.cheeks(0.06, 0.14, 0.46, 0.14);
    p.mouth(0.1, 0.13, 0.34, open: true);
  }, turn: spin * 0.4);
  // Skirt
  at(c, 0, 0.26, () {
    for (final (n, l, col) in [(9, 0.62, shade(_green, 0.16)), (8, 0.5, _green)]) {
      for (var i = 0; i < n; i++) {
        final f = i / (n - 1) * 2 - 1;
        leaf(c, f * 0.42, 0, l, pi - f * (0.95 + p.punch * 0.4) + p.wave(4, i * 0.8) * 0.06, col, wide: 0.42);
      }
    }
    bar(c, const Rect.fromLTRB(-0.5, -0.09, 0.5, 0.07), 0.07, const Color(0xFFFFCB24), edge: 0.045);
  }, turn: spin * 0.5);
}

// --- Qualli: a jellyfish from a hot spring ----------------------------------

const _jelly = Color(0xFF8FD8F2);

void _tentacles(ZotPen p, int n, double w, double y, double l, Color a, Color b) {
  for (var i = 0; i < n; i++) {
    final x = -w + i * 2 * w / (n - 1);
    final t = Path()..moveTo(x, y);
    for (var k = 1; k <= 4; k++) {
      t.quadraticBezierTo(x + (k.isOdd ? 0.1 : -0.1) + p.wave(4, i + k * 1.0) * 0.05, y + l * (k - 0.5) / 4, x + p.wave(4, i + k * 1.2) * 0.05 * k * 0.6, y + l * k / 4);
    }
    p.canvas.drawPath(t, line(shade(a, 0.5), 0.13));
    p.canvas.drawPath(t, line(i.isEven ? a : b, 0.075));
  }
}

void drawQualli(ZotPen p) {
  final c = p.canvas, pump = p.wave(4) * 0.04 + p.punch * 0.14;
  _tentacles(p, 6, 0.46, 0.26, 0.62 + p.punch * 0.15, const Color(0xFFFFA8D0), const Color(0xFFB9A0FF));
  at(c, 0, 0.0 - p.punch * 0.2, () {
    final bell = Path()..moveTo(-0.74, 0.3)..cubicTo(-0.92, -0.95, 0.92, -0.95, 0.74, 0.3);
    for (var i = 0; i < 5; i++) {
      final x = 0.74 - i * 0.296;
      bell.quadraticBezierTo(x - 0.148, 0.5, x - 0.296, 0.3);
    }
    bell.close();
    solid(c, bell, _jelly);
    ball(c, 0.02, -0.02, 0.54, 0.44, const Color(0x66FFFFFF), edge: 0);
    shine(c, -0.36, -0.36, 0.18, 0.09);
    for (final (x, y, r) in const [(0.32, -0.42, 0.07), (0.1, -0.52, 0.05), (0.5, -0.22, 0.05)]) {
      c.drawCircle(Offset(x, y), r, fill(const Color(0xAAFFC0E0)));
    }
    p.eyes(0.06, -0.06, 0.26, 0.19, iris: const Color(0xFF7B4FC9));
    p.cheeks(0.05, 0.16, 0.42);
    p.mouth(0.08, 0.14, 0.26, open: true);
  }, sx: 1 + pump, sy: 1 - pump);
  // Steam from the hot water
  for (var i = 0; i < 3; i++) {
    final t = (p.time / kZotLoop + i / 3) % 1;
    c.drawPath(fluff(0.12 + t * 0.1, 0.08 + t * 0.06, 6, bump: 0.3).shift(Offset((i - 1) * 0.36 + sin(t * 5) * 0.06, -0.8 - t * 0.4)), fill(Colors.white.withValues(alpha: 0.6 * sin(t * pi))));
  }
}

/// A singing jellyfish with strings of lights.
void drawQuallala(ZotPen p) {
  final c = p.canvas, pump = p.wave(4) * 0.03 + p.punch * 0.1;
  const violet = Color(0xFFA58AF5);
  glow(c, const Offset(0, -0.2), 1.45, 1.3, const Color(0x88B9A0FF));
  _tentacles(p, 8, 0.72, 0.1, 0.8 + p.punch * 0.12, const Color(0xFFFF9FD0), const Color(0xFF8FD8F2));
  for (final s in const [-1.0, 1.0]) {
    final a = Path()..moveTo(s * 0.6, 0.12)..cubicTo(s * 1.1, 0.3, s * 1.3, -0.1, s * 1.16, -0.4 - p.punch * 0.4 + p.wave(4, s) * 0.05);
    c.drawPath(a, line(shade(violet, 0.5), 0.17));
    c.drawPath(a, line(violet, 0.1));
  }
  at(c, 0, -0.24, () {
    final bell = Path()..moveTo(-1.0, 0.36)..cubicTo(-1.2, -1.08, 1.2, -1.08, 1.0, 0.36);
    for (var i = 0; i < 7; i++) {
      final x = 1.0 - i * 2 / 7;
      bell.quadraticBezierTo(x - 1 / 7, 0.62, x - 2 / 7, 0.36);
    }
    bell.close();
    solid(c, bell, violet);
    ball(c, 0.02, 0.0, 0.7, 0.5, const Color(0x55FFFFFF), edge: 0);
    shine(c, -0.52, -0.42, 0.24, 0.1);
    // Strings of lights
    for (final (y, d) in const [(-0.42, 0.2), (0.2, 0.22)]) {
      final w = y < 0 ? 0.68 : 0.98;
      c.drawPath(Path()..moveTo(-w, y)..quadraticBezierTo(0, y + d * 2, w, y), line(const Color(0xFF5A3FA0), 0.035));
      if (y > 0) continue;
      for (var i = 0; i < 7; i++) {
        final k = i / 6 * 2 - 1, o = Offset(k * w, y + d * (1 - k * k));
        final on = sin(p.time * 4 + i * 1.8) > -0.2, col = const [Color(0xFFFFE25E), Color(0xFFFF8FB8), Color(0xFF8FF0C0)][i % 3];
        if (on) glow(c, o, 0.17, 0.17, col.withValues(alpha: 0.9));
        ball(c, o.dx, o.dy, 0.065, 0.075, on ? col : shade(col, 0.3), edge: 0.022);
      }
    }
    p.eyes(0.06, 0.0, 0.3, 0.2, iris: const Color(0xFF2E8FD8));
    p.cheeks(0.05, 0.22, 0.5, 0.14);
    p.mouth(0.08, 0.2, 0.34 + p.punch * 0.12, open: true);
    final bow = Path()..moveTo(0.42, -0.72)..cubicTo(0.1, -1.02, 0.14, -0.5, 0.42, -0.66)..cubicTo(0.72, -0.44, 0.78, -0.98, 0.42, -0.72)..close();
    solid(c, bow, const Color(0xFFFF6FA8), edge: 0.045);
  }, sx: 1 + pump, sy: 1 - pump);
  // Notes of the song
  for (var i = 0; i < 3; i++) {
    final t = (p.time / kZotLoop + i / 3) % 1, a = sin(t * pi);
    at(c, 0.85 + t * 0.5, -0.85 - t * 0.45 + sin(t * 6 + i) * 0.08, () {
      final ink = fill(const Color(0xFF5A3FA0).withValues(alpha: a));
      c.drawOval(const Rect.fromLTRB(-0.09, 0.05, 0.05, 0.16), ink);
      c.drawLine(const Offset(0.04, 0.1), const Offset(0.04, -0.2), line(const Color(0xFF5A3FA0).withValues(alpha: a), 0.035));
      c.drawLine(const Offset(0.04, -0.2), const Offset(0.16, -0.12), line(const Color(0xFF5A3FA0).withValues(alpha: a), 0.045));
    }, sx: 1 + p.punch * 0.5);
  }
}
