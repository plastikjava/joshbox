import 'dart:math';
import 'package:flutter/material.dart';
import '../models/zot_species.dart';
import 'zot_bosses.dart';
import 'zot_bosses_sky.dart';
import 'zot_brush.dart';
import 'zot_pen.dart';

/// Any boss. Stands on [foot], [size] is half its height. [warn] from 0 to 1 is
/// the yawn of Brummstumpf, [heat] from 0 to 3 the anger of Grollberg.
void drawBoss(Canvas canvas, ZotBoss boss, Offset foot, double size, {double time = 0.5, double attack = 0, double warn = 0, int heat = 0, bool shell = false, ZotElement? element, ZotMood mood = ZotMood.normal}) {
  if (boss == ZotBoss.stump) return drawBrummstumpf(canvas, foot, size, time: time, attack: attack, yawn: warn, mood: mood);
  canvas.save();
  canvas.translate(foot.dx, foot.dy);
  canvas.scale(size * (boss == ZotBoss.kraken ? 0.88 : 0.93));
  glow(canvas, const Offset(0, -0.02), 1.75, 0.34, const Color(0x99201038));
  canvas.translate(0, -1);
  final p = ZotPen(canvas, time, attack, mood);
  switch (boss) {
    case ZotBoss.owl:
      drawOwl(p, shell);
    case ZotBoss.rex:
      drawRex(p, shell);
    case ZotBoss.dragon:
      drawSkyDragon(p, element ?? boss.body.element, heat);
    case ZotBoss.kraken:
      _kraken(p, shell);
    default:
      _grollberg(p, heat);
  }
  canvas.restore();
}

const _skin = Color(0xFF7A6FF0), _under = Color(0xFFFFB3D9);

void _arm(ZotPen p, List<Offset> q, double w, {double wave = 0}) {
  final c = p.canvas;
  final sway = Offset(p.wave(2, wave) * 0.06, p.wave(4, wave) * 0.04);
  final path = Path()..moveTo(q[0].dx, q[0].dy)..cubicTo(q[1].dx, q[1].dy, q[2].dx + sway.dx, q[2].dy + sway.dy, q[3].dx + sway.dx, q[3].dy + sway.dy);
  final m = path.computeMetrics().first;
  // Thick at the body, thin at the tip
  for (final edge in const [true, false]) {
    for (var i = 0; i <= 26; i++) {
      final o = m.getTangentForOffset(m.length * i / 26)!.position, r = w * (1 - i / 26 * 0.62) / 2;
      c.drawCircle(o, r + (edge ? 0.045 : 0), fill(edge ? shade(_skin, 0.62) : (i.isEven ? _skin : shade(_skin, 0.03))));
    }
  }
  for (var i = 6; i <= 24; i += 4) {
    final t = m.getTangentForOffset(m.length * i / 26)!, n = Offset(-t.vector.dy, t.vector.dx), r = w * (1 - i / 26 * 0.62) / 2;
    final o = t.position + n * r * (n.dy > 0 ? 0.45 : -0.45);
    c.drawCircle(o, r * 0.42, fill(_under));
    c.drawCircle(o, r * 0.2, fill(shade(_under, 0.25)));
  }
}

