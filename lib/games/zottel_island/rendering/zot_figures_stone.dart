import 'dart:math';
import 'package:flutter/material.dart';
import 'zot_brush.dart';
import 'zot_pen.dart';

/// Cut stone around the origin, radius 1, bright on the upper left.
void cutGem(Canvas c, Color col, {double edge = 0.07}) {
  const o = [Offset(-0.5, -0.78), Offset(0.5, -0.78), Offset(0.96, -0.16), Offset(0.6, 0.58), Offset(0, 0.94), Offset(-0.6, 0.58), Offset(-0.96, -0.16)];
  const i = [Offset(-0.32, -0.42), Offset(0.32, -0.42), Offset(0.56, -0.06), Offset(0.36, 0.36), Offset(0, 0.56), Offset(-0.36, 0.36), Offset(-0.56, -0.06)];
  const light = [0.55, 0.3, 0.05, -0.25, -0.35, 0.1, 0.4];
  for (var k = 0; k < 7; k++) {
    final n = (k + 1) % 7;
    c.drawPath(polygon([o[k], o[n], i[n], i[k]]), fill(light[k] > 0 ? tint(col, light[k]) : shade(col, -light[k])));
  }
  c.drawPath(polygon(i), fill(tint(col, 0.22)));
  c.drawPath(polygon(i), line(const Color(0x66FFFFFF), 0.03));
  c.drawPath(polygon(o), line(shade(col, 0.62), edge));
}

// --- Schnecki: a snail with a crystal house ---------------------------------

const _snail = Color(0xFFE8C08A);

void _crystalHouse(Canvas c, List<(double, double, double)> spikes, List<Color> cols) {
  for (final (i, (x, h, a)) in spikes.indexed) {
    at(c, x, 0, () {
      final col = cols[i % cols.length], w = h * 0.3;
      solid(c, polygon([Offset(-w, 0.2), Offset(-w * 1.2, -h * 0.62), Offset(0, -h), Offset(w * 1.2, -h * 0.62), Offset(w, 0.2)]), col, edge: 0.055);
      c.drawPath(polygon([Offset(-w * 0.8, 0.1), Offset(-w * 0.95, -h * 0.58), Offset(-w * 0.1, -h * 0.88), Offset(-w * 0.15, 0.1)]), fill(const Color(0x77FFFFFF)));
    }, turn: a);
  }
}

void _snailFoot(ZotPen p, double from, double to, double h) {
  final w = p.wave(4) * 0.04;
  solid(p.canvas, Path()..moveTo(from, 1)..quadraticBezierTo(from + 0.3, 1 - h * 1.3, from + 0.7, 1 - h)..lineTo(to - 0.4, 1 - h)..cubicTo(to + w, 1 - h, to + 0.12 + w, 1, to - 0.05, 1)..close(), _snail, edge: 0.06);
}

void _stalks(ZotPen p, double h) {
  for (final s in const [-1.0, 1.0]) {
    final tip = Offset(s * 0.28 + p.wave(2, s) * 0.03, -0.4 - h);
    p.canvas.drawLine(Offset(s * 0.2, -0.3), tip, line(shade(_snail, 0.62), 0.15));
    p.canvas.drawLine(Offset(s * 0.2, -0.3), tip, line(_snail, 0.08));
    ball(p.canvas, tip.dx, tip.dy, 0.1, 0.1, const Color(0xFFB07BFF), edge: 0.035);
  }
}

void drawSchnecki(ZotPen p) {
  final c = p.canvas;
  _snailFoot(p, -1.0, 0.75, 0.24);
  at(c, -0.34, 0.6, () => _crystalHouse(c, const [(-0.32, 0.85, -0.55), (0.34, 0.85, 0.5), (0.0, 1.25, -0.05), (-0.2, 0.6, -0.95)], const [Color(0xFF9B7BFF), Color(0xFF7FC8FF), Color(0xFFC79AFF)]));
  bar(c, const Rect.fromLTRB(-0.86, 0.56, 0.2, 0.78), 0.1, const Color(0xFF8A7AA8), edge: 0.05);
  at(c, 0.42 + p.punch * 0.25, 0.16, () {
    solid(c, Path()..moveTo(-0.3, 0.2)..lineTo(-0.24, 0.74)..lineTo(0.3, 0.74)..lineTo(0.34, 0.2)..close(), _snail, edge: 0.055);
    _stalks(p, 0.36);
    ball(c, 0, 0, 0.52, 0.48, _snail);
    shine(c, -0.26, -0.24, 0.12, 0.05);
    p.eyes(0.06, -0.04, 0.22, 0.19, iris: const Color(0xFF7A4FD0));
    p.cheeks(0.06, 0.18, 0.36, 0.11);
    p.mouth(0.09, 0.18, 0.26, open: true);
  }, turn: p.punch * 0.2);
}

