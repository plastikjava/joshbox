import 'dart:math';
import 'package:flutter/material.dart';
import '../models/gang_types.dart';
import 'gang_brush.dart';
import 'gang_guards.dart';

export 'gang_brush.dart' show kGangInk, starPath;
export 'gang_guards.dart' show drawGuard, kGuardLoop;

const kGemColor = Color(0xFF35C4F0);
const kCoinColor = Color(0xFFFFC22E);

const kBalloonColors = [
  Color(0xFFF5333F),
  Color(0xFF2B86FA),
  Color(0xFF2FBF4A),
  Color(0xFFFFC01A),
  Color(0xFFFF62B0),
  Color(0xFF9A918F),
  Color(0xFF8450F5),
];

final Path _balloonBody = Path()
  ..moveTo(0, 1.05)
  ..cubicTo(-0.55, 0.85, -0.95, 0.35, -0.93, -0.15)
  ..cubicTo(-0.9, -0.74, -0.5, -1.06, 0, -1.06)
  ..cubicTo(0.5, -1.06, 0.9, -0.74, 0.93, -0.15)
  ..cubicTo(0.95, 0.35, 0.55, 0.85, 0, 1.05)
  ..close();

/// Draws a balloon. [health] is the rest of a strong balloon (1 = untouched).
void drawBalloon(
  Canvas canvas,
  BalloonKind kind,
  Offset center,
  double radius, {
  double health = 1,
  double time = 0,
  bool slowed = false,
  bool frozen = false,
}) {
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.scale(radius);
  if (kind == BalloonKind.blimp) {
    _blimp(canvas, health, time);
  } else {
    _balloon(canvas, kind, health, time);
  }
  if (slowed || frozen) {
    final wide = kind == BalloonKind.blimp;
    final ice = Rect.fromCenter(center: Offset.zero, width: wide ? 2.4 : 1.9, height: wide ? 1.55 : 2.12);
    canvas.drawOval(ice, fill(Color(frozen ? 0xB0CDF4FF : 0x66BDEBFF)));
    if (frozen) {
      for (final (x, y, h, lean) in const [(-0.5, 1.0, 0.7, -0.15), (0.0, 1.1, 0.9, 0.0), (0.5, 1.0, 0.65, 0.15)]) {
        iceShard(canvas, x, y, h, lean);
      }
    }
    at(canvas, 0, -0.1, () => snowflake(canvas, 0.55, Colors.white, 0.1), turn: time * 0.6);
  }
  canvas.restore();
}

