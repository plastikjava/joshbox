import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../../../core/app_theme.dart';
import '../models/monster_types.dart';

const kMonsterColors = [
  Color(0xFFFF5C61),
  Color(0xFF3D9BFF),
  Color(0xFF4CCB5F),
  Color(0xFFFFC93C),
  Color(0xFFB06BFF),
];

const _ink = Color(0xFF33244D);

Color _dark(Color c, [double t = 0.35]) => Color.lerp(c, _ink, t)!;
Color _light(Color c, [double t = 0.35]) => Color.lerp(c, Colors.white, t)!;

Paint _fill(Color c) => Paint()..color = c;
Paint _line(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

Path starPath(Offset o, double r, {int points = 5, double inner = 0.5}) {
  final path = Path();
  for (var i = 0; i < points * 2; i++) {
    final a = -pi / 2 + i * pi / points;
    final p = o + Offset(cos(a), sin(a)) * (i.isEven ? r : r * inner);
    i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
  }
  return path..close();
}

/// Everything on the board is drawn in a cell from (-50, -50) to (50, 50).
void drawMonsterPiece(
  Canvas canvas,
  PieceKind kind, {
  int color = 0,
  int hp = 1,
  MonsterSkinId skin = MonsterSkinId.fluffy,
  bool blink = false,
  bool sad = false,
}) {
  switch (kind) {
    case PieceKind.cube:
      _drawMonster(canvas, color, skin, blink, sad);
    case PieceKind.rocketH:
      canvas.save();
      canvas.rotate(pi / 2);
      _drawRocket(canvas);
      canvas.restore();
    case PieceKind.rocketV:
      _drawRocket(canvas);
    case PieceKind.bomb:
      _drawBomb(canvas);
    case PieceKind.rainbow:
      _drawRainbow(canvas, color);
    case PieceKind.crate:
      _drawCrate(canvas, hp);
    case PieceKind.balloon:
      _drawBalloon(canvas);
    case PieceKind.chick:
      _drawChick(canvas);
  }
}

// --- Monsters ---------------------------------------------------------------

Path _body(MonsterSkinId skin) {
  switch (skin) {
    case MonsterSkinId.fluffy:
      // Rounded square with a wavy, furry edge
      final path = Path();
      const n = 120;
      for (var i = 0; i < n; i++) {
        final a = i * 2 * pi / n;
        final c = cos(a), s = sin(a);
        final square = 1 / pow(pow(c.abs(), 4.5) + pow(s.abs(), 4.5), 1 / 4.5);
        final r = 41.5 * square + 1.9 * sin(a * 20);
        final p = Offset(c * r, s * r * 0.97 + 3);
        i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
      }
      return path..close();
    case MonsterSkinId.jelly:
      return Path()
        ..addRRect(RRect.fromLTRBAndCorners(
          -43, -42, 43, 45,
          topLeft: const Radius.circular(34),
          topRight: const Radius.circular(34),
          bottomLeft: const Radius.circular(17),
          bottomRight: const Radius.circular(17),
        ));
    case MonsterSkinId.ghost:
      final path = Path()
        ..moveTo(-42, 38)
        ..lineTo(-42, -6)
        ..cubicTo(-42, -58, 42, -58, 42, -6)
        ..lineTo(42, 38);
      for (var i = 0; i < 4; i++) {
        final x = 42 - i * 21.0;
        path.quadraticBezierTo(x - 5, 50, x - 10.5, 43);
        path.quadraticBezierTo(x - 16, 34, x - 21, 38);
      }
      return path..close();
    case MonsterSkinId.robo:
      return Path()..addRRect(RRect.fromLTRBR(-43, -38, 43, 45, const Radius.circular(13)));
  }
}

void _drawMonster(Canvas canvas, int index, MonsterSkinId skin, bool blink, bool sad) {
  final color = kMonsterColors[index];
  final edge = _dark(color, 0.42);
  final body = _body(skin);
  _drawHeadgear(canvas, index, skin, color, edge);

  final rect = body.getBounds();
  final colors = switch (skin) {
    MonsterSkinId.ghost => [_light(color, 0.62), _light(color, 0.1)],
    MonsterSkinId.jelly => [_light(color, 0.25), color],
    _ => [_light(color, 0.18), _dark(color, 0.08)],
  };
  canvas.drawPath(
    body,
    Paint()..shader = ui.Gradient.linear(rect.topCenter, rect.bottomCenter, colors),
  );
  canvas.save();
  canvas.clipPath(body);
  canvas.drawRect(Rect.fromLTRB(-50, 34, 50, 50), _fill(edge.withValues(alpha: 0.22)));
  switch (skin) {
    case MonsterSkinId.fluffy:
      // Light belly and small fur strokes
      canvas.drawOval(const Rect.fromLTRB(-24, 20, 24, 62), _fill(_light(color, 0.45).withValues(alpha: 0.7)));
      final fur = _line(_light(color, 0.45), 3);
      for (final p in const [Offset(-33, 8), Offset(33, 8), Offset(-30, -27), Offset(30, -27)]) {
        canvas.drawLine(p, p + Offset(p.dx.sign * 3, 7), fur);
      }
    case MonsterSkinId.jelly:
      canvas.drawOval(const Rect.fromLTRB(-34, -38, 12, -18), _fill(Colors.white.withValues(alpha: 0.5)));
      for (final (x, y, r) in const [(29.0, 26.0, 4.5), (-31.0, 27.0, 3.5), (33.0, 10.0, 2.8), (-22.0, 35.0, 2.5)]) {
        canvas.drawCircle(Offset(x, y), r, _fill(Colors.white.withValues(alpha: 0.45)));
      }
    case MonsterSkinId.ghost:
      canvas.drawOval(const Rect.fromLTRB(-32, -40, -10, -20), _fill(Colors.white.withValues(alpha: 0.7)));
    case MonsterSkinId.robo:
      canvas.drawRect(const Rect.fromLTRB(-50, -38, 50, -31), _fill(Colors.white.withValues(alpha: 0.35)));
      canvas.drawRRect(RRect.fromLTRBR(-34, -25, 34, 31, const Radius.circular(12)), _fill(const Color(0xFF26304F)));
      canvas.drawPath(
        Path()..addPolygon(const [Offset(-34, 6), Offset(-34, -25), Offset(0, -25)], true),
        _fill(Colors.white.withValues(alpha: 0.08)),
      );
      for (final p in const [Offset(-37.5, -31), Offset(37.5, -31), Offset(-37.5, 39), Offset(37.5, 39)]) {
        canvas.drawCircle(p, 2.8, _fill(edge));
      }
  }
  canvas.restore();
  canvas.drawPath(body, _line(edge, 4));
  _drawFace(canvas, index, skin == MonsterSkinId.robo, blink, sad, edge, color);
}

void _drawHeadgear(Canvas canvas, int index, MonsterSkinId skin, Color color, Color edge) {
  if (skin == MonsterSkinId.ghost || skin == MonsterSkinId.jelly) return;
  if (skin == MonsterSkinId.robo) {
    canvas.drawLine(const Offset(0, -38), const Offset(0, -45), _line(edge, 4));
    canvas.drawCircle(const Offset(0, -46), 4, _fill(_light(color, 0.5)));
    return;
  }
  void both(Path right, Color fill) {
    for (final side in const [1.0, -1.0]) {
      canvas.save();
      canvas.scale(side, 1);
      canvas.drawPath(right, _fill(fill));
      canvas.drawPath(right, _line(edge, 3.5));
      canvas.restore();
    }
  }

  switch (index) {
    case 0: // little horns
      both(Path()..moveTo(17, -34)..quadraticBezierTo(24, -44, 35, -48)..quadraticBezierTo(38, -36, 34, -28)..close(), const Color(0xFFFFF0D0));
    case 1: // round ears
      both(Path()..addOval(const Rect.fromLTRB(19, -49, 43, -25)), color);
    case 2: // leaf
      canvas.drawPath(
        Path()..moveTo(0, -36)..quadraticBezierTo(2, -52, 20, -49)..quadraticBezierTo(18, -36, 0, -36)..close(),
        _fill(const Color(0xFFB8F070)),
      );
      canvas.drawPath(
        Path()..moveTo(0, -36)..quadraticBezierTo(2, -52, 20, -49)..quadraticBezierTo(18, -36, 0, -36)..close(),
        _line(edge, 3),
      );
    case 3: // antennae
      for (final s in const [-1.0, 1.0]) {
        canvas.drawLine(Offset(12 * s, -36), Offset(19 * s, -44), _line(edge, 3.5));
        canvas.drawCircle(Offset(20 * s, -45), 4.5, _fill(const Color(0xFFFF8A3C)));
      }
    default: // pointed ears
      both(Path()..moveTo(14, -36)..lineTo(36, -49)..lineTo(39, -24)..close(), color);
  }
}

void _drawFace(Canvas canvas, int index, bool robo, bool blink, bool sad, Color edge, Color color) {
  final glow = _light(color, 0.35);
  void eye(double x, double y, double r) {
    final o = Offset(x, y);
    if (blink) {
      canvas.drawArc(Rect.fromCircle(center: o, radius: r * 0.8), 0.15, pi - 0.3, false, _line(robo ? glow : edge, 4));
      return;
    }
    if (robo) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCircle(center: o, radius: r * 0.82), Radius.circular(r * 0.35)),
        _fill(glow),
      );
      canvas.drawCircle(o + Offset(-r * 0.25, -r * 0.25), r * 0.25, _fill(Colors.white));
      return;
    }
    canvas.drawCircle(o, r + 1.5, _fill(edge));
    canvas.drawCircle(o, r, _fill(Colors.white));
    canvas.drawCircle(o + Offset(-x.sign * r * 0.12, r * 0.12), r * 0.58, _fill(_ink));
    canvas.drawCircle(o + Offset(-r * 0.22, -r * 0.2), r * 0.24, _fill(Colors.white));
  }

  switch (index) {
    case 0:
      eye(0, -7, 17);
    case 2:
      eye(-22, -5, 9.5);
      eye(0, -12, 11);
      eye(22, -5, 9.5);
    case 4:
      eye(-16, -7, 12);
      eye(16, -7, 12);
      if (!robo && !blink) {
        // Sleepy lids
        for (final x in const [-16.0, 16.0]) {
          canvas.drawArc(Rect.fromCircle(center: Offset(x, -7), radius: 13), pi, pi, true, _fill(_dark(color, 0.18)));
        }
      }
    default:
      eye(-16, -7, index == 1 ? 12.5 : 11);
      eye(16, -7, index == 1 ? 12.5 : 11);
  }

  final ink = robo ? glow : _dark(edge, 0.4);
  if (sad) {
    canvas.drawArc(const Rect.fromLTRB(-10, 17, 10, 32), pi + 0.3, pi - 0.6, false, _line(ink, 4));
    return;
  }
  if (robo) {
    final bars = _line(glow, 4);
    for (var i = -2; i <= 2; i++) {
      final h = index.isEven ? (i.isEven ? 4.0 : 1.5) : (i.isEven ? 1.5 : 4.0);
      canvas.drawLine(Offset(i * 7.0, 19 - h), Offset(i * 7.0, 19 + h), bars);
    }
    return;
  }
  switch (index) {
    case 1: // smile with two fangs
      canvas.drawArc(const Rect.fromLTRB(-17, 2, 17, 25), 0.25, pi - 0.5, false, _line(ink, 4));
      for (final x in const [-8.0, 8.0]) {
        canvas.drawPath(Path()..addPolygon([Offset(x - 4, 23), Offset(x + 4, 23), Offset(x, 31)], true), _fill(Colors.white));
      }
    case 4: // small o
      canvas.drawOval(const Rect.fromLTRB(-6, 13, 6, 26), _fill(ink));
      canvas.drawOval(const Rect.fromLTRB(-3.5, 19, 3.5, 25), _fill(const Color(0xFFFF8FA8)));
    case 2: // plain smile
      canvas.drawArc(const Rect.fromLTRB(-14, 3, 14, 24), 0.2, pi - 0.4, false, _line(ink, 4));
    default: // laughing mouth with teeth or tongue
      final mouth = Path()
        ..moveTo(-17, 13)
        ..quadraticBezierTo(0, 17, 17, 13)
        ..quadraticBezierTo(14, 33, 0, 33)
        ..quadraticBezierTo(-14, 33, -17, 13)
        ..close();
      canvas.drawPath(mouth, _fill(ink));
      canvas.save();
      canvas.clipPath(mouth);
      canvas.drawOval(const Rect.fromLTRB(-10, 24, 10, 40), _fill(const Color(0xFFFF8FA8)));
      if (index == 0) {
        canvas.drawRect(const Rect.fromLTRB(-10, 12, -3, 21), _fill(Colors.white));
        canvas.drawRect(const Rect.fromLTRB(3, 12, 10, 21), _fill(Colors.white));
      }
      canvas.restore();
  }
}

