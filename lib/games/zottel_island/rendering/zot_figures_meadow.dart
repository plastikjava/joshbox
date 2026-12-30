import 'dart:math';
import 'package:flutter/material.dart';
import '../models/zot_species.dart';
import 'zot_brush.dart';
import 'zot_pen.dart';

const _dandelion = Color(0xFFFFCB24);

// --- Löwi: a lion with a dandelion as its mane ------------------------------

void drawLoewi(ZotPen p) {
  const fur = Color(0xFFB4DC62), dark = Color(0xFF6FAF3E);
  final c = p.canvas, sway = p.wave(4) * 0.12;
  // Tail with a small flower
  final tail = Path()..moveTo(-0.42, 0.66)..cubicTo(-0.95, 0.72, -0.98, 0.3, -0.86 + sway * 0.6, 0.02);
  c.drawPath(tail, line(shade(dark, 0.55), 0.19));
  c.drawPath(tail, line(dark, 0.11));
  at(c, -0.86 + sway * 0.6, -0.02, () => _petals(c, 0.24, 11, _dandelion), turn: sway);
  p.leg(-0.38, 0.6, 0.2, shade(fur, 0.14));
  p.leg(0.16, 0.6, 0.2, shade(fur, 0.14));
  ball(c, -0.1, 0.52, 0.46, 0.36, fur);
  p.leg(-0.26, 0.64, 0.21, fur);
  p.leg(0.3, 0.62, 0.21, fur);
  final roar = p.punch * 0.12;
  at(c, 0.14 + roar, -0.2, () {
    for (final (r, n, col, turn) in [(0.86, 20, const Color(0xFFF7A81B), 0.0), (0.74, 18, _dandelion, 0.16), (0.6, 16, const Color(0xFFFFE25E), 0.05)]) {
      at(c, 0, 0, () => _petals(c, r + p.punch * 0.12, n, col), turn: turn + p.wave(2) * 0.03);
    }
    leaf(c, -0.3, -0.36, 0.36, -0.5, dark, wide: 0.5);
    leaf(c, 0.36, -0.36, 0.36, 0.5, dark, wide: 0.5);
    ball(c, 0.03, 0.02, 0.47, 0.43, fur);
    shine(c, -0.16, -0.24, 0.12, 0.06);
    ball(c, 0.1, 0.2, 0.25, 0.17, const Color(0xFFFFF6D2), edge: 0);
    p.eyes(0.08, -0.05, 0.2, 0.14, iris: const Color(0xFF3F8A2E));
    p.cheeks(0.06, 0.14, 0.33, 0.1);
    ball(c, 0.12, 0.12, 0.085, 0.06, const Color(0xFF8A4A2A), edge: 0);
    p.mouth(0.12, 0.22, 0.22, tooth: true);
  }, turn: -roar);
}

void _petals(Canvas c, double r, int n, Color color) {
  for (var i = 0; i < n; i++) {
    c.save();
    c.rotate(i * 2 * pi / n);
    final w = r * 3.6 / n;
    final rect = RRect.fromRectAndRadius(Rect.fromLTRB(r * 0.35, -w / 2, r, w / 2), Radius.circular(w / 2));
    c.drawRRect(rect, fill(color));
    c.drawRRect(rect, line(shade(color, 0.36), 0.022));
    c.restore();
  }
}

/// The mane of a grown dandelion flies away when it roars.
void drawPusteloew(ZotPen p) {
  const fur = Color(0xFF7FC25A), dark = Color(0xFF3F8A45), light = Color(0xFFE3F5B8);
  final c = p.canvas, sway = p.wave(2) * 0.1;
  final tail = Path()..moveTo(-0.6, 0.35)..cubicTo(-1.15, 0.5, -1.25, 0.05, -1.08 + sway, -0.3);
  c.drawPath(tail, line(shade(dark, 0.55), 0.2));
  c.drawPath(tail, line(dark, 0.12));
  at(c, -1.08 + sway, -0.36, () => _seedBall(c, 0.32, 18), turn: sway);
  p.leg(-0.6, 0.35, 0.24, shade(fur, 0.18));
  p.leg(0.1, 0.4, 0.24, shade(fur, 0.18));
  ball(c, -0.22, 0.3, 0.6, 0.4, fur);
  leaf(c, -0.62, 0.05, 0.42, -1.0, dark);
  leaf(c, -0.36, -0.05, 0.42, -0.8, dark);
  p.leg(-0.44, 0.45, 0.27, fur);
  p.leg(0.32, 0.38, 0.28, fur);
  solid(c, fluff(0.34, 0.4, 9).shift(const Offset(0.28, 0.32)), light);
  final roar = p.punch;
  at(c, 0.24 + roar * 0.12, -0.32, () {
    at(c, 0, 0, () {
      glow(c, Offset.zero, 1.25, 1.25, const Color(0xAAFFFFFF));
      c.drawCircle(Offset.zero, 0.9 + roar * 0.2, fill(const Color(0xF2E3EEF8)));
      _seedBall(c, 1.02 + roar * 0.22, 22);
      _seedBall(c, 0.76 + roar * 0.14, 17);
    }, turn: p.wave(2) * 0.04);
    ball(c, -0.34, -0.38, 0.17, 0.17, fur);
    ball(c, 0.38, -0.38, 0.17, 0.17, fur);
    ball(c, 0.03, 0.02, 0.52, 0.48, fur);
    leaf(c, -0.02, -0.34, 0.34, -0.35, dark, wide: 0.4);
    leaf(c, 0.08, -0.34, 0.38, 0.25, dark, wide: 0.4);
    shine(c, -0.22, -0.26, 0.12, 0.05);
    ball(c, 0.12, 0.24, 0.31, 0.2, light, edge: 0);
    p.eyes(0.09, -0.04, 0.22, 0.135, iris: const Color(0xFFE08A1E), brow: 0.55);
    ball(c, 0.15, 0.13, 0.11, 0.075, const Color(0xFF6B3A2A), edge: 0);
    p.mouth(0.15, 0.27, 0.3, tooth: true);
  }, turn: -roar * 0.1);
  // Seeds in the wind
  for (var i = 0; i < 7; i++) {
    final t = (p.time / kZotLoop + i / 7) % 1;
    final far = 1 + roar * 0.8;
    at(c, 0.5 + t * 1.15 * far, -0.9 + sin(i * 2.4) * 0.75 + sin(t * 2 * pi + i) * 0.08, () => _seed(c, 0.24), turn: 1.1 + sin(t * 2 * pi) * 0.2, sx: (sin(t * pi) * 1.2).clamp(0.01, 1));
  }
}