void _balloon(Canvas canvas, BalloonKind kind, double health, double time) {
  final c = kBalloonColors[kind.index];
  final stone = kind == BalloonKind.stone;
  canvas.rotate(sin(time * 3.2) * 0.1);
  if (!stone) {
    // Curly string
    final s = sin(time * 5) * 0.12;
    final string = Path()
      ..moveTo(0, 1.15)
      ..cubicTo(0.22 + s, 1.35, -0.22 + s, 1.55, s, 1.85);
    canvas.drawPath(string, line(const Color(0xAA3A2A55), 0.07));
    solid(canvas, polygon(const [Offset(-0.19, 1.24), Offset(0.19, 1.24), Offset(0, 0.96)]), c, edge: 0.06);
  }
  canvas.drawPath(_balloonBody, glossy(const Rect.fromLTRB(-0.95, -1.06, 0.95, 1.05), c));

  canvas.save();
  canvas.clipPath(_balloonBody);
  final soft = tint(c, 0.45).withValues(alpha: 0.75);
  switch (kind) {
    case BalloonKind.blue:
      for (final y in const [-0.42, 0.16, 0.7]) {
        canvas.drawPath(Path()..moveTo(-1, y - 0.1)..quadraticBezierTo(0, y + 0.22, 1, y - 0.1), line(soft, 0.17));
      }
    case BalloonKind.green:
      for (final (x, y, r) in const [(-0.45, 0.2, 0.17), (0.15, -0.3, 0.2), (0.55, 0.25, 0.15), (0.02, 0.55, 0.14), (0.6, -0.5, 0.12), (-0.35, -0.72, 0.1)]) {
        canvas.drawCircle(Offset(x, y), r, fill(soft));
      }
    case BalloonKind.yellow:
      for (final (x, y, r) in const [(0.1, 0.1, 0.42), (-0.62, 0.35, 0.2), (0.62, -0.5, 0.2)]) {
        canvas.drawPath(starPath(Offset(x, y), r), fill(const Color(0xCCFFF7C9)));
      }
    case BalloonKind.pink:
      canvas.save();
      canvas.translate(0.05, 0.05);
      canvas.drawPath(_heart(0.42), fill(const Color(0xCCFFE3F1)));
      canvas.restore();
    case BalloonKind.stone:
      for (final (x, y, rx, ry) in const [(0.4, 0.35, 0.24, 0.17), (-0.45, 0.2, 0.17, 0.12), (0.1, -0.55, 0.2, 0.13), (-0.1, 0.72, 0.14, 0.09)]) {
        canvas.drawOval(Rect.fromCenter(center: Offset(x, y), width: rx * 2, height: ry * 2), fill(const Color(0x774A4248)));
        canvas.drawArc(Rect.fromCenter(center: Offset(x, y + 0.02), width: rx * 2, height: ry * 2), 0.2, pi - 0.4, false, line(const Color(0x88FFFFFF), 0.04));
      }
      // The harder it was hit, the more pink shines through
      final cracks = ((1 - health) * 5).ceil();
      for (var i = 0; i < cracks; i++) {
        final a = 0.5 + i * 1.33;
        final crack = Path()
          ..moveTo(cos(a) * 1.0, sin(a) * 1.0)
          ..lineTo(cos(a + 0.3) * 0.68, sin(a + 0.3) * 0.68)
          ..lineTo(cos(a - 0.1) * 0.42, sin(a - 0.1) * 0.42)
          ..lineTo(cos(a + 0.4) * 0.15, sin(a + 0.4) * 0.15);
        canvas.drawPath(crack, line(const Color(0xFF3B2D3A), 0.15));
        canvas.drawPath(crack, line(const Color(0xFFFF8CC6), 0.06));
      }
    default:
      break;
  }
  // Light that comes back from below
  canvas.drawPath(
    Path()..moveTo(-0.25, 0.86)..quadraticBezierTo(0.7, 0.62, 0.78, -0.1),
    line(Colors.white.withValues(alpha: stone ? 0.12 : 0.28), 0.1),
  );
  canvas.restore();
  canvas.drawPath(_balloonBody, line(shade(c, 0.6), 0.075));
  if (!stone) {
    shine(canvas, -0.42, -0.5, 0.3, 0.16, -0.75, 0.88);
    shine(canvas, -0.66, -0.06, 0.09, 0.06, -1.2, 0.7);
  }
}

Path _heart(double r) => Path()
  ..moveTo(0, r * 0.95)
  ..cubicTo(-r * 1.7, -r * 0.2, -r * 0.75, -r * 1.35, 0, -r * 0.4)
  ..cubicTo(r * 0.75, -r * 1.35, r * 1.7, -r * 0.2, 0, r * 0.95)
  ..close();