// --- Boosters ---------------------------------------------------------------

void _drawRocket(Canvas canvas) {
  // Points up and down, so the direction of the blast is easy to see.
  for (final flip in const [1.0, -1.0]) {
    canvas.save();
    canvas.scale(1, flip);
    final fin = Path()
      ..moveTo(13, -14)
      ..lineTo(27, -2)
      ..lineTo(13, -2)
      ..close();
    for (final side in const [1.0, -1.0]) {
      canvas.save();
      canvas.scale(side, 1);
      canvas.drawPath(fin, _fill(const Color(0xFFFFB52E)));
      canvas.drawPath(fin, _line(_ink, 3));
      canvas.restore();
    }
    final body = Path()
      ..moveTo(-15, 0)
      ..lineTo(-15, -22)
      ..quadraticBezierTo(-13, -40, 0, -47)
      ..quadraticBezierTo(13, -40, 15, -22)
      ..lineTo(15, 0)
      ..close();
    canvas.drawPath(
      body,
      Paint()..shader = ui.Gradient.linear(const Offset(-15, 0), const Offset(15, 0), const [Colors.white, Color(0xFFD5DDF2)]),
    );
    canvas.save();
    canvas.clipPath(body);
    canvas.drawRect(const Rect.fromLTRB(-20, -50, 20, -28), _fill(const Color(0xFFFF4F64)));
    canvas.restore();
    canvas.drawPath(body, _line(_ink, 3.5));
    canvas.restore();
  }
  canvas.drawRect(const Rect.fromLTRB(-13, -7, 13, 7), _fill(const Color(0xFFFF4F64)));
  canvas.drawCircle(Offset.zero, 9.5, _fill(_ink));
  canvas.drawCircle(Offset.zero, 6.5, _fill(const Color(0xFF6FD6FF)));
  canvas.drawCircle(const Offset(-2, -2), 2.2, _fill(Colors.white));
}

