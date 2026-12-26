import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../models/dash_types.dart';

/// Colors of one world.
class DashLook {
  final Color skyTop;
  final Color skyBottom;
  final Color fog; // everything far away fades into this
  final Color hillFar;
  final Color hillNear;
  final Color groundA;
  final Color groundB;
  final Color pathA;
  final Color pathB;
  final Color edge;
  final Color lane;
  final Color accent;

  const DashLook({
    required this.skyTop,
    required this.skyBottom,
    required this.fog,
    required this.hillFar,
    required this.hillNear,
    required this.groundA,
    required this.groundB,
    required this.pathA,
    required this.pathB,
    required this.edge,
    required this.lane,
    required this.accent,
  });

  static DashLook of(DashWorld world) => _looks[world.index];

  static const _looks = [
    DashLook(
      skyTop: Color(0xFF3AA8F5),
      skyBottom: Color(0xFFCDF3FF),
      fog: Color(0xFFBDEBE2),
      hillFar: Color(0xFF8FD6C0),
      hillNear: Color(0xFF55BE87),
      groundA: Color(0xFF63CB58),
      groundB: Color(0xFF56BD4E),
      pathA: Color(0xFFF0CF92),
      pathB: Color(0xFFE6C282),
      edge: Color(0xFF9C6B3E),
      lane: Color(0xFFFFF0CB),
      accent: Color(0xFF2EA84F),
    ),
    DashLook(
      skyTop: Color(0xFF6B2B82),
      skyBottom: Color(0xFFFFB067),
      fog: Color(0xFFF59E6C),
      hillFar: Color(0xFFC46277),
      hillNear: Color(0xFF8A4163),
      groundA: Color(0xFF7D4A54),
      groundB: Color(0xFF72424D),
      pathA: Color(0xFFD9A07C),
      pathB: Color(0xFFCC916E),
      edge: Color(0xFFFF6B35),
      lane: Color(0xFFFFE0A8),
      accent: Color(0xFFFF7A3C),
    ),
    DashLook(
      skyTop: Color(0xFF5E9BE8),
      skyBottom: Color(0xFFEAF6FF),
      fog: Color(0xFFDCEEFC),
      hillFar: Color(0xFFBBD7F2),
      hillNear: Color(0xFF97BFE6),
      groundA: Color(0xFFF6FBFF),
      groundB: Color(0xFFE5F1FC),
      pathA: Color(0xFFABD3F2),
      pathB: Color(0xFF9CC8EC),
      edge: Color(0xFF5C9FDC),
      lane: Color(0xFFFFFFFF),
      accent: Color(0xFF4A97DA),
    ),
    DashLook(
      skyTop: Color(0xFF120B3A),
      skyBottom: Color(0xFF7A3FB0),
      fog: Color(0xFF5B34A0),
      hillFar: Color(0xFF5A35A0),
      hillNear: Color(0xFF3D2580),
      groundA: Color(0xFF33206F),
      groundB: Color(0xFF2B1A62),
      pathA: Color(0xFF6A57C8),
      pathB: Color(0xFF5E4BBB),
      edge: Color(0xFF3CF0FF),
      lane: Color(0xFFFF8BE6),
      accent: Color(0xFF3CF0FF),
    ),
  ];
}

enum DashSprite { coin, hurdle, gate, wagonFront, magnet, shield, turbo, heart, decoA, decoB, decoC, decoD, finish }

typedef _Tint = Color Function(Color);

/// Records every sprite once per fog level, in metres with the origin on the ground.
class DashSprites {
  static const int fogLevels = 5;

  final DashWorld world;
  final DashLook look;
  final Map<int, ui.Picture> _cache = {};

  DashSprites(this.world) : look = DashLook.of(world);

  void dispose() {
    for (final p in _cache.values) {
      p.dispose();
    }
    _cache.clear();
  }

  Color tint(Color c, int fog) => Color.lerp(c, look.fog, fog / fogLevels * 0.8)!;

  /// [variant] picks the color of wagons.
  ui.Picture get(DashSprite sprite, int fog, {int variant = 0}) =>
      _cache.putIfAbsent(sprite.index * 100 + variant * 10 + fog, () {
        final recorder = ui.PictureRecorder();
        _draw(Canvas(recorder), sprite, variant, (c) => tint(c, fog));
        return recorder.endRecording();
      });

