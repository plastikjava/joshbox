import 'dart:math';
import 'package:flutter/material.dart';
import '../models/zot_species.dart';
import 'zot_brush.dart';

/// All idle movements repeat after this time in seconds.
const double kZotLoop = 2 * pi / 2;

/// What all figures share: faces, feet and the state of the animation.
/// Figures look to the right, stand on y = 1 and are about 2 units high.
class ZotPen {
  final Canvas canvas;
  final double time;
  final double attack; // 0 to 1, 0 = resting
  final ZotMood mood;

  /// Up and down again during an attack.
  final double punch;
  ZotPen(this.canvas, this.time, this.attack, this.mood) : punch = attack <= 0 || attack >= 1 ? 0 : sin(attack * pi);

  double wave(double speed, [double phase = 0]) => sin(time * speed + phase);

  void eye(double x, double y, double r, double side, Color iris, {double brow = 0, Color lid = kInk}) {
    final o = Offset(x, y);
    switch (mood) {
      case ZotMood.tired:
        canvas.drawArc(Rect.fromCircle(center: o, radius: r * 0.8), 0.25, pi - 0.5, false, line(lid, r * 0.3));
        return;
      case ZotMood.joy:
        canvas.drawArc(Rect.fromCenter(center: o + Offset(0, r * 0.4), width: r * 1.7, height: r * 1.9), pi + 0.2, pi - 0.4, false, line(lid, r * 0.28));
        return;
      case ZotMood.hurt:
        final k = r * 0.62;
        canvas.drawPath(
          Path()
            ..moveTo(x + side * k, y - k)
            ..lineTo(x - side * k * 0.8, y)
            ..lineTo(x + side * k, y + k),
          line(lid, r * 0.3),
        );
        return;
      case ZotMood.scared:
        final wide = Rect.fromCenter(center: o, width: r * 2.15, height: r * 2.6);
        canvas.drawOval(wide, fill(Colors.white));
        canvas.drawOval(wide, line(kInk, r * 0.17));
        canvas.drawCircle(o + Offset(-r * 0.15, 0), r * 0.36, fill(const Color(0xFF160C26)));
        canvas.drawCircle(o + Offset(-r * 0.25, -r * 0.12), r * 0.13, fill(Colors.white));
        canvas.drawLine(Offset(x - side * r * 0.7, y - r * 1.75), Offset(x + side * r * 0.8, y - r * 1.5), line(lid, r * 0.26));
        return;
      case ZotMood.normal:
        break;
    }
    if (time % kZotLoop < 0.1 && attack == 0) {
      canvas.drawLine(o - Offset(r * 0.8, 0), o + Offset(r * 0.8, 0), line(kInk, r * 0.24));
      return;
    }
    final rect = Rect.fromCenter(center: o, width: r * 1.9, height: r * 2.3);
    canvas.drawOval(rect, vertical(rect, const Color(0xFFDDE6F6), Colors.white));
    canvas.save();
    canvas.clipPath(Path()..addOval(rect));
    final p = o + Offset(r * 0.2, r * 0.12);
    canvas.drawCircle(p, r * 0.78, fill(shade(iris, 0.5)));
    canvas.drawCircle(p + Offset(0, r * 0.22), r * 0.58, fill(iris));
    canvas.drawCircle(p, r * 0.44, fill(const Color(0xFF160C26)));
    canvas.drawCircle(p + Offset(-r * 0.24, -r * 0.34), r * 0.3, fill(Colors.white));
    canvas.drawCircle(p + Offset(r * 0.3, r * 0.34), r * 0.13, fill(const Color(0xDDFFFFFF)));
    canvas.restore();
    canvas.drawOval(rect, line(kInk, r * 0.17));
    if (brow > 0 || punch > 0) {
      final b = max(brow, punch) * r;
      canvas.drawLine(Offset(x + side * r * 1.05, y - r * 1.2 - b * 0.2), Offset(x - side * r * 0.95, y - r * 1.3 + b * 0.85), line(kInk, r * 0.34));
    }
  }

  void eyes(double x, double y, double dx, double r, {Color iris = const Color(0xFF7A4323), double brow = 0, Color lid = kInk}) {
    eye(x - dx, y, r * 0.96, -1, iris, brow: brow, lid: lid);
    eye(x + dx, y, r, 1, iris, brow: brow, lid: lid);
  }

  void cheeks(double x, double y, double dx, [double r = 0.13]) {
    glow(canvas, Offset(x - dx, y), r, r * 0.72, const Color(0xBBFF6F86));
    glow(canvas, Offset(x + dx, y), r, r * 0.72, const Color(0xBBFF6F86));
  }