void _blimp(Canvas canvas, double health, double time) {
  const c = Color(0xFF8450F5);
  // Propeller
  at(canvas, -1.42, 0, () {
    canvas.drawOval(const Rect.fromLTRB(-0.1, -0.5, 0.1, 0.5), fill(const Color(0x55FFFFFF)));
    at(canvas, 0, 0, () => canvas.drawLine(const Offset(0, -0.46), const Offset(0, 0.46), line(const Color(0xFF6E4320), 0.12)), sx: 1, sy: cos(time * 25));
  });
  for (final side in const [-1.0, 1.0]) {
    solid(canvas, polygon([const Offset(-0.7, 0), Offset(-1.3, side * 0.74), Offset(-1.38, side * 0.2)]), const Color(0xFFFFB81F));
  }
  final body = Path()..addOval(const Rect.fromLTRB(-1.2, -0.78, 1.2, 0.78));
  canvas.drawPath(body, glossy(const Rect.fromLTRB(-1.2, -0.78, 1.2, 0.78), c));
  canvas.save();
  canvas.clipPath(body);
  for (final (x, w) in const [(-0.95, 0.14), (-0.55, 0.2), (-0.12, 0.2)]) {
    canvas.drawPath(Path()..moveTo(x, -0.9)..quadraticBezierTo(x - 0.22, 0, x, 0.9), line(const Color(0x66FFD75E), w));
  }
  // Holes and plasters show the damage
  final hurt = ((1 - health) * 5).floor();
  for (final (x, y, turn) in const [(-0.65, -0.3, 0.4), (-0.2, 0.42, -0.5), (-0.85, 0.25, 0.9), (0.05, -0.5, 0.1), (0.55, 0.5, -0.3)].take(hurt)) {
    at(canvas, x, y, () {
      bar(canvas, const Rect.fromLTRB(-0.22, -0.08, 0.22, 0.08), 0.07, const Color(0xFFFFD3A6), edge: 0.035);
      canvas.drawRect(const Rect.fromLTRB(-0.07, -0.07, 0.07, 0.07), fill(const Color(0xFFF2B583)));
    }, turn: turn);
  }
  canvas.restore();
  canvas.drawPath(body, line(shade(c, 0.62), 0.065));
  shine(canvas, -0.25, -0.52, 0.5, 0.1, -0.08, 0.55);
  bar(canvas, const Rect.fromLTRB(-0.42, 0.74, 0.42, 1.08), 0.12, const Color(0xFFC98A4B));
  for (final x in const [-0.22, 0.02, 0.26]) {
    ball(canvas, x, 0.9, 0.08, 0.08, const Color(0xFFBDF0FF), edge: 0.035);
  }
  // A cheeky face that gets angrier
  final angry = health < 0.5;
  for (final x in const [0.38, 0.84]) {
    final rect = Rect.fromCenter(center: Offset(x, -0.14), width: 0.36, height: 0.44);
    canvas.drawOval(rect, vertical(rect, const Color(0xFFDCE2F5), Colors.white));
    canvas.drawOval(rect, line(kGangInk, 0.045));
    canvas.drawCircle(Offset(x + 0.05, -0.1), 0.115, fill(const Color(0xFF1C0F30)));
    canvas.drawCircle(Offset(x + 0.01, -0.15), 0.045, fill(Colors.white));
  }
  if (angry) {
    canvas.drawLine(const Offset(0.2, -0.48), const Offset(0.52, -0.34), line(kGangInk, 0.09));
    canvas.drawLine(const Offset(1.0, -0.46), const Offset(0.72, -0.34), line(kGangInk, 0.09));
    canvas.drawArc(const Rect.fromLTWH(0.4, 0.22, 0.4, 0.3), pi + 0.3, pi - 0.6, false, line(kGangInk, 0.06));
  } else {
    final mouth = Path()..moveTo(0.36, 0.16)..quadraticBezierTo(0.62, 0.62, 0.86, 0.16)..close();
    canvas.drawPath(mouth, fill(const Color(0xFF5A1638)));
    canvas.drawPath(mouth, line(kGangInk, 0.05));
    canvas.drawPath(polygon(const [Offset(0.44, 0.17), Offset(0.58, 0.17), Offset(0.51, 0.29)]), fill(Colors.white));
  }
}

