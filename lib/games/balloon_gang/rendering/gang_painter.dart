import 'dart:math';
import 'package:flutter/material.dart';
import '../logic/gang_engine.dart';
import '../logic/gang_track.dart';
import '../models/gang_levels.dart';
import '../models/gang_types.dart';
import 'gang_art.dart';
import 'gang_scene.dart';

class GangWorldColors {
  final Color ground, blob, path, pathEdge, pathDots;
  const GangWorldColors(this.ground, this.blob, this.path, this.pathEdge, this.pathDots);

  static GangWorldColors of(GangWorld world) => const [
        GangWorldColors(Color(0xFF93D96B), Color(0xFF82CC5C), Color(0xFFF4DFAE), Color(0xFFCFAE72), Color(0xFFE5C98E)),
        GangWorldColors(Color(0xFFF9E3A8), Color(0xFFF2D68F), Color(0xFF77D3EA), Color(0xFF3FA6C9), Color(0xFFA8E8F6)),
        GangWorldColors(Color(0xFFEDF6FF), Color(0xFFDCEBFA), Color(0xFFA9C8EA), Color(0xFF7FA5D1), Color(0xFFC6DDF4)),
        GangWorldColors(Color(0xFF7466B8), Color(0xFF6759AA), Color(0xFFCBBDF7), Color(0xFF44387F), Color(0xFFB3A2EC)),
      ][world.index];
}

/// Ground, path and decoration of a level. Never changes while playing.
class GangGroundPainter extends CustomPainter {
  final GangLevel level;
  final GangTrack track;
  GangGroundPainter(this.level) : track = GangTrack(level.path);

  @override
  void paint(Canvas canvas, Size size) {
    final colors = GangWorldColors.of(level.world);
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.scale(size.width / GangEngine.width);
    canvas.drawRect(const Rect.fromLTWH(0, 0, GangEngine.width, GangEngine.height), Paint()..color = colors.ground);
    final rng = Random(level.number * 7);
    for (var i = 0; i < 16; i++) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(rng.nextDouble() * 16, rng.nextDouble() * 10),
          width: 1.5 + rng.nextDouble() * 3,
          height: 1 + rng.nextDouble() * 1.4,
        ),
        Paint()..color = colors.blob,
      );
    }

    final way = Path()..addPolygon([for (final p in track.points) Offset(p.x, p.y)], false);
    Paint stroke(Color c, double w) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(way, stroke(colors.pathEdge, GangEngine.trackHalf * 2 + 0.2));
    canvas.drawPath(way, stroke(colors.path, GangEngine.trackHalf * 2));
    for (var d = 0.6; d < track.length; d += 0.9) {
      final p = track.at(d);
      canvas.drawCircle(
        Offset(p.x + rng.nextDouble() * 0.5 - 0.25, p.y + rng.nextDouble() * 0.5 - 0.25),
        0.06 + rng.nextDouble() * 0.05,
        Paint()..color = colors.pathDots,
      );
    }

    for (var i = 0; i < 70; i++) {
      final p = Point(rng.nextDouble() * 16, rng.nextDouble() * 10);
      if (track.distanceTo(p) > 0.95) _decoration(canvas, Offset(p.x, p.y), i, rng);
    }
    canvas.restore();
  }

  void _decoration(Canvas canvas, Offset o, int i, Random rng) {
    Paint fill(Color c) => Paint()..color = c;
    Paint line(Color c, double w) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round;
    switch (level.world) {
      case GangWorld.meadow:
        if (i % 3 == 0) {
          final c = const [Color(0xFFFF9CC2), Color(0xFFFFFFFF), Color(0xFFFFE36B)][i ~/ 3 % 3];
          for (var k = 0; k < 5; k++) {
            canvas.drawCircle(o + Offset.fromDirection(k * 2 * pi / 5, 0.1), 0.075, fill(c));
          }
          canvas.drawCircle(o, 0.06, fill(const Color(0xFFFFB02E)));
        } else {
          for (final dx in const [-0.1, 0.0, 0.1]) {
            canvas.drawLine(o, o + Offset(dx, -0.18), line(const Color(0xFF6BB548), 0.05));
          }
        }
      case GangWorld.beach:
        if (i % 4 == 0) {
          canvas.save();
          canvas.translate(o.dx, o.dy);
          canvas.rotate(rng.nextDouble() * 6);
          canvas.drawPath(starPath(Offset.zero, 0.2, inner: 0.45), fill(const Color(0xFFFF9A6B)));
          canvas.restore();
        } else if (i % 4 == 1) {
          canvas.drawArc(Rect.fromCircle(center: o, radius: 0.16), pi, pi, true, fill(const Color(0xFFFFC6D5)));
        } else {
          canvas.drawCircle(o, 0.045, fill(const Color(0xFFDDBB74)));
        }
      case GangWorld.snow:
        if (i % 3 == 0) {
          for (var k = 0; k < 3; k++) {
            final d = Offset.fromDirection(k * pi / 3, 0.16);
            canvas.drawLine(o - d, o + d, line(const Color(0xFFB9D6F2), 0.05));
          }
        } else {
          canvas.drawCircle(o, 0.06, fill(Colors.white));
        }
      case GangWorld.moon:
        if (i % 3 == 0) {
          final r = 0.14 + rng.nextDouble() * 0.16;
          canvas.drawOval(Rect.fromCenter(center: o, width: r * 2.4, height: r * 1.6), fill(const Color(0xFF584A99)));
          canvas.drawOval(Rect.fromCenter(center: o + const Offset(0, 0.04), width: r * 1.9, height: r * 1.1), fill(const Color(0xFF64569F)));
        } else if (i % 3 == 1) {
          canvas.drawPath(starPath(o, 0.1, inner: 0.4), fill(const Color(0xFFFFE98A)));
        }
    }
  }

  @override
  bool shouldRepaint(covariant GangGroundPainter old) => old.level != level;
}