void _seedBall(Canvas c, double r, int n) {
  for (var i = 0; i < n; i++) {
    at(c, 0, 0, () => at(c, 0, -r * 0.62, () => _seed(c, r * 0.38)), turn: i * 2 * pi / n);
  }
}

/// Little white parachute, hanging under the origin.
void _seed(Canvas c, double h) {
  c.drawLine(Offset(0, h * 0.9), Offset.zero, line(const Color(0xFFA9BBAF), h * 0.09));
  c.drawCircle(Offset(0, h * 0.95), h * 0.1, fill(const Color(0xFF8A5A35)));
  for (final a in const [-1.0, -0.5, 0.0, 0.5, 1.0]) {
    final e = Offset(sin(a) * h * 0.72, -cos(a) * h * 0.72);
    c.drawLine(Offset.zero, e, line(const Color(0xFFA9C4DA), h * 0.14));
    c.drawLine(Offset.zero, e, line(Colors.white, h * 0.075));
    c.drawCircle(e, h * 0.12, fill(Colors.white));
  }
}

// --- Erbsi: a cheeky pea; three of them share a pod later -------------------

const _pea = Color(0xFF7FD63F);

void drawErbsi(ZotPen p) {
  final c = p.canvas, hop = p.wave(4).abs() * 0.06 + p.punch * 0.25;
  p.paw(-0.24, 0.9, 0.2, const Color(0xFF4C9A35), toes: false);
  p.paw(0.32, 0.9, 0.2, const Color(0xFF4C9A35), toes: false);
  at(c, 0.03, 0.14 - hop, () {
    for (final s in const [-1.0, 1.0]) {
      final up = s > 0 ? p.punch * 0.6 : 0.0;
      final arm = Path()..moveTo(s * 0.62, 0.16)..quadraticBezierTo(s * 0.92, 0.3, s * 0.96, 0.02 - up + p.wave(4, s) * 0.05);
      c.drawPath(arm, line(shade(_pea, 0.6), 0.19));
      c.drawPath(arm, line(shade(_pea, 0.15), 0.11));
    }
    ball(c, 0, 0, 0.74, 0.72, _pea);
    c.drawArc(const Rect.fromLTRB(-0.62, -0.6, 0.62, 0.62), 0.5, 1.6, false, line(const Color(0x66E9FFB0), 0.07));
    shine(c, -0.36, -0.38, 0.17, 0.09);
    // Little hat: the end of the pod
    for (final (turn, h) in const [(-1.25, 0.36), (1.2, 0.36), (-0.45, 0.34), (0.5, 0.34)]) {
      leaf(c, 0.02, -0.64, h, turn, const Color(0xFF3F9A3A), wide: 0.4);
    }
    final stem = Path()..moveTo(0.02, -0.64)..quadraticBezierTo(0.02, -0.92, 0.22 + p.wave(4) * 0.03, -1.0);
    c.drawPath(stem, line(const Color(0xFF1F5A2C), 0.13));
    c.drawPath(stem, line(const Color(0xFF5CB944), 0.07));
    p.eyes(0.12, -0.1, 0.25, 0.2, iris: const Color(0xFF7B4FC9), brow: 0.35);
    p.cheeks(0.1, 0.18, 0.46);
    p.mouth(0.14, 0.18, 0.36, open: true, tooth: true);
  }, turn: p.punch * 0.25);
}