  static const wagonColors = [Color(0xFFEF5350), Color(0xFF3E8EF0), Color(0xFF9A62E0), Color(0xFF2FAE8C)];

  void _draw(Canvas c, DashSprite sprite, int variant, _Tint t) {
    switch (sprite) {
      case DashSprite.coin:
        _coin(c, t);
      case DashSprite.hurdle:
        _hurdle(c, t);
      case DashSprite.gate:
        _gate(c, t);
      case DashSprite.wagonFront:
        _wagonFront(c, t, wagonColors[variant]);
      case DashSprite.magnet:
        _bubble(c, t, const Color(0xFFFF5A7A), _magnetIcon);
      case DashSprite.shield:
        _bubble(c, t, const Color(0xFF35B6F2), _shieldIcon);
      case DashSprite.turbo:
        _bubble(c, t, const Color(0xFFFFB02E), (c, t) => c.drawPath(dashStar(Offset.zero, 0.3), _fill(t(Colors.white))));
      case DashSprite.heart:
        _bubble(c, t, const Color(0xFF52C96A), (c, t) => c.drawPath(dashHeart(Offset.zero, 0.27), _fill(t(const Color(0xFFFF4668)))));
      case DashSprite.finish:
        _finish(c, t);
      case DashSprite.decoA || DashSprite.decoB || DashSprite.decoC || DashSprite.decoD:
        final n = sprite.index - DashSprite.decoA.index;
        switch (world) {
          case DashWorld.jungle:
            [_palm, _bush, _mushroom, _flowers][n](c, t);
          case DashWorld.volcano:
            [_volcanoRock, _deadPalm, _lavaPool, _bones][n](c, t);
          case DashWorld.winter:
            [_fir, _snowman, _iceCrystal, _snowBush][n](c, t);
          case DashWorld.space:
            [_neonCrystal, _planet, _lamp, _spaceMushroom][n](c, t);
        }
    }
  }

  // --- Things on the track ------------------------------------------------

  static Paint _fill(Color c) => Paint()..color = c;

  static Paint _line(Color c, double w) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..strokeWidth = w;

  static RRect _box(double l, double t, double r, double b, double radius) =>
      RRect.fromRectAndRadius(Rect.fromLTRB(l, t, r, b), Radius.circular(radius));

  static void _shadow(Canvas c, double w, [double h = 0.22]) =>
      c.drawOval(Rect.fromCenter(center: Offset.zero, width: w, height: h), _fill(const Color(0x33201030)));

  // The coin is centred on the origin, because it spins and floats.
  void _coin(Canvas c, _Tint t) {
    c.drawCircle(const Offset(0, 0.03), 0.34, _fill(t(const Color(0xFFC97A12))));
    c.drawCircle(Offset.zero, 0.33, _fill(t(const Color(0xFFFFC928))));
    c.drawCircle(Offset.zero, 0.25, _fill(t(const Color(0xFFFFE27A))));
    c.drawPath(dashStar(Offset.zero, 0.18), _fill(t(const Color(0xFFF0A012))));
    c.drawArc(const Rect.fromLTRB(-0.28, -0.28, 0.28, 0.28), 3.5, 0.9, false, _line(t(Colors.white), 0.05));
  }

  void _hurdle(Canvas c, _Tint t) {
    _shadow(c, 2.1);
    for (final x in const [-0.78, 0.78]) {
      c.drawRRect(_box(x - 0.09, -0.82, x + 0.09, 0, 0.05), _fill(t(const Color(0xFF8A93A8))));
      c.drawRRect(_box(x - 0.2, -0.09, x + 0.2, 0.02, 0.05), _fill(t(const Color(0xFF6A7388))));
      c.drawCircle(Offset(x, -0.86), 0.12, _fill(t(const Color(0xFFFFC928))));
    }
    final board = _box(-0.98, -0.72, 0.98, -0.28, 0.1);
    c.drawRRect(board.shift(const Offset(0, 0.05)), _fill(t(const Color(0xFF9E1F33))));
    c.drawRRect(board, _fill(t(Colors.white)));
    c.save();
    c.clipRRect(board);
    for (var i = -3; i < 5; i++) {
      final x = i * 0.5;
      c.drawPath(
        Path()
          ..moveTo(x, -0.2)
          ..lineTo(x + 0.25, -0.2)
          ..lineTo(x + 0.55, -0.8)
          ..lineTo(x + 0.3, -0.8)
          ..close(),
        _fill(t(const Color(0xFFF2405A))),
      );
    }
    c.restore();
    c.drawRRect(board, _line(t(const Color(0xFF7E1A2C)), 0.05));
    _arrowSign(c, t, const Offset(0, -0.5), up: true);
  }