/// The house has grown to a small mountain of crystals.
void drawKristallschneck(ZotPen p) {
  final c = p.canvas, hit = p.punch;
  _snailFoot(p, -1.4, 1.05, 0.3);
  glow(c, const Offset(-0.4, -0.2), 1.3, 1.2, const Color(0x88C8A8FF));
  at(c, -0.42, 0.56, () => _crystalHouse(c, const [(-0.6, 1.0, -0.72), (0.56, 1.0, 0.6), (-0.3, 1.5, -0.3), (0.32, 1.45, 0.24), (0.0, 1.9, -0.02), (-0.5, 0.62, -1.15), (0.1, 0.7, 0.1)], const [Color(0xFF7F6BF0), Color(0xFF6FC0FF), Color(0xFFB98AFF), Color(0xFFFF9AD8)]));
  bar(c, const Rect.fromLTRB(-1.16, 0.48, 0.38, 0.74), 0.12, const Color(0xFF6F6296), edge: 0.06);
  for (final (x, col) in const [(-0.86, Color(0xFFFFD23E)), (-0.4, Color(0xFFFF7AB0)), (0.06, Color(0xFF7BE0C8))]) {
    ball(c, x, 0.61, 0.08, 0.08, col, edge: 0.03);
  }
  at(c, 0.62 + hit * 0.3, -0.02, () {
    solid(c, Path()..moveTo(-0.36, 0.2)..lineTo(-0.3, 0.9)..lineTo(0.38, 0.9)..lineTo(0.42, 0.2)..close(), _snail, edge: 0.06);
    _stalks(p, 0.48);
    ball(c, 0, 0, 0.66, 0.6, _snail, edge: 0.065);
    for (final (x, a) in const [(-0.16, -0.25), (0.1, 0.1)]) {
      at(c, x, -0.52, () => _crystalHouse(c, const [(0, 0.34, 0)], const [Color(0xFF9B7BFF)]), turn: a);
    }
    p.eyes(0.08, -0.06, 0.27, 0.21, iris: const Color(0xFF7A4FD0), brow: 0.6);
    p.cheeks(0.08, 0.2, 0.44);
    p.mouth(0.12, 0.2, 0.36, open: true, tooth: true);
  }, turn: hit * 0.2);
}

// --- Buddli: a mole with a helmet -------------------------------------------

const _mole = Color(0xFF7A6078), _pink = Color(0xFFFFA8B8);

void _claw(ZotPen p, double x, double y, double r, double s) => at(p.canvas, x, y, () {
      for (final a in const [-0.5, 0.0, 0.5]) {
        at(p.canvas, 0, 0, () => solid(p.canvas, Path()..moveTo(-0.24, -0.5)..quadraticBezierTo(0, -1.7, 0.24, -0.5)..close(), const Color(0xFFFFF3D8), edge: 0.12), turn: a);
      }
      ball(p.canvas, 0, 0, 0.8, 0.72, _pink, edge: 0.16);
    }, sx: r * s, sy: r);

void _helmet(ZotPen p, double r) {
  final c = p.canvas;
  solid(c, Path()..moveTo(-r, 0)..cubicTo(-r * 0.98, -r * 1.15, r * 0.98, -r * 1.15, r, 0)..close(), const Color(0xFFFFC62E), edge: 0.06);
  bar(c, Rect.fromLTRB(-r * 1.14, -0.07, r * 1.2, 0.07), 0.06, const Color(0xFFFFD65E), edge: 0.05);
  glow(c, Offset(r * 0.2, -r * 0.42), r * (0.7 + p.punch * 0.8), r * (0.7 + p.punch * 0.8), const Color(0xBBFFF6B0));
  ball(c, r * 0.2, -r * 0.42, r * 0.27, r * 0.27, const Color(0xFFFFF9D8), edge: 0.06);
  shine(c, -r * 0.5, -r * 0.5, r * 0.2, r * 0.08);
}