void drawErbsenbande(ZotPen p) {
  final c = p.canvas;
  const pod = Color(0xFF3FA045);
  for (final (x, l) in [(-0.55, 0.0), (0.0, p.wave(4).abs() * 0.05), (0.55, 0.0)]) {
    p.paw(x, 0.9 - l, 0.2, const Color(0xFF2F7D38), toes: false);
  }
  final hit = p.punch;
  Path half(double y0, double depth) => Path()
    ..moveTo(-1.28, -0.28)
    ..quadraticBezierTo(0, y0, 1.28, -0.28)
    ..cubicTo(1.05, depth, -1.05, depth, -1.28, -0.28)
    ..close();
  // Back of the pod
  solid(c, Path()..moveTo(-1.28, -0.28)..cubicTo(-0.9, -0.85, 0.9, -0.85, 1.28, -0.28)..quadraticBezierTo(0, 0.9, -1.28, -0.28)..close(), shade(pod, 0.35));
  void pea(double x, double y, double r, int who) => at(c, x, y - p.wave(4, who * 2.1).abs() * 0.05 - hit * const [0.15, 0.4, 0.15][who], () {
        ball(c, 0, 0, 1, 1, const [Color(0xFF9BE04A), Color(0xFF77D048), Color(0xFFB4E455)][who], edge: 0.075);
        shine(c, -0.46, -0.56, 0.2, 0.1);
        switch (who) {
          case 0: // the grumpy one with a headband
            c.drawPath(Path()..moveTo(-0.93, -0.38)..quadraticBezierTo(0.05, -0.78, 0.93, -0.38), line(kInk, 0.3));
            c.drawPath(Path()..moveTo(-0.93, -0.38)..quadraticBezierTo(0.05, -0.78, 0.93, -0.38), line(const Color(0xFFF0433F), 0.2));
            p.eyes(0.1, -0.06, 0.32, 0.24, iris: const Color(0xFFB4502A), brow: 0.8);
            p.mouth(0.12, 0.46, 0.4, tooth: true);
          case 1: // the boss of the three
            p.eyes(0.1, -0.12, 0.33, 0.27, iris: const Color(0xFF7B4FC9), brow: 0.4);
            p.cheeks(0.08, 0.24, 0.6, 0.17);
            p.mouth(0.12, 0.26, 0.54, open: true, tooth: true);
            for (final (turn, h) in const [(-0.9, 0.55), (0.0, 0.62), (0.9, 0.55)]) {
              leaf(c, 0, -0.86, h, turn, const Color(0xFF3F9A3A), wide: 0.42);
            }
          default: // the sweet one with a flower
            p.eyes(0.1, -0.05, 0.34, 0.27, iris: const Color(0xFF2E9BD8));
            p.cheeks(0.08, 0.32, 0.58, 0.18);
            p.mouth(0.12, 0.34, 0.34);
            daisy(c, -0.42, -0.78, 0.32, const Color(0xFFFF9FC6));
        }
      }, sx: r);
  pea(-0.8, -0.34, 0.44, 0);
  pea(0.82, -0.34, 0.44, 2);
  pea(0, -0.4, 0.5, 1);
  solid(c, half(0.72, 1.12), pod);
  c.drawPath(Path()..moveTo(-1.18, -0.2)..quadraticBezierTo(0, 0.78, 1.18, -0.2), line(tint(pod, 0.4), 0.06));
  for (final x in const [-0.62, 0.0, 0.62]) {
    c.drawArc(Rect.fromCenter(center: Offset(x, 0.42 - x.abs() * 0.12), width: 0.46, height: 0.4), 0.5, pi - 1, false, line(shade(pod, 0.3), 0.045));
  }
  shine(c, -0.72, 0.3, 0.16, 0.05, 0.65, 0.5);
  leaf(c, -1.24, -0.28, 0.4, -0.9, pod);
  final curl = Path()..moveTo(1.24, -0.28)..cubicTo(1.5, -0.4, 1.5, -0.7, 1.32, -0.68)..cubicTo(1.18, -0.66, 1.24, -0.5, 1.34, -0.54);
  c.drawPath(curl, line(shade(pod, 0.55), 0.1));
  c.drawPath(curl, line(tint(pod, 0.25), 0.05));
}

// --- Moosel: a pug made of moss --------------------------------------------

const _moss = Color(0xFF8FCB48), _mossDark = Color(0xFF5B9A3A), _muzzle = Color(0xFF8A6248);

void _mossTufts(Canvas c, double rx, double ry, int n, int seed) {
  final rng = Random(seed);
  for (var i = 0; i < n; i++) {
    final a = rng.nextDouble() * 2 * pi, k = sqrt(rng.nextDouble()) * 0.85;
    final o = Offset(cos(a) * rx * k, sin(a) * ry * k), s = 0.05 + rng.nextDouble() * 0.04;
    final col = i.isEven ? const Color(0xFFC6EB78) : _mossDark;
    c.drawArc(Rect.fromCenter(center: o, width: s * 2.2, height: s * 1.8), pi, pi, false, line(col, 0.032));
  }
}

void drawMoosel(ZotPen p) {
  final c = p.canvas;
  at(c, -0.62, 0.3, () => solid(c, fluff(0.19, 0.19, 7), _moss), turn: p.wave(8) * 0.3);
  p.leg(-0.4, 0.6, 0.23, _mossDark, pawColor: _muzzle);
  p.leg(0.12, 0.6, 0.23, _mossDark, pawColor: _muzzle);
  at(c, -0.12, 0.44, () {
    solid(c, fluff(0.52, 0.4, 13), _moss);
    _mossTufts(c, 0.5, 0.36, 16, 3);
  });
  p.leg(-0.28, 0.68, 0.24, _moss, pawColor: _muzzle);
  p.leg(0.28, 0.66, 0.24, _moss, pawColor: _muzzle);
  at(c, 0.16 + p.punch * 0.15, -0.16, () {
    solid(c, fluff(0.6, 0.53, 15, bump: 0.12), _moss);
    _mossTufts(c, 0.54, 0.3, 18, 8);
    // Hanging ears made of leaves
    leaf(c, -0.42, -0.36, 0.58, -2.5 + p.wave(4) * 0.05, _mossDark, wide: 0.44);
    leaf(c, 0.52, -0.36, 0.58, 2.5 - p.wave(4) * 0.05, _mossDark, wide: 0.44);
    // Wrinkles of a pug
    for (final y in const [-0.36, -0.27]) {
      c.drawArc(Rect.fromCenter(center: Offset(0.06, y + 0.05), width: 0.34, height: 0.13), pi + 0.3, pi - 0.6, false, line(_mossDark, 0.04));
    }
    ball(c, 0.09, 0.2, 0.34, 0.25, _muzzle, edge: 0.04);
    p.eyes(0.07, -0.05, 0.29, 0.18, iris: const Color(0xFF5A3420));
    ball(c, 0.11, 0.06, 0.13, 0.085, const Color(0xFF2B1A22), edge: 0);
    shine(c, 0.07, 0.03, 0.04, 0.02, -0.2, 0.8);
    p.mouth(0.11, 0.22, 0.3, open: true);
    daisy(c, -0.16, -0.54, 0.17);
    daisy(c, 0.12, -0.6, 0.12, const Color(0xFFFFB3D1));
  }, turn: p.wave(2) * 0.03);
}