void _drawBomb(Canvas canvas) {
  canvas.drawPath(
    Path()..moveTo(15, -25)..quadraticBezierTo(22, -42, 34, -36),
    _line(const Color(0xFFC79A62), 5),
  );
  canvas.drawPath(starPath(const Offset(36, -36), 13, points: 8), _fill(const Color(0xFFFFB52E)));
  canvas.drawPath(starPath(const Offset(36, -36), 7, points: 8), _fill(const Color(0xFFFFF3B0)));
  canvas.save();
  canvas.translate(12, -25);
  canvas.rotate(0.45);
  canvas.drawRRect(RRect.fromLTRBR(-10, -7, 10, 7, const Radius.circular(3)), _fill(const Color(0xFF7A6BA6)));
  canvas.drawRRect(RRect.fromLTRBR(-10, -7, 10, 7, const Radius.circular(3)), _line(_ink, 3));
  canvas.restore();
  const o = Offset(-3, 9);
  canvas.drawCircle(
    o, 34,
    Paint()..shader = ui.Gradient.radial(const Offset(-14, -4), 48, const [Color(0xFF7B69B5), Color(0xFF3A2C60)]),
  );
  canvas.drawCircle(o, 34, _line(_ink, 3.5));
  canvas.drawOval(const Rect.fromLTRB(-28, -17, -11, -5), _fill(Colors.white.withValues(alpha: 0.6)));
  // It looks forward to the bang
  for (final x in const [-14.0, 9.0]) {
    canvas.drawCircle(Offset(x, 7), 7, _fill(Colors.white));
    canvas.drawCircle(Offset(x + 1, 8), 4, _fill(_ink));
  }
  canvas.drawArc(const Rect.fromLTRB(-14, 12, 9, 29), 0.2, pi - 0.4, false, _line(Colors.white, 3.5));
}