void drawBuddli(ZotPen p) {
  final c = p.canvas;
  p.paw(-0.3, 0.9, 0.18, _pink);
  p.paw(0.32, 0.9, 0.18, _pink);
  _claw(p, -0.74, 0.32 + p.wave(4) * 0.03, 0.2, -1);
  solid(c, Path()..moveTo(-0.6, 0.3)..cubicTo(-0.86, -1.1, 0.86, -1.1, 0.68, 0.3)..cubicTo(0.66, 1.05, -0.62, 1.05, -0.6, 0.3)..close(), _mole, edge: 0.065);
  ball(c, 0.06, 0.52, 0.42, 0.34, tint(_mole, 0.45), edge: 0);
  p.eyes(0.08, -0.12, 0.26, 0.19, iris: const Color(0xFF5A8AD0));
  ball(c, 0.12, 0.12, 0.19, 0.15, _pink, edge: 0.045);
  shine(c, 0.06, 0.07, 0.05, 0.03);
  p.cheeks(0.08, 0.16, 0.46);
  p.mouth(0.12, 0.3, 0.3, open: true, tooth: true);
  at(c, 0.03, -0.42, () => _helmet(p, 0.62), turn: -0.06);
  _claw(p, 0.78 + p.punch * 0.35, 0.34 - p.punch * 0.45, 0.22, 1);
}

/// Bolts and stones are nothing against his drill.
void drawBohrwurf(ZotPen p) {
  final c = p.canvas, hit = p.punch;
  p.leg(-0.4, 0.55, 0.32, _mole, pawColor: _pink);
  p.leg(0.38, 0.55, 0.32, _mole, pawColor: _pink);
  _claw(p, -1.06, 0.3 + p.wave(2) * 0.04, 0.3, -1);
  solid(c, Path()..moveTo(-0.86, 0.2)..cubicTo(-1.0, -1.25, 1.0, -1.25, 0.9, 0.2)..cubicTo(0.92, 1.0, -0.88, 1.0, -0.86, 0.2)..close(), _mole, edge: 0.07);
  ball(c, 0.06, 0.42, 0.56, 0.4, tint(_mole, 0.42), edge: 0);
  // Belt with tools
  bar(c, const Rect.fromLTRB(-0.86, 0.44, 0.9, 0.6), 0.06, const Color(0xFF8A5530), edge: 0.05);
  bar(c, const Rect.fromLTRB(-0.1, 0.4, 0.2, 0.64), 0.05, const Color(0xFFFFCB24), edge: 0.045);
  p.eyes(0.08, -0.36, 0.31, 0.21, iris: const Color(0xFF5A8AD0), brow: 0.7);
  ball(c, 0.12, -0.1, 0.22, 0.17, _pink, edge: 0.05);
  p.cheeks(0.08, -0.06, 0.58);
  p.mouth(0.14, 0.08, 0.4, open: true, tooth: true);
  at(c, 0.02, -0.66, () => _helmet(p, 0.78), turn: -0.05);
  // The drill on his right hand
  at(c, 0.98 + hit * 0.3, 0.24 - hit * 0.12, () {
    bar(c, const Rect.fromLTRB(-0.24, -0.24, 0.14, 0.24), 0.08, const Color(0xFFE0483F), edge: 0.055);
    solid(c, polygon(const [Offset(0.12, -0.32), Offset(0.92, 0), Offset(0.12, 0.32)]), const Color(0xFFB9C4DA), edge: 0.055);
    for (var i = 0; i < 4; i++) {
      final x = 0.16 + ((i / 4 + p.time * (hit > 0 ? 6 : 1)) % 1) * 0.66, h = 0.32 * (1 - (x - 0.12) / 0.8);
      c.drawLine(Offset(x, -h), Offset(x + 0.08, h * 0.9), line(const Color(0xFF6C7896), 0.05));
    }
  }, turn: -0.25 - hit * 0.1);
}

// --- Böckli: a goat that loves stones ---------------------------------------

const _fur = Color(0xFFCDBFB4), _rock = Color(0xFF8B8494);