/// Brüllarm: a giant, very loud octopus.
void _kraken(ZotPen p, bool shell) {
  final c = p.canvas, hit = p.punch, joy = p.mood == ZotMood.joy;
  for (final s in const [-1.0, 1.0]) {
    _arm(p, [Offset(s * 0.4, 0.4), Offset(s * 1.1, 0.5), Offset(s * 1.7, 0.1 - (joy ? 0.7 : 0)), Offset(s * 1.35, -0.45 - (joy ? 0.5 : 0) - (s < 0 ? hit * 0.8 : 0))], 0.36, wave: s);
    _arm(p, [Offset(s * 0.4, 0.55), Offset(s * 0.9, 0.95), Offset(s * 1.5, 0.95), Offset(s * 1.55, 0.55)], 0.34, wave: s * 2);
  }
  at(c, 0, -0.12, () {
    final head = Path()
      ..moveTo(-0.72, 0.62)
      ..cubicTo(-0.86, 0.3, -1.08, 0.0, -1.0, -0.42)
      ..cubicTo(-0.92, -1.42, 0.92, -1.42, 1.0, -0.42)
      ..cubicTo(1.08, 0.0, 0.86, 0.3, 0.72, 0.62)
      ..quadraticBezierTo(0, 0.86, -0.72, 0.62)
      ..close();
    solid(c, head, _skin, edge: 0.07);
    shine(c, -0.52, -0.82, 0.24, 0.11);
    for (final (x, y, r) in const [(0.5, -0.86, 0.11), (0.72, -0.62, 0.07), (0.28, -1.0, 0.07), (-0.82, -0.2, 0.07), (0.84, -0.24, 0.06)]) {
      ball(c, x, y, r, r * 0.8, shade(_skin, 0.2), edge: 0);
    }
    // A tiny pirate hat that does not fit at all
    at(c, -0.12, -1.1, () {
      solid(c, Path()..moveTo(-0.5, 0.06)..quadraticBezierTo(-0.36, -0.36, 0, -0.38)..quadraticBezierTo(0.36, -0.36, 0.5, 0.06)..quadraticBezierTo(0, 0.2, -0.5, 0.06)..close(), const Color(0xFF3A3350), edge: 0.05);
      c.drawPath(Path()..moveTo(-0.4, 0.04)..quadraticBezierTo(0, 0.15, 0.4, 0.04), line(const Color(0xFFFFCB24), 0.05));
      solid(c, starPath(const Offset(0, -0.13), 0.13), const Color(0xFFFFE25E), edge: 0.025);
    }, turn: -0.16 + p.wave(4) * 0.04 - hit * 0.3);
    p.eyes(0, -0.3, 0.36, 0.25, iris: const Color(0xFFFFB02B), brow: 0.75);
    p.cheeks(0, 0.04, 0.68, 0.16);
    // He is always shouting
    final open = 0.34 + p.wave(4).abs() * 0.05 + hit * 0.22 + (joy ? 0.06 : 0);
    final m = Path()..moveTo(-0.42, 0.06)..quadraticBezierTo(0, joy ? 0.14 : -0.02, 0.42, 0.06)..cubicTo(0.5, open + 0.12, 0.24, open + 0.24, 0, open + 0.24)..cubicTo(-0.24, open + 0.24, -0.5, open + 0.12, -0.42, 0.06)..close();
    c.drawPath(m, fill(const Color(0xFF55163A)));
    c.save();
    c.clipPath(m);
    ball(c, 0, open + 0.24, 0.3, 0.17, const Color(0xFFFF7F9E), edge: 0);
    c.restore();
    c.drawPath(m, line(kInk, 0.055));
    for (final x in const [-0.18, 0.16]) {
      bar(c, Rect.fromLTRB(x - 0.07, 0.03, x + 0.07, 0.17), 0.03, Colors.white, edge: 0.025);
    }
  }, sx: 1 + p.wave(2) * 0.012 + hit * 0.04);
  _arm(p, const [Offset(0.2, 0.62), Offset(0.36, 0.9), Offset(0.8, 1.0), Offset(1.0, 0.82)], 0.34, wave: 3);
  if (!shell) {
    _arm(p, [const Offset(-0.2, 0.62), const Offset(-0.36, 0.9), Offset(-0.9, 1.0 - hit * 0.8), Offset(-1.05 - hit * 0.4, 0.8 - hit * 0.9)], 0.34, wave: 5);
    return;
  }
  // The shell in front of him
  _arm(p, const [Offset(-0.2, 0.6), Offset(-0.3, 0.95), Offset(-0.9, 0.95), Offset(-0.9, 0.55)], 0.34, wave: 5);
  at(c, -0.86, 0.6, () => shellSign(c), sx: 0.76, turn: -0.12 + p.wave(4) * 0.03);
}

