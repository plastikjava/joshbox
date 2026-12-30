import 'dart:math';
import 'package:flutter/material.dart';
import '../models/zot_species.dart';
import 'zot_brush.dart';
import 'zot_pen.dart';

/// Brummstumpf: a huge, grumpy tree stump. Stands on [foot], [size] is half its height.
/// [yawn] from 0 to 1 warns of the big blow.
void drawBrummstumpf(Canvas canvas, Offset foot, double size, {double time = 0.5, double attack = 0, double yawn = 0, ZotMood mood = ZotMood.normal}) {
  final p = ZotPen(canvas, time, attack, mood);
  const bark = Color(0xFF9A6A3F), dark = Color(0xFF5E3B26), wood = Color(0xFFF3CF92), moss = Color(0xFF7CC043);
  final hit = p.punch, sway = p.wave(2) * 0.025;
  canvas.save();
  canvas.translate(foot.dx, foot.dy);
  canvas.scale(size);
  glow(canvas, const Offset(0, -0.02), 1.7, 0.34, const Color(0x99201038));
  canvas.translate(0, -1);

  void limb(Path path, double w, Color c) {
    canvas.drawPath(path, line(shade(c, 0.62), w + 0.09));
    canvas.drawPath(path, line(c, w));
    canvas.drawPath(path.shift(const Offset(-0.02, -0.04)), line(tint(c, 0.2), w * 0.25));
  }

  // Roots as feet
  for (final (x, far, w) in const [(-0.62, -1.28, 0.24), (0.62, 1.28, 0.24), (-0.32, -0.6, 0.27), (0.34, 0.66, 0.27)]) {
    limb(Path()..moveTo(x * 0.8, 0.62)..quadraticBezierTo(x, 0.9, far, 0.94), w, shade(bark, 0.16));
  }
  // Arms made of roots with three fingers
  void arm(double s) => at(canvas, s * 0.8, 0.0, () {
        limb(Path()..moveTo(0, 0)..cubicTo(s * 0.42, 0.04, s * 0.52, 0.3, s * 0.42, 0.6), 0.25, s > 0 ? bark : shade(bark, 0.14));
        for (final a in const [-0.5, 0.0, 0.5]) {
          limb(Path()..moveTo(s * 0.42, 0.6)..lineTo(s * 0.42 + sin(a) * 0.3, 0.6 + cos(a) * 0.24), 0.11, s > 0 ? bark : shade(bark, 0.14));
        }
        leaf(canvas, s * 0.44, 0.2, 0.3, s * 1.0, moss);
        leaf(canvas, s * 0.46, 0.3, 0.24, s * 1.5, moss);
      }, turn: s * (sway * 2 - hit * 2.2));
  arm(-1);

  at(canvas, 0, 0.8, () {
    canvas.translate(0, -0.8);
    final trunk = Path()
      ..moveTo(-0.86, -0.7)
      ..cubicTo(-0.78, -0.2, -0.84, 0.3, -1.06, 0.84)
      ..quadraticBezierTo(-0.5, 0.98, 0, 0.88)
      ..quadraticBezierTo(0.5, 0.98, 1.06, 0.84)
      ..cubicTo(0.84, 0.3, 0.78, -0.2, 0.86, -0.7)
      ..close();
    solid(canvas, trunk, bark, edge: 0.07);
    canvas.save();
    canvas.clipPath(trunk);
    for (final (x, y, h) in const [(-0.7, -0.4, 0.5), (-0.52, 0.42, 0.4), (-0.78, 0.36, 0.4), (0.68, -0.42, 0.44), (0.8, 0.3, 0.5), (0.5, 0.5, 0.34), (0.0, 0.62, 0.24), (-0.24, 0.64, 0.2), (0.28, -0.52, 0.14), (-0.2, -0.54, 0.12)]) {
      final crack = Path()..moveTo(x, y)..quadraticBezierTo(x + 0.06, y + h / 2, x - 0.03, y + h);
      canvas.drawPath(crack, line(dark, 0.055));
      canvas.drawPath(crack.shift(const Offset(0.045, 0.01)), line(const Color(0x66FFD9A0), 0.03));
    }
    canvas.restore();
    // Moss over the edge
    final edge = Path()..moveTo(-0.9, -0.74);
    const drips = [0.26, 0.5, 0.2, 0.34, 0.14, 0.28, 0.16, 0.42, 0.24];
    for (var i = 0; i < drips.length; i++) {
      final x = -0.9 + i * 0.2;
      edge.cubicTo(x + 0.01, -0.72 + drips[i] * 1.2, x + 0.19, -0.72 + drips[i] * 1.2, x + 0.2, -0.62);
    }
    edge..lineTo(0.9, -0.8)..close();
    solid(canvas, edge, moss, edge: 0.055);
    // Cut top with rings
    const top = Rect.fromLTRB(-0.92, -1.0, 0.92, -0.5);
    canvas.drawOval(top.inflate(0.05), fill(shade(moss, 0.62)));
    canvas.drawOval(top.inflate(0.015), fill(moss));
    canvas.drawOval(top.deflate(0.05), vertical(top, tint(wood, 0.35), wood));
    for (final k in const [0.14, 0.26, 0.37]) {
      canvas.drawOval(Rect.fromCenter(center: const Offset(0.04, -0.76), width: 1.8 - k * 4.2, height: 0.44 - k * 1.05), line(const Color(0xFFC98F52), 0.028));
    }
    // A bird lives on top, twigs grow
    for (final (x, turn) in [(-0.62, -0.35), (0.66, 0.3)]) {
      at(canvas, x, -0.78, () {
        limb(Path()..moveTo(0, 0)..quadraticBezierTo(0.05, -0.3, 0, -0.52), 0.11, bark);
        limb(Path()..moveTo(0.02, -0.26)..lineTo(turn > 0 ? 0.22 : -0.2, -0.44), 0.075, bark);
        leaf(canvas, 0, -0.5, 0.34, turn - 0.4, moss);
        leaf(canvas, 0, -0.5, 0.36, turn + 0.4, tint(moss, 0.2));
        leaf(canvas, turn > 0 ? 0.22 : -0.2, -0.44, 0.28, turn * 3, moss);
      }, turn: turn + sway * 2);
    }
    _bird(p, 0.1, -0.86);
    mushroom(canvas, -0.8, 0.2, 0.19, const Color(0xFFF0433F), -0.5);
    mushroom(canvas, -0.88, 0.42, 0.13, const Color(0xFFFFA12E), -0.7);
    mushroom(canvas, 0.88, 0.5, 0.16, const Color(0xFFF0433F), 0.5);

    // Face: hollow eyes that glow, thick brows, a mouth like a knothole
    for (final s in const [-1.0, 1.0]) {
      ball(canvas, s * 0.34, -0.14, 0.27, 0.25, dark, edge: 0);
    }
    final lid = mood == ZotMood.normal ? kInk : const Color(0xFFFFE9B0);
    p.eyes(0, -0.13, 0.34, 0.185, iris: const Color(0xFFFFB02B), lid: lid);
    if (mood != ZotMood.joy && mood != ZotMood.tired) {
      for (final s in const [-1.0, 1.0]) {
        at(canvas, s * 0.37, -0.42 + yawn * -0.06, () {
          solid(canvas, fluff(0.29, 0.085, 8, bump: 0.22), tint(moss, 0.35), edge: 0.05);
        }, turn: s * (-0.26 - hit * 0.2 + yawn * 0.3));
      }
    }
    // Nose: a sawn off branch
    ball(canvas, 0.02, 0.1, 0.16, 0.14, shade(bark, 0.1));
    ball(canvas, 0.03, 0.1, 0.1, 0.09, wood, edge: 0.025);
    canvas.drawCircle(const Offset(0.03, 0.1), 0.04, line(const Color(0xFFC98F52), 0.02));
    final open = max(yawn, hit), happy = mood == ZotMood.joy;
    final h = 0.16 + open * 0.34 + (happy ? 0.12 : 0);
    final bend = happy ? 0.16 : (open > 0 ? 0 : -0.13);
    final m = Path()
      ..moveTo(-0.4, 0.38 - bend * 0.6)
      ..quadraticBezierTo(0, 0.38 + bend, 0.42, 0.38 - bend * 0.6)
      ..cubicTo(0.46, 0.38 + h, 0.24, 0.42 + h * 1.15, 0, 0.42 + h + bend * 0.4)
      ..cubicTo(-0.24, 0.42 + h * 1.15, -0.44, 0.38 + h, -0.4, 0.38 - bend * 0.6)
      ..close();
    canvas.drawPath(m, fill(const Color(0xFF3A1A22)));
    canvas.save();
    canvas.clipPath(m);
    if (open > 0.2 || happy) canvas.drawOval(Rect.fromCenter(center: Offset(0.02, 0.5 + h), width: 0.5, height: h), fill(const Color(0xFFE8697A)));
    canvas.restore();
    canvas.drawPath(m, line(dark, 0.07));
    for (final (x, w, up) in const [(-0.22, 0.13, false), (0.2, 0.15, false), (0.02, 0.12, true)]) {
      final y = up ? 0.4 + h * 0.98 : 0.36 + bend * 0.35, d = (up ? -1 : 1) * 0.15;
      final t = polygon([Offset(x - w / 2, y), Offset(x + w / 2, y), Offset(x + w * 0.32, y + d), Offset(x - w * 0.3, y + d)]);
      canvas.drawPath(t, fill(const Color(0xFFFFF3D0)));
      canvas.drawPath(t, line(dark, 0.03));
    }
  }, sx: 1 + sway * 0.5, sy: 1 - sway * 0.5);
  arm(1);
  canvas.restore();
}

/// Little blue bird that is not afraid of him at all.
void _bird(ZotPen p, double x, double y) => at(p.canvas, x, y - p.wave(4).abs() * 0.03 - p.punch * 0.4, () {
      final c = p.canvas;
      solid(c, polygon(const [Offset(-0.14, -0.08), Offset(-0.36, -0.2), Offset(-0.32, -0.02)]), const Color(0xFF2F8FD8), edge: 0.03);
      ball(c, 0, -0.12, 0.18, 0.16, const Color(0xFF55B8F5), edge: 0.035);
      ball(c, 0.06, -0.07, 0.1, 0.09, const Color(0xFFFFF0D0), edge: 0);
      solid(c, polygon(const [Offset(0.15, -0.18), Offset(0.3, -0.13), Offset(0.15, -0.08)]), const Color(0xFFFFB02B), edge: 0.025);
      c.drawCircle(const Offset(0.08, -0.17), 0.032, fill(kInk));
      c.drawCircle(const Offset(0.07, -0.18), 0.012, fill(Colors.white));
    });
