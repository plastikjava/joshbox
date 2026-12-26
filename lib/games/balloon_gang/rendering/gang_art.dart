import 'dart:math';
import 'package:flutter/material.dart';
import '../models/gang_types.dart';

const kGangInk = Color(0xFF3A2A55);
const kGemColor = Color(0xFF35C4F0);
const kCoinColor = Color(0xFFFFC22E);

const kBalloonColors = [
  Color(0xFFF2494F),
  Color(0xFF3E8DF5),
  Color(0xFF45BE55),
  Color(0xFFFFC629),
  Color(0xFFFF7DBB),
  Color(0xFF9A8F8A),
  Color(0xFF8B5CF0),
];

const kGuardColors = {
  GuardKind.hedgehog: Color(0xFFB0774A),
  GuardKind.octopus: Color(0xFFB678F0),
  GuardKind.penguin: Color(0xFF3F67B5),
  GuardKind.chicken: Color(0xFFFFA63D),
  GuardKind.raccoon: Color(0xFF8D97A8),
  GuardKind.owl: Color(0xFFC98B4E),
};

Paint _fill(Color c) => Paint()..color = c;
Paint _line([double w = 0.08, Color c = kGangInk]) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

void _shape(Canvas canvas, Path path, Color c, [double w = 0.08]) {
  canvas.drawPath(path, _fill(c));
  canvas.drawPath(path, _line(w));
}

void _oval(Canvas canvas, double x, double y, double rx, double ry, Color c, {bool outline = true}) {
  final rect = Rect.fromCenter(center: Offset(x, y), width: rx * 2, height: ry * 2);
  canvas.drawOval(rect, _fill(c));
  if (outline) canvas.drawOval(rect, _line());
}

Path starPath(Offset c, double r, {int points = 5, double inner = 0.5}) => Path()
  ..addPolygon([
    for (var i = 0; i < points * 2; i++)
      c + Offset.fromDirection(-pi / 2 + i * pi / points, i.isEven ? r : r * inner),
  ], true);

void _eyes(Canvas canvas, double y, double dx, double r, {double look = 0}) {
  for (final side in const [-1, 1]) {
    canvas.drawCircle(Offset(side * dx, y), r, _fill(kGangInk));
    canvas.drawCircle(Offset(side * dx + r * (0.3 + look * 0.2), y - r * 0.35), r * 0.38, _fill(Colors.white));
  }
}

void _cheeks(Canvas canvas, double y, double dx) {
  for (final side in const [-1, 1]) {
    _oval(canvas, side * dx, y, 0.12, 0.08, const Color(0x88FF7D90), outline: false);
  }
}