/// A big fan shell, [cracked] when a hit broke it.
void shellSign(Canvas c, {bool cracked = false}) {
  final fan = Path()..moveTo(-0.22, 0.4)..cubicTo(-0.9, 0.2, -1.05, -0.5, -0.8, -0.72);
  for (var i = 0; i < 5; i++) {
    final a = -0.8 + i * 0.32;
    fan.quadraticBezierTo(a + 0.16, -1.22 + (i - 2).abs() * 0.12, a + 0.32, -0.92 + (i + 1 > 2 ? (i - 1.5) * 0.08 : (1.5 - i) * 0.0));
  }
  fan..cubicTo(1.05, -0.5, 0.9, 0.2, 0.22, 0.4)..close();
  solid(c, fan, const Color(0xFFFFB98A), edge: 0.07);
  for (final x in const [-0.58, -0.3, 0.0, 0.3, 0.58]) {
    c.drawLine(Offset(x * 0.2, 0.3), Offset(x * 1.15, -0.74 + x.abs() * 0.2), line(const Color(0xFFE07F55), 0.05));
  }
  bar(c, const Rect.fromLTRB(-0.3, 0.3, 0.3, 0.52), 0.08, const Color(0xFFFFD9B0), edge: 0.06);
  shine(c, -0.46, -0.56, 0.16, 0.08);
  if (cracked) c.drawPath(polygon(const [Offset(-0.1, -1), Offset(0.12, -0.55), Offset(-0.14, -0.25), Offset(0.1, 0.35), Offset(0.02, -0.2), Offset(0.3, -0.55), Offset(0.06, -0.95)]), fill(kInk));
}