/// The birthday cake at the end of the way. [bites] goes from 0 to 1.
void drawCake(Canvas canvas, Offset center, double radius, {double time = 0, double bites = 0}) {
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.scale(radius);
  glow(canvas, const Offset(0.1, 0.92), 1.5, 0.4, const Color(0x77201038));
  ball(canvas, 0, 0.82, 1.2, 0.3, const Color(0xFFC9D3E6));
  ball(canvas, 0, 0.76, 1.08, 0.23, const Color(0xFFF7FAFF), edge: 0.03);

  void layer(double w, double top, double bottom, Color c, Color icing, int drops) {
    final h = w * 0.24;
    final side = Path()
      ..moveTo(-w, top)
      ..lineTo(-w, bottom)
      ..arcTo(Rect.fromLTRB(-w, bottom - h, w, bottom + h), pi, -pi, false)
      ..lineTo(w, top)
      ..close();
    final r = Rect.fromLTRB(-w, top, w, bottom + h);
    canvas.drawPath(side, Paint()..shader = LinearGradient(colors: [tint(c, 0.35), c, shade(c, 0.3)]).createShader(r));
    canvas.drawPath(side, line(shade(c, 0.6), 0.055));
    final lid = Rect.fromLTRB(-w, top - h, w, top + h);
    // Icing runs down the side
    final run = Path()..moveTo(-w, top);
    for (var i = 0; i < drops; i++) {
      final x0 = -w + 2 * w * i / drops, x1 = -w + 2 * w * (i + 1) / drops, mid = (x0 + x1) / 2;
      final low = top + h * sqrt(max(0, 1 - pow(mid / w, 2))) + 0.1 + (i.isEven ? 0.13 : 0.03);
      run.quadraticBezierTo(mid, low + 0.12, x1, top + h * sqrt(max(0, 1 - pow(x1 / w, 2))) + 0.03);
    }
    run.close();
    canvas.drawPath(run, fill(shade(icing, 0.05)));
    canvas.drawPath(run, line(shade(icing, 0.35), 0.035));
    canvas.drawOval(lid, vertical(lid, tint(icing, 0.5), icing));
    canvas.drawOval(lid, line(shade(icing, 0.35), 0.035));
  }

  layer(0.9, 0.2, 0.68, const Color(0xFFFF9CC8), const Color(0xFFFFF4FA), 9);
  for (var i = 0; i < 7; i++) {
    final a = pi * (0.06 + i * 0.147);
    final c = const [Color(0xFFFF4D5E), Color(0xFFFFC52E), Color(0xFF45D06A), Color(0xFF38B6FF)][i % 4];
    ball(canvas, cos(a) * 0.84, 0.66 + sin(a) * 0.2, 0.075, 0.075, c, edge: 0.03);
  }
  layer(0.58, -0.3, 0.14, const Color(0xFFB9743F), const Color(0xFFFF7DBB), 7);
  for (final (x, y) in const [(-0.46, -0.3), (0.46, -0.3), (0.0, -0.17)]) {
    ball(canvas, x, y - 0.06, 0.12, 0.12, const Color(0xFFF02D3C), edge: 0.035);
    shine(canvas, x - 0.04, y - 0.1, 0.035, 0.02);
  }
  for (final (x, y, c) in const [(-0.24, -0.34, Color(0xFF38B6FF)), (0.24, -0.34, Color(0xFF45D06A)), (0.0, -0.4, Color(0xFFFFC52E))]) {
    bar(canvas, Rect.fromLTRB(x - 0.055, y - 0.42, x + 0.055, y), 0.04, c, edge: 0.03);
    glow(canvas, Offset(x, y - 0.55), 0.3, 0.3, const Color(0x99FFD76B));
    at(canvas, x, y - 0.44, () {
      canvas.drawPath(Path()..moveTo(0, -0.27)..quadraticBezierTo(0.13, -0.06, 0, 0)..quadraticBezierTo(-0.13, -0.06, 0, -0.27), fill(const Color(0xFFFF8A1E)));
      canvas.drawPath(Path()..moveTo(0, -0.16)..quadraticBezierTo(0.06, -0.04, 0, 0)..quadraticBezierTo(-0.06, -0.04, 0, -0.16), fill(const Color(0xFFFFF3B0)));
    }, turn: sin(time * 8 + x * 9) * 0.14, sx: 1, sy: 1 + sin(time * 11 + x * 5) * 0.12);
  }
  if (bites > 0) {
    // The more hearts are lost, the more cake is missing
    final n = (bites * 5).ceil();
    for (final (x, y, r) in const [(0.82, 0.42, 0.24), (0.5, -0.02, 0.2), (0.55, 0.5, 0.26), (0.78, 0.18, 0.24), (0.2, 0.36, 0.3)].take(n)) {
      canvas.drawCircle(Offset(x, y), r, fill(const Color(0xFF6B3A1E)));
      canvas.drawCircle(Offset(x + 0.03, y + 0.03), r * 0.85, fill(const Color(0xFF955A30)));
      for (var i = 0; i < 4; i++) {
        canvas.drawCircle(Offset(x, y) + Offset.fromDirection(i * 1.7, r * 0.5), 0.028, fill(const Color(0xFFD79A5E)));
      }
    }
  }
  canvas.restore();
}

