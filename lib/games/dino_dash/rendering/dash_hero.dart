import 'dart:math';
import 'package:flutter/material.dart';
import '../../../core/app_theme.dart';

/// Everything about the hero that changes from frame to frame.
class DashPose {
  final double run; // running cycle in radians
  final double time;
  final bool airborne;
  final bool sliding;
  final double lean; // -1 left .. 1 right
  final bool happy;
  final bool sad;
  final bool waving;
  final bool standing;

  const DashPose({
    this.run = 0,
    this.time = 0,
    this.airborne = false,
    this.sliding = false,
    this.lean = 0,
    this.happy = false,
    this.sad = false,
    this.waving = false,
    this.standing = false,
  });
}

const _ink = Color(0xFF2B2140);
const double _outline = 0.045;

Color _dark(Color c, [double t = 0.3]) => Color.lerp(c, _ink, t)!;
Color _light(Color c, [double t = 0.35]) => Color.lerp(c, Colors.white, t)!;

void _shape(Canvas canvas, Path path, Color color, {Color? top}) {
  final paint = Paint()..color = color;
  if (top != null) {
    paint.shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [top, color],
    ).createShader(path.getBounds());
  }
  canvas.drawPath(path, paint);
  canvas.drawPath(
    path,
    Paint()
      ..color = _dark(color, 0.55)
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = _outline,
  );
}

Path _oval(double cx, double cy, double w, double h) =>
    Path()..addOval(Rect.fromCenter(center: Offset(cx, cy), width: w, height: h));

Path _rounded(double cx, double cy, double w, double h, double r) => Path()
  ..addRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(cx, cy), width: w, height: h), Radius.circular(r)));

Path _spike(double cx, double base, double w, double h) => Path()
  ..moveTo(cx - w / 2, base)
  ..quadraticBezierTo(cx - w * 0.2, base - h * 0.5, cx, base - h)
  ..quadraticBezierTo(cx + w * 0.2, base - h * 0.5, cx + w / 2, base)
  ..quadraticBezierTo(cx, base + h * 0.2, cx - w / 2, base)
  ..close();

/// Draws the dino in metres: the feet stand on (0, 0), the head ends near y = -1.7.
/// [front] shows the face (menus, start, finish), otherwise it is seen from behind.
void drawDashHero(Canvas canvas, DashSkinId skin, DashPose pose, {bool front = false}) {
  canvas.save();
  final running = !pose.airborne && !pose.sliding && !pose.standing;
  final bob = running ? sin(pose.run * 2).abs() * 0.07 : (pose.standing ? sin(pose.time * 2.4) * 0.012 : 0.0);
  canvas.rotate(pose.lean * 0.16);
  if (pose.sliding) canvas.scale(1.16, 0.52);
  if (pose.airborne) canvas.scale(0.96, 1.05);

  _legs(canvas, skin, pose);
  canvas.translate(0, -bob);
  if (front) {
    _drawFront(canvas, skin, pose);
  } else {
    _drawBack(canvas, skin, pose);
  }
  canvas.restore();
}

void _legs(Canvas canvas, DashSkinId skin, DashPose pose) {
  final color = _dark(skin.primary, 0.12);
  for (final side in const [-1.0, 1.0]) {
    final swing = pose.standing ? 0.0 : sin(pose.run + (side > 0 ? pi : 0));
    final lift = pose.airborne ? 0.16 + side * 0.05 : max(0.0, swing) * 0.26;
    final x = side * 0.23;
    _shape(canvas, _rounded(x, -0.25 - lift / 2, 0.27, 0.4 - lift * 0.4, 0.13), color);
    _shape(canvas, _oval(x + side * 0.02, -0.07 - lift, 0.37, 0.2 + lift * 0.35), color, top: skin.primary);
    if (lift > 0.09) {
      canvas.drawPath(_oval(x + side * 0.02, -0.05 - lift, 0.22, 0.1 + lift * 0.2), Paint()..color = _light(color, 0.45));
    }
  }
}

void _arm(Canvas canvas, DashSkinId skin, double side, double angle) {
  canvas.save();
  canvas.translate(side * 0.4, -0.82);
  canvas.rotate(-side * angle);
  _shape(canvas, _rounded(0, 0.13, 0.19, 0.36, 0.095), skin.primary);
  canvas.restore();
}

void _arms(Canvas canvas, DashSkinId skin, DashPose pose) {
  for (final side in const [-1.0, 1.0]) {
    var angle = 0.7 + (pose.standing ? 0.0 : sin(pose.run + (side > 0 ? 0 : pi)) * 0.45);
    if (pose.airborne || pose.happy || pose.sliding) angle = 2.3 + sin(pose.time * 14) * 0.15;
    if (pose.waving && side > 0) angle = 2.4 + sin(pose.time * 9) * 0.4;
    _arm(canvas, skin, side, angle);
  }
}