void drawMoosbart(ZotPen p) {
  final c = p.canvas;
  at(c, -0.98, 0.0, () => solid(c, fluff(0.26, 0.36, 9), _moss), turn: -0.5 + p.wave(4) * 0.25);
  p.leg(-0.7, 0.4, 0.32, _mossDark, pawColor: _muzzle);
  p.leg(0.1, 0.4, 0.32, _mossDark, pawColor: _muzzle);
  at(c, -0.24, 0.16, () {
    solid(c, fluff(0.86, 0.56, 17), _moss);
    _mossTufts(c, 0.84, 0.5, 34, 5);
  });
  // Long moss that hangs down
  for (var i = 0; i < 9; i++) {
    final x = -0.98 + i * 0.17, l = 0.26 + sin(i * 2.7).abs() * 0.16;
    leaf(c, x, 0.46, l, pi + p.wave(2, i * 0.8) * 0.08, i.isEven ? _moss : _mossDark, wide: 0.36);
  }
  p.leg(-0.5, 0.6, 0.33, _moss, pawColor: _muzzle);
  p.leg(0.42, 0.55, 0.33, _moss, pawColor: _muzzle);
  mushroom(c, -0.72, -0.36, 0.26, const Color(0xFFF0433F), -0.3);
  mushroom(c, -0.42, -0.45, 0.19, const Color(0xFFFFA12E), 0.1);
  at(c, 0.34 + p.punch * 0.18, -0.36, () {
    leaf(c, -0.5, -0.3, 0.74, -2.55 + p.wave(2) * 0.05, _mossDark, wide: 0.42);
    leaf(c, 0.66, -0.3, 0.74, 2.55 - p.wave(2) * 0.05, _mossDark, wide: 0.42);
    solid(c, fluff(0.68, 0.56, 15, bump: 0.13), _moss);
    _mossTufts(c, 0.6, 0.3, 18, 8);
    // Beard in two layers
    for (final (n, y, col, k) in [(8, 0.26, _mossDark, 0.72), (7, 0.2, _moss, 0.58)]) {
      for (var i = 0; i < n; i++) {
        final f = i / (n - 1) * 2 - 1;
        leaf(c, 0.1 + f * 0.5, y + (1 - f.abs()) * 0.1, k * (1 - f.abs() * 0.3), pi - f * 0.4 + p.wave(2, i * 0.7) * 0.05, col, wide: 0.24);
      }
    }
    mushroom(c, 0.34, 0.62, 0.17, const Color(0xFFF0433F), 0.2);
    mushroom(c, -0.16, 0.56, 0.13, const Color(0xFFFFA12E), -0.2);
    ball(c, 0.12, 0.18, 0.38, 0.25, _muzzle, edge: 0.04);
    p.eyes(0.1, -0.08, 0.29, 0.16, iris: const Color(0xFFD98A2B));
    ball(c, 0.15, 0.05, 0.16, 0.1, const Color(0xFF2B1A22), edge: 0);
    shine(c, 0.1, 0.02, 0.05, 0.022, -0.2, 0.8);
    p.mouth(0.15, 0.22, 0.32, open: true, tooth: true);
    // Bushy eyebrows
    at(c, -0.2, -0.34, () => solid(c, fluff(0.22, 0.09, 8, bump: 0.3), const Color(0xFFD8F59A)), turn: 0.2 + p.punch * 0.3);
    at(c, 0.4, -0.34, () => solid(c, fluff(0.22, 0.09, 8, bump: 0.3), const Color(0xFFD8F59A)), turn: -0.2 - p.punch * 0.3);
    daisy(c, 0.02, -0.62, 0.17);
  }, turn: -p.punch * 0.12);
}

// --- Fackli: a beetle with a burning lamp -----------------------------------