void _horn(Canvas c, double x, double y, double r, double s, int rings) => at(c, x, y, () {
      final h = Path()..moveTo(-0.24, 0.1)..cubicTo(-0.3, -0.9, -0.95, -1.25, -1.35, -0.7)..cubicTo(-0.95, -0.92, -0.2, -0.6, 0.24, 0.1)..close();
      solid(c, h, tint(_rock, 0.25), edge: 0.07);
      c.save();
      c.clipPath(h);
      for (var i = 0; i < rings; i++) {
        final a = i / rings;
        c.drawLine(Offset(-0.5 - a * 0.7, -0.2 - sin(a * 2.2) * 0.8), Offset(0.3 - a * 1.1, -0.1 - sin(a * 2.2) * 0.35), line(shade(_rock, 0.25), 0.035));
      }
      c.restore();
    }, sx: r * s, sy: r);

void _goatEar(Canvas c, double x, double y, double s, double r) => at(c, x, y, () {
      solid(c, Path()..moveTo(0, -0.2)..quadraticBezierTo(0.9, -0.5, 1.1, 0.1)..quadraticBezierTo(0.5, 0.4, 0, 0.24)..close(), _fur, edge: 0.13);
      c.drawPath(Path()..moveTo(0.2, 0)..quadraticBezierTo(0.7, -0.16, 0.86, 0.06), line(_pink, 0.17));
    }, sx: r * s, sy: r);

void drawBoeckli(ZotPen p) {
  final c = p.canvas;
  for (final (x, f) in const [(-0.62, 0.0), (0.1, 0.0)]) {
    p.leg(x, 0.5, 0.17, shade(_fur, 0.14), pawColor: _rock, lean: f);
  }
  solid(c, fluff(0.56, 0.36, 10, bump: 0.12).shift(const Offset(-0.3, 0.42)), _fur, edge: 0.06);
  solid(c, fluff(0.16, 0.13, 6, bump: 0.25).shift(Offset(-0.9, 0.22 + p.wave(8) * 0.04)), Colors.white, edge: 0.045);
  p.leg(-0.44, 0.56, 0.18, _fur, pawColor: _rock);
  p.leg(0.24, 0.56, 0.18, _fur, pawColor: _rock);
  at(c, 0.36 + p.punch * 0.35, -0.12 + p.punch * 0.2, () {
    _goatEar(c, -0.42, 0.0, -1, 0.36);
    _goatEar(c, 0.46, 0.0, 1, 0.36);
    _horn(c, -0.16, -0.42, 0.42, 1, 3);
    _horn(c, 0.26, -0.42, 0.42, 1, 3);
    ball(c, 0.02, 0, 0.52, 0.5, _fur);
    ball(c, 0.1, 0.22, 0.34, 0.25, Colors.white, edge: 0.035);
    solid(c, fluff(0.16, 0.12, 6, bump: 0.3).shift(const Offset(0.04, -0.46)), Colors.white, edge: 0.04);
    p.eyes(0.08, -0.08, 0.23, 0.19, iris: const Color(0xFF4A8A5A));
    ball(c, 0.14, 0.12, 0.08, 0.055, const Color(0xFF5A4A5A), edge: 0);
    p.cheeks(0.08, 0.12, 0.4, 0.1);
    p.mouth(0.14, 0.2, 0.24, open: true);
    solid(c, Path()..moveTo(-0.04, 0.46)..quadraticBezierTo(0.1, 0.84, 0.24, 0.46)..close(), Colors.white, edge: 0.04);
  }, turn: p.punch * 0.45);
}