/// Draws a hero about [radius] around [center]. [kick] (0-1) is the hop of a shot.
void drawGuard(
  Canvas canvas,
  GuardKind kind,
  Offset center,
  double radius, {
  int tier = 0,
  int level = 1,
  double kick = 0,
  double time = 0,
  bool lookLeft = false,
}) {
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.scale(radius);

  // The stand shows the permanent level: wood, silver, gold
  final stand = level >= 10
      ? const Color(0xFFFFCB3A)
      : (level >= 5 ? const Color(0xFFD5DEEA) : const Color(0xFFC99A66));
  _oval(canvas, 0, 0.86, 0.86, 0.26, stand);

  canvas.save();
  final breathe = sin(time * 3 + kind.index) * 0.02;
  canvas.translate(0, 0.85);
  canvas.scale((lookLeft ? -1 : 1) * (1 - kick * 0.1 - breathe), 1 + kick * 0.16 + breathe);
  canvas.translate(0, -0.85);
  switch (kind) {
    case GuardKind.hedgehog:
      _shape(canvas, starPath(const Offset(0, 0), 1.02, points: 15, inner: 0.78), const Color(0xFF8A5A3A));
      _oval(canvas, -0.3, 0.8, 0.2, 0.12, const Color(0xFFE9B98A));
      _oval(canvas, 0.3, 0.8, 0.2, 0.12, const Color(0xFFE9B98A));
      _oval(canvas, 0.05, 0.2, 0.64, 0.58, const Color(0xFFFFE2BF));
      _eyes(canvas, 0.1, 0.26, 0.12);
      _cheeks(canvas, 0.34, 0.42);
      _oval(canvas, 0.05, 0.3, 0.12, 0.1, kGangInk, outline: false);
      canvas.drawArc(const Rect.fromLTWH(-0.13, 0.36, 0.36, 0.2), 0.2, pi - 0.4, false, _line(0.06));
    case GuardKind.octopus:
      for (var i = 0; i < 5; i++) {
        final x = -0.68 + i * 0.34;
        _oval(canvas, x, 0.62 + sin(time * 4 + i) * 0.04, 0.19, 0.27, const Color(0xFF9A55DB));
      }
      _oval(canvas, 0, -0.08, 0.82, 0.78, const Color(0xFFC08AF7));
      _oval(canvas, -0.42, -0.5, 0.13, 0.09, const Color(0x99FFFFFF), outline: false);
      _oval(canvas, -0.27, 0.0, 0.22, 0.25, Colors.white);
      _oval(canvas, 0.27, 0.0, 0.22, 0.25, Colors.white);
      _eyes(canvas, 0.03, 0.25, 0.13);
      _cheeks(canvas, 0.34, 0.5);
      _oval(canvas, 0, 0.4, 0.1, 0.1 + kick * 0.06, const Color(0xFF6B2FA8), outline: false);
    case GuardKind.penguin:
      _oval(canvas, -0.28, 0.84, 0.22, 0.11, const Color(0xFFFFA12E));
      _oval(canvas, 0.28, 0.84, 0.22, 0.11, const Color(0xFFFFA12E));
      for (final side in const [-1.0, 1.0]) {
        canvas.save();
        canvas.translate(side * 0.68, 0.15);
        canvas.rotate(-side * (0.35 + kick * 1.3));
        _oval(canvas, 0, 0.12, 0.15, 0.4, const Color(0xFF2F4F94));
        canvas.restore();
      }
      _oval(canvas, 0, -0.02, 0.74, 0.88, const Color(0xFF3F67B5));
      _oval(canvas, 0, 0.3, 0.5, 0.5, Colors.white, outline: false);
      _oval(canvas, -0.22, -0.26, 0.27, 0.3, Colors.white, outline: false);
      _oval(canvas, 0.22, -0.26, 0.27, 0.3, Colors.white, outline: false);
      _eyes(canvas, -0.24, 0.22, 0.12);
      _shape(canvas, Path()..addPolygon(const [Offset(-0.15, -0.08), Offset(0.15, -0.08), Offset(0, 0.1)], true), const Color(0xFFFFA12E), 0.06);
      _shape(
        canvas,
        Path()..addRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-0.64, 0.14, 0.64, 0.32), const Radius.circular(0.09))),
        const Color(0xFFF2545B),
        0.06,
      );
    case GuardKind.chicken:
      _oval(canvas, -0.22, 0.84, 0.17, 0.09, const Color(0xFFFFA12E));
      _oval(canvas, 0.22, 0.84, 0.17, 0.09, const Color(0xFFFFA12E));
      for (final (x, y, r) in const [(-0.2, -0.78, 0.16), (0.2, -0.78, 0.16), (0.0, -0.88, 0.19)]) {
        _oval(canvas, x, y, r, r, const Color(0xFFF2494F));
      }
      _oval(canvas, 0, 0.04, 0.78, 0.8, const Color(0xFFFFFBF0));
      _oval(canvas, -0.66, 0.24, 0.18, 0.32, const Color(0xFFFFE9C4));
      _oval(canvas, 0.66, 0.24, 0.18, 0.32, const Color(0xFFFFE9C4));
      _eyes(canvas, -0.16, 0.28, 0.11);
      _cheeks(canvas, 0.08, 0.45);
      _oval(canvas, 0, 0.24, 0.09, 0.13, const Color(0xFFF2494F), outline: false);
      _shape(canvas, Path()..addPolygon(const [Offset(-0.18, -0.02), Offset(0.18, -0.02), Offset(0, 0.2)], true), const Color(0xFFFFB02E), 0.06);
    case GuardKind.raccoon:
      for (final side in const [-1.0, 1.0]) {
        _oval(canvas, side * 0.56, -0.62, 0.24, 0.26, const Color(0xFF8D97A8));
        _oval(canvas, side * 0.56, -0.6, 0.11, 0.13, const Color(0xFF5A6273), outline: false);
      }
      _oval(canvas, 0, 0.02, 0.84, 0.82, const Color(0xFFA9B3C4));
      for (final side in const [-1.0, 1.0]) {
        canvas.save();
        canvas.translate(side * 0.34, -0.04);
        canvas.rotate(side * 0.35);
        _oval(canvas, 0, 0, 0.36, 0.24, const Color(0xFF525B6E), outline: false);
        canvas.restore();
      }
      _oval(canvas, 0, 0.36, 0.38, 0.3, Colors.white, outline: false);
      for (final side in const [-1, 1]) {
        canvas.drawCircle(Offset(side * 0.3, -0.04), 0.15, _fill(Colors.white));
      }
      _eyes(canvas, -0.03, 0.3, 0.1);
      _oval(canvas, 0, 0.24, 0.12, 0.09, kGangInk, outline: false);
      canvas.drawArc(const Rect.fromLTWH(-0.16, 0.3, 0.32, 0.2), 0.2, pi - 0.4, false, _line(0.06));
      // Paint splashes on the fur
      _oval(canvas, -0.5, 0.5, 0.12, 0.09, const Color(0xFFFF7DBB), outline: false);
      _oval(canvas, 0.52, 0.48, 0.09, 0.09, const Color(0xFF45D0E8), outline: false);
    case GuardKind.owl:
      for (final side in const [-1.0, 1.0]) {
        _shape(
          canvas,
          Path()..addPolygon([Offset(side * 0.72, -0.92), Offset(side * 0.2, -0.66), Offset(side * 0.7, -0.3)], true),
          const Color(0xFF9A6236),
        );
      }
      _oval(canvas, 0, 0.06, 0.78, 0.82, const Color(0xFFC98B4E));
      _oval(canvas, -0.68, 0.24, 0.17 + kick * 0.1, 0.42, const Color(0xFF9A6236));
      _oval(canvas, 0.68, 0.24, 0.17 + kick * 0.1, 0.42, const Color(0xFF9A6236));
      _oval(canvas, 0, 0.46, 0.42, 0.36, const Color(0xFFFFE3B8), outline: false);
      for (final (x, y) in const [(-0.16, 0.42), (0.16, 0.42), (0.0, 0.58)]) {
        canvas.drawArc(Rect.fromCircle(center: Offset(x, y), radius: 0.1), 0, pi, false, _line(0.05, const Color(0xFF9A6236)));
      }
      _oval(canvas, -0.3, -0.18, 0.32, 0.32, const Color(0xFFFFD85A));
      _oval(canvas, 0.3, -0.18, 0.32, 0.32, const Color(0xFFFFD85A));
      _eyes(canvas, -0.16, 0.28, 0.17);
      _shape(canvas, Path()..addPolygon(const [Offset(-0.12, 0.0), Offset(0.12, 0.0), Offset(0, 0.22)], true), const Color(0xFFFF9A2E), 0.06);
  }

  if (tier >= GuardKind.maxTier) {
    _shape(
      canvas,
      Path()
        ..addPolygon(const [
          Offset(-0.38, -0.74), Offset(-0.46, -1.18), Offset(-0.2, -0.98), Offset(0, -1.28),
          Offset(0.2, -0.98), Offset(0.46, -1.18), Offset(0.38, -0.74),
        ], true),
      const Color(0xFFFFCB3A),
      0.07,
    );
  }
  canvas.restore();

  for (var i = 0; i < tier; i++) {
    _shape(canvas, starPath(Offset((i - (tier - 1) / 2) * 0.46, 0.94), 0.25), const Color(0xFFFFE14D), 0.06);
  }
  canvas.restore();
}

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
  final color = kBalloonColors[kind.index];

  if (kind == BalloonKind.blimp) {
    _shape(canvas, Path()..addPolygon(const [Offset(-0.7, 0), Offset(-1.25, -0.6), Offset(-1.25, 0.6)], true), const Color(0xFFFFC629));
    _oval(canvas, 0, 0, 1.1, 0.74, color);
    canvas.save();
    canvas.clipPath(Path()..addOval(Rect.fromCenter(center: Offset.zero, width: 2.2, height: 1.48)));
    canvas.drawRect(const Rect.fromLTRB(-0.35, -1, -0.1, 1), _fill(const Color(0x55FFFFFF)));
    canvas.drawRect(const Rect.fromLTRB(-0.85, -1, -0.65, 1), _fill(const Color(0x55FFFFFF)));
    canvas.restore();
    _shape(canvas, Path()..addRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-0.4, 0.66, 0.4, 0.98), const Radius.circular(0.12))), const Color(0xFFC99A66));
    // A cheeky face
    _oval(canvas, 0.3, -0.12, 0.17, 0.2, Colors.white);
    _oval(canvas, 0.72, -0.12, 0.17, 0.2, Colors.white);
    canvas.drawCircle(const Offset(0.35, -0.08), 0.09, _fill(kGangInk));
    canvas.drawCircle(const Offset(0.77, -0.08), 0.09, _fill(kGangInk));
    canvas.drawArc(const Rect.fromLTWH(0.32, 0.05, 0.42, 0.32), 0.2, pi - 0.5, false, _line());
  } else {
    canvas.rotate(sin(time * 4) * 0.09);
    canvas.drawPath(
      Path()
        ..moveTo(0, 1.1)
        ..quadraticBezierTo(0.25, 1.35, 0, 1.6),
      _line(0.09),
    );
    final body = Path()
      ..moveTo(0, 1.05)
      ..cubicTo(-0.6, 0.8, -0.95, 0.3, -0.92, -0.15)
      ..cubicTo(-0.9, -0.72, -0.5, -1.05, 0, -1.05)
      ..cubicTo(0.5, -1.05, 0.9, -0.72, 0.92, -0.15)
      ..cubicTo(0.95, 0.3, 0.6, 0.8, 0, 1.05)
      ..close();
    _shape(canvas, Path()..addPolygon(const [Offset(-0.2, 1.24), Offset(0.2, 1.24), Offset(0, 0.95)], true), color, 0.09);
    _shape(canvas, body, color, 0.11);
    if (kind == BalloonKind.stone) {
      _oval(canvas, 0.35, 0.35, 0.18, 0.13, const Color(0xFF7F7570), outline: false);
      _oval(canvas, -0.45, 0.1, 0.13, 0.1, const Color(0xFF7F7570), outline: false);
      final cracks = ((1 - health) * 4).ceil();
      for (var i = 0; i < cracks; i++) {
        final a = 0.6 + i * 1.7;
        canvas.drawPath(
          Path()
            ..moveTo(cos(a) * 0.85, sin(a) * 0.85)
            ..lineTo(cos(a + 0.35) * 0.55, sin(a + 0.35) * 0.55)
            ..lineTo(cos(a) * 0.25, sin(a) * 0.25),
          _line(0.09),
        );
      }
    }
    canvas.save();
    canvas.translate(-0.4, -0.5);
    canvas.rotate(-0.6);
    _oval(canvas, 0, 0, 0.24, 0.14, const Color(0xAAFFFFFF), outline: false);
    canvas.restore();
  }

  if (slowed || frozen) {
    _oval(canvas, 0, 0, kind == BalloonKind.blimp ? 1.1 : 0.95, kind == BalloonKind.blimp ? 0.74 : 1.05,
        Color(frozen ? 0x99C9F1FF : 0x55C9F1FF), outline: false);
    for (var i = 0; i < 3; i++) {
      final a = i * pi / 3;
      canvas.drawLine(Offset(cos(a), sin(a)) * 0.42, Offset(-cos(a), -sin(a)) * 0.42, _line(0.11, Colors.white));
    }
  }
  canvas.restore();
}