/// The golden egg on its way out of the nest.
void drawEgg(Canvas canvas, Offset o, double r, int tier) {
  final c = tier >= 3 ? const Color(0xFF7BE6FF) : kCoinColor;
  canvas.save();
  canvas.translate(o.dx, o.dy);
  canvas.scale(r);
  glow(canvas, Offset.zero, 1.9, 1.9, c.withValues(alpha: 0.5));
  if (tier >= 3) {
    drawGem(canvas, Offset.zero, 1.1);
  } else {
    ball(canvas, 0, 0, 0.8, 1, c, edge: 0.1);
    shine(canvas, -0.28, -0.42, 0.2, 0.1);
  }
  canvas.restore();
}

void drawCoin(Canvas canvas, Offset c, double r) {
  canvas.save();
  canvas.translate(c.dx, c.dy);
  canvas.scale(r);
  canvas.drawCircle(const Offset(0, 0.1), 0.95, fill(const Color(0xFF9A5B0A)));
  ball(canvas, 0, -0.03, 0.94, 0.94, kCoinColor, edge: 0.12);
  canvas.drawCircle(const Offset(0, -0.03), 0.66, line(const Color(0xFFDB8C10), 0.1));
  canvas.drawPath(starPath(const Offset(0, -0.02), 0.52), fill(const Color(0xFFFFF3B8)));
  shine(canvas, -0.44, -0.52, 0.22, 0.1);
  canvas.restore();
}

void drawGem(Canvas canvas, Offset c, double r) {
  canvas.save();
  canvas.translate(c.dx, c.dy);
  canvas.scale(r);
  final outline = polygon(const [Offset(-0.55, -0.7), Offset(0.55, -0.7), Offset(1, -0.15), Offset(0, 0.95), Offset(-1, -0.15)]);
  canvas.drawPath(outline, fill(kGemColor));
  for (final (points, color) in const [
    ([Offset(-0.55, -0.7), Offset(-0.4, -0.15), Offset(-1, -0.15)], Color(0xFF6FE0FF)),
    ([Offset(-0.55, -0.7), Offset(0.55, -0.7), Offset(0.4, -0.15), Offset(-0.4, -0.15)], Color(0xFFD5F8FF)),
    ([Offset(0.55, -0.7), Offset(1, -0.15), Offset(0.4, -0.15)], Color(0xFF38BDF0)),
    ([Offset(-1, -0.15), Offset(-0.4, -0.15), Offset(0, 0.95)], Color(0xFF45CBF7)),
    ([Offset(-0.4, -0.15), Offset(0.4, -0.15), Offset(0, 0.95)], Color(0xFF8DEBFF)),
    ([Offset(0.4, -0.15), Offset(1, -0.15), Offset(0, 0.95)], Color(0xFF1D94D6)),
  ]) {
    canvas.drawPath(polygon(points), fill(color));
  }
  canvas.drawPath(outline, line(const Color(0xFF14547F), 0.14));
  shine(canvas, -0.18, -0.48, 0.2, 0.06, -0.2, 0.95);
  canvas.restore();
}

void drawHeart(Canvas canvas, Offset c, double r) {
  canvas.save();
  canvas.translate(c.dx, c.dy);
  canvas.scale(r);
  solid(canvas, _heart(1), const Color(0xFFF5333F), edge: 0.14);
  shine(canvas, -0.48, -0.42, 0.2, 0.12);
  canvas.restore();
}

void drawConfettiCannon(Canvas canvas, Offset c, double r) {
  canvas.save();
  canvas.translate(c.dx, c.dy);
  canvas.scale(r);
  final cone = polygon(const [Offset(-0.88, 0.88), Offset(-0.34, -0.36), Offset(0.36, 0.3)]);
  solid(canvas, cone, const Color(0xFFFFB81F), edge: 0.07);
  canvas.save();
  canvas.clipPath(cone);
  for (final k in const [0.25, 0.55, 0.85]) {
    canvas.drawLine(Offset(-0.88 + k * 0.4, 0.88 - k * 1.5), Offset(-0.88 + k * 1.5, 0.88 - k * 0.3), line(const Color(0xFFF5487F), 0.12));
  }
  canvas.restore();
  at(canvas, 0.01, -0.03, () => ball(canvas, 0, 0, 0.5, 0.18, const Color(0xFF8E2F6E), edge: 0.06), turn: 0.76);
  for (final (x, y, i, turn) in const [(0.1, -0.68, 0, 0.3), (0.52, -0.5, 1, 1.0), (0.82, 0.02, 2, 0.6), (0.4, -0.98, 3, 0.1), (0.95, -0.52, 4, 1.3), (-0.2, -0.9, 6, 0.8)]) {
    at(canvas, x, y, () => bar(canvas, const Rect.fromLTRB(-0.13, -0.08, 0.13, 0.08), 0.03, kBalloonColors[i], edge: 0.035), turn: turn);
  }
  canvas.drawPath(starPath(const Offset(0.62, -0.92), 0.17), fill(const Color(0xFFFFE45C)));
  canvas.restore();
}