void drawFackli(ZotPen p) {
  final c = p.canvas;
  const shell = Color(0xFFE4432F), body = Color(0xFF5A3350);
  final puff = 1 + p.wave(4) * 0.05 + p.punch * 0.35;
  // Glowing end
  glow(c, const Offset(-0.62, 0.42), 0.85 * puff, 0.85 * puff, const Color(0xAAFFC22E));
  flame(c, -0.92, 0.32, 0.52 * puff, p.time, turn: -0.9);
  ball(c, -0.66, 0.42, 0.36, 0.32, const Color(0xFFFFD33A));
  for (final x in const [-0.82, -0.62]) {
    c.drawArc(Rect.fromCenter(center: Offset(x, 0.42), width: 0.16, height: 0.52), -pi / 2, pi, false, line(const Color(0xFFE8892B), 0.045));
  }
  for (final (x, s) in const [(-0.4, 0.0), (-0.05, 1.5), (0.28, 3.0)]) {
    final f = Offset(x + 0.06 + p.wave(4, s) * 0.02, 0.92);
    final leg = Path()..moveTo(x, 0.62)..quadraticBezierTo(x + 0.14, 0.7, f.dx, f.dy);
    c.drawPath(leg, line(kInk, 0.15));
    ball(c, f.dx + 0.05, f.dy, 0.12, 0.08, body);
  }
  // Wing cases open for the attack
  if (p.punch > 0) {
    for (final a in const [0.0, 0.35]) {
      at(c, 0.02, 0.2, () => c.drawOval(const Rect.fromLTRB(-0.95, -0.2, 0, 0.2), fill(const Color(0xAAFFE9B0))), turn: 0.7 * p.punch + a);
    }
  }
  at(c, 0.08, 0.36, () {
    ball(c, -0.24, 0, 0.5, 0.42, shell);
    c.drawPath(Path()..moveTo(-0.7, 0.12)..quadraticBezierTo(-0.24, -0.1, 0.24, 0.04), line(shade(shell, 0.55), 0.04));
    for (final (x, y, r) in const [(-0.42, -0.16, 0.1), (-0.12, -0.24, 0.09), (-0.26, 0.2, 0.09), (0.02, 0.14, 0.07)]) {
      c.drawCircle(Offset(x, y), r, fill(const Color(0xFF6E1F2B)));
    }
    shine(c, -0.36, -0.3, 0.12, 0.05, -0.3, 0.6);
  }, turn: p.punch * 0.2);
  at(c, 0.38, -0.04, () {
    for (final (x, turn) in [(-0.14, -0.35), (0.22, 0.4)]) {
      at(c, x, -0.4, () {
        c.drawPath(Path()..moveTo(0, 0.06)..quadraticBezierTo(0.02, -0.2, 0.12, -0.36), line(kInk, 0.06));
        glow(c, const Offset(0.12, -0.4), 0.22, 0.22, const Color(0xCCFFB52B));
        ball(c, 0.12, -0.4, 0.085, 0.085, const Color(0xFFFFC92E), edge: 0.03);
      }, turn: turn + p.wave(4, x * 9) * 0.07);
    }
    ball(c, 0, 0, 0.48, 0.45, const Color(0xFF8A4F78));
    ball(c, 0.07, 0.09, 0.36, 0.32, const Color(0xFFFFD9B0), edge: 0);
    shine(c, -0.22, -0.27, 0.11, 0.05);
    p.eyes(0.08, 0.0, 0.19, 0.165, iris: const Color(0xFFE0632A));
    p.cheeks(0.08, 0.2, 0.3, 0.1);
    p.mouth(0.1, 0.22, 0.2);
  });
}

void drawFackelfalter(ZotPen p) {
  final c = p.canvas;
  final flap = 0.86 + p.wave(4) * 0.14 - p.punch * 0.25;
  glow(c, const Offset(0, -0.1), 1.6, 1.4, const Color(0x66FF8A2E));
  for (final s in const [-1.0, 1.0]) {
    at(c, 0, 0.02, () {
      Path wing(bool low) => low
          ? (Path()
            ..moveTo(0.05, 0.1)
            ..cubicTo(0.7, 0.02, 1.05, 0.4, 0.86, 0.72)
            ..cubicTo(0.76, 0.96, 0.62, 0.7, 0.52, 0.86)
            ..cubicTo(0.36, 0.98, 0.1, 0.6, 0.05, 0.1)
            ..close())
          : (Path()
            ..moveTo(0.05, 0.1)
            ..cubicTo(0.2, -0.7, 0.9, -1.25, 1.42, -0.98)
            ..cubicTo(1.6, -0.84, 1.36, -0.66, 1.46, -0.46)
            ..cubicTo(1.54, -0.26, 1.2, -0.24, 1.2, -0.04)
            ..cubicTo(1.12, 0.26, 0.5, 0.3, 0.05, 0.1)
            ..close());
      for (final low in const [true, false]) {
        final w = wing(low), b = w.getBounds();
        c.drawPath(
          w,
          Paint()
            ..shader = RadialGradient(
              center: Alignment.centerLeft,
              radius: 1.1,
              colors: const [Color(0xFFFFE27A), Color(0xFFFF9A2B), Color(0xFFD93A2B), Color(0xFF6B1F3A)],
              stops: const [0, 0.38, 0.72, 1],
            ).createShader(b),
        );
        c.drawPath(w, line(const Color(0xFF4A1830), 0.05));
      }
      for (final e in const [Offset(1.0, -0.55), Offset(0.56, 0.5)]) {
        final r = e.dy < 0 ? 0.2 : 0.14;
        ball(c, e.dx, e.dy, r, r, const Color(0xFF5A1C3A), edge: 0);
        ball(c, e.dx, e.dy, r * 0.68, r * 0.68, const Color(0xFFFFD33A), edge: 0);
        c.drawCircle(e, r * 0.32, fill(const Color(0xFF3A1030)));
        c.drawCircle(e + Offset(-r * 0.2, -r * 0.25), r * 0.16, fill(Colors.white));
      }
      for (final (x, y) in const [(0.6, -0.5), (0.85, -0.15), (0.45, 0.02)]) {
        c.drawLine(const Offset(0.12, 0.08), Offset(x, y), line(const Color(0x66802030), 0.035));
      }
    }, sx: s * flap, sy: 1);
  }
  // Furry body with a glowing tail
  flame(c, 0, 1.02, 0.4, p.time, turn: pi);
  for (var i = 3; i >= 0; i--) {
    ball(c, 0, 0.36 + i * 0.16, 0.24 - i * 0.035, 0.14, i.isEven ? const Color(0xFFFFC23A) : const Color(0xFFE8602B), edge: 0.04);
  }
  solid(c, fluff(0.4, 0.27, 13, bump: 0.2).shift(const Offset(0, 0.2)), const Color(0xFFFFF0D0));
  for (final s in const [-1.0, 1.0]) {
    at(c, s * 0.14, -0.5, () {
      final spine = Path()..moveTo(0, 0)..quadraticBezierTo(s * 0.08, -0.36, s * 0.42, -0.52);
      c.drawPath(spine, line(const Color(0xFF6B1F3A), 0.06));
      for (var i = 1; i <= 5; i++) {
        final o = spine.computeMetrics().first.getTangentForOffset(i * 0.12)!.position;
        c.drawLine(o, o + Offset(s * 0.1, 0.08), line(const Color(0xFFFFB52B), 0.045));
        c.drawLine(o, o + Offset(-s * 0.04, -0.12), line(const Color(0xFFFFB52B), 0.045));
      }
    }, turn: p.wave(2, s) * 0.06);
  }
  ball(c, 0, -0.2, 0.44, 0.4, const Color(0xFF9B4A5E));
  ball(c, 0.03, -0.12, 0.34, 0.28, const Color(0xFFFFE0BC), edge: 0);
  shine(c, -0.2, -0.44, 0.1, 0.045);
  p.eyes(0.03, -0.2, 0.18, 0.155, iris: const Color(0xFFE0482A), brow: 0.4);
  p.cheeks(0.03, 0.0, 0.28, 0.09);
  p.mouth(0.04, 0.02, 0.19);
}