  void _gate(Canvas c, _Tint t) {
    _shadow(c, 2.1);
    for (final x in const [-0.98, 0.98]) {
      c.drawRRect(_box(x - 0.11, -2.35, x + 0.11, 0, 0.07), _fill(t(const Color(0xFF2E6FC4))));
      c.drawRRect(_box(x - 0.11, -2.35, x - 0.02, 0, 0.05), _fill(t(const Color(0xFF5E9CEB))));
      c.drawRRect(_box(x - 0.2, -0.12, x + 0.2, 0.02, 0.05), _fill(t(const Color(0xFF1F4F93))));
    }
    final board = _box(-1.1, -2.25, 1.1, -1.08, 0.14);
    c.drawRRect(board.shift(const Offset(0, 0.07)), _fill(t(const Color(0xFF1B4480))));
    c.drawRRect(board, _fill(t(const Color(0xFF3C8BF0))));
    c.save();
    c.clipRRect(board);
    for (var i = -3; i < 5; i++) {
      final x = i * 0.7;
      c.drawPath(
        Path()
          ..moveTo(x, -1.05)
          ..lineTo(x + 0.3, -1.05)
          ..lineTo(x + 0.9, -2.3)
          ..lineTo(x + 0.6, -2.3)
          ..close(),
        _fill(t(const Color(0xFF66A9FA))),
      );
    }
    c.restore();
    c.drawRRect(board, _line(t(const Color(0xFF173B70)), 0.055));
    _arrowSign(c, t, const Offset(0, -1.66), up: false, r: 0.4);
  }

  void _arrowSign(Canvas c, _Tint t, Offset o, {required bool up, double r = 0.32}) {
    c.drawCircle(o + const Offset(0, 0.04), r, _fill(t(const Color(0xFF7A4B00))));
    c.drawCircle(o, r, _fill(t(const Color(0xFFFFD23C))));
    c.drawPath(dashArrow(o, r * 0.68, up ? 0 : pi), _fill(t(const Color(0xFF3A2A55))));
  }

  void _wagonFront(Canvas c, _Tint t, Color base) {
    const h = DashObstacle.wagonHeight;
    final dark = Color.lerp(base, const Color(0xFF1E1436), 0.4)!;
    c.drawRect(const Rect.fromLTRB(-1.05, -0.22, 1.05, 0.02), _fill(t(const Color(0xFF2C2740))));
    for (final x in const [-0.68, 0.68]) {
      c.drawCircle(Offset(x, -0.16), 0.2, _fill(t(const Color(0xFF494263))));
      c.drawCircle(Offset(x, -0.16), 0.09, _fill(t(const Color(0xFFB9B4CC))));
    }
    final face = _box(-1.0, -h, 1.0, -0.2, 0.2);
    c.drawRRect(face, _fill(t(base)));
    c.drawRRect(_box(-1.0, -h, 1.0, -h + 0.3, 0.16), _fill(t(Color.lerp(base, Colors.white, 0.4)!)));
    // Window eyes make the wagon a sleepy, friendly toy train
    for (final x in const [-0.45, 0.45]) {
      c.drawOval(Rect.fromCenter(center: Offset(x, -1.0), width: 0.56, height: 0.58), _fill(t(Colors.white)));
      c.drawOval(Rect.fromCenter(center: Offset(x * 0.86, -0.94), width: 0.28, height: 0.34), _fill(t(const Color(0xFF2B2140))));
      c.drawCircle(Offset(x * 0.86 - 0.05, -1.03), 0.07, _fill(t(Colors.white)));
      c.drawArc(Rect.fromCenter(center: Offset(x, -1.0), width: 0.6, height: 0.62), pi, pi, true, _fill(t(dark).withValues(alpha: 0.25)));
    }
    c.drawArc(const Rect.fromLTRB(-0.3, -0.72, 0.3, -0.42), 0.2, pi - 0.4, false, _line(t(dark), 0.07));
    c.drawRRect(_box(-1.0, -0.34, 1.0, -0.2, 0.05), _fill(t(const Color(0xFFFFD23C))));
    c.drawRRect(face, _line(t(dark), 0.05));
    if (world == DashWorld.winter) {
      final snow = Path()
        ..moveTo(-1.04, -h + 0.14)
        ..quadraticBezierTo(-0.7, -h + 0.34, -0.45, -h + 0.12)
        ..quadraticBezierTo(-0.1, -h + 0.36, 0.2, -h + 0.12)
        ..quadraticBezierTo(0.6, -h + 0.36, 1.04, -h + 0.12)
        ..lineTo(1.02, -h - 0.08)
        ..lineTo(-1.02, -h - 0.08)
        ..close();
      c.drawPath(snow, _fill(t(Colors.white)));
    }
  }