void _drawRainbow(Canvas canvas, int color) {
  canvas.drawCircle(Offset.zero, 43, _fill(_ink));
  const n = 5;
  for (var i = 0; i < n; i++) {
    canvas.drawArc(
      Rect.fromCircle(center: Offset.zero, radius: 39.5),
      -pi / 2 + i * 2 * pi / n, 2 * pi / n, true,
      _fill(kMonsterColors[i]),
    );
  }
  canvas.drawCircle(
    Offset.zero, 39.5,
    Paint()..shader = ui.Gradient.radial(const Offset(-12, -14), 54, const [Color(0x99FFFFFF), Color(0x00FFFFFF), Color(0x44331F55)], const [0, 0.55, 1]),
  );
  // The star shows which color will be collected
  canvas.drawPath(starPath(Offset.zero, 27, inner: 0.52), _line(_ink, 6));
  canvas.drawPath(starPath(Offset.zero, 27, inner: 0.52), _fill(Colors.white));
  canvas.drawPath(starPath(Offset.zero, 18, inner: 0.52), _fill(kMonsterColors[color]));
}

// --- Obstacles and friends --------------------------------------------------

void _drawCrate(Canvas canvas, int hp) {
  const wood = Color(0xFFD9974F), edge = Color(0xFF6B4023);
  final box = RRect.fromLTRBR(-45, -45, 45, 46, const Radius.circular(9));
  canvas.drawRRect(box, _fill(wood));
  canvas.save();
  canvas.clipRRect(box);
  for (final (i, y) in const [-45.0, -15.0, 16.0].indexed) {
    canvas.drawRect(Rect.fromLTRB(-45, y, 45, y + 31), _fill(i.isEven ? const Color(0xFFE3A55E) : wood));
    canvas.drawLine(Offset(-45, y), Offset(45, y), _line(edge.withValues(alpha: 0.6), 3));
    canvas.drawLine(Offset(-18 + i * 14, y + 12), Offset(4 + i * 14, y + 12), _line(edge.withValues(alpha: 0.25), 3));
  }
  canvas.drawLine(const Offset(-45, 45), const Offset(45, -45), _line(edge, 19));
  canvas.drawLine(const Offset(-45, 45), const Offset(45, -45), _line(const Color(0xFFF0BC78), 13));
  canvas.restore();
  canvas.drawRRect(box.deflate(2), _line(hp > 1 ? const Color(0xFF8C97B5) : const Color(0xFFF0BC78), 9));
  canvas.drawRRect(box, _line(edge, 3.5));
  canvas.drawRRect(box.deflate(7.5), _line(edge.withValues(alpha: 0.7), 2.5));
  if (hp > 1) {
    // Iron bands: this one takes two hits
    for (final p in const [Offset(-36, -36), Offset(36, -36), Offset(-36, 37), Offset(36, 37)]) {
      canvas.drawCircle(p, 10, _fill(const Color(0xFF5E6887)));
      canvas.drawCircle(p, 7.5, _fill(const Color(0xFFB4BED8)));
      canvas.drawCircle(p + const Offset(-2, -2), 2.4, _fill(Colors.white));
    }
    canvas.drawRRect(RRect.fromLTRBR(-15, -13, 15, 15, const Radius.circular(7)), _fill(const Color(0xFF5E6887)));
    canvas.drawRRect(RRect.fromLTRBR(-12, -10, 12, 12, const Radius.circular(5)), _fill(const Color(0xFFFFD35C)));
    canvas.drawCircle(const Offset(0, -1), 4, _fill(_ink));
    canvas.drawLine(const Offset(0, 0), const Offset(0, 6), _line(_ink, 3.5));
  }
}