// --- Pfützel: a puddle in rubber boots --------------------------------------

const _water = Color(0xFF4DBAF5);

void drawPfuetzel(ZotPen p) {
  final c = p.canvas, wob = p.wave(4) * 0.035, splash = p.punch;
  final puddle = Path()..addOval(const Rect.fromLTRB(-1.0, 0.8, 1.0, 1.12));
  c.drawPath(puddle, fill(const Color(0x9945B4F7)));
  c.drawOval(const Rect.fromLTRB(-0.7, 0.86, 0.5, 1.0), line(const Color(0x99FFFFFF), 0.035));
  p.boot(-0.3, p.wave(4) > 0 ? wob : 0, const Color(0xFFFFCF2E));
  p.boot(0.26, p.wave(4) < 0 ? -wob : 0, const Color(0xFFFFCF2E));
  at(c, 0.02, 0.62, () {
    final body = Path()
      ..moveTo(-0.62, 0)
      ..cubicTo(-0.95, -0.25, -0.72, -0.92, -0.32, -1.06)
      ..cubicTo(-0.12, -1.14, -0.04, -1.3, 0.1 + wob, -1.52)
      ..cubicTo(0.16, -1.24, 0.36, -1.16, 0.52, -0.98)
      ..cubicTo(0.86, -0.66, 0.94, -0.2, 0.62, 0)
      ..cubicTo(0.3, 0.16, -0.34, 0.16, -0.62, 0)
      ..close();
    // Arms made of water
    for (final s in const [-1.0, 1.0]) {
      final up = splash * 0.6;
      final arm = Path()..moveTo(s * 0.66, -0.42)..quadraticBezierTo(s * 1.0, -0.3, s * 1.04, -0.6 - up + p.wave(4, s) * 0.05);
      c.drawPath(arm, line(shade(_water, 0.55), 0.24));
      c.drawPath(arm, line(tint(_water, 0.1), 0.16));
    }
    solid(c, body, _water, edge: 0.06);
    c.save();
    c.clipPath(body);
    c.drawOval(const Rect.fromLTRB(-0.9, -0.36, 0.9, 0.4), fill(const Color(0x552A6FE0)));
    c.drawPath(Path()..moveTo(-0.9, -0.16)..cubicTo(-0.5, -0.36 + wob, -0.2, -0.02, 0.2, -0.2)..cubicTo(0.5, -0.32, 0.7, -0.1 - wob, 0.95, -0.2), line(const Color(0x88D8F6FF), 0.05));
    for (final (x, y, r) in const [(-0.52, -0.02, 0.06), (0.62, -0.42, 0.05), (0.48, 0.0, 0.07), (-0.62, -0.4, 0.045)]) {
      c.drawCircle(Offset(x, y - (p.wave(2, x * 5) + 1) * 0.04), r, line(const Color(0xCCFFFFFF), 0.028));
    }
    c.restore();
    shine(c, -0.46, -0.76, 0.09, 0.2, 0.5, 0.8);
    c.drawCircle(const Offset(-0.58, -0.46), 0.05, fill(const Color(0xCCFFFFFF)));
    p.eyes(0.09, -0.52, 0.25, 0.21, iris: const Color(0xFF2358C8));
    p.cheeks(0.08, -0.24, 0.45);
    p.mouth(0.1, -0.26, 0.32, open: true);
  }, sx: 1 + wob * 0.6 + splash * 0.12, sy: 1 - wob * 0.6 - splash * 0.14);
  for (var i = 0; i < 3; i++) {
    final t = (p.time / kZotLoop * 2 + i / 3) % 1;
    waterDrop(c, 0.1 + (i - 1) * (0.32 + t * 0.32) + splash * t, -0.95 - sin(t * pi) * 0.3 + t * 0.2, 0.055 + splash * 0.05, turn: (i - 1) * t);
  }
}

