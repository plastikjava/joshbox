import 'dart:math';
import 'package:flutter/material.dart';
import '../models/zot_species.dart';
import 'zot_brush.dart';
import 'zot_figures_meadow.dart';
import 'zot_pen.dart';

/// Draws a figure that stands on [foot]. [size] is about half its height.
/// [attack] runs from 0 to 1 during an attack (0 = resting).
void drawZot(
  Canvas canvas,
  ZotKind kind,
  Offset foot,
  double size, {
  double time = 0.5,
  double attack = 0,
  ZotMood mood = ZotMood.normal,
  bool faceLeft = false,
  bool shadow = true,
}) {
  final p = ZotPen(canvas, time, attack, mood);
  canvas.save();
  canvas.translate(foot.dx, foot.dy);
  canvas.scale(size);
  final flies = kind == ZotKind.fackelfalter;
  if (shadow) glow(canvas, Offset(0, flies ? 0.1 : -0.02), kind.grown ? 1.2 : 0.95, 0.24, const Color(0x77201038));
  final breathe = p.wave(4) * (mood == ZotMood.tired ? 0.03 : 0.012);
  canvas.scale(faceLeft ? -1 : 1, 1);
  if (mood == ZotMood.tired) {
    canvas.rotate(0.07);
    canvas.scale(1.04, 0.92);
  }
  if (mood == ZotMood.hurt) canvas.rotate(-0.12);
  if (mood == ZotMood.scared) canvas.translate(sin(time * 40) * 0.02, 0);
  if (mood == ZotMood.joy) canvas.translate(0, -p.wave(8).abs() * 0.16);
  if (flies && mood != ZotMood.tired) canvas.translate(0, -0.28 + p.wave(2) * 0.06);
  canvas.scale(1 - breathe, 1 + breathe);
  canvas.translate(0, -1);
  switch (kind) {
    case ZotKind.loewi:
      drawLoewi(p);
    case ZotKind.pusteloew:
      drawPusteloew(p);
    case ZotKind.erbsi:
      drawErbsi(p);
    case ZotKind.erbsenbande:
      drawErbsenbande(p);
    case ZotKind.moosel:
      drawMoosel(p);
    case ZotKind.moosbart:
      drawMoosbart(p);
    case ZotKind.fackli:
      drawFackli(p);
    case ZotKind.fackelfalter:
      drawFackelfalter(p);
    case ZotKind.pfuetzel:
      drawPfuetzel(p);
    case ZotKind.regenriese:
      drawRegenriese(p);
    case ZotKind.russel:
      drawRussel(p);
    case ZotKind.rauchbaer:
      drawRauchbaer(p);
  }
  canvas.restore();
  if (mood == ZotMood.tired) {
    for (var i = 0; i < 3; i++) {
      final t = (time / kZotLoop + i / 3) % 1;
      _snore(canvas, foot + Offset((faceLeft ? -1 : 1) * size * (0.5 + t * 0.5), -size * (1.9 + t * 0.7)), size * (0.12 + t * 0.1), sin(t * pi));
    }
  }
}

void _snore(Canvas canvas, Offset o, double r, double alpha) {
  final z = Path()..moveTo(o.dx - r, o.dy - r)..lineTo(o.dx + r, o.dy - r)..lineTo(o.dx - r, o.dy + r)..lineTo(o.dx + r, o.dy + r);
  canvas.drawPath(z, line(kInk.withValues(alpha: alpha), r * 0.9));
  canvas.drawPath(z, line(Colors.white.withValues(alpha: alpha), r * 0.42));
}

/// Middle and size of the head, for faces on buttons.
const _heads = <ZotKind, (double, double, double)>{
  ZotKind.loewi: (0.16, -0.18, 0.8),
  ZotKind.pusteloew: (0.27, -0.32, 0.78),
  ZotKind.erbsi: (0.1, 0.06, 0.84),
  ZotKind.erbsenbande: (0, -0.42, 0.72),
  ZotKind.moosel: (0.22, -0.14, 0.78),
  ZotKind.moosbart: (0.42, -0.3, 0.86),
  ZotKind.fackli: (0.42, -0.06, 0.68),
  ZotKind.fackelfalter: (0.02, -0.2, 0.66),
  ZotKind.pfuetzel: (0.1, 0.06, 0.9),
  ZotKind.regenriese: (0.08, -0.5, 0.88),
  ZotKind.russel: (0.06, -0.2, 0.78),
  ZotKind.rauchbaer: (0.12, -0.62, 0.82),
};

/// Only the face, inside a round frame of radius [r].
void drawZotFace(Canvas canvas, ZotKind kind, Offset o, double r, {double time = 0.5, ZotMood mood = ZotMood.normal, Color? back}) {
  final (x, y, head) = _heads[kind]!;
  final rect = Rect.fromCircle(center: o, radius: r), c = back ?? tint(kind.element.color, 0.55);
  canvas.drawOval(rect, vertical(rect, tint(c, 0.5), c));
  canvas.save();
  canvas.clipPath(Path()..addOval(rect));
  final size = r / head * 0.96;
  drawZot(canvas, kind, o + Offset(-x * size, (1 - y) * size), size, time: time, mood: mood, shadow: false);
  canvas.restore();
  canvas.drawOval(rect, line(Colors.white, r * 0.13));
  canvas.drawOval(rect.inflate(r * 0.07), line(shade(kind.element.color, 0.4), r * 0.05));
}
