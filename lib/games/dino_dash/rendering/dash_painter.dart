import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../core/app_theme.dart';
import '../logic/dash_engine.dart';
import '../logic/dash_track.dart';
import '../models/dash_types.dart';
import 'dash_hero.dart';
import 'dash_sprites.dart';

/// Short-lived effect such as a coin sparkle, in world coordinates.
class DashFx {
  final DashEventType type;
  final double x;
  final double y;
  final double z;
  final double born;
  const DashFx(this.type, this.x, this.y, this.z, this.born);

  static const double life = 0.7;
}

/// Sky, sun and hills behind the track. Static, so it is painted only once.
class DashSkyPainter extends CustomPainter {
  final DashWorld world;
  const DashSkyPainter(this.world);

  /// Where the track disappears, as a share of the height.
  static const double crest = 0.385;

  @override
  void paint(Canvas canvas, Size size) {
    final look = DashLook.of(world);
    final w = size.width, h = size.height;
    final rect = Offset.zero & size;
    canvas.clipRect(rect);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: const Alignment(0, -0.1),
          colors: [look.skyTop, look.skyBottom],
        ).createShader(rect),
    );
    final rng = Random(world.index + 3);
    if (world == DashWorld.space) {
      for (var i = 0; i < 90; i++) {
        canvas.drawCircle(
          Offset(rng.nextDouble() * w, rng.nextDouble() * h * 0.4),
          0.6 + rng.nextDouble() * 1.7,
          Paint()..color = Colors.white.withValues(alpha: 0.35 + rng.nextDouble() * 0.6),
        );
      }
    }
    // Sun or moon with rays of light
    final sun = Offset(w * 0.77, h * (world == DashWorld.volcano ? 0.27 : 0.15));
    final sunColor = world == DashWorld.space ? const Color(0xFFFFE9F6) : const Color(0xFFFFF3B0);
    for (final (r, a) in const [(0.2, 0.10), (0.145, 0.16), (0.095, 1.0)]) {
      canvas.drawCircle(sun, h * r, Paint()..color = sunColor.withValues(alpha: a));
    }
    if (world == DashWorld.space) {
      for (final (x, y, r) in const [(-0.03, -0.02, 0.02), (0.03, 0.025, 0.027), (0.035, -0.035, 0.012)]) {
        canvas.drawCircle(sun + Offset(x, y) * h, h * r, Paint()..color = const Color(0xFFE3BFE0));
      }
    } else {
      for (final (x, y, s) in const [(0.12, 0.12, 1.0), (0.42, 0.07, 0.7), (0.58, 0.2, 0.55), (0.93, 0.09, 0.6)]) {
        _cloud(canvas, Offset(w * x, h * y), h * 0.055 * s, Colors.white.withValues(alpha: world == DashWorld.volcano ? 0.35 : 0.88));
      }
    }
    _hills(canvas, size, look.hillFar, 0.115, 5, 1.3);
    if (world == DashWorld.volcano) _volcano(canvas, size);
    _hills(canvas, size, look.hillNear, 0.065, 7, 4.1);
    canvas.drawRect(Rect.fromLTRB(0, h * crest - 1, w, h), Paint()..color = look.fog);
  }

  void _cloud(Canvas canvas, Offset c, double r, Color color) {
    final path = Path()..addRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: c, width: r * 4.6, height: r), Radius.circular(r / 2)));
    for (final (x, y, s) in const [(-0.9, -0.35, 0.85), (0.25, -0.65, 1.15), (1.25, -0.2, 0.7)]) {
      path.addOval(Rect.fromCircle(center: c + Offset(x * r, y * r), radius: r * s));
    }
    canvas.drawPath(path, Paint()..color = color);
  }

  void _hills(Canvas canvas, Size size, Color color, double height, int count, double phase) {
    final base = size.height * crest;
    final path = Path()..moveTo(0, base + 4);
    const steps = 60;
    for (var i = 0; i <= steps; i++) {
      final t = i / steps;
      final wave = 0.62 + 0.38 * sin(t * count * 2 + phase) * cos(t * count * 0.9 + phase * 2);
      path.lineTo(t * size.width, base - size.height * height * wave);
    }
    path
      ..lineTo(size.width, base + 4)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  void _volcano(Canvas canvas, Size size) {
    final h = size.height;
    final base = h * crest;
    final cx = size.width * 0.28;
    canvas.drawPath(
      Path()
        ..moveTo(cx - h * 0.36, base)
        ..quadraticBezierTo(cx - h * 0.1, base - h * 0.08, cx - h * 0.055, base - h * 0.25)
        ..lineTo(cx + h * 0.055, base - h * 0.25)
        ..quadraticBezierTo(cx + h * 0.1, base - h * 0.08, cx + h * 0.36, base)
        ..close(),
      Paint()..color = const Color(0xFF6E3158),
    );
    final lava = Path()
      ..moveTo(cx - h * 0.055, base - h * 0.25)
      ..lineTo(cx + h * 0.055, base - h * 0.25)
      ..quadraticBezierTo(cx + h * 0.05, base - h * 0.16, cx + h * 0.02, base - h * 0.17)
      ..quadraticBezierTo(cx + h * 0.012, base - h * 0.09, cx - h * 0.008, base - h * 0.13)
      ..quadraticBezierTo(cx - h * 0.03, base - h * 0.2, cx - h * 0.055, base - h * 0.25)
      ..close();
    canvas.drawPath(lava, Paint()..color = const Color(0xFFFF7A2E));
    _cloud(canvas, Offset(cx + h * 0.02, base - h * 0.29), h * 0.03, const Color(0xFFFFC9A0).withValues(alpha: 0.7));
  }

  @override
  bool shouldRepaint(covariant DashSkyPainter oldDelegate) => oldDelegate.world != world;
}