/// Now the horns are really made of stone.
void drawSteinbock(ZotPen p) {
  final c = p.canvas, hit = p.punch;
  const fur = Color(0xFFA8988E);
  p.leg(-0.9, 0.4, 0.25, shade(fur, 0.16), pawColor: _rock);
  p.leg(0.12, 0.4, 0.25, shade(fur, 0.16), pawColor: _rock);
  solid(c, fluff(0.86, 0.52, 11, bump: 0.12).shift(const Offset(-0.4, 0.24)), fur, edge: 0.07);
  for (final (x, y, r) in const [(-0.95, -0.12, 0.2), (-0.62, -0.28, 0.25), (-0.24, -0.26, 0.22)]) {
    solid(c, polygon([for (var i = 0; i < 6; i++) Offset(x, y) + Offset.fromDirection(i * pi / 3 + x, r * (i.isEven ? 1 : 0.85))]), _rock, edge: 0.05);
  }
  solid(c, fluff(0.2, 0.17, 6, bump: 0.25).shift(Offset(-1.3, 0.02 + p.wave(8) * 0.04)), Colors.white, edge: 0.045);
  p.leg(-0.62, 0.5, 0.27, fur, pawColor: _rock);
  p.leg(0.34, 0.5, 0.27, fur, pawColor: _rock);
  solid(c, fluff(0.4, 0.44, 9, bump: 0.2).shift(const Offset(0.32, 0.26)), Colors.white, edge: 0.05);
  at(c, 0.48 + hit * 0.4, -0.42 + hit * 0.3, () {
    _goatEar(c, -0.54, 0.06, -1, 0.42);
    _goatEar(c, 0.58, 0.06, 1, 0.42);
    _horn(c, -0.22, -0.5, 0.86, 1, 6);
    _horn(c, 0.32, -0.5, 0.86, 1, 6);
    ball(c, 0.02, 0, 0.66, 0.62, fur, edge: 0.065);
    ball(c, 0.12, 0.28, 0.44, 0.32, Colors.white, edge: 0.045);
    p.eyes(0.1, -0.1, 0.29, 0.21, iris: const Color(0xFF4A8A5A), brow: 0.75);
    ball(c, 0.18, 0.14, 0.1, 0.07, const Color(0xFF5A4A5A), edge: 0);
    p.cheeks(0.1, 0.14, 0.52);
    p.mouth(0.18, 0.24, 0.34, open: true, tooth: true);
    solid(c, Path()..moveTo(-0.06, 0.58)..quadraticBezierTo(0.14, 1.12, 0.32, 0.56)..close(), Colors.white, edge: 0.045);
  }, turn: hit * 0.5);
}

// --- Schlüpfi: a dinosaur that will not give back its egg -------------------

void _shell(Canvas c, double w, double h, {bool up = true}) {
  final p = Path()..moveTo(-w, 0);
  for (var i = 0; i < 6; i++) {
    p.lineTo(-w + w * 2 * (i + 0.5) / 6, up ? 0.14 : -0.14);
    p.lineTo(-w + w * 2 * (i + 1) / 6, 0);
  }
  up ? p.cubicTo(w * 0.95, -h * 1.3, -w * 0.95, -h * 1.3, -w, 0) : p.cubicTo(w * 1.05, h * 1.3, -w * 1.05, h * 1.3, -w, 0);
  solid(c, p..close(), const Color(0xFFFFF4DC), edge: 0.06);
  for (final (x, y, r) in up ? const [(-0.4, -0.5, 0.13), (0.3, -0.66, 0.1), (0.5, -0.3, 0.08)] : const [(-0.45, 0.4, 0.13), (0.1, 0.62, 0.1), (0.55, 0.36, 0.12)]) {
    c.drawOval(Rect.fromCenter(center: Offset(x * w, y * h), width: r * 2, height: r * 1.7), fill(const Color(0xFFD9A878)));
  }
}

void drawSchluepfi(ZotPen p) {
  final c = p.canvas;
  const col = Color(0xFFB89A5E);
  solid(c, Path()..moveTo(-0.3, 0.5)..cubicTo(-0.8, 0.8, -1.05, 0.6, -1.12, 0.22 + p.wave(4) * 0.06)..cubicTo(-0.8, 0.44, -0.6, 0.2, -0.2, 0.2)..close(), col, edge: 0.055);
  p.paw(-0.26, 0.9, 0.2, col);
  p.paw(0.32, 0.9, 0.2, col);
  ball(c, 0, 0.42, 0.5, 0.42, col);
  at(c, 0, 0.44, () => _shell(c, 0.56, 0.42, up: false));
  at(c, 0.1 + p.punch * 0.3, -0.2 - p.punch * 0.05, () {
    ball(c, 0, 0, 0.62, 0.56, col);
    ball(c, 0.16, 0.18, 0.46, 0.3, tint(col, 0.4), edge: 0.035);
    for (final x in const [0.14, 0.34]) {
      c.drawCircle(Offset(x, 0.06), 0.03, fill(kInk));
    }
    p.eyes(0.08, -0.1, 0.25, 0.2, iris: const Color(0xFF3F9E45));
    p.cheeks(0.08, 0.16, 0.44);
    p.mouth(0.2, 0.17, 0.32, open: true, tooth: true);
    at(c, -0.02, -0.32, () => _shell(c, 0.56, 0.56), turn: -0.12 + p.wave(2) * 0.03);
  }, turn: p.punch * 0.22);
  for (final s in const [-1.0, 1.0]) {
    ball(c, s * 0.5 + p.punch * 0.2, 0.36 - (s > 0 ? p.punch * 0.2 : 0), 0.13, 0.11, col, edge: 0.045);
  }
}