  /// Smiles, opens wide while attacking, turns down when it hurts.
  void mouth(double x, double y, double w, {bool open = false, bool tooth = false}) {
    if (mood == ZotMood.hurt) {
      canvas.drawArc(Rect.fromCenter(center: Offset(x, y + w * 0.3), width: w * 0.8, height: w * 0.7), pi + 0.3, pi - 0.6, false, line(kInk, 0.05));
      return;
    }
    if (mood == ZotMood.scared) {
      final o = Rect.fromCenter(center: Offset(x, y + w * 0.3), width: w * 0.62, height: w * 0.8);
      canvas.drawOval(o, fill(const Color(0xFF7C2340)));
      canvas.drawOval(o, line(kInk, 0.045));
      return;
    }
    if (mood == ZotMood.tired) {
      canvas.drawOval(Rect.fromCenter(center: Offset(x, y + w * 0.12), width: w * 0.34, height: w * 0.42), fill(const Color(0xFF7C2340)));
      return;
    }
    if (!open && punch == 0 && mood != ZotMood.joy) {
      canvas.drawArc(Rect.fromCenter(center: Offset(x, y - w * 0.12), width: w, height: w * 0.75), 0.3, pi - 0.6, false, line(kInk, 0.05));
      if (tooth) _tooth(x + w * 0.2, y + w * 0.17, w * 0.3);
      return;
    }
    final h = w * (0.62 + punch * 0.5);
    final path = Path()
      ..moveTo(x - w / 2, y)
      ..quadraticBezierTo(x, y + h * 0.18, x + w / 2, y)
      ..cubicTo(x + w * 0.5, y + h * 1.25, x - w * 0.5, y + h * 1.25, x - w / 2, y)
      ..close();
    canvas.drawPath(path, fill(const Color(0xFF7C2340)));
    canvas.save();
    canvas.clipPath(path);
    canvas.drawOval(Rect.fromCenter(center: Offset(x + w * 0.04, y + h * 0.95), width: w * 0.7, height: h * 0.7), fill(const Color(0xFFFF7C93)));
    canvas.restore();
    canvas.drawPath(path, line(kInk, 0.045));
    if (tooth) _tooth(x + w * 0.22, y + h * 0.08, w * 0.24);
  }

  void _tooth(double x, double y, double s) {
    final p = polygon([Offset(x - s * 0.5, y), Offset(x + s * 0.5, y), Offset(x, y + s * 1.1)]);
    canvas.drawPath(p, fill(Colors.white));
    canvas.drawPath(p, line(kInk, 0.014));
  }

  /// Foot or paw on the ground with toes.
  void paw(double x, double y, double r, Color c, {bool toes = true}) {
    ball(canvas, x, y, r, r * 0.7, c, edge: 0.05);
    if (!toes) return;
    for (final k in const [-0.05, 0.4]) {
      canvas.drawLine(Offset(x + r * k, y + r * 0.12), Offset(x + r * (k + 0.05), y + r * 0.5), line(shade(c, 0.5), 0.035));
    }
  }

  /// Leg from the hip to a paw.
  void leg(double x, double top, double w, Color c, {double foot = 1.25, Color? pawColor, double lean = 0.06}) {
    final path = Path()..moveTo(x, top)..lineTo(x + lean * 0.4, 0.86);
    canvas.drawPath(path, line(shade(c, 0.62), w + 0.09));
    canvas.drawPath(path, line(c, w));
    paw(x + lean, 0.89, w * 0.5 * foot + 0.03, pawColor ?? c);
  }

  /// Rubber boot, sole on y = 1.
  void boot(double x, double lift, Color c, [double s = 1]) => at(canvas, x, 1 - lift, () {
        solid(
          canvas,
          Path()
            ..moveTo(-0.17, -0.42)
            ..lineTo(0.13, -0.42)
            ..lineTo(0.14, -0.24)
            ..cubicTo(0.36, -0.24, 0.42, -0.1, 0.38, 0)
            ..lineTo(-0.18, 0)
            ..close(),
          c,
        );
        canvas.drawLine(const Offset(-0.18, 0), const Offset(0.37, 0), line(shade(c, 0.5), 0.075));
        bar(canvas, const Rect.fromLTRB(-0.21, -0.5, 0.17, -0.37), 0.06, tint(c, 0.35), edge: 0.045);
        shine(canvas, 0.2, -0.15, 0.07, 0.03, 0.3);
      }, sx: s, turn: -lift * 0.9);
}