void drawRegenriese(ZotPen p) {
  final c = p.canvas, wob = p.wave(2) * 0.03;
  const cloud = Color(0xFFD5E6F8), dark = Color(0xFF7FA3D0);
  c.drawOval(const Rect.fromLTRB(-1.15, 0.84, 1.15, 1.12), fill(const Color(0x8845B4F7)));
  // Rain
  for (var i = 0; i < 9; i++) {
    final t = (p.time / kZotLoop * 2 + i * 0.37) % 1, x = -0.95 + i * 0.235;
    c.drawLine(Offset(x, 0.32 + t * 0.55), Offset(x - 0.02, 0.44 + t * 0.55), line(const Color(0xFF45A8F2), 0.055));
  }
  p.boot(-0.42, max(0, p.wave(2)) * 0.05, const Color(0xFFF0483F), 1.3);
  p.boot(0.34, max(0, -p.wave(2)) * 0.05, const Color(0xFFF0483F), 1.3);
  final up = p.punch;
  // Strong arms
  void arm(double s) => at(c, s * 0.95, -0.12, () {
        solid(c, fluff(0.25, 0.4, 9).shift(const Offset(0, 0.24)), s > 0 ? cloud : shade(cloud, 0.12));
        solid(c, fluff(0.27, 0.25, 8).shift(const Offset(0, 0.62)), s > 0 ? tint(cloud, 0.3) : cloud);
      }, turn: s * (-0.35 - up * 1.9 + wob * 2));
  arm(-1);
  at(c, 0, 0.36, () {
    solid(c, fluff(0.98, 0.44, 13, turn: 0.2).shift(const Offset(0, -0.18)), dark);
    solid(c, fluff(0.92, 0.72, 12, bump: 0.2).shift(const Offset(0, -0.62)), cloud);
    solid(c, fluff(0.42, 0.32, 8, bump: 0.22).shift(const Offset(-0.34, -1.24)), tint(cloud, 0.35), edge: 0.05);
    solid(c, fluff(0.46, 0.38, 8, bump: 0.22).shift(const Offset(0.26, -1.3)), tint(cloud, 0.45), edge: 0.05);
    ball(c, 0.02, -0.9, 0.76, 0.52, tint(cloud, 0.5), edge: 0);
    p.eyes(0.1, -0.84, 0.28, 0.19, iris: const Color(0xFF2358C8), brow: 0.2);
    for (final (x, turn) in const [(-0.2, 0.22), (0.42, -0.22)]) {
      at(c, x, -1.15, () => solid(c, fluff(0.24, 0.09, 7, bump: 0.3), dark, edge: 0.045), turn: turn * (1 + up));
    }
    p.cheeks(0.1, -0.55, 0.52, 0.15);
    p.mouth(0.12, -0.56, 0.42, open: true, tooth: true);
    // A rainbow as a belt
    for (final (i, col) in const [Color(0xFFF0483F), Color(0xFFFFB52B), Color(0xFFFFE94A), Color(0xFF58C84A), Color(0xFF3A8BF0)].indexed) {
      c.drawPath(Path()..moveTo(-0.9 + i * 0.012, -0.3 + i * 0.06)..quadraticBezierTo(0, 0.06 + i * 0.06, 0.9 - i * 0.012, -0.3 + i * 0.06), line(col, 0.068));
    }
  }, sx: 1 + wob, sy: 1 - wob);
  arm(1);
}

// --- Rußel: a raccoon that plays with fire -----------------------------------

const _soot = Color(0xFF6D6480), _sootDark = Color(0xFF3C3450), _ash = Color(0xFFE9DFEA);

void _ringTail(ZotPen p, Offset from, double s, int rings) {
  final c = p.canvas;
  final tail = Path()
    ..moveTo(from.dx, from.dy)
    ..cubicTo(from.dx - 0.5 * s, from.dy + 0.2 * s, from.dx - 0.72 * s, from.dy - 0.3 * s, from.dx - (0.5 + p.wave(2) * 0.08) * s, from.dy - 0.86 * s);
  final m = tail.computeMetrics().first;
  c.drawPath(tail, line(shade(_sootDark, 0.4), 0.38 * s + 0.1));
  c.drawPath(tail, line(_soot, 0.38 * s));
  final tip = m.getTangentForOffset(m.length)!;
  for (var i = 0; i < rings; i++) {
    final part = m.extractPath(m.length * (0.24 + i * 0.7 / rings), m.length * (0.24 + (i + 0.42) * 0.7 / rings));
    // Glowing rings
    c.drawPath(part, Paint()
      ..color = Color.lerp(const Color(0xFFE8482B), const Color(0xFFFFC23A), i / (rings - 1))!
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.38 * s);
  }
  flame(c, tip.position.dx, tip.position.dy + 0.1 * s, (0.58 + p.punch * 0.4) * s, p.time, turn: -0.1);
}