void _drawBalloon(Canvas canvas) {
  canvas.drawPath(
    Path()..moveTo(0, 30)..quadraticBezierTo(9, 37, 0, 42)..quadraticBezierTo(-7, 46, 1, 50),
    _line(const Color(0xFFFFFFFF), 3),
  );
  final knot = Path()..addPolygon(const [Offset(0, 25), Offset(-8, 36), Offset(8, 36)], true);
  const pink = Color(0xFFFF7FC0), edge = Color(0xFF9C2E74);
  canvas.drawPath(knot, _fill(pink));
  canvas.drawPath(knot, _line(edge, 3));
  final body = Path()
    ..moveTo(0, 30)
    ..cubicTo(-26, 24, -38, 2, -36, -14)
    ..cubicTo(-33, -56, 33, -56, 36, -14)
    ..cubicTo(38, 2, 26, 24, 0, 30)
    ..close();
  canvas.drawPath(
    body,
    Paint()..shader = ui.Gradient.radial(const Offset(-12, -24), 62, const [Color(0xFFFFC4E3), pink, Color(0xFFE24B9E)], const [0, 0.5, 1]),
  );
  canvas.drawPath(body, _line(edge, 3.5));
  canvas.save();
  canvas.translate(-17, -25);
  canvas.rotate(-0.6);
  canvas.drawOval(const Rect.fromLTRB(-9, -5, 9, 5), _fill(Colors.white.withValues(alpha: 0.85)));
  canvas.restore();
}