void _wings(Canvas canvas, DashSkinId skin, DashPose pose) {
  final flap = sin(pose.time * (pose.airborne ? 22 : 6)) * (pose.airborne ? 0.35 : 0.12);
  for (final side in const [-1.0, 1.0]) {
    canvas.save();
    canvas.translate(side * 0.3, -0.9);
    canvas.scale(side, 1);
    canvas.rotate(-0.25 - flap);
    _shape(
      canvas,
      Path()
        ..moveTo(0, 0.12)
        ..quadraticBezierTo(0.3, -0.5, 0.88, -0.42)
        ..quadraticBezierTo(0.72, -0.16, 0.78, 0.08)
        ..quadraticBezierTo(0.56, -0.04, 0.48, 0.2)
        ..quadraticBezierTo(0.28, 0.06, 0, 0.3)
        ..close(),
      skin.secondary,
      top: _light(skin.secondary),
    );
    canvas.restore();
  }
}

void _frill(Canvas canvas, DashSkinId skin) {
  final path = Path();
  for (var i = 0; i < 9; i++) {
    final a = pi + pi * (i / 8);
    path.addOval(Rect.fromCircle(center: Offset(cos(a) * 0.56, -1.22 + sin(a) * 0.54), radius: 0.13));
  }
  _shape(canvas, path, _dark(skin.secondary, 0.1));
  _shape(canvas, _oval(0, -1.26, 1.22, 1.08), skin.secondary, top: _light(skin.secondary));
}

void _horn(Canvas canvas, double x, double y, double tilt, double size) {
  canvas.save();
  canvas.translate(x, y);
  canvas.rotate(tilt);
  _shape(canvas, _spike(0, 0, size * 0.55, size), const Color(0xFFFFF1D6));
  canvas.restore();
}

void _antenna(Canvas canvas, DashSkinId skin, DashPose pose) {
  canvas.drawLine(
    const Offset(0, -1.65),
    const Offset(0, -1.88),
    Paint()
      ..color = const Color(0xFF55657C)
      ..strokeWidth = 0.06,
  );
  final glow = 0.6 + 0.4 * sin(pose.time * 6);
  canvas.drawCircle(const Offset(0, -1.93), 0.14, Paint()..color = skin.secondary.withValues(alpha: 0.35 * glow));
  _shape(canvas, _oval(0, -1.93, 0.17, 0.17), Color.lerp(skin.secondary, Colors.white, glow * 0.5)!);
}

void _scarf(Canvas canvas, DashPose pose, {required bool ribbons}) {
  const red = Color(0xFFFF4668);
  if (ribbons) {
    for (final (i, side) in const [(0, -1.0), (1, 1.0)]) {
      final w = sin(pose.time * 11 + i * 1.4) * 0.07;
      _shape(
        canvas,
        Path()
          ..moveTo(0.06 * side, -0.98)
          ..quadraticBezierTo(0.3 * side + w, -0.98, 0.36 * side + w, -0.62 + w)
          ..lineTo(0.17 * side + w, -0.6 - w)
          ..quadraticBezierTo(0.14 * side, -0.8, -0.03 * side, -0.92)
          ..close(),
        red,
      );
    }
  }
  _shape(canvas, _rounded(0, -1.0, 0.72, 0.17, 0.085), red, top: const Color(0xFFFF7A8F));
}