class _Item {
  final double z;
  final void Function() draw;
  const _Item(this.z, this.draw);
}

/// Track, scenery, obstacles and the running dino in a simple 3D projection.
class DashPainter extends CustomPainter {
  static const double _behind = 5.2; // distance of the camera behind the dino
  static const double _camHeight = 3.0;
  static const double _near = 1.3;
  static const double _far = 78;
  static const double _drop = 0.0012; // the world bends down in the distance
  static const double _halfTrack = 3.55;

  final DashEngine engine;
  final DashSkinId skin;
  final DashSprites sprites;
  final ValueListenable<double> clock;
  final List<DashFx> fx;

  /// Shows big arrows for the next move.
  final bool showHints;

  /// Seconds until the run starts; the dino waves at the player before that.
  final double Function() countdown;

  DashPainter({
    required this.engine,
    required this.skin,
    required this.sprites,
    required this.clock,
    required this.fx,
    required this.countdown,
    this.showHints = false,
  }) : super(repaint: clock);

  // Camera of the current frame
  late double _w, _h, _f, _horizon, _camX, _camY, _camZ, _bend;

  DashLook get _look => sprites.look;

  Offset _p(double x, double y, double z) {
    final d = max(_near, z - _camZ);
    final s = _f / d;
    return Offset(
      _w / 2 + (x - _camX + _bend * d * d) * s,
      _horizon + (_camY - y + _drop * d * d) * s,
    );
  }

  double _scale(double z) => _f / max(_near, z - _camZ);

  double _fog(double z) => ((z - _camZ - 26) / (_far - 34)).clamp(0.0, 1.0);

  int _fogLevel(double z) => (_fog(z) * DashSprites.fogLevels).round();