/// The birthday cake at the end of the way. [bites] goes from 0 to 1.
void drawCake(Canvas canvas, Offset center, double radius, {double time = 0, double bites = 0}) {
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.scale(radius);
  _oval(canvas, 0, 0.72, 1.1, 0.26, Colors.white);
  void layer(double w, double top, double bottom, Color c) {
    _shape(
      canvas,
      Path()..addRRect(RRect.fromRectAndRadius(Rect.fromLTRB(-w, top, w, bottom), const Radius.circular(0.16))),
      c,
    );
  }

  layer(0.84, 0.05, 0.75, const Color(0xFFFFB3D1));
  layer(0.56, -0.5, 0.08, const Color(0xFFFFF1D6));
  for (var i = 0; i < 6; i++) {
    _oval(canvas, -0.7 + i * 0.28, 0.12, 0.13, 0.13, Colors.white, outline: false);
  }
  for (var i = 0; i < 4; i++) {
    _oval(canvas, -0.42 + i * 0.28, -0.44, 0.13, 0.12, const Color(0xFFFF7DBB), outline: false);
  }
  for (final (x, c) in const [(-0.3, Color(0xFF3E8DF5)), (0.0, Color(0xFF45BE55)), (0.3, Color(0xFFF2494F))]) {
    canvas.drawLine(Offset(x, -0.56), Offset(x, -0.86), _line(0.12, c));
    _oval(canvas, x, -1.0 + sin(time * 9 + x * 9) * 0.02, 0.07, 0.12, const Color(0xFFFFB92E), outline: false);
  }
  if (bites > 0) {
    // The more hearts are lost, the more cake is missing
    canvas.drawCircle(Offset(0.84, 0.32), 0.12 + bites * 0.55, _fill(const Color(0xFFB86F4A)));
    canvas.drawCircle(Offset(0.96, 0.28), 0.06 + bites * 0.5, _fill(const Color(0xFF8E5233)));
  }
  canvas.restore();
}