/// Three horns, a big shield, heavy feet.
void drawStampfosaurus(ZotPen p) {
  final c = p.canvas, hit = p.punch;
  const col = Color(0xFFA58A5A), bone = Color(0xFFFFF0D0);
  solid(c, Path()..moveTo(-0.9, 0.36)..cubicTo(-1.5, 0.62, -1.72, 0.3, -1.76, -0.1 + p.wave(4) * 0.07)..cubicTo(-1.4, 0.16, -1.2, -0.1, -0.7, -0.12)..close(), col, edge: 0.06);
  p.leg(-0.82, 0.36, 0.34, shade(col, 0.16), pawColor: shade(col, 0.24));
  p.leg(0.24, 0.36, 0.34, shade(col, 0.16), pawColor: shade(col, 0.24));
  for (final (x, y, a) in const [(-1.0, -0.12, -0.5), (-0.66, -0.3, -0.2), (-0.28, -0.36, 0.0)]) {
    at(c, x, y, () => solid(c, polygon(const [Offset(-0.2, 0.12), Offset(0, -0.32), Offset(0.2, 0.12)]), const Color(0xFF8B8494), edge: 0.05), turn: a);
  }
  ball(c, -0.36, 0.22, 0.88, 0.58, col, edge: 0.07);
  for (final (x, y, r) in const [(-0.8, 0.02, 0.12), (-0.5, 0.2, 0.09), (-0.9, 0.32, 0.08)]) {
    ball(c, x, y, r, r * 0.85, shade(col, 0.22), edge: 0);
  }
  p.leg(-0.52, 0.44, 0.36, col, pawColor: shade(col, 0.1));
  p.leg(0.46, 0.44, 0.36, col, pawColor: shade(col, 0.1));
  at(c, 0.5 + hit * 0.4, -0.3 + hit * 0.18, () {
    // Shield of bone behind the head
    at(c, -0.12, -0.16, () {
      for (var i = 0; i < 9; i++) {
        final a = -pi * 1.12 + i * pi * 1.14 / 8;
        ball(c, cos(a) * 0.95, sin(a) * 0.86, 0.13, 0.13, bone, edge: 0.045);
      }
      ball(c, 0, 0, 0.95, 0.86, const Color(0xFFE08A4A), edge: 0.065);
      ball(c, 0, 0.04, 0.72, 0.64, const Color(0xFFFFB56B), edge: 0);
    });
    for (final x in const [-0.22, 0.4]) {
      at(c, x, -0.42, () => solid(c, Path()..moveTo(-0.13, 0.1)..quadraticBezierTo(-0.06, -0.5, 0.2, -0.78)..quadraticBezierTo(0.24, -0.3, 0.13, 0.1)..close(), bone, edge: 0.05));
    }
    ball(c, 0.08, 0.06, 0.64, 0.56, col, edge: 0.065);
    ball(c, 0.28, 0.28, 0.48, 0.3, tint(col, 0.4), edge: 0.045);
    solid(c, polygon(const [Offset(0.3, 0.14), Offset(0.48, -0.22), Offset(0.58, 0.16)]), bone, edge: 0.045);
    p.eyes(0.12, -0.08, 0.28, 0.2, iris: const Color(0xFF3F9E45), brow: 0.75);
    p.mouth(0.28, 0.3, 0.4, open: true, tooth: true);
  }, turn: hit * 0.3);
}

// --- Juwelchen: a gem that is happy to see you ------------------------------