/// Everything that moves.
class GangPainter extends CustomPainter {
  final GangScene scene;
  GangPainter({required this.scene, required Listenable clock}) : super(repaint: clock);

  @override
  void paint(Canvas canvas, Size size) {
    final e = scene.engine;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.scale(size.width / GangEngine.width);
    final time = scene.time;

    for (final f in scene.fx.where((f) => f.kind == FxKind.splat)) {
      _splat(canvas, f);
    }

    final selected = scene.selected;
    if (selected != null) _range(canvas, Offset(selected.pos.x, selected.pos.y), selected.stats.range, true);

    final end = Offset(e.track.end.x, e.track.end.y);
    drawCake(canvas, end, 0.85, time: time, bites: 1 - e.hearts / e.loadout.startHearts);

    for (final g in [...e.guards]..sort((a, b) => a.pos.y.compareTo(b.pos.y))) {
      drawGuard(
        canvas, g.kind, Offset(g.pos.x, g.pos.y), 0.58,
        tier: g.tier,
        level: g.level,
        kick: g.sinceShot < 0.22 ? sin(g.sinceShot / 0.22 * pi) : 0,
        time: time,
        lookLeft: cos(g.aim) < -0.01,
      );
    }

    for (final b in [...e.balloons]..sort((a, b) => a.distance.compareTo(b.distance))) {
      final o = Offset(b.pos.x, b.pos.y);
      drawBalloon(
        canvas, b.kind, o, b.kind.radius,
        health: b.hp / b.maxHp,
        time: time + b.maxHp + b.distance,
        slowed: b.slowLeft > 0,
        frozen: b.freezeLeft > 0 && b.kind != BalloonKind.blimp,
      );
      if (b.kind == BalloonKind.blimp) {
        final bar = Rect.fromCenter(center: o - const Offset(0, 1.05), width: 1.8, height: 0.24);
        canvas.drawRRect(RRect.fromRectAndRadius(bar.inflate(0.05), const Radius.circular(0.17)), Paint()..color = kGangInk);
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(bar.left, bar.top, bar.width * b.hp / b.maxHp, bar.height), const Radius.circular(0.12)),
          Paint()..color = const Color(0xFF5BD06A),
        );
      }
    }

    for (final s in e.shots) {
      _shot(canvas, s);
    }
    for (final f in scene.fx) {
      _effect(canvas, f);
    }

    final ghost = scene.ghost, at = scene.ghostAt;
    if (ghost != null && at != null) {
      _range(canvas, at, GuardStats.of(ghost, 0, e.loadout.guards[ghost] ?? 1).range, scene.ghostOk);
      drawGuard(canvas, ghost, at, 0.6, level: e.loadout.guards[ghost] ?? 1);
    }
    canvas.restore();
  }

  void _range(Canvas canvas, Offset o, double r, bool ok) {
    canvas.drawCircle(o, r, Paint()..color = Color(ok ? 0x40FFFFFF : 0x55F2494F));
    canvas.drawCircle(
      o, r,
      Paint()
        ..color = ok ? Colors.white : const Color(0xFFF2494F)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.06,
    );
  }

  void _shot(Canvas canvas, Shot s) {
    final o = Offset(s.pos.x, s.pos.y);
    final angle = atan2(s.velocity.y, s.velocity.x);
    switch (s.from) {
      case GuardKind.raccoon:
        canvas.drawCircle(o, 0.22, Paint()..color = kGangInk);
        canvas.drawCircle(o, 0.17, Paint()..color = const Color(0xFFFF7DBB));
        canvas.drawCircle(o - const Offset(0.06, 0.06), 0.05, Paint()..color = Colors.white);
      case GuardKind.octopus:
        canvas.drawCircle(o, 0.15, Paint()..color = const Color(0xFF4B1F86));
        canvas.drawCircle(o - const Offset(0.04, 0.04), 0.05, Paint()..color = const Color(0xFFB98BF0));
      default:
        canvas.save();
        canvas.translate(o.dx, o.dy);
        canvas.rotate(angle);
        final owl = s.from == GuardKind.owl;
        final l = owl ? 0.36 : 0.26, w = owl ? 0.12 : 0.08;
        final shape = Path()..addPolygon([Offset(l, 0), Offset(-l, -w), Offset(-l * 0.7, 0), Offset(-l, w)], true);
        canvas.drawPath(shape, Paint()..color = owl ? const Color(0xFFFFE3B8) : const Color(0xFF8A5A3A));
        canvas.drawPath(
          shape,
          Paint()
            ..color = kGangInk
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.04,
        );
        canvas.restore();
    }
  }

  void _splat(Canvas canvas, GangFx f) {
    final paint = Paint()..color = f.color.withValues(alpha: 0.75 * (1 - f.t));
    final r = f.size * Curves.easeOut.transform(min(1, f.t * 4));
    canvas.drawCircle(f.pos, r * 0.72, paint);
    for (var i = 0; i < 8; i++) {
      canvas.drawCircle(f.pos + Offset.fromDirection(i * pi / 4 + 0.3, r * (0.75 + 0.1 * (i % 3))), r * 0.2, paint);
    }
  }

  void _effect(Canvas canvas, GangFx f) {
    final fade = 1 - f.t;
    switch (f.kind) {
      case FxKind.splat:
        break;
      case FxKind.bit:
        canvas.drawCircle(f.pos, f.size * (0.4 + 0.6 * fade), Paint()..color = f.color);
      case FxKind.bang:
        canvas.drawPath(
          starPath(f.pos, f.size * (0.7 + 0.5 * f.t), points: 8, inner: 0.6),
          Paint()..color = Colors.white.withValues(alpha: 0.9 * fade),
        );
      case FxKind.ring || FxKind.frost:
        final r = f.size * Curves.easeOut.transform(f.t);
        if (f.kind == FxKind.frost) canvas.drawCircle(f.pos, r, Paint()..color = const Color(0xFFA8E6FF).withValues(alpha: 0.4 * fade));
        canvas.drawCircle(
          f.pos, r,
          Paint()
            ..color = Colors.white.withValues(alpha: fade)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.12,
        );
      case FxKind.text:
        final text = f.text!;
        canvas.save();
        canvas.translate(
          f.pos.dx.clamp(0.9, GangEngine.width - 0.9),
          f.pos.dy.clamp(0.4, GangEngine.height - 0.4),
        );
        canvas.scale(0.021 * (f.t < 0.15 ? 0.6 + f.t / 0.15 * 0.4 : 1) * (f.t > 0.8 ? (1 - f.t) * 5 : 1));
        text.paint(canvas, Offset(-text.width / 2, -text.height / 2));
        canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant GangPainter old) => old.scene != scene;
}