void drawCoin(Canvas canvas, Offset c, double r) {
  canvas.drawCircle(c, r, _fill(kCoinColor));
  canvas.drawCircle(c, r * 0.68, _fill(const Color(0xFFFFDD6B)));
  canvas.drawPath(starPath(c, r * 0.5), _fill(const Color(0xFFE89A12)));
  canvas.drawCircle(c, r, _line(r * 0.16));
}

void drawGem(Canvas canvas, Offset c, double r) {
  Offset p(double x, double y) => c + Offset(x, y) * r;
  final outline = Path()..addPolygon([p(-0.55, -0.7), p(0.55, -0.7), p(1, -0.15), p(0, 0.95), p(-1, -0.15)], true);
  canvas.drawPath(outline, _fill(kGemColor));
  canvas.drawPath(Path()..addPolygon([p(-0.55, -0.7), p(0.55, -0.7), p(0.4, -0.15), p(-0.4, -0.15)], true), _fill(const Color(0xFFB9F1FF)));
  canvas.drawPath(Path()..addPolygon([p(-0.4, -0.15), p(0.4, -0.15), p(0, 0.95)], true), _fill(const Color(0xFF7BE0FB)));
  canvas.drawPath(outline, _line(r * 0.16));
}

void drawHeart(Canvas canvas, Offset c, double r) {
  final path = Path()
    ..moveTo(c.dx, c.dy + r * 0.9)
    ..cubicTo(c.dx - r * 1.7, c.dy - r * 0.2, c.dx - r * 0.7, c.dy - r * 1.4, c.dx, c.dy - r * 0.4)
    ..cubicTo(c.dx + r * 0.7, c.dy - r * 1.4, c.dx + r * 1.7, c.dy - r * 0.2, c.dx, c.dy + r * 0.9)
    ..close();
  canvas.drawPath(path, _fill(const Color(0xFFF2494F)));
  canvas.drawPath(path, _line(r * 0.16));
}