  void _bubble(Canvas c, _Tint t, Color color, void Function(Canvas, _Tint) icon) {
    _shadow(c, 0.8, 0.14);
    c.save();
    c.translate(0, -0.85);
    c.drawCircle(Offset.zero, 0.6, _fill(t(color).withValues(alpha: 0.28)));
    c.drawCircle(Offset.zero, 0.47, _fill(t(color)));
    c.drawCircle(Offset.zero, 0.47, _line(t(Colors.white), 0.06));
    icon(c, t);
    c.drawArc(const Rect.fromLTRB(-0.38, -0.38, 0.38, 0.38), 3.5, 0.8, false, _line(Colors.white.withValues(alpha: 0.8), 0.06));
    c.restore();
  }

  void _magnetIcon(Canvas c, _Tint t) {
    final shape = Path()
      ..moveTo(-0.17, -0.22)
      ..lineTo(-0.17, 0.02)
      ..arcToPoint(const Offset(0.17, 0.02), radius: const Radius.circular(0.17), clockwise: false)
      ..lineTo(0.17, -0.22);
    final p = _line(t(Colors.white), 0.15)..strokeCap = StrokeCap.butt;
    c.drawPath(shape, p);
    final tip = p..color = t(const Color(0xFF45506B));
    c.drawLine(const Offset(-0.17, -0.24), const Offset(-0.17, -0.13), tip);
    c.drawLine(const Offset(0.17, -0.24), const Offset(0.17, -0.13), tip);
  }

  void _shieldIcon(Canvas c, _Tint t) => c.drawPath(
        Path()
          ..moveTo(0, -0.28)
          ..quadraticBezierTo(0.12, -0.18, 0.24, -0.18)
          ..quadraticBezierTo(0.26, 0.14, 0, 0.29)
          ..quadraticBezierTo(-0.26, 0.14, -0.24, -0.18)
          ..quadraticBezierTo(-0.12, -0.18, 0, -0.28)
          ..close(),
        _fill(t(Colors.white)),
      );

  void _finish(Canvas c, _Tint t) {
    for (final x in const [-3.9, 3.9]) {
      c.drawRRect(_box(x - 0.22, -4.3, x + 0.22, 0, 0.1), _fill(t(const Color(0xFFFF5A7A))));
      for (var i = 0; i < 4; i++) {
        c.drawRect(Rect.fromLTRB(x - 0.22, -4 + i * 1.0, x + 0.22, -3.55 + i * 1.0), _fill(t(Colors.white)));
      }
      c.drawPath(dashStar(Offset(x, -4.6), 0.5), _fill(t(const Color(0xFFFFD23C))));
    }
    final banner = _box(-4.1, -4.2, 4.1, -2.9, 0.2);
    c.drawRRect(banner, _fill(t(Colors.white)));
    c.save();
    c.clipRRect(banner);
    for (var row = 0; row < 3; row++) {
      for (var col = 0; col < 19; col++) {
        if ((row + col).isOdd) continue;
        c.drawRect(Rect.fromLTWH(-4.1 + col * 0.44, -4.2 + row * 0.44, 0.44, 0.44), _fill(t(const Color(0xFF2B2140))));
      }
    }
    c.restore();
    c.drawRRect(banner, _line(t(const Color(0xFFFFD23C)), 0.12));
  }