  @override
  void paint(Canvas canvas, Size size) {
    final time = clock.value;
    _w = size.width;
    _h = size.height;
    _f = _h * 0.95;
    _horizon = _h * 0.27;
    _camX = engine.x * 0.72;
    _camY = _camHeight + engine.y * 0.45;
    _camZ = engine.z - _behind;
    _bend = sin(engine.z / 90) * 0.0011;
    canvas.save();
    canvas.clipRect(Offset.zero & size);

    final items = <_Item>[];
    _addScenery(canvas, items);
    _addTrackItems(canvas, items, time);
    items.add(_Item(engine.z - 0.01, () => _drawHero(canvas, time)));
    items.sort((a, b) => b.z.compareTo(a.z));

    // Things behind the crest are partly hidden by the ground in front of them.
    final crest = _camZ + sqrt(_camHeight / _drop);
    var i = 0;
    for (; i < items.length && items[i].z > crest; i++) {
      items[i].draw();
    }
    _drawGround(canvas);
    for (; i < items.length; i++) {
      items[i].draw();
    }
    _drawWeather(canvas, time);
    if (engine.turbo) _drawSpeedLines(canvas, time);
    if (showHints && countdown() <= 0) _drawHint(canvas, time);
    canvas.restore();
  }

  // --- Ground -------------------------------------------------------------

  void _quad(Canvas canvas, double x1, double x2, double z1, double z2, Color color) {
    final a = _p(x1, 0, z1), b = _p(x2, 0, z1), c = _p(x2, 0, z2), d = _p(x1, 0, z2);
    canvas.drawPath(
      Path()
        ..moveTo(a.dx, a.dy + 0.7)
        ..lineTo(b.dx, b.dy + 0.7)
        ..lineTo(c.dx, c.dy)
        ..lineTo(d.dx, d.dy)
        ..close(),
      Paint()..color = color,
    );
  }

  void _drawGround(Canvas canvas) {
    const step = 3.0;
    final first = ((_camZ + _near) / step).floor();
    for (var i = ((_camZ + 52) / step).floor(); i >= first; i--) {
      final z1 = max(i * step, _camZ + _near), z2 = (i + 1) * step;
      if (z2 <= z1) continue;
      final fog = _fog(z1);
      Color c(Color a, Color b) => Color.lerp(i.isEven ? a : b, _look.fog, fog)!;
      final top = _p(0, 0, z2).dy;
      canvas.drawRect(Rect.fromLTRB(0, top, _w, _p(0, 0, z1).dy + 0.7), Paint()..color = c(_look.groundA, _look.groundB));
      _quad(canvas, -_halfTrack - 0.3, _halfTrack + 0.3, z1, z2, c(_look.edge, Color.lerp(_look.edge, Colors.black, 0.12)!));
      _quad(canvas, -_halfTrack, _halfTrack, z1, z2, c(_look.pathA, _look.pathB));
      if (i.isEven) {
        for (final x in const [-1.1, 1.1]) {
          _quad(canvas, x - 0.06, x + 0.06, z1, z2 - 1.0 > z1 ? z2 - 1.0 : z2, c(_look.lane, _look.lane));
        }
      }
    }
  }

  // --- Scenery ------------------------------------------------------------

  void _addScenery(Canvas canvas, List<_Item> items) {
    const step = 4.6;
    for (var i = ((_camZ + _near) / step).ceil(); i * step < _camZ + _far; i++) {
      for (final side in const [-1, 1]) {
        final hash = (i * 7349 + (side > 0 ? 9151 : 0)) * 2654435761 & 0x7fffffff;
        final z = i * step + (side > 0 ? step / 2 : 0);
        final x = side * (5.4 + (hash >> 8) % 100 / 100 * 4.2);
        final sprite = DashSprite.values[DashSprite.decoA.index + const [0, 0, 1, 2, 0, 3, 1, 3][(hash >> 4) % 8]];
        final size = 0.9 + (hash >> 16) % 50 / 100;
        items.add(_Item(z, () => _sprite(canvas, sprite, x, 0, z, grow: size)));
      }
    }
  }

  void _sprite(Canvas canvas, DashSprite sprite, double x, double y, double z,
      {double grow = 1, double stretchX = 1, int variant = 0}) {
    if (z - _camZ < _near) return;
    final o = _p(x, y, z);
    final s = _scale(z) * grow;
    if (o.dx < -4 * s || o.dx > _w + 4 * s) return;
    canvas.save();
    canvas.translate(o.dx, o.dy);
    canvas.scale(s * stretchX, s);
    canvas.drawPicture(sprites.get(sprite, _fogLevel(z), variant: variant));
    canvas.restore();
  }