void _drawChick(Canvas canvas) {
  const yellow = Color(0xFFFFE15A), edge = Color(0xFFA8691A);
  for (final x in const [-11.0, 11.0]) {
    canvas.drawLine(Offset(x, 36), Offset(x, 45), _line(const Color(0xFFFF8A3C), 4.5));
    canvas.drawLine(Offset(x - 6, 46), Offset(x + 6, 46), _line(const Color(0xFFFF8A3C), 4.5));
  }
  canvas.drawPath(
    Path()..moveTo(-3, -36)..quadraticBezierTo(-10, -47, -2, -48)..moveTo(2, -36)..quadraticBezierTo(4, -48, 12, -46),
    _line(edge, 4),
  );
  final body = Rect.fromLTRB(-36, -37, 36, 40);
  canvas.drawOval(body, Paint()..shader = ui.Gradient.radial(const Offset(-10, -14), 60, const [Color(0xFFFFF5A8), yellow, Color(0xFFFFC22E)], const [0, 0.55, 1]));
  canvas.drawOval(body, _line(edge, 3.5));
  for (final s in const [-1.0, 1.0]) {
    final wing = Path()
      ..moveTo(35 * s, 0)
      ..quadraticBezierTo(49 * s, 10, 42 * s, 22)
      ..quadraticBezierTo(30 * s, 22, 28 * s, 10)
      ..close();
    canvas.drawPath(wing, _fill(const Color(0xFFFFC22E)));
    canvas.drawPath(wing, _line(edge, 3));
    canvas.drawCircle(Offset(14 * s, -9), 6.5, _fill(_ink));
    canvas.drawCircle(Offset(14 * s - 2, -11), 2.4, _fill(Colors.white));
    canvas.drawOval(Rect.fromCenter(center: Offset(23 * s, 4), width: 11, height: 7), _fill(const Color(0x99FF8A6B)));
  }
  final beak = Path()..moveTo(-9, 0)..quadraticBezierTo(0, -7, 9, 0)..quadraticBezierTo(0, 14, -9, 0)..close();
  canvas.drawPath(beak, _fill(const Color(0xFFFF8A3C)));
  canvas.drawPath(beak, _line(const Color(0xFFB5501A), 2.5));
}