  // --- Scenery ------------------------------------------------------------

  void _palm(Canvas c, _Tint t) {
    _shadow(c, 1.8, 0.3);
    c.drawPath(
      Path()
        ..moveTo(-0.2, 0)
        ..quadraticBezierTo(0.05, -1.6, 0.35, -3.0)
        ..lineTo(0.6, -2.95)
        ..quadraticBezierTo(0.4, -1.4, 0.24, 0)
        ..close(),
      _fill(t(const Color(0xFF9A6A3A))),
    );
    for (var i = 0; i < 5; i++) {
      final y = -0.5 - i * 0.5;
      c.drawLine(Offset(-0.12 + i * 0.11, y), Offset(0.24 + i * 0.075, y - 0.03), _line(t(const Color(0xFF7A4F28)), 0.06));
    }
    const top = Offset(0.48, -3.0);
    for (final (dx, dy, shade) in const [
      (-1.5, 0.75, 0.25), (1.5, 0.7, 0.25), (-1.65, -0.05, 0.1), (1.6, -0.1, 0.1), (-0.9, -0.75, 0.0), (0.85, -0.8, 0.0),
    ]) {
      final end = top + Offset(dx, dy);
      final mid = top + Offset(dx * 0.55, dy * 0.3 - 0.55);
      c.drawPath(
        Path()
          ..moveTo(top.dx, top.dy)
          ..quadraticBezierTo(mid.dx, mid.dy - 0.2, end.dx, end.dy)
          ..quadraticBezierTo(mid.dx, mid.dy + 0.45, top.dx, top.dy)
          ..close(),
        _fill(t(Color.lerp(const Color(0xFF3FC06A), const Color(0xFF1D7A48), shade * 2)!)),
      );
    }
    c.drawCircle(top + const Offset(-0.12, 0.12), 0.15, _fill(t(const Color(0xFF7B4A24))));
    c.drawCircle(top + const Offset(0.14, 0.16), 0.15, _fill(t(const Color(0xFF8E5930))));
  }

  void _blob(Canvas c, _Tint t, Color color) {
    _shadow(c, 2.2, 0.3);
    final dark = Color.lerp(color, const Color(0xFF123050), 0.3)!;
    for (final (x, y, r) in const [(-0.6, -0.4, 0.5), (0.6, -0.4, 0.48), (0.0, -0.65, 0.68)]) {
      c.drawCircle(Offset(x, y + 0.06), r, _fill(t(dark)));
    }
    for (final (x, y, r) in const [(-0.6, -0.5, 0.42), (0.6, -0.48, 0.4), (0.0, -0.75, 0.58)]) {
      c.drawCircle(Offset(x, y), r, _fill(t(color)));
    }
    c.drawCircle(const Offset(-0.18, -0.98), 0.2, _fill(t(Color.lerp(color, Colors.white, 0.35)!)));
  }

  void _bush(Canvas c, _Tint t) {
    _blob(c, t, const Color(0xFF37B05C));
    for (final (x, y) in const [(-0.55, -0.55), (0.1, -0.5), (0.5, -0.75), (-0.1, -1.05)]) {
      c.drawCircle(Offset(x, y), 0.1, _fill(t(const Color(0xFFFF5A7A))));
    }
  }

  void _snowBush(Canvas c, _Tint t) => _blob(c, t, const Color(0xFFF7FBFF));

  void _cap(Canvas c, _Tint t, Color cap, Color dots, Color stem) {
    _shadow(c, 1.4, 0.25);
    c.drawRRect(_box(-0.25, -1.0, 0.25, 0, 0.16), _fill(t(stem)));
    final top = Path()
      ..moveTo(-1.0, -0.85)
      ..cubicTo(-0.95, -2.0, 0.95, -2.0, 1.0, -0.85)
      ..quadraticBezierTo(0, -0.6, -1.0, -0.85)
      ..close();
    c.drawPath(top, _fill(t(cap)));
    for (final (x, y, r) in const [(-0.5, -1.15, 0.16), (0.1, -1.4, 0.2), (0.6, -1.05, 0.13)]) {
      c.drawCircle(Offset(x, y), r, _fill(t(dots)));
    }
  }