  // --- Things on the track ------------------------------------------------

  void _addTrackItems(Canvas canvas, List<_Item> items, double time) {
    final to = _camZ + _far;
    for (final o in engine.obstacles) {
      if (o.z > to) break;
      if (o.gone || o.end < _camZ + _near) continue;
      final x = DashTrackBuilder.laneX(o.lane);
      switch (o.kind) {
        case DashObstacleKind.hurdle:
          items.add(_Item(o.z, () => _sprite(canvas, DashSprite.hurdle, x, 0, o.z)));
        case DashObstacleKind.gate:
          items.add(_Item(o.z, () => _sprite(canvas, DashSprite.gate, x, 0, o.z)));
        case DashObstacleKind.wagon:
          _addWagon(canvas, items, o, x);
      }
    }
    for (final c in engine.coins) {
      if (c.z > to) break;
      if (c.taken || c.z < _camZ + _near) continue;
      final spin = cos(time * 4 + c.z * 0.35);
      items.add(_Item(c.z, () {
        _sprite(canvas, DashSprite.coin, c.x, c.y + 0.05 * sin(time * 4 + c.z), c.z,
            stretchX: spin.abs() < 0.18 ? 0.18 : spin.abs());
      }));
    }
    for (final p in engine.powerUps) {
      if (p.taken || p.z > to || p.z < _camZ + _near) continue;
      final sprite = DashSprite.values[DashSprite.magnet.index + p.kind.index];
      items.add(_Item(
        p.z,
        () => _sprite(canvas, sprite, DashTrackBuilder.laneX(p.lane), 0.1 + 0.1 * sin(time * 5), p.z, grow: 1.25),
      ));
    }
    if (engine.finishZ < to) {
      items.add(_Item(engine.finishZ, () => _sprite(canvas, DashSprite.finish, 0, 0, engine.finishZ)));
    }
    for (final f in fx) {
      final age = (time - f.born) / DashFx.life;
      if (age >= 0 && age < 1 && f.z - _camZ > _near) items.add(_Item(f.z - 0.4, () => _drawFx(canvas, f, age)));
    }
  }

  /// A wagon is cut into slices, so that everything around it is sorted correctly.
  void _addWagon(Canvas canvas, List<_Item> items, DashObstacle o, double x) {
    const h = DashObstacle.wagonHeight;
    const half = 1.0;
    final variant = (o.z.floor() + o.lane) % DashSprites.wagonColors.length;
    final base = DashSprites.wagonColors[variant];
    final bodyStart = o.ramp ? o.z + DashObstacle.rampLength : o.z;

    if (o.ramp) {
      items.add(_Item(o.z + DashObstacle.rampLength - 0.01, () => _drawRamp(canvas, o, x)));
    } else {
      items.add(_Item(o.z, () => _sprite(canvas, DashSprite.wagonFront, x, 0, o.z, variant: variant)));
    }

    const slice = 2.0;
    for (var a = bodyStart; a < o.end - 0.01; a += slice) {
      final z1 = max(a, _camZ + _near), z2 = min(a + slice, o.end);
      if (z2 <= z1) continue;
      final even = ((a - bodyStart) / slice).round().isEven;
      items.add(_Item(z2, () {
        final fog = _fogLevel(z1);
        final side = Paint()..color = sprites.tint(Color.lerp(base, const Color(0xFF1E1436), even ? 0.28 : 0.34)!, fog);
        // Only the side that faces the camera is visible, and a wagon next to it covers most of it.
        final dir = _p(x, 0, z1).dx < _w / 2 ? 1 : -1;
        final sx = x + dir * half;
        final hidden = _roofAt(o.lane + dir, z1 + 0.05) && _roofAt(o.lane + dir, z2 - 0.05);
        final bottom = hidden ? h - 0.12 : 0.15;
        final p1 = _p(sx, bottom, z1), p2 = _p(sx, bottom, z2), p3 = _p(sx, h, z2), p4 = _p(sx, h, z1);
        canvas.drawPath(Path()..addPolygon([p1, p2, p3, p4], true), side);
        final w1 = _p(sx, 0.75, z1 + 0.35), w2 = _p(sx, 0.75, z2 - 0.35);
        final w3 = _p(sx, 1.25, z2 - 0.35), w4 = _p(sx, 1.25, z1 + 0.35);
        if (!hidden) {
          canvas.drawPath(
            Path()..addPolygon([w1, w2, w3, w4], true),
            Paint()..color = sprites.tint(const Color(0xFFFFE9A8), fog),
          );
        }
        final roof = sprites.world == DashWorld.winter
            ? const Color(0xFFF4FAFF)
            : Color.lerp(base, Colors.white, even ? 0.45 : 0.36)!;
        canvas.drawPath(
          Path()..addPolygon([_p(x - half, h, z1), _p(x + half, h, z1), _p(x + half, h, z2), _p(x - half, h, z2)], true),
          Paint()..color = sprites.tint(roof, fog),
        );
        canvas.drawPath(
          Path()
            ..addPolygon([_p(x - 0.45, h, z1), _p(x + 0.45, h, z1), _p(x + 0.45, h, z2), _p(x - 0.45, h, z2)], true),
          Paint()..color = sprites.tint(Color.lerp(roof, base, 0.35)!, fog),
        );
      }));
    }
  }