void _drawBack(Canvas canvas, DashSkinId skin, DashPose pose) {
  final main = skin.primary;
  final robo = skin == DashSkinId.robo;

  if (robo && pose.airborne) {
    // Little rocket flames while jumping
    for (final x in const [-0.23, 0.23]) {
      final len = 0.45 + sin(pose.time * 50 + x * 9) * 0.1;
      canvas.drawPath(_oval(x, 0.12, 0.2, len), Paint()..color = const Color(0xFFFF9A3C));
      canvas.drawPath(_oval(x, 0.06, 0.1, len * 0.6), Paint()..color = const Color(0xFFFFF0A8));
    }
  }
  if (skin == DashSkinId.trixi) {
    _horn(canvas, -0.26, -1.62, -0.35, 0.42);
    _horn(canvas, 0.26, -1.62, 0.35, 0.42);
  }
  if (skin == DashSkinId.drago) {
    _horn(canvas, -0.24, -1.6, -0.3, 0.3);
    _horn(canvas, 0.24, -1.6, 0.3, 0.3);
  }
  if (robo) _antenna(canvas, skin, pose);

  // Head
  _shape(canvas, _rounded(pose.lean * 0.07, -1.32, 0.9, 0.74, robo ? 0.2 : 0.35), main, top: _light(main, 0.28));
  if (skin == DashSkinId.trixi) {
    _frill(canvas, skin);
    for (final (x, y) in const [(-0.32, -1.36), (0.32, -1.36), (0.0, -1.55)]) {
      canvas.drawPath(_oval(x, y, 0.16, 0.16), Paint()..color = Colors.white.withValues(alpha: 0.55));
    }
  }
  _arms(canvas, skin, pose);

  // Body
  final body = Path()
    ..moveTo(0, -1.1)
    ..cubicTo(0.4, -1.1, 0.52, -0.72, 0.5, -0.5)
    ..cubicTo(0.48, -0.2, 0.26, -0.13, 0, -0.13)
    ..cubicTo(-0.26, -0.13, -0.48, -0.2, -0.5, -0.5)
    ..cubicTo(-0.52, -0.72, -0.4, -1.1, 0, -1.1)
    ..close();
  _shape(canvas, body, main, top: _light(main, 0.25));
  if (robo) {
    for (final x in const [-0.34, 0.34]) {
      for (final y in const [-0.78, -0.4]) {
        canvas.drawPath(_oval(x, y, 0.07, 0.07), Paint()..color = _dark(main, 0.4));
      }
    }
    _shape(canvas, _rounded(0, -0.66, 0.36, 0.3, 0.07), const Color(0xFF33445E));
    for (var i = 0; i < 3; i++) {
      final on = (pose.time * 5).floor() % 3 == i;
      canvas.drawPath(
        _oval(-0.1 + i * 0.1, -0.66, 0.075, 0.075),
        Paint()..color = on ? Colors.white : skin.secondary,
      );
    }
  } else {
    final spot = Paint()..color = _dark(main, 0.14);
    for (final (x, y, r) in const [(-0.33, -0.66, 0.13), (0.35, -0.55, 0.11), (0.28, -0.82, 0.08), (-0.27, -0.42, 0.08)]) {
      canvas.drawPath(_oval(x, y, r, r), spot);
    }
  }
  if (skin == DashSkinId.drago) _wings(canvas, skin, pose);

  // Tail points towards the camera and wags
  final wag = sin(pose.run == 0 ? pose.time * 4 : pose.run) * 0.3 - pose.lean * 0.25;
  final tail = Path()
    ..moveTo(-0.24, -0.52)
    ..cubicTo(-0.2, -0.2, wag - 0.14, -0.1, wag, 0.06)
    ..cubicTo(wag + 0.12, -0.06, 0.24, -0.2, 0.24, -0.52)
    ..quadraticBezierTo(0, -0.66, -0.24, -0.52)
    ..close();
  _shape(canvas, tail, _dark(main, 0.06), top: _light(main, 0.18));

  // Spikes down the back, the nearest ones on top
  if (!robo) {
    final spikes = skin == DashSkinId.trixi
        ? const [(-0.86, 0.17), (-0.64, 0.17), (-0.42, 0.14)]
        : const [(-1.56, 0.24), (-1.32, 0.27), (-1.08, 0.27), (-0.84, 0.26), (-0.6, 0.23), (-0.38, 0.18)];
    for (final (y, s) in spikes) {
      final sway = y > -0.5 ? wag * 0.25 : 0.0;
      _shape(canvas, _spike(sway, y, s * 1.05, s * 1.15), skin.secondary, top: _light(skin.secondary));
    }
  }
  _scarf(canvas, pose, ribbons: true);
}