void _raccoonFace(ZotPen p, {double brow = 0}) {
  final c = p.canvas;
  for (final (x, turn) in const [(-0.36, -0.35), (0.44, 0.35)]) {
    at(c, x, -0.34, () {
      solid(c, Path()..moveTo(-0.2, 0.1)..quadraticBezierTo(-0.2, -0.32, 0, -0.38)..quadraticBezierTo(0.2, -0.32, 0.2, 0.1)..close(), _sootDark);
      c.drawOval(const Rect.fromLTRB(-0.09, -0.24, 0.09, 0.06), fill(const Color(0xFFFF9A5A)));
    }, turn: turn);
  }
  // Wide head with tufts at the cheeks
  solid(
    c,
    Path()
      ..moveTo(0.04, -0.5)
      ..cubicTo(0.46, -0.52, 0.62, -0.2, 0.62, 0.04)
      ..lineTo(0.8, 0.16)
      ..lineTo(0.6, 0.22)
      ..lineTo(0.64, 0.36)
      ..cubicTo(0.36, 0.52, -0.26, 0.52, -0.52, 0.36)
      ..lineTo(-0.5, 0.22)
      ..lineTo(-0.7, 0.16)
      ..lineTo(-0.54, 0.04)
      ..cubicTo(-0.54, -0.2, -0.38, -0.52, 0.04, -0.5)
      ..close(),
    _soot,
  );
  shine(c, -0.24, -0.34, 0.12, 0.05);
  // Light brows, dark mask
  for (final s in const [-1.0, 1.0]) {
    at(c, 0.06 + s * 0.29, -0.06, () => c.drawOval(const Rect.fromLTRB(-0.25, -0.24, 0.25, 0.22), fill(_ash)), turn: s * 0.3);
    at(c, 0.06 + s * 0.31, 0.03, () => c.drawOval(const Rect.fromLTRB(-0.25, -0.19, 0.25, 0.19), fill(_sootDark)), turn: s * 0.35);
  }
  ball(c, 0.1, 0.25, 0.26, 0.19, _ash, edge: 0);
  p.eyes(0.07, 0.0, 0.25, 0.15, iris: const Color(0xFFF08A1E), brow: brow, lid: p.mood == ZotMood.normal ? kInk : Colors.white);
  glow(c, const Offset(0.12, 0.15), 0.22, 0.18, const Color(0x99FF8A2E));
  ball(c, 0.12, 0.15, 0.1, 0.075, const Color(0xFFFF6A2B), edge: 0.03);
  p.mouth(0.12, 0.28, 0.22, tooth: true);
}

void drawRussel(ZotPen p) {
  final c = p.canvas;
  _ringTail(p, const Offset(-0.34, 0.66), 0.9, 3);
  p.paw(-0.26, 0.88, 0.22, _sootDark);
  p.paw(0.34, 0.88, 0.22, _sootDark);
  ball(c, 0.03, 0.54, 0.42, 0.42, _soot);
  ball(c, 0.09, 0.6, 0.27, 0.3, _ash, edge: 0);
  // Holds a little spark
  final throwing = p.punch;
  final hand = Offset(0.56 + throwing * 0.35, 0.42 - throwing * 0.3);
  final arm = Path()..moveTo(0.3, 0.42)..quadraticBezierTo(0.44, 0.62, hand.dx, hand.dy);
  final arm2 = Path()..moveTo(-0.24, 0.42)..quadraticBezierTo(-0.42, 0.6, -0.26, 0.7);
  for (final a in [arm, arm2]) {
    c.drawPath(a, line(shade(_sootDark, 0.4), 0.23));
    c.drawPath(a, line(_sootDark, 0.15));
  }
  flame(c, hand.dx + 0.02, hand.dy + 0.02, 0.32 + throwing * 0.4, p.time);
  at(c, 0, -0.18, () => _raccoonFace(p), turn: p.wave(2) * 0.03);
}

void drawRauchbaer(ZotPen p) {
  final c = p.canvas, slam = p.punch;
  // Smoke rises from the shoulders
  for (var i = 0; i < 5; i++) {
    final t = (p.time / kZotLoop + i / 5) % 1;
    final r = 0.12 + t * 0.2;
    c.drawCircle(Offset(-0.6 + sin(i * 2.0) * 0.25 - t * 0.2, -0.7 - t * 0.55), r, fill(const Color(0xFF8A829A).withValues(alpha: 0.4 * sin(t * pi))));
  }
  _ringTail(p, const Offset(-0.6, 0.6), 1.15, 4);
  p.leg(-0.42, 0.6, 0.38, _sootDark, foot: 1.2);
  p.leg(0.42, 0.6, 0.38, _sootDark, foot: 1.2);
  solid(c, fluff(0.78, 0.72, 17, bump: 0.08).shift(const Offset(0, 0.14)), _soot);
  ball(c, 0.08, 0.28, 0.48, 0.5, _ash, edge: 0);
  // Embers glow in the belly
  glow(c, const Offset(0.08, 0.3), 0.5, 0.5, Color.fromRGBO(255, 120, 30, 0.45 + p.wave(4) * 0.12 + slam * 0.3));
  flame(c, 0.08, 0.62, 0.7 + slam * 0.15, p.time, halo: false);
  for (final s in const [-1.0, 1.0]) {
    at(c, s * 0.66, -0.2, () {
      final a = Path()..moveTo(0, 0)..quadraticBezierTo(s * 0.32, 0.3, s * 0.2, 0.62);
      c.drawPath(a, line(shade(_sootDark, 0.4), 0.43));
      c.drawPath(a, line(_soot, 0.34));
      ball(c, s * 0.2, 0.66, 0.23, 0.2, _sootDark);
      for (final k in const [-0.1, 0.02, 0.14]) {
        c.drawPath(polygon([Offset(s * 0.2 + k - 0.045, 0.78), Offset(s * 0.2 + k + 0.045, 0.78), Offset(s * 0.2 + k, 0.93)]), fill(const Color(0xFFFFD9A0)));
      }
    }, turn: -s * slam * 2.1 - s * 0.06 + p.wave(2) * 0.03);
  }
  at(c, 0.06 + slam * 0.08, -0.6, () => _raccoonFace(p, brow: 0.6), sx: 1.02, turn: -slam * 0.1);
}