  bool _roofAt(int lane, double z) => lane >= 0 && lane <= 2 && engine.groundAt(lane, z) >= DashObstacle.wagonHeight;

  void _drawRamp(Canvas canvas, DashObstacle o, double x) {
    const h = DashObstacle.wagonHeight;
    final z2 = o.z + DashObstacle.rampLength;
    final z1 = max(o.z, _camZ + _near);
    if (z2 <= z1) return;
    final fog = _fogLevel(o.z);
    double y(double z) => h * (z - o.z) / DashObstacle.rampLength;
    Path strip(double x1, double x2, double a, double b) =>
        Path()..addPolygon([_p(x1, y(a), a), _p(x2, y(a), a), _p(x2, y(b), b), _p(x1, y(b), b)], true);

    final sx = _p(x, 0, z1).dx < _w / 2 ? x + 1.0 : x - 1.0;
    canvas.drawPath(
      Path()..addPolygon([_p(sx, 0, z1), _p(sx, 0, z2), _p(sx, h, z2), _p(sx, y(z1), z1)], true),
      Paint()..color = sprites.tint(const Color(0xFFB5762E), fog),
    );
    canvas.drawPath(strip(x - 1.0, x + 1.0, z1, z2), Paint()..color = sprites.tint(const Color(0xFFFFC94D), fog));
    // Chevrons show that this one can be climbed
    final chevron = Paint()..color = sprites.tint(const Color(0xFFFF7A3C), fog);
    for (var i = 0; i < 3; i++) {
      final a = o.z + 0.35 + i * 0.95;
      if (a < z1) continue;
      canvas.drawPath(
        Path()
          ..addPolygon([
            _p(x - 0.65, y(a), a),
            _p(x, y(a + 0.45), a + 0.45),
            _p(x + 0.65, y(a), a),
            _p(x + 0.65, y(a + 0.35), a + 0.35),
            _p(x, y(a + 0.8), a + 0.8),
            _p(x - 0.65, y(a + 0.35), a + 0.35),
          ], true),
        chevron,
      );
    }
  }

  // --- Hero ---------------------------------------------------------------

