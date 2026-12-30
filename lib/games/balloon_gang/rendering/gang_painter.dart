import 'dart:math';
import 'package:flutter/material.dart';
import '../logic/gang_engine.dart';
import '../models/gang_types.dart';
import 'gang_art.dart';
import 'gang_brush.dart';
import 'gang_guards.dart' show drawNut;
import 'gang_perk_icons.dart';
import 'gang_scene.dart';
import 'gang_sprites.dart';

/// Everything that moves.
class GangPainter extends CustomPainter {
  final GangScene scene;
  final GangSprites sprites;
  GangPainter({required this.scene, required this.sprites, required Listenable clock}) : super(repaint: clock);

  @override
  void paint(Canvas canvas, Size size) {
    final e = scene.engine;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.scale(size.width / GangEngine.width);
    sprites.setScale(size.width / GangEngine.width);
    final time = scene.time;

    for (final f in scene.fx.where((f) => f.kind == FxKind.splat)) {
      _splat(canvas, f);
    }

    _cloudShadows(canvas, e.level.world, time);
    final selected = scene.selected;
    if (selected != null) {
      final o = Offset(selected.pos.x, selected.pos.y);
      _range(canvas, o, selected.stats.range, true);
      if (selected.tier < GuardKind.maxTier) {
        // Green ring: this is how far it goes after the upgrade
        final next = GuardStats.of(selected.kind, selected.tier + 1, selected.level).range;
        if (next > selected.stats.range) canvas.drawCircle(o, next, line(kPerkGreen, 0.09));
      }
    }

    final end = Offset(e.track.end.x, e.track.end.y);
    drawCake(canvas, end, 0.92, time: time, bites: 1 - e.hearts / e.loadout.startHearts);

    void hero(Guard g) {
      // A happy jump after placing and upgrading
      final since = time - (scene.changed[g] ?? -9);
      final hop = since < 0.6 ? sin(since / 0.6 * pi) : 0.0;
      sprites.guard(
        canvas, g, Offset(g.pos.x, g.pos.y - hop * 0.35), (0.58 + g.tier * 0.025) * (1 + hop * 0.2),
        attack: g.sinceShot / _attackTime(g),
        time: time,
        away: _leap(g),
      );
    }

    final heroes = [...e.guards]..sort((a, b) => a.pos.y.compareTo(b.pos.y));
    for (final g in heroes) {
      if (_leap(g) == null) hero(g);
    }

    for (final b in e.balloons) {
      glow(canvas, Offset(b.pos.x + 0.14, b.pos.y + b.kind.radius * 0.95), b.kind.radius * 1.05, b.kind.radius * 0.42, const Color(0x66201038));
    }
    for (final b in [...e.balloons]..sort((a, b) => a.distance.compareTo(b.distance))) {
      final o = Offset(b.pos.x, b.pos.y);
      if (b.kind != BalloonKind.blimp) {
        sprites.balloon(canvas, b, o, time + b.distance);
        continue;
      }
      drawBalloon(canvas, b.kind, o, b.kind.radius, health: b.hp / b.maxHp, time: time, slowed: b.slowLeft > 0);
      final box = Rect.fromCenter(center: o - const Offset(0, 1.05), width: 1.8, height: 0.24);
      canvas.drawRRect(RRect.fromRectAndRadius(box.inflate(0.05), const Radius.circular(0.17)), Paint()..color = kGangInk);
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(box.left, box.top, box.width * b.hp / b.maxHp, box.height), const Radius.circular(0.12)),
        Paint()..color = const Color(0xFF5BD06A),
      );
    }

    // Pinky sits on top of the balloon she gnaws
    for (final g in heroes) {
      if (_leap(g) != null) hero(g);
    }

    // Green arrow: there are enough coins to make this hero better
    if (!e.finished) {
      for (final g in e.guards) {
        if (g.tier >= GuardKind.maxTier || e.coins < g.kind.tierCost(g.tier) || _leap(g) != null) continue;
        drawUpArrow(canvas, Offset(g.pos.x + 0.55, g.pos.y - 0.5 - 0.07 * sin(time * 5).abs()), 0.21);
      }
    }

    for (final s in e.shots) {
      _shot(canvas, s);
    }
    for (final f in scene.fx) {
      _effect(canvas, f);
    }

    _weather(canvas, e.level.world, time);

    final ghost = scene.ghost, at = scene.ghostAt;
    if (ghost != null && at != null) {
      _range(canvas, at, GuardStats.of(ghost, 0, e.loadout.guards[ghost] ?? 1).range, scene.ghostOk);
      drawGuard(canvas, ghost, at, 0.6, level: e.loadout.guards[ghost] ?? 1);
    }
    canvas.restore();
  }

  /// Where Pinky is during her attack, null while she sits on her stand.
  static Offset? _leap(Guard g) {
    if (g.prey.isEmpty || g.sinceShot >= _attackTime(g)) return null;
    const leg = GangEngine.leapTime, stop = leg + GangEngine.nibbleTime;
    final i = (g.sinceShot / stop).floor(), t = g.sinceShot - i * stop;
    // She sits on top of the balloon
    Offset place(int n) => n < 0 || n >= g.prey.length
        ? Offset(g.pos.x, g.pos.y)
        : Offset(g.prey[n].pos.x, g.prey[n].pos.y - g.prey[n].kind.radius * 0.9);
    if (t >= leg) return place(i) + Offset(sin(t * 90) * 0.05, 0);
    final k = t / leg;
    return Offset.lerp(place(i - 1), place(i), k)! - Offset(0, sin(k * pi) * 0.5);
  }

  static double _attackTime(Guard g) => switch (g.kind) {
        GuardKind.rat => g.prey.length * (GangEngine.leapTime + GangEngine.nibbleTime) + GangEngine.leapTime,
        GuardKind.chicken => 0.9,
        GuardKind.penguin => 0.6,
        GuardKind.hedgehog => 0.32,
        GuardKind.elephant || GuardKind.sheep || GuardKind.squirrel => 0.5,
        _ => 0.42,
      };

  void _cloudShadows(Canvas canvas, GangWorld world, double time) {
    if (world == GangWorld.moon) return;
    for (var i = 0; i < 3; i++) {
      final x = (time * 0.35 + i * 8.3) % 24 - 4, y = 1.8 + i * 3.1;
      for (final (dx, dy, r) in const [(-1.1, 0.1, 1.2), (0.0, 0.0, 1.7), (1.2, 0.15, 1.3)]) {
        glow(canvas, Offset(x + dx, y + dy), r, r * 0.6, const Color(0x1F182048));
      }
    }
  }

  /// Butterflies, glittering water, snow or shooting stars.
  void _weather(Canvas canvas, GangWorld world, double time) {
    switch (world) {
      case GangWorld.meadow:
        for (var i = 0; i < 4; i++) {
          final o = Offset(
            8 + 7 * sin(time * (0.13 + i * 0.03) + i * 2.1),
            5 + 4 * sin(time * (0.19 + i * 0.02) + i * 1.3),
          );
          final c = const [Color(0xFFFF9A3D), Color(0xFF6FC8FF), Color(0xFFFFE45C), Color(0xFFFF8FD0)][i];
          glow(canvas, o + const Offset(0.12, 0.3), 0.16, 0.08, const Color(0x55201038));
          at(canvas, o.dx, o.dy, () {
            for (final side in const [-1.0, 1.0]) {
              at(canvas, 0, 0, () {
                canvas.drawOval(const Rect.fromLTRB(0.01, -0.16, 0.19, 0.03), fill(shade(c, 0.35)));
                canvas.drawOval(const Rect.fromLTRB(0.02, -0.14, 0.17, 0.02), fill(c));
                canvas.drawOval(const Rect.fromLTRB(0.01, 0.0, 0.14, 0.12), fill(shade(c, 0.12)));
              }, sx: side * (0.35 + 0.65 * sin(time * 13 + i).abs()), sy: 1);
            }
            canvas.drawLine(const Offset(0, -0.08), const Offset(0, 0.09), line(const Color(0xFF3A2418), 0.04));
          }, turn: sin(time * 0.7 + i) * 0.5);
        }
      case GangWorld.beach:
        final track = scene.engine.track;
        for (var i = 0; i < 26; i++) {
          final p = track.at(track.length * ((i * 0.618) % 1));
          final a = sin(time * 2.4 + i * 1.9);
          if (a <= 0) continue;
          final o = Offset(p.x + 0.3 * sin(i * 5.0), p.y + 0.3 * cos(i * 3.0));
          at(canvas, o.dx, o.dy, () => canvas.drawPath(_sparkle, fill(Colors.white)), sx: a * 0.13);
        }
      case GangWorld.snow:
        for (var i = 0; i < 45; i++) {
          final y = (time * (0.5 + i % 5 * 0.16) + i * 1.37) % 10.6 - 0.3;
          final x = (i * 3.71 + sin(time * 0.8 + i) * 0.5) % 16;
          canvas.drawCircle(Offset(x, y), 0.035 + i % 4 * 0.017, fill(const Color(0xEEFFFFFF)));
          canvas.drawCircle(Offset(x + 0.02, y + 0.03), 0.035 + i % 4 * 0.017, fill(const Color(0x336FA5DB)));
        }
      case GangWorld.moon:
        for (var i = 0; i < 22; i++) {
          final a = sin(time * 1.7 + i * 2.3);
          if (a <= 0) continue;
          at(canvas, (i * 6.17) % 16, (i * 3.83) % 10, () => canvas.drawPath(_sparkle, fill(const Color(0xDDFFF6C2))), sx: a * 0.12);
        }
        final t = time % 7;
        if (t < 0.9) {
          final o = Offset(-1 + t * 20, 0.6 + t * 4 + (time ~/ 7 % 3) * 1.5);
          _trail(canvas, o, atan2(4, 20), 2.6, 0.09, const Color(0xFFFFF2A8));
          canvas.drawPath(starPath(o, 0.17), fill(const Color(0xFFFFFBE0)));
        }
    }
  }

  static final Path _sparkle = starPath(Offset.zero, 1, points: 4, inner: 0.22);

  /// Fading streak behind something fast.
  void _trail(Canvas canvas, Offset o, double angle, double length, double w, Color c) {
    at(canvas, o.dx, o.dy, () {
      const box = Rect.fromLTRB(-1, -1, 0, 1);
      canvas.drawPath(_streak, _trailPaint(c, box));
    }, turn: angle, sx: length, sy: w);
  }

  static final Path _streak = Path()
    ..moveTo(0, -1)
    ..lineTo(-1, 0)
    ..lineTo(0, 1)
    ..close();
  static final Map<Color, Paint> _trails = {};
  static Paint _trailPaint(Color c, Rect box) => _trails[c] ??= Paint()
    ..shader = LinearGradient(colors: [c.withValues(alpha: 0), c.withValues(alpha: 0.85)]).createShader(box);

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

  /// Every upgrade step has its own projectile.
  void _shot(Canvas canvas, Shot s) {
    final o = Offset(s.pos.x, s.pos.y);
    final angle = atan2(s.velocity.y, s.velocity.x);
    final tier = s.tier, spin = scene.time * 14;
    switch (s.from) {
      case GuardKind.squirrel:
        final r = 0.2 + tier * 0.035;
        final high = s.rolling ? 0.0 : sin((1 - s.life / s.fullLife) * pi) * 0.8;
        glow(canvas, o + Offset(0, r), r * 1.2, r * 0.5, const Color(0x77201038));
        if (tier >= 3) glow(canvas, o - Offset(0, high), r * 2.4, r * 2.4, const Color(0x99FFE27A));
        if (s.rolling) {
          // Dust behind the nut
          final p = scene.engine.track.at(s.rollFrom! + 0.35);
          for (var i = 0; i < 3; i++) {
            final k = (scene.time * 3 + i / 3) % 1;
            canvas.drawCircle(Offset(p.x, p.y + r * 0.6 - k * 0.2), 0.05 + 0.12 * k, fill(const Color(0x66FFF3DC)));
          }
        }
        at(canvas, o.dx, o.dy - high, () => drawNut(canvas, tier), turn: -spin, sx: r);
      case GuardKind.raccoon:
        // Flies in a high arc
        final k = 1 - s.life / s.fullLife;
        final high = sin(k * pi) * 0.9;
        final r = 0.2 + tier * 0.045;
        glow(canvas, o + const Offset(0, 0.1), r * 1.3, r * 0.6, const Color(0x77201038));
        final c = const [Color(0xFFFF6BB5), Color(0xFF38C6F4), Color(0xFF45D06A), Color(0xFF3B2F5E)][tier];
        final p = o - Offset(0, high);
        if (tier >= 1) _trail(canvas, p, angle, 0.5 + tier * 0.2, r * 0.8, c);
        at(canvas, p.dx, p.dy, () {
          ball(canvas, 0, 0, 1, 1, c, edge: 0.16);
          if (tier == 2) {
            canvas.drawArc(const Rect.fromLTRB(-0.7, -0.7, 0.7, 0.7), 0.4, 2, false, line(const Color(0xFFFFE45C), 0.3));
          } else if (tier == 3) {
            // Rainbow bomb with a burning fuse
            for (final (i, band) in const [Color(0xFFFF4D5E), Color(0xFFFFC52E), Color(0xFF45D06A)].indexed) {
              canvas.drawArc(Rect.fromCircle(center: Offset.zero, radius: 0.76 - i * 0.2), -0.5, 2.2, false, line(band, 0.19));
            }
            canvas.drawLine(const Offset(0, -0.95), const Offset(0.25, -1.4), line(const Color(0xFFD9A045), 0.17));
            canvas.drawPath(starPath(const Offset(0.28, -1.5), 0.5, points: 6, turn: spin), fill(const Color(0xFFFFD23C)));
            canvas.drawCircle(const Offset(0.28, -1.5), 0.2, fill(Colors.white));
          }
          shine(canvas, -0.4, -0.45, 0.26, 0.15);
        }, turn: tier == 3 ? sin(spin * 0.4) * 0.5 : spin * 0.3, sx: r);
      case GuardKind.octopus:
        final c = const [Color(0xFF5B2D9B), Color(0xFF5B2D9B), Color(0xFFE0307E), Color(0xFF14C4E8)][tier];
        final r = const [0.13, 0.14, 0.18, 0.18][tier];
        if (tier >= 3) glow(canvas, o, r * 2.6, r * 2.6, const Color(0xAA55F0FF));
        at(canvas, o.dx, o.dy, () {
          // Drop with a tail; from step 1 on long and pointed
          final tail = tier >= 1 ? -2.6 : -1.7;
          final drop = Path()
            ..moveTo(tail, 0)
            ..quadraticBezierTo(-0.5, -1, 0.1, -0.95)
            ..arcToPoint(const Offset(0.1, 0.95), radius: const Radius.circular(0.95))
            ..quadraticBezierTo(-0.5, 1, tail, 0)
            ..close();
          solid(canvas, drop, c, edge: 0.18);
          shine(canvas, 0.2, -0.4, 0.3, 0.17, 0.2);
        }, turn: angle, sx: r);
      case GuardKind.owl:
        final c = const [Color(0xFFFFE0AE), Color(0xFFFFE0AE), Color(0xFFC9DBF5), Color(0xFFFFC52E)][tier];
        if (tier >= 1) _trail(canvas, o, angle, 0.9 + tier * 0.5, 0.07 + tier * 0.035, tier == 3 ? const Color(0xFFFFB01F) : (tier == 2 ? const Color(0xFF8FC8FF) : Colors.white));
        if (tier >= 3) glow(canvas, o, 0.6, 0.6, const Color(0xBBFFE27A));
        at(canvas, o.dx, o.dy, () {
          final quill = Path()
            ..moveTo(1, 0)
            ..quadraticBezierTo(0.2, -0.5, -0.8, -0.3)
            ..lineTo(-0.55, 0)
            ..lineTo(-0.8, 0.3)
            ..quadraticBezierTo(0.2, 0.5, 1, 0)
            ..close();
          solid(canvas, quill, c, edge: 0.09);
          canvas.drawLine(const Offset(-1.05, 0), const Offset(0.75, 0), line(shade(c, 0.45), 0.08));
          if (tier >= 3) canvas.drawPath(starPath(const Offset(0.75, 0), 0.52, turn: spin), fill(const Color(0xFFFFFBE0)));
        }, turn: angle, sx: 0.36 + tier * 0.035);
      default:
        final c = const [Color(0xFF94582F), Color(0xFFB0683A), Color(0xFFA9C4EA), Color(0xFFFFC52E)][tier];
        if (tier >= 1) _trail(canvas, o, angle, 0.35 + tier * 0.25, 0.05 + tier * 0.03, tier == 3 ? const Color(0xFFFF8A1E) : (tier == 2 ? const Color(0xFF7FD0FF) : const Color(0xFFFFE9C4)));
        if (tier >= 3) glow(canvas, o, 0.42, 0.42, const Color(0xAAFFD75E));
        at(canvas, o.dx, o.dy, () {
          solid(canvas, polygon(const [Offset(1, 0), Offset(-0.7, -0.3), Offset(-0.95, 0), Offset(-0.7, 0.3)]), c, edge: 0.1);
          canvas.drawLine(const Offset(-0.6, -0.08), const Offset(0.65, -0.02), line(tint(c, 0.75), 0.1));
        }, turn: angle, sx: 0.27 + tier * 0.04);
    }
  }

  void _splat(Canvas canvas, GangFx f) {
    final r = f.size * Curves.easeOutBack.transform(min(1, f.t * 5));
    final alpha = f.t < 0.4 ? 0.9 : 0.9 * (1 - (f.t - 0.4) / 0.6);
    final colors = f.tier >= 3 ? const [Color(0xFFFF4D5E), Color(0xFFFFC52E), Color(0xFF45D06A), Color(0xFF38B6FF)] : [f.color];
    at(canvas, f.pos.dx, f.pos.dy, () {
      for (final (n, c) in colors.indexed) {
        final k = 1 - n * 0.23;
        final paint = Paint()..color = shade(c, 0.12).withValues(alpha: alpha);
        final blot = Path();
        for (var i = 0; i <= 40; i++) {
          final a = i * pi / 20;
          final d = k * (0.72 + 0.2 * sin(a * 5 + n) + 0.09 * sin(a * 9 + 1));
          i == 0 ? blot.moveTo(cos(a) * d, sin(a) * d) : blot.lineTo(cos(a) * d, sin(a) * d);
        }
        canvas.drawPath(blot, paint);
        for (var i = 0; i < 6; i++) {
          canvas.drawCircle(Offset.fromDirection(i * 1.05 + n, k * (0.95 + 0.08 * (i % 3))), 0.07 + 0.03 * (i % 2), paint);
        }
        canvas.drawCircle(Offset(-0.22 * k, -0.26 * k), 0.13 * k, Paint()..color = Colors.white.withValues(alpha: alpha * 0.55));
      }
    }, turn: f.turn, sx: max(0.01, r));
  }

  void _effect(Canvas canvas, GangFx f) {
    final fade = 1 - f.t;
    switch (f.kind) {
      case FxKind.splat:
        break;
      case FxKind.bit:
        canvas.drawCircle(f.pos, f.size * (0.4 + 0.6 * fade), fill(f.color));
      case FxKind.shred:
        // Torn piece of a balloon
        at(canvas, f.pos.dx, f.pos.dy, () {
          canvas.drawPath(_shred, fill(shade(f.color, 0.25)));
          canvas.drawPath(_shredLight, fill(tint(f.color, 0.15)));
        }, turn: f.turn + f.age * 9, sx: f.size * 1.5 * (0.35 + 0.65 * fade));
      case FxKind.star:
        at(canvas, f.pos.dx, f.pos.dy, () {
          canvas.drawPath(_star, fill(f.color));
          canvas.drawPath(_star, line(shade(f.color, 0.4), 0.14));
        }, turn: f.turn + f.age * 5, sx: f.size * 2 * (0.2 + 0.8 * fade));
      case FxKind.bang:
        final r = f.size * (0.7 + 0.6 * f.t);
        canvas.drawPath(starPath(f.pos, r, points: 9, inner: 0.62, turn: f.turn), Paint()..color = tint(f.color, 0.4).withValues(alpha: 0.9 * fade));
        canvas.drawPath(starPath(f.pos, r * 0.68, points: 9, inner: 0.6, turn: f.turn + 0.3), Paint()..color = Colors.white.withValues(alpha: fade));
      case FxKind.ring:
        canvas.drawCircle(
          f.pos, f.size * Curves.easeOut.transform(f.t),
          Paint()
            ..color = Colors.white.withValues(alpha: fade)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.05 + 0.16 * fade,
        );
      case FxKind.frost:
        _frost(canvas, f, fade);
      case FxKind.water:
        _water(canvas, f, fade);
      case FxKind.zap:
        _zap(canvas, f, fade);
      case FxKind.perk:
        final k = f.t < 0.12 ? Curves.easeOutBack.transform(f.t / 0.12) : (f.t > 0.85 ? (1 - f.t) / 0.15 : 1.0);
        at(canvas, f.pos.dx, f.pos.dy, () {
          canvas.drawCircle(Offset.zero, 1, fill(const Color(0xFFEAF5FF)));
          canvas.drawCircle(Offset.zero, 1, line(kGangInk, 0.1));
          drawPerk(canvas, f.perk!, Offset.zero, 0.68, kind: f.guard, t: f.age * 1.5 % 1);
          drawUpArrow(canvas, const Offset(0.78, -0.66), 0.42);
        }, sx: max(0.01, 0.58 * k));
      case FxKind.egg:
        final o = f.pos - Offset(f.t * 0.5, sin(min(1, f.t * 1.15) * pi) * 1.1 + 0.2);
        if (f.t < 0.87) drawEgg(canvas, o, f.size * 1.25, f.tier);
      case FxKind.beam:
        final w = 0.75 * sin(min(1, f.t * 1.6) * pi * 0.5) * (0.4 + 0.6 * fade);
        final rect = Rect.fromLTRB(f.pos.dx - w, f.pos.dy - 3.6, f.pos.dx + w, f.pos.dy + 0.55);
        canvas.drawRect(
          rect,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [const Color(0x00FFE27A), const Color(0xFFFFF0A8).withValues(alpha: 0.75 * fade)],
            ).createShader(rect),
        );
        for (var i = 0; i < 3 + f.tier; i++) {
          final y = f.pos.dy + 0.4 - ((f.t * 1.4 + i * 0.21) % 1) * 3;
          at(canvas, f.pos.dx + sin(i * 2.4 + f.t * 7) * 0.65, y, () => canvas.drawPath(_star, fill(const Color(0xFFFFE45C))), turn: f.t * 6 + i, sx: 0.22 * fade);
        }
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

  void _water(Canvas canvas, GangFx f, double fade) {
    const water = Color(0xFF45BDF7);
    final a = f.path.first, b = f.path.last;
    final w = (0.17 + f.tier * 0.06) * sin(min(1, f.t * 1.6) * pi);
    if (w > 0.01) {
      final jet = Path()
        ..moveTo(a.dx, a.dy)
        ..quadraticBezierTo((a.dx + b.dx) / 2, min(a.dy, b.dy) - 0.5, b.dx, b.dy);
      for (final (c, k) in [(shade(water, 0.4), 1.5), (water, 1.0), (const Color(0xDDFFFFFF), 0.35)]) {
        canvas.drawPath(jet, Paint()
          ..color = c
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = w * k);
      }
    }
    final r = f.size * Curves.easeOut.transform(f.t);
    canvas.drawCircle(b, r, Paint()..color = water.withValues(alpha: 0.4 * fade));
    canvas.drawCircle(b, r, Paint()
      ..color = Colors.white.withValues(alpha: fade)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.05 + 0.12 * fade);
    final drops = 7 + f.tier * 3;
    for (var i = 0; i < drops; i++) {
      final o = b + Offset.fromDirection(i * 2 * pi / drops, r * 0.95) - Offset(0, sin(f.t * pi) * 0.3);
      final size = (0.1 + f.tier * 0.02) * fade;
      canvas.drawCircle(o, size * 1.35, fill(shade(water, 0.4)));
      canvas.drawCircle(o, size, fill(tint(water, 0.3)));
    }
  }

  void _zap(Canvas canvas, GangFx f, double fade) {
    final w = (0.08 + f.tier * 0.025) * (0.3 + 0.7 * fade);
    final outer = f.tier >= 3 ? const Color(0xFFB05CFF) : const Color(0xFF6A5CF0);
    Paint stroke(Color c, double width) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..strokeWidth = width;
    final way = Path();
    for (var i = 1; i < f.path.length; i++) {
      way.addPath(boltPath(f.path[i - 1], f.path[i], seed: (f.age * 30).floor() + i * 3), Offset.zero);
    }
    canvas.drawPath(way, stroke(outer.withValues(alpha: 0.35 * fade), w * 5));
    canvas.drawPath(way, stroke(outer.withValues(alpha: fade), w * 2.2));
    canvas.drawPath(way, stroke(const Color(0xFFFFF59A).withValues(alpha: min(1, fade * 1.6)), w));
    for (final p in f.path.skip(1)) {
      glow(canvas, p, 0.65 * fade, 0.65 * fade, const Color(0xCCFFF3A0));
      at(canvas, p.dx, p.dy, () => canvas.drawPath(_sparkle, fill(Colors.white)), turn: f.age * 6, sx: max(0.01, (0.4 + f.tier * 0.06) * fade));
    }
  }

  static final Path _shred = polygon(const [Offset(-1, -0.4), Offset(-0.1, -0.8), Offset(1, -0.2), Offset(0.3, 0.1), Offset(0.6, 0.8), Offset(-0.5, 0.5)]);
  static final Path _shredLight = polygon(const [Offset(-0.75, -0.35), Offset(-0.1, -0.6), Offset(0.6, -0.2), Offset(-0.1, 0.1)]);
  static final Path _star = starPath(Offset.zero, 1);

  /// Cold wind, then ice needles, at the end a real snow storm.
  void _frost(Canvas canvas, GangFx f, double fade) {
    final r = f.size * Curves.easeOut.transform(f.t);
    canvas.drawCircle(
      f.pos, max(0.01, r),
      Paint()
        ..shader = RadialGradient(colors: [
          const Color(0x00A8E6FF),
          Color(f.tier >= 3 ? 0xFF7FC8FF : 0xFFA8E6FF).withValues(alpha: (0.45 + f.tier * 0.1) * fade),
        ]).createShader(Rect.fromCircle(center: f.pos, radius: max(0.01, r))),
    );
    canvas.drawCircle(f.pos, r, Paint()..color = Colors.white.withValues(alpha: fade)..style = PaintingStyle.stroke..strokeWidth = 0.09);
    final flakes = 6 + f.tier * 2;
    for (var i = 0; i < flakes; i++) {
      final a = i * 2 * pi / flakes + f.t * 1.4;
      final o = f.pos + Offset.fromDirection(a, r * (i.isEven ? 0.92 : 0.62));
      at(canvas, o.dx, o.dy, () => snowflake(canvas, 1, Colors.white, 0.16), turn: f.t * 5 + i, sx: (0.13 + f.tier * 0.02) * (0.3 + 0.7 * fade));
    }
    if (f.tier >= 2) {
      for (var i = 0; i < 10; i++) {
        final a = i * pi / 5 + 0.2;
        final o = f.pos + Offset.fromDirection(a, f.size * 0.78);
        final h = sin(min(1, f.t * 1.3) * pi) * (f.tier >= 3 ? 0.75 : 0.5);
        if (h > 0.02) iceShard(canvas, o.dx, o.dy + 0.15, h, cos(a) * 0.12);
      }
    }
    if (f.tier >= 3) {
      at(canvas, f.pos.dx, f.pos.dy, () => snowflake(canvas, 1, const Color(0xCCFFFFFF), 0.07), turn: -f.t, sx: max(0.01, r * 0.8 * fade));
    }
  }

  @override
  bool shouldRepaint(covariant GangPainter old) => old.scene != scene || old.sprites != sprites;
}