/// Pieces recorded once per look, because up to 64 of them are drawn per frame.
class MonsterArt {
  final MonsterSkinId skin;
  final Map<int, ui.Picture> _cache = {};
  MonsterArt(this.skin);

  ui.Picture get(PieceKind kind, {int color = 0, int hp = 1, bool blink = false}) =>
      _cache.putIfAbsent(Object.hash(kind, color, hp, blink), () {
        final recorder = ui.PictureRecorder();
        drawMonsterPiece(Canvas(recorder), kind, color: color, hp: hp, skin: skin, blink: blink);
        return recorder.endRecording();
      });

  void draw(Canvas canvas, MonsterPiece piece, Offset center, double cell, {double scaleX = 1, double scaleY = 1, bool blink = false, double angle = 0}) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    if (angle != 0) canvas.rotate(angle);
    canvas.scale(cell / 100 * scaleX, cell / 100 * scaleY);
    canvas.drawPicture(get(piece.kind, color: piece.color, hp: piece.hp, blink: blink && piece.isCube));
    canvas.restore();
  }

  void dispose() {
    for (final p in _cache.values) {
      p.dispose();
    }
    _cache.clear();
  }
}

/// A single piece as an icon (goals, shop, booster help).
class MonsterPiecePainter extends CustomPainter {
  final PieceKind kind;
  final int color;
  final int hp;
  final MonsterSkinId skin;
  const MonsterPiecePainter(this.kind, {this.color = 0, this.hp = 1, this.skin = MonsterSkinId.fluffy});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(size.shortestSide / 104);
    drawMonsterPiece(canvas, kind, color: color, hp: hp, skin: skin);
  }

  @override
  bool shouldRepaint(covariant MonsterPiecePainter old) =>
      old.kind != kind || old.color != color || old.hp != hp || old.skin != skin;
}

enum MascotMood { idle, cheer, sad }

/// The helper beside the board: a big monster with arms and legs.
class MonsterMascotPainter extends CustomPainter {
  final MonsterSkinId skin;
  final int color;
  final MascotMood Function() mood;
  final ValueNotifier<double> clock;
  MonsterMascotPainter({required this.skin, required this.color, required this.mood, required this.clock}) : super(repaint: clock);

  @override
  void paint(Canvas canvas, Size size) {
    final m = mood();
    final t = clock.value;
    final cheer = m == MascotMood.cheer;
    final jump = cheer ? sin(t * 9).abs() * 14 : 0.0;
    final breathe = sin(t * 2.4) * 0.015;
    final s = min(size.width / 150, size.height / 140);
    canvas.translate(size.width / 2, size.height - 62 * s);
    canvas.scale(s);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, 57), width: 84 - jump, height: 11),
      Paint()..color = const Color(0x33201035),
    );
    canvas.translate(0, -jump);
    final base = kMonsterColors[color];
    final edge = _dark(base, 0.42);
    void limb(Path p, double w) {
      canvas.drawPath(p, _line(edge, w + 6));
      canvas.drawPath(p, _line(base, w));
    }

    for (final side in const [-1.0, 1.0]) {
      limb(Path()..moveTo(18 * side, 36)..lineTo(20 * side, 54), 11);
      final wave = cheer ? sin(t * 14 + side) * 6 : 0.0;
      final up = cheer || (m == MascotMood.idle && side > 0 && t % 6 < 1.6);
      final hand = up ? Offset((60 + wave) * side, -28 + sin(t * 10) * 5) : Offset(56 * side, 30 + sin(t * 2.4) * 2);
      limb(Path()..moveTo(38 * side, 8)..quadraticBezierTo(58 * side, up ? 6 : 8, hand.dx, hand.dy), 10);
    }
    canvas.scale(1 - breathe, 1 + breathe);
    drawMonsterPiece(canvas, PieceKind.cube, color: color, skin: skin, blink: t % 3.4 < 0.14, sad: m == MascotMood.sad);
  }

  @override
  bool shouldRepaint(covariant MonsterMascotPainter old) => old.skin != skin || old.color != color;
}