void drawConfettiCannon(Canvas canvas, Offset c, double r) {
  canvas.save();
  canvas.translate(c.dx, c.dy);
  canvas.scale(r);
  _shape(canvas, Path()..addPolygon(const [Offset(-0.85, 0.85), Offset(-0.3, -0.35), Offset(0.35, 0.3)], true), const Color(0xFFFFC629));
  _oval(canvas, 0.02, -0.02, 0.44, 0.16, const Color(0xFFFF7DBB), outline: false);
  for (final (x, y, i) in const [(0.1, -0.75, 0), (0.55, -0.55, 1), (0.8, -0.05, 2), (0.45, -0.95, 4), (0.95, -0.5, 6)]) {
    canvas.drawCircle(Offset(x, y), 0.13, _fill(kBalloonColors[i]));
  }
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
        drawCoin(canvas, c, r * 0.88);
      case GangIcon.gem:
        drawGem(canvas, c, r * 0.88);
      case GangIcon.heart:
        drawHeart(canvas, c + Offset(0, r * 0.15), r * 0.82);
      case GangIcon.cake:
        drawCake(canvas, c + Offset(0, r * 0.05), r * 0.85);
      case GangIcon.confetti:
        drawConfettiCannon(canvas, c, r * 0.9);
      case GangIcon.piggy:
        canvas.save();
        canvas.translate(c.dx, c.dy);
        canvas.scale(r * 0.9);
        const pink = Color(0xFFFFA3BF);
        for (final x in const [-0.45, 0.4]) {
          _oval(canvas, x, 0.62, 0.16, 0.24, pink);
        }
        _shape(canvas, Path()..addPolygon(const [Offset(0.2, -0.42), Offset(0.34, -0.85), Offset(0.62, -0.4)], true), pink);
        _oval(canvas, 0, 0.08, 0.85, 0.6, pink);
        _oval(canvas, 0.72, 0.12, 0.2, 0.24, const Color(0xFFFF86AB));
        canvas.drawCircle(const Offset(0.38, -0.12), 0.09, _fill(kGangInk));
        canvas.drawLine(const Offset(-0.3, -0.36), const Offset(0.02, -0.4), _line(0.12));
        canvas.restore();
        drawCoin(canvas, c + Offset(-r * 0.12, -r * 0.68), r * 0.26);
    }
  }

  @override
  bool shouldRepaint(covariant GangIconPainter old) => old.icon != icon;
}

class GuardPainter extends CustomPainter {
  final GuardKind kind;
  final int tier;
  final int level;
  const GuardPainter(this.kind, {this.tier = 0, this.level = 1});

  @override
  void paint(Canvas canvas, Size size) =>
      drawGuard(canvas, kind, size.center(Offset(0, size.shortestSide * 0.04)), size.shortestSide * 0.4, tier: tier, level: level);

  @override
  bool shouldRepaint(covariant GuardPainter old) => old.kind != kind || old.tier != tier || old.level != level;
}