void _drawFront(Canvas canvas, DashSkinId skin, DashPose pose) {
  final main = skin.primary;
  final robo = skin == DashSkinId.robo;

  // Tail peeks out behind the body
  final wag = sin(pose.time * 5) * 0.08;
  _shape(
    canvas,
    Path()
      ..moveTo(0.3, -0.5)
      ..quadraticBezierTo(0.75, -0.3, 0.88 + wag, -0.72)
      ..quadraticBezierTo(0.76, 0.02, 0.2, -0.16)
      ..close(),
    main,
  );
  if (skin == DashSkinId.drago) _wings(canvas, skin, pose);
  if (skin == DashSkinId.trixi) _frill(canvas, skin);
  if (robo) {
    _antenna(canvas, skin, pose);
  } else if (skin != DashSkinId.trixi) {
    _shape(canvas, _spike(-0.2, -1.56, 0.2, 0.2), skin.secondary);
    _shape(canvas, _spike(0.2, -1.56, 0.2, 0.2), skin.secondary);
    _shape(canvas, _spike(0, -1.6, 0.26, 0.28), skin.secondary, top: _light(skin.secondary));
  }
  if (skin == DashSkinId.trixi || skin == DashSkinId.drago) {
    _horn(canvas, -0.3, -1.54, -0.4, 0.34);
    _horn(canvas, 0.3, -1.54, 0.4, 0.34);
  }

  _shape(canvas, _oval(0, -0.6, 0.94, 0.96), main, top: _light(main, 0.2));
  if (robo) {
    _shape(canvas, _rounded(0, -0.52, 0.5, 0.42, 0.1), const Color(0xFF33445E));
    canvas.drawPath(_oval(0, -0.52, 0.2, 0.2), Paint()..color = skin.secondary);
  } else {
    canvas.drawPath(_oval(0, -0.5, 0.6, 0.66), Paint()..color = const Color(0xFFFFF0CF));
    final line = Paint()
      ..color = const Color(0x33B07A3C)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.03;
    for (final y in const [-0.56, -0.42, -0.29]) {
      canvas.drawLine(Offset(-0.2, y), Offset(0.2, y), line);
    }
  }
  _arms(canvas, skin, pose);
  _scarf(canvas, pose, ribbons: false);

  // Head with a big friendly muzzle
  _shape(canvas, _rounded(0, -1.3, 0.98, 0.72, robo ? 0.2 : 0.34), main, top: _light(main, 0.28));
  _shape(canvas, _rounded(0, -1.12, 0.84, 0.4, 0.2), _light(main, 0.22), top: _light(main, 0.42));
  final face = Paint()..color = _ink;
  for (final side in const [-1.0, 1.0]) {
    canvas.drawPath(_oval(side * 0.09, -1.23, 0.045, 0.06), face);
    canvas.drawPath(_oval(side * 0.38, -1.15, 0.14, 0.09), Paint()..color = const Color(0x77FF7AA2));
    final ex = side * 0.23;
    if (pose.happy) {
      canvas.drawArc(
        Rect.fromCenter(center: Offset(ex, -1.38), width: 0.2, height: 0.2),
        pi,
        pi,
        false,
        Paint()
          ..color = _ink
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 0.055,
      );
      continue;
    }
    final blink = pose.time % 3.7 < 0.12 ? 0.15 : 1.0;
    canvas.drawPath(_oval(ex, -1.42, 0.25, 0.29 * blink), Paint()..color = Colors.white);
    canvas.drawPath(_oval(ex - side * 0.02, -1.41, 0.17, 0.22 * blink), face);
    canvas.drawPath(_oval(ex - 0.035, -1.46, 0.07, 0.08 * blink), Paint()..color = Colors.white);
    if (pose.sad) {
      canvas.drawLine(
        Offset(side * 0.34, -1.58),
        Offset(side * 0.14, -1.66),
        Paint()
          ..color = _ink
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 0.05,
      );
    }
  }
  if (pose.sad) {
    canvas.drawArc(
      const Rect.fromLTWH(-0.14, -1.09, 0.28, 0.16),
      pi,
      pi,
      false,
      Paint()
        ..color = _ink
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 0.045,
    );
  } else {
    final open = pose.happy ? 0.2 : 0.13;
    canvas.drawPath(
      Path()
        ..moveTo(-0.23, -1.1)
        ..quadraticBezierTo(0, -1.05, 0.23, -1.1)
        ..quadraticBezierTo(0.16, -1.1 + open * 1.5, 0, -1.1 + open * 1.5)
        ..quadraticBezierTo(-0.16, -1.1 + open * 1.5, -0.23, -1.1)
        ..close(),
      Paint()..color = const Color(0xFF8C2743),
    );
    for (final x in const [-0.13, 0.13]) {
      canvas.drawPath(
        Path()
          ..moveTo(x - 0.05, -1.09)
          ..lineTo(x + 0.05, -1.09)
          ..lineTo(x, -1.01)
          ..close(),
        Paint()..color = Colors.white,
      );
    }
  }
}

/// Dino portrait for menus and cards.
class DashHeroPainter extends CustomPainter {
  final DashSkinId skin;
  final DashPose pose;
  const DashHeroPainter(this.skin, {this.pose = const DashPose(standing: true, time: 1)});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(size.width * 0.48, size.height * 0.97);
    canvas.scale(min(size.height / 2.12, size.width / 1.8));
    drawDashHero(canvas, skin, pose, front: true);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant DashHeroPainter oldDelegate) => oldDelegate.skin != skin || oldDelegate.pose != pose;
}