  void _mushroom(Canvas c, _Tint t) => _cap(c, t, const Color(0xFFF2495C), Colors.white, const Color(0xFFFFF0D8));

  void _spaceMushroom(Canvas c, _Tint t) =>
      _cap(c, t, const Color(0xFFFF6BD6), const Color(0xFFFFF3A8), const Color(0xFFB9A2FF));

  void _flowers(Canvas c, _Tint t) {
    for (final (x, h, color) in const [
      (-0.55, 0.6, Color(0xFFFFD23C)), (0.0, 0.85, Color(0xFFFF7EB6)), (0.5, 0.55, Color(0xFFB98CFF)),
    ]) {
      c.drawLine(Offset(x, 0), Offset(x, -h), _line(t(const Color(0xFF2F8F45)), 0.07));
      for (var i = 0; i < 5; i++) {
        final a = i * 2 * pi / 5;
        c.drawCircle(Offset(x + cos(a) * 0.15, -h + sin(a) * 0.15), 0.11, _fill(t(color)));
      }
      c.drawCircle(Offset(x, -h), 0.09, _fill(t(Colors.white)));
    }
  }

  void _volcanoRock(Canvas c, _Tint t) {
    _shadow(c, 2.6, 0.35);
    c.drawPath(
      Path()
        ..moveTo(-1.3, 0)
        ..lineTo(-0.85, -1.3)
        ..lineTo(-0.3, -2.3)
        ..lineTo(0.35, -2.0)
        ..lineTo(0.9, -1.0)
        ..lineTo(1.3, 0)
        ..close(),
      _fill(t(const Color(0xFF5B3448))),
    );
    c.drawPath(
      Path()
        ..moveTo(-0.3, -2.3)
        ..lineTo(0.35, -2.0)
        ..lineTo(0.9, -1.0)
        ..lineTo(0.2, -0.9)
        ..close(),
      _fill(t(const Color(0xFF7A4858))),
    );
    final lava = Path()
      ..moveTo(-0.2, -2.2)
      ..lineTo(-0.05, -1.5)
      ..lineTo(-0.4, -0.9)
      ..lineTo(-0.15, 0);
    c.drawPath(lava, _line(t(const Color(0xFFFF6A2E)), 0.17));
    c.drawPath(lava, _line(t(const Color(0xFFFFD35C)), 0.07));
  }

  void _deadPalm(Canvas c, _Tint t) {
    _shadow(c, 1.4, 0.25);
    // Cactus, cheerful with a flower
    final p = _line(t(const Color(0xFF3E9A6B)), 0.5);
    c.drawLine(const Offset(0, -0.1), const Offset(0, -2.0), p);
    p.strokeWidth = 0.32;
    c.drawPath(
      Path()
        ..moveTo(0, -0.8)
        ..lineTo(-0.65, -0.8)
        ..lineTo(-0.65, -1.45)
        ..moveTo(0, -1.05)
        ..lineTo(0.65, -1.05)
        ..lineTo(0.65, -1.75),
      p,
    );
    c.drawLine(const Offset(-0.1, -0.2), const Offset(-0.1, -1.95), _line(t(const Color(0xFF66C08F)), 0.08));
    for (var i = 0; i < 5; i++) {
      final a = i * 2 * pi / 5;
      c.drawCircle(Offset(cos(a) * 0.15, -2.28 + sin(a) * 0.15), 0.12, _fill(t(const Color(0xFFFF6FA5))));
    }
    c.drawCircle(const Offset(0, -2.28), 0.1, _fill(t(const Color(0xFFFFE27A))));
  }