enum GangIcon { coin, gem, heart, cake, piggy, confetti }

class GangIconPainter extends CustomPainter {
  final GangIcon icon;
  const GangIconPainter(this.icon);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero), r = size.shortestSide / 2;
    switch (icon) {
      case GangIcon.coin:
        drawCoin(canvas, c, r * 0.9);
      case GangIcon.gem:
        drawGem(canvas, c, r * 0.88);
      case GangIcon.heart:
        drawHeart(canvas, c + Offset(0, r * 0.15), r * 0.82);
      case GangIcon.cake:
        drawCake(canvas, c + Offset(0, r * 0.12), r * 0.78);
      case GangIcon.confetti:
        drawConfettiCannon(canvas, c, r * 0.9);
      case GangIcon.piggy:
        canvas.save();
        canvas.translate(c.dx, c.dy);
        canvas.scale(r * 0.9);
        const pink = Color(0xFFFF93B6);
        for (final x in const [-0.48, 0.42]) {
          bar(canvas, Rect.fromLTRB(x - 0.17, 0.4, x + 0.17, 0.9), 0.12, shade(pink, 0.12));
        }
        ball(canvas, 0, 0.1, 0.88, 0.64, pink);
        solid(canvas, polygon(const [Offset(0.12, -0.44), Offset(0.28, -0.88), Offset(0.6, -0.42)]), pink);
        ball(canvas, 0.76, 0.14, 0.2, 0.25, const Color(0xFFFF7AA6));
        canvas.drawOval(const Rect.fromLTRB(0.68, 0.04, 0.74, 0.2), fill(const Color(0xFF9A2F5E)));
        canvas.drawOval(const Rect.fromLTRB(0.8, 0.04, 0.86, 0.2), fill(const Color(0xFF9A2F5E)));
        canvas.drawCircle(const Offset(0.38, -0.12), 0.11, fill(kGangInk));
        canvas.drawCircle(const Offset(0.35, -0.16), 0.04, fill(Colors.white));
        shine(canvas, -0.42, -0.24, 0.22, 0.09, -0.5, 0.6);
        canvas.drawLine(const Offset(-0.3, -0.42), const Offset(0.02, -0.46), line(const Color(0xFF7A2148), 0.12));
        canvas.restore();
        drawCoin(canvas, c + Offset(-r * 0.12, -r * 0.7), r * 0.28);
    }
  }

  @override
  bool shouldRepaint(covariant GangIconPainter old) => old.icon != icon;
}

class GuardPainter extends CustomPainter {
  final GuardKind kind;
  final int tier;
  final int level;

  /// Lets the picture move, e.g. to show an attack.
  final Animation<double>? clock;
  const GuardPainter(this.kind, {this.tier = 0, this.level = 1, this.clock}) : super(repaint: clock);

  @override
  void paint(Canvas canvas, Size size) {
    final t = clock?.value ?? 0;
    drawGuard(
      canvas, kind, size.center(Offset(0, size.shortestSide * (tier > 0 ? 0.07 : 0.0))), size.shortestSide * (tier > 0 ? 0.33 : 0.4),
      tier: tier,
      level: level,
      time: clock == null ? 1 : t * 6,
      attack: clock == null ? 0 : ((t * 6 % 1.5) / 0.45).clamp(0, 1),
    );
  }

  @override
  bool shouldRepaint(covariant GuardPainter old) =>
      old.kind != kind || old.tier != tier || old.level != level || old.clock != clock;
}