/// Grollberg: the mountain itself.
void _grollberg(ZotPen p, int heat) {
  final c = p.canvas, hit = p.punch, joy = p.mood == ZotMood.joy, h = heat / 3;
  final rock = Color.lerp(joy ? const Color(0xFF9A8296) : const Color(0xFF7D6A80), const Color(0xFFE0483A), h * 0.8)!;
  const lava = Color(0xFFFF8A1F);
  if (heat > 0) glow(c, const Offset(0, -0.4), 1.6 + h * 0.3, 1.4 + h * 0.2, Color.fromRGBO(255, 90, 30, 0.25 + h * 0.45));
  final shake = heat >= 3 ? sin(p.time * 24) * 0.025 : 0.0;
  // Smoke and fire from the top
  for (var i = 0; i < 4; i++) {
    final t = (p.time / kZotLoop + i / 4) % 1;
    c.drawPath(fluff(0.16 + t * 0.2, 0.13 + t * 0.13, 7, bump: 0.3).shift(Offset(sin(t * 5 + i) * 0.16 + t * 0.2, -1.1 - t * 0.55)), fill((joy ? Colors.white : const Color(0xFF6A5F78)).withValues(alpha: 0.75 * sin(t * pi))));
  }
  for (final (x, k) in const [(-0.24, 0.7), (0.24, 0.75), (0.0, 1.0)]) {
    flame(c, x + shake, -0.92, (0.36 + h * 0.4 + hit * 0.35) * k, p.time + x * 5, halo: false);
  }
  void arm(double s) => at(c, s * 0.92, -0.02, () {
        for (final (x, y, r) in const [(0.16, 0.12, 0.2), (0.34, 0.34, 0.22), (0.46, 0.64, 0.32)]) {
          solid(c, polygon([for (var i = 0; i < 7; i++) Offset(s * x, y) + Offset.fromDirection(i * 2 * pi / 7 + x, r * (i.isEven ? 1 : 0.88))]), shade(rock, 0.08), edge: 0.055);
        }
        c.drawLine(Offset(s * 0.4, 0.6), Offset(s * 0.52, 0.76), line(lava, 0.05));
      }, turn: s * (p.wave(2, s) * 0.05 - hit * 1.7 - (joy ? 1.5 : 0)));
  arm(-1);
  at(c, shake, 0.9, () {
    c.translate(0, -0.9);
    final m = Path()
      ..moveTo(-1.32, 0.94)
      ..lineTo(-1.08, 0.42)
      ..lineTo(-0.96, 0.3)
      ..lineTo(-0.72, -0.4)
      ..lineTo(-0.62, -0.52)
      ..lineTo(-0.46, -0.98)
      ..quadraticBezierTo(0, -0.8, 0.46, -0.98)
      ..lineTo(0.6, -0.56)
      ..lineTo(0.74, -0.42)
      ..lineTo(0.94, 0.26)
      ..lineTo(1.1, 0.44)
      ..lineTo(1.32, 0.94)
      ..quadraticBezierTo(0, 1.06, -1.32, 0.94)
      ..close();
    solid(c, m, rock, edge: 0.075);
    c.save();
    c.clipPath(m);
    c.drawPath(polygon(const [Offset(-0.46, -1), Offset(-0.18, -0.9), Offset(-0.5, 0.1), Offset(-0.7, 1), Offset(-1.4, 1)]), fill(const Color(0x22FFFFFF)));
    // Lava runs down
    for (final (x, len, w) in [(-0.34, 0.42 + h * 0.5, 0.15), (0.0, 0.2, 0.2), (0.36, 0.6 + h * 0.5, 0.17), (0.62, 0.1 + h * 1.3, 0.12), (-0.62, h * 1.4, 0.12)]) {
      if (len < 0.08) continue;
      final top = Offset(x * 0.9, -0.94), run = Path()..moveTo(top.dx, top.dy)..quadraticBezierTo(x * 1.0, -0.8 + len * 0.4, x * 1.35, -0.86 + len);
      c.drawPath(run, line(const Color(0xFFD8361E), w + 0.06));
      c.drawPath(run, line(lava, w));
      c.drawPath(run, line(const Color(0xFFFFE27A), w * 0.35));
    }
    for (final (a, b, d) in const [(Offset(-0.98, 0.66), Offset(-0.78, 0.72), Offset(-0.72, 0.9)), (Offset(0.9, 0.6), Offset(0.76, 0.74), Offset(0.84, 0.92)), (Offset(-0.3, 0.86), Offset(-0.1, 0.8), Offset(0.06, 0.92))]) {
      c.drawPath(Path()..moveTo(a.dx, a.dy)..lineTo(b.dx, b.dy)..lineTo(d.dx, d.dy), line(Color.lerp(const Color(0xFF4F4258), lava, 0.3 + h * 0.7)!, 0.05));
    }
    c.restore();
    c.drawPath(m, line(shade(rock, 0.62), 0.075));
    c.drawOval(const Rect.fromLTRB(-0.46, -1.06, 0.46, -0.88), fill(lava));
    c.drawOval(const Rect.fromLTRB(-0.46, -1.06, 0.46, -0.88), line(shade(rock, 0.55), 0.06));
    // Face
    for (final s in const [-1.0, 1.0]) {
      ball(c, s * 0.34, -0.06, 0.27, 0.24, shade(rock, 0.4), edge: 0);
    }
    p.eyes(0, -0.05, 0.34, 0.19, iris: const Color(0xFFFF8A1E), lid: p.mood == ZotMood.normal ? kInk : const Color(0xFFFFE9B0));
    if (p.mood != ZotMood.joy && p.mood != ZotMood.tired) {
      for (final s in const [-1.0, 1.0]) {
        at(c, s * 0.36, -0.33, () => solid(c, polygon(const [Offset(-0.3, -0.07), Offset(0.28, -0.1), Offset(0.32, 0.06), Offset(-0.28, 0.09)]), shade(rock, 0.3), edge: 0.045), turn: s * (-0.24 - h * 0.14 - hit * 0.15));
      }
    }
    ball(c, 0.0, 0.17, 0.17, 0.12, tint(rock, 0.12), edge: 0.045);
    final open = 0.1 + h * 0.12 + hit * 0.3 + (joy ? 0.2 : 0), bend = joy ? 0.14 : -0.08;
    final mouth = Path()..moveTo(-0.44, 0.42 - bend)..quadraticBezierTo(0, 0.42 + bend, 0.44, 0.42 - bend)..cubicTo(0.46, 0.5 + open, 0.2, 0.56 + open, 0, 0.56 + open)..cubicTo(-0.2, 0.56 + open, -0.46, 0.5 + open, -0.44, 0.42 - bend)..close();
    c.drawPath(mouth, vertical(mouth.getBounds(), const Color(0xFF5A1420), Color.lerp(const Color(0xFF8A2A20), lava, h)!));
    c.drawPath(mouth, line(kInk, 0.055));
    for (final (x, w) in const [(-0.22, 0.15), (0.05, 0.13), (0.26, 0.12)]) {
      c.drawPath(polygon([Offset(x - w / 2, 0.42 + bend * 0.3), Offset(x + w / 2, 0.42 + bend * 0.3), Offset(x + w * 0.2, 0.56 + bend * 0.4)]), fill(const Color(0xFFFFF3D0)));
    }
  }, sx: 1, sy: 1 + p.wave(2) * 0.012 + h * 0.03);
  arm(1);
}