  void _lavaPool(Canvas c, _Tint t) {
    for (final (w, h, color) in const [
      (2.6, 0.6, Color(0xFF4E2A3C)), (2.3, 0.46, Color(0xFFFF6A2E)), (1.7, 0.28, Color(0xFFFFB13C)), (0.9, 0.12, Color(0xFFFFE27A)),
    ]) {
      c.drawOval(Rect.fromCenter(center: const Offset(0, -0.08), width: w, height: h), _fill(t(color)));
    }
    c.drawCircle(const Offset(0.5, -0.35), 0.14, _fill(t(const Color(0xFFFFB13C))));
    c.drawCircle(const Offset(-0.4, -0.62), 0.1, _fill(t(const Color(0xFFFF8A3C))));
  }

  void _bones(Canvas c, _Tint t) {
    _shadow(c, 2.4, 0.3);
    final p = _line(t(const Color(0xFFFFF0D8)), 0.17);
    for (var i = 0; i < 4; i++) {
      final x = -0.9 + i * 0.6;
      final h = 1.5 - (i - 1.2).abs() * 0.3;
      c.drawPath(
        Path()
          ..moveTo(x, 0)
          ..quadraticBezierTo(x - 0.35, -h * 0.8, x + 0.3, -h),
        p,
      );
    }
  }

  void _fir(Canvas c, _Tint t) {
    _shadow(c, 2.0, 0.3);
    c.drawRect(const Rect.fromLTRB(-0.18, -0.6, 0.18, 0), _fill(t(const Color(0xFF7D5636))));
    for (final (y, w, h) in const [(-0.45, 2.1, 1.3), (-1.2, 1.7, 1.2), (-1.95, 1.2, 1.15)]) {
      final tree = Path()
        ..moveTo(-w / 2, y)
        ..quadraticBezierTo(0, y + 0.28, w / 2, y)
        ..lineTo(0, y - h)
        ..close();
      c.drawPath(tree, _fill(t(const Color(0xFF2F8C70))));
      c.drawPath(
        Path()
          ..moveTo(-w * 0.27, y - h * 0.46)
          ..quadraticBezierTo(-w * 0.1, y - h * 0.3, 0, y - h * 0.45)
          ..quadraticBezierTo(w * 0.12, y - h * 0.28, w * 0.27, y - h * 0.46)
          ..lineTo(0, y - h - 0.05)
          ..close(),
        _fill(t(Colors.white)),
      );
    }
  }

  void _snowman(Canvas c, _Tint t) {
    _shadow(c, 1.5, 0.28);
    for (final (y, r) in const [(-0.55, 0.62), (-1.4, 0.45), (-2.02, 0.34)]) {
      c.drawCircle(Offset(0.03, y + 0.04), r, _fill(t(const Color(0xFFBCD8F0))));
      c.drawCircle(Offset(-0.03, y), r * 0.95, _fill(t(Colors.white)));
    }
    final ink = _fill(t(const Color(0xFF2B2140)));
    for (final (x, y) in const [(-0.12, -2.1), (0.12, -2.1), (0.0, -1.5), (0.0, -1.25)]) {
      c.drawCircle(Offset(x, y), 0.05, ink);
    }
    c.drawPath(
      Path()
        ..moveTo(0, -2.02)
        ..lineTo(0.36, -1.94)
        ..lineTo(0, -1.92)
        ..close(),
      _fill(t(const Color(0xFFFF8A2E))),
    );
    c.drawRRect(_box(-0.36, -1.8, 0.36, -1.65, 0.07), _fill(t(const Color(0xFFF2405A))));
    c.drawRRect(_box(-0.4, -2.38, 0.4, -2.28, 0.04), ink);
    c.drawRRect(_box(-0.25, -2.75, 0.25, -2.3, 0.05), ink);
  }