void drawJuwelchen(ZotPen p) {
  final c = p.canvas;
  const col = Color(0xFFFF7FB4);
  glow(c, const Offset(0, 0), 1.15, 1.1, const Color(0x88FFB8E0));
  p.paw(-0.24, 0.9, 0.17, shade(col, 0.2), toes: false);
  p.paw(0.3, 0.9, 0.17, shade(col, 0.2), toes: false);
  at(c, 0, -0.02 - p.punch * 0.15, () {
    for (final s in const [-1.0, 1.0]) {
      at(c, s * 0.9, 0.16 - (s > 0 ? p.punch * 0.5 : 0) + p.wave(4, s) * 0.03, () => cutGem(c, col, edge: 0.18), sx: 0.18);
    }
    at(c, 0, 0, () => cutGem(c, col), sx: 0.84);
    p.eyes(0.05, -0.06, 0.24, 0.2, iris: const Color(0xFFB0326E));
    p.cheeks(0.05, 0.18, 0.38, 0.11);
    p.mouth(0.07, 0.2, 0.27, open: true);
    for (var i = 0; i < 3; i++) {
      final k = max(0.0, p.wave(4, i * 2.1));
      if (k > 0.05) c.drawPath(starPath(const [Offset(-0.6, -0.72), Offset(0.74, -0.5), Offset(0.5, 0.62)][i], 0.2 * k, points: 4, inner: 0.3), fill(Colors.white));
    }
  }, turn: p.punch * 0.2);
}

/// A strong friend of nothing but gems.
void drawDiamanto(ZotPen p) {
  final c = p.canvas, hit = p.punch;
  const col = Color(0xFF62C8F0), warm = Color(0xFFFF7FB4);
  glow(c, Offset.zero, 1.6, 1.5, const Color(0x88BFEFFF));
  for (final x in const [-0.44, 0.44]) {
    at(c, x, 0.68, () => cutGem(c, shade(col, 0.14), edge: 0.14), sx: 0.34, sy: 0.35);
  }
  void arm(double s) {
    final up = s > 0 ? hit : 0.0;
    at(c, s * 0.96, -0.32, () {
      at(c, 0, 0, () => cutGem(c, warm, edge: 0.15), sx: 0.36);
      at(c, s * 0.18, 0.44, () => cutGem(c, col, edge: 0.18), sx: 0.24);
      at(c, s * 0.24, 0.86, () => cutGem(c, col, edge: 0.13), sx: 0.36);
    }, turn: -s * up * 1.5 + p.wave(2, s) * 0.04);
  }

  arm(-1);
  at(c, 0, 0.0, () => cutGem(c, col), sx: 1.0, sy: 0.8);
  at(c, 0.02, 0.36, () => heartGem(c), sx: 0.2 + hit * 0.06);
  at(c, 0.06 + hit * 0.12, -0.66, () {
    for (final (x, h, a) in const [(-0.36, 0.5, -0.4), (0.38, 0.5, 0.4), (0.0, 0.7, 0.0)]) {
      at(c, x, -0.36, () => solid(c, polygon([const Offset(-0.15, 0.1), Offset(-0.18, -h * 0.6), Offset(0, -h), Offset(0.18, -h * 0.6), const Offset(0.15, 0.1)]), warm, edge: 0.05), turn: a);
    }
    at(c, 0, 0, () => cutGem(c, tint(col, 0.2), edge: 0.09), sx: 0.72, sy: 0.62);
    p.eyes(0.06, -0.06, 0.24, 0.18, iris: const Color(0xFF2E6AC0), brow: 0.65);
    p.cheeks(0.06, 0.16, 0.4, 0.11);
    p.mouth(0.09, 0.18, 0.34, open: true, tooth: true);
  });
  arm(1);
}

void heartGem(Canvas c) {
  solid(c, Path()..moveTo(0, 0.9)..lineTo(-1, -0.1)..lineTo(-0.72, -0.7)..lineTo(-0.26, -0.7)..lineTo(0, -0.36)..lineTo(0.26, -0.7)..lineTo(0.72, -0.7)..lineTo(1, -0.1)..close(), const Color(0xFFFF4F7A), edge: 0.18);
  c.drawPath(polygon(const [Offset(-0.7, -0.1), Offset(-0.5, -0.5), Offset(-0.3, -0.5), Offset(-0.2, -0.1)]), fill(const Color(0x99FFFFFF)));
}
