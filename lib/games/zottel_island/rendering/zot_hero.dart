import 'dart:math';
import 'package:flutter/material.dart';
import 'zot_brush.dart';

/// The child in the astronaut suit of the first Joshbox avatar. Stands on
/// [foot], [size] is half its height. [walk] counts the steps, null = standing.
void drawHero(Canvas canvas, Offset foot, double size, {double time = 0, double? walk, bool faceLeft = false}) {
  const suit = Color(0xFFF4F7FF), blue = Color(0xFF3E9BF0), orange = Color(0xFFFF8F2E);
  final step = walk == null ? 0.0 : sin(walk * 2 * pi), bob = walk == null ? sin(time * 2) * 0.012 : step.abs() * 0.05;
  canvas.save();
  canvas.translate(foot.dx, foot.dy);
  canvas.scale(size);
  glow(canvas, const Offset(0, -0.02), 0.72, 0.2, const Color(0x77201038));
  canvas.scale(faceLeft ? -1 : 1, 1);
  canvas.translate(0, -1);
  for (final s in const [-1.0, 1.0]) {
    final lift = max(0.0, s * step) * 0.16, x = s * 0.17 + s * step * 0.1;
    final leg = Path()..moveTo(s * 0.15, 0.5)..lineTo(x, 0.82 - lift);
    canvas.drawPath(leg, line(shade(suit, 0.6), 0.33));
    canvas.drawPath(leg, line(shade(suit, 0.1), 0.25));
    ball(canvas, x + 0.05, 0.9 - lift, 0.2, 0.12, blue);
  }
  canvas.translate(0, -bob);
  // Backpack with a net for bubbles
  bar(canvas, const Rect.fromLTRB(-0.56, 0.02, -0.18, 0.58), 0.13, orange);
  final back = Path()..moveTo(-0.24, 0.14)..quadraticBezierTo(-0.44, 0.32, -0.36 - step * 0.12, 0.48);
  canvas.drawPath(back, line(shade(suit, 0.6), 0.25));
  canvas.drawPath(back, line(shade(suit, 0.12), 0.17));
  bar(canvas, const Rect.fromLTRB(-0.34, -0.02, 0.36, 0.62), 0.24, suit);
  canvas.drawLine(const Offset(-0.3, 0.42), const Offset(0.32, 0.42), line(blue, 0.09));
  canvas.drawPath(starPath(const Offset(0.1, 0.2), 0.12), fill(const Color(0xFFFFC62E)));
  final arm = Path()..moveTo(0.26, 0.14)..quadraticBezierTo(0.48, 0.28, 0.46 + step * 0.14, 0.42);
  canvas.drawPath(arm, line(shade(suit, 0.6), 0.25));
  canvas.drawPath(arm, line(suit, 0.17));
  ball(canvas, 0.47 + step * 0.14, 0.45, 0.11, 0.1, blue);
  // Helmet with a face behind the glass
  ball(canvas, 0.02, -0.44, 0.58, 0.54, suit);
  ball(canvas, -0.52, -0.42, 0.11, 0.17, blue);
  const glass = Rect.fromLTRB(-0.32, -0.82, 0.54, -0.1);
  canvas.drawOval(glass.inflate(0.04), fill(shade(blue, 0.3)));
  canvas.drawOval(glass, glossy(glass, const Color(0xFFFFD2A8)));
  canvas.save();
  canvas.clipPath(Path()..addOval(glass));
  canvas.drawPath(
    Path()..moveTo(-0.4, -0.5)..quadraticBezierTo(-0.1, -0.7, 0.1, -0.6)..quadraticBezierTo(0.3, -0.72, 0.6, -0.54)..lineTo(0.6, -1)..lineTo(-0.4, -1)..close(),
    fill(const Color(0xFF8A5530)),
  );
  canvas.restore();
  for (final x in const [-0.02, 0.32]) {
    if (time % pi < 0.1) {
      canvas.drawLine(Offset(x - 0.06, -0.43), Offset(x + 0.06, -0.43), line(kInk, 0.04));
    } else {
      canvas.drawOval(Rect.fromCenter(center: Offset(x, -0.44), width: 0.13, height: 0.18), fill(kInk));
      canvas.drawCircle(Offset(x - 0.02, -0.48), 0.032, fill(Colors.white));
    }
    glow(canvas, Offset(x < 0.1 ? -0.12 : 0.42, -0.31), 0.09, 0.06, const Color(0xBBFF6F86));
  }
  canvas.drawArc(const Rect.fromLTRB(0.05, -0.38, 0.27, -0.22), 0.2, pi - 0.4, false, line(kInk, 0.04));
  canvas.drawArc(glass.deflate(0.07), pi + 0.25, 0.75, false, line(const Color(0xCCFFFFFF), 0.06));
  canvas.drawLine(const Offset(-0.12, -0.95), Offset(-0.18, -1.12 - bob), line(shade(suit, 0.5), 0.06));
  ball(canvas, -0.18, -1.16 - bob, 0.09, 0.09, const Color(0xFFFFC62E));
  canvas.restore();
}