  void _crystal(Canvas c, _Tint t, Color a, Color b, Color light) {
    _shadow(c, 1.8, 0.28);
    for (final (x, w, h, lean) in const [(-0.55, 0.5, 1.2, -0.25), (0.55, 0.5, 1.4, 0.25), (0.0, 0.7, 2.3, 0.0)]) {
      final tip = Offset(x + lean, -h);
      c.drawPath(
        Path()
          ..moveTo(x - w / 2, 0)
          ..lineTo(x - w / 2 + lean * 0.7, -h * 0.75)
          ..lineTo(tip.dx, tip.dy)
          ..lineTo(x + w / 2 + lean * 0.7, -h * 0.7)
          ..lineTo(x + w / 2, 0)
          ..close(),
        _fill(t(a)),
      );
      c.drawPath(
        Path()
          ..moveTo(x, 0)
          ..lineTo(x + lean * 0.7, -h * 0.66)
          ..lineTo(tip.dx, tip.dy)
          ..lineTo(x + w / 2 + lean * 0.7, -h * 0.7)
          ..lineTo(x + w / 2, 0)
          ..close(),
        _fill(t(b)),
      );
      c.drawLine(Offset(x - w * 0.25 + lean * 0.3, -h * 0.35), Offset(x - w * 0.25 + lean * 0.6, -h * 0.68), _line(t(light), 0.06));
    }
  }

  void _iceCrystal(Canvas c, _Tint t) =>
      _crystal(c, t, const Color(0xFF9BE0FF), const Color(0xFF62BDEB), Colors.white);

  void _neonCrystal(Canvas c, _Tint t) =>
      _crystal(c, t, const Color(0xFF6CF5FF), const Color(0xFF2FA8E0), Colors.white);

  void _planet(Canvas c, _Tint t) {
    const o = Offset(0, -2.6);
    c.drawCircle(o, 0.85, _fill(t(const Color(0xFFFFB35C))));
    c.save();
    c.clipPath(Path()..addOval(Rect.fromCircle(center: o, radius: 0.85)));
    c.drawRect(Rect.fromLTRB(-1, o.dy - 0.35, 1, o.dy - 0.12), _fill(t(const Color(0xFFFF8A5C))));
    c.drawRect(Rect.fromLTRB(-1, o.dy + 0.2, 1, o.dy + 0.4), _fill(t(const Color(0xFFFFD79A))));
    c.drawCircle(o + const Offset(0.5, 0.35), 0.95, Paint()
      ..color = const Color(0x33200A40)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.5);
    c.restore();
    c.save();
    c.translate(o.dx, o.dy);
    c.rotate(-0.3);
    c.drawArc(const Rect.fromLTRB(-1.4, -0.35, 1.4, 0.35), -0.35, pi + 0.7, false, _line(t(const Color(0xFFD9B8FF)), 0.14));
    c.restore();
  }

  void _lamp(Canvas c, _Tint t) {
    _shadow(c, 0.9, 0.18);
    c.drawRRect(_box(-0.08, -2.6, 0.08, 0, 0.04), _fill(t(const Color(0xFF8C7BE0))));
    c.drawCircle(const Offset(0, -2.8), 0.6, _fill(const Color(0xFFFFF3A8).withValues(alpha: 0.22)));
    c.drawPath(dashStar(const Offset(0, -2.8), 0.46), _fill(t(const Color(0xFFFFE36E))));
  }
}

Path dashStar(Offset c, double r) {
  final path = Path();
  for (var i = 0; i < 10; i++) {
    final a = -pi / 2 + i * pi / 5;
    final d = i.isEven ? r : r * 0.5;
    final p = c + Offset(cos(a), sin(a)) * d;
    i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
  }
  return path..close();
}

Path dashHeart(Offset c, double r) => Path()
  ..moveTo(c.dx, c.dy + r * 0.92)
  ..cubicTo(c.dx - r * 1.5, c.dy - r * 0.1, c.dx - r * 0.85, c.dy - r * 1.2, c.dx, c.dy - r * 0.42)
  ..cubicTo(c.dx + r * 0.85, c.dy - r * 1.2, c.dx + r * 1.5, c.dy - r * 0.1, c.dx, c.dy + r * 0.92)
  ..close();

/// Bold arrow pointing up, turned clockwise by [angle].
Path dashArrow(Offset c, double r, double angle) {
  const points = [
    Offset(0, -1), Offset(0.9, -0.05), Offset(0.36, -0.05), Offset(0.36, 0.9),
    Offset(-0.36, 0.9), Offset(-0.36, -0.05), Offset(-0.9, -0.05),
  ];
  final co = cos(angle), si = sin(angle);
  return Path()
    ..addPolygon([
      for (final p in points) c + Offset(p.dx * co - p.dy * si, p.dx * si + p.dy * co) * r,
    ], true);
}