  void _drawHero(Canvas canvas, double time) {
    final z = engine.z;
    final lane = ((engine.x / 2.2).round() + 1).clamp(0, 2);
    final ground = engine.groundAt(lane, z);
    final shadow = _p(engine.x, ground, z);
    final s = _scale(z);
    final height = ((engine.y - ground) / 2).clamp(0.0, 1.0);
    canvas.drawOval(
      Rect.fromCenter(center: shadow, width: s * (1.15 - height * 0.4), height: s * (0.26 - height * 0.1)),
      Paint()..color = Color.fromRGBO(30, 16, 48, 0.32 - height * 0.12),
    );

    final waiting = countdown() > 0;
    final facingUs = countdown() > 0.9 || engine.won;
    final blinkOff = engine.safeTimer > 0 && !engine.turbo && !engine.over && (time * 9) % 1 < 0.35;
    final o = _p(engine.x, engine.y, z);
    canvas.save();
    canvas.translate(o.dx, o.dy);
    canvas.scale(s * 1.04);
    if (engine.turbo) {
      for (final (r, a) in const [(1.15, 0.16), (0.95, 0.22)]) {
        canvas.drawCircle(
          const Offset(0, -0.85),
          r + 0.05 * sin(time * 18),
          Paint()..color = HSVColor.fromAHSV(a, (time * 300) % 360, 0.7, 1).toColor(),
        );
      }
    }
    if (!blinkOff) {
      final hop = engine.won ? sin(time * 9).abs() * 0.35 : 0.0;
      canvas.save();
      canvas.translate(0, -hop);
      drawDashHero(
        canvas,
        skin,
        DashPose(
          run: waiting || engine.over ? 0 : z * 1.45,
          time: time,
          airborne: engine.airborne,
          sliding: engine.sliding,
          lean: ((DashTrackBuilder.laneX(engine.lane) - engine.x) / 1.6).clamp(-1.0, 1.0),
          happy: engine.won,
          sad: engine.lost,
          waving: waiting,
          standing: waiting || engine.over,
        ),
        front: facingUs || engine.lost,
      );
      canvas.restore();
    }
    if (engine.shield) {
      const c = Offset(0, -0.85);
      final r = 1.08 + 0.03 * sin(time * 5);
      canvas.drawCircle(c, r, Paint()..color = const Color(0x1E9BE4FF));
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..color = const Color(0xCCBFF0FF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.06,
      );
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r * 0.82),
        3.6,
        0.8,
        false,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 0.08,
      );
    }
    if (engine.magnetTimer > 0) {
      final t = (time * 1.6) % 1;
      canvas.drawCircle(
        const Offset(0, -0.8),
        1.7 - t * 0.9,
        Paint()
          ..color = Color.fromRGBO(255, 110, 140, t * 0.75)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.05,
      );
    }
    canvas.restore();
  }

  // --- Effects ------------------------------------------------------------

  void _drawFx(Canvas canvas, DashFx f, double age) {
    // Coins sparkle next to the dino, everything else stays where it happened.
    final z = f.type == DashEventType.coin ? engine.z : f.z;
    final o = _p(f.x, f.y, z);
    final s = _scale(z);
    final fade = 1 - age;
    switch (f.type) {
      case DashEventType.coin:
        // Fly outwards from the edge of the dino, so that it stays visible.
        for (var i = 0; i < 3; i++) {
          final a = i * 2 * pi / 3 + f.z;
          canvas.drawPath(
            dashStar(o + Offset(cos(a) * 1.15, sin(a) - 0.2) * s * (0.62 + age * 0.5), s * 0.12 * fade),
            Paint()..color = const Color(0xFFFFF0A0).withValues(alpha: fade),
          );
        }
      case DashEventType.hit || DashEventType.smash || DashEventType.shieldBreak:
        for (var i = 0; i < 9; i++) {
          final a = i * 2 * pi / 9;
          final d = Curves.easeOut.transform(age);
          canvas.drawCircle(
            o + Offset(cos(a) * 1.3, sin(a) * 0.9) * s * d,
            s * 0.36 * fade,
            Paint()..color = Colors.white.withValues(alpha: 0.85 * fade),
          );
          canvas.drawPath(
            dashStar(o + Offset(cos(a + 0.35) * 1.5, sin(a + 0.35) * 1.2) * s * d, s * 0.2 * fade),
            Paint()..color = DashSprites.wagonColors[i % 4].withValues(alpha: fade),
          );
        }
      case DashEventType.powerUp:
        canvas.drawCircle(
          o - Offset(0, s * 0.8),
          s * (0.5 + age * 1.6),
          Paint()
            ..color = const Color(0xFFFFE27A).withValues(alpha: fade)
            ..style = PaintingStyle.stroke
            ..strokeWidth = s * 0.16 * fade,
        );
      case DashEventType.land || DashEventType.slide:
        for (final side in const [-1, 1]) {
          for (var i = 0; i < 3; i++) {
            canvas.drawCircle(
              o + Offset(side * (0.3 + age * (0.5 + i * 0.25)), -0.05 - age * 0.15 * i) * s,
              s * (0.17 - i * 0.03) * fade,
              Paint()..color = Color.lerp(_look.pathA, Colors.white, 0.55)!.withValues(alpha: 0.8 * fade),
            );
          }
        }
      default:
        break;
    }
  }

  void _drawWeather(Canvas canvas, double time) {
    final (Color color, double fall, int count) = switch (sprites.world) {
      DashWorld.jungle => (const Color(0xFFFFF7B0), -14.0, 14),
      DashWorld.volcano => (const Color(0xFFFFA04A), -46.0, 26),
      DashWorld.winter => (Colors.white, 70.0, 46),
      DashWorld.space => (const Color(0xFFC9F6FF), 10.0, 18),
    };
    final p = Paint();
    for (var i = 0; i < count; i++) {
      final depth = 0.5 + (i * 37 % 50) / 50;
      final x = (i * 211.3 + sin(time * 0.9 + i) * 26 - engine.x * 24 * depth) % (_w + 20) - 10;
      final y = (i * 157.7 + time * fall * depth) % (_h + 20) - 10;
      canvas.drawCircle(Offset(x, y), 1.2 + depth * 2.1, p..color = color.withValues(alpha: 0.35 + 0.35 * depth));
    }
  }

  void _drawSpeedLines(Canvas canvas, double time) {
    final center = Offset(_w / 2, _h * 0.45);
    final p = Paint()
      ..color = Colors.white.withValues(alpha: 0.5)
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 22; i++) {
      final a = i * 2 * pi / 22 + 0.1;
      final t = (time * 2.2 + i * 0.37) % 1;
      final d = Offset(cos(a) * _w * 0.62, sin(a) * _h * 0.75);
      canvas.drawLine(center + d * (0.62 + t * 0.4), center + d * (0.75 + t * 0.5), p..strokeWidth = 1.5 + t * 3);
    }
  }

  void _drawHint(Canvas canvas, double time) {
    final hint = engine.hint(1.25);
    if (hint == null) return;
    final (angle, dir) = switch (hint) {
      DashHint.jump => (0.0, const Offset(0, -1)),
      DashHint.slide => (pi, const Offset(0, 1)),
      DashHint.left => (-pi / 2, const Offset(-1, 0)),
      DashHint.right => (pi / 2, const Offset(1, 0)),
    };
    final r = _h * 0.085;
    final hero = _p(engine.x, 0.9, engine.z);
    final side = switch (hint) {
      DashHint.left => Offset(-_h * 0.27, 0),
      DashHint.right => Offset(_h * 0.27, 0),
      _ => Offset(_h * 0.25, -_h * 0.06),
    };
    final o = hero + side + dir * (sin(time * 9) * r * 0.28);
    canvas.drawCircle(o, r * 1.18, Paint()..color = const Color(0xFF3A2A55));
    canvas.drawCircle(o, r * 1.05, Paint()..color = const Color(0xFFFFD23C));
    canvas.drawPath(dashArrow(o, r * 0.72, angle), Paint()..color = const Color(0xFF3A2A55));
  }

  @override
  bool shouldRepaint(covariant DashPainter oldDelegate) => true;
}
