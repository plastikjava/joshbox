import 'dart:math';
import 'package:flutter/material.dart';
import '../logic/gang_engine.dart';
import '../models/gang_perks.dart';
import '../models/gang_types.dart';
import 'gang_art.dart';

enum FxKind { bit, shred, star, ring, frost, splat, text, bang, egg, beam, water, zap, perk }

class GangFx {
  final FxKind kind;
  Offset pos;
  Offset velocity;
  final double size;
  final double life;
  final Color color;
  final TextPainter? text;
  final int tier;
  final double turn;
  final List<Offset> path;
  final Perk? perk;
  final GuardKind? guard;
  double age = 0;
  GangFx(this.kind, this.pos, {this.velocity = Offset.zero, this.size = 0.1, this.life = 0.5, this.color = Colors.white, this.text, this.tier = 0, this.turn = 0, this.path = const [], this.perk, this.guard});

  double get t => (age / life).clamp(0.0, 1.0);
}

/// Short-lived effects around the engine; all positions in field units.
class GangScene {
  static const int _maxFx = 220;

  final GangEngine engine;
  final List<GangFx> fx = [];
  final Random _rng = Random();
  double time = 0;
  double shake = 0;

  /// When a hero was placed or upgraded, for its happy jump.
  final Map<Guard, double> changed = {};

  // Placing a hero
  GuardKind? ghost;
  Offset? ghostAt;
  bool ghostOk = false;
  Guard? selected;

  GangScene(this.engine);

  void update(double dt) {
    time += dt;
    shake = max(0, shake - dt * 3);
    for (final f in fx) {
      f.age += dt;
      f.pos += f.velocity * dt;
      if (f.kind == FxKind.bit || f.kind == FxKind.shred) f.velocity = f.velocity * (1 - 2.2 * dt) + Offset(0, 6 * dt);
    }
    fx.removeWhere((f) => f.age >= f.life);
  }

  void _bits(Offset at, Color? color, int count, double speed, {FxKind kind = FxKind.bit}) {
    for (var i = 0; i < count && fx.length < _maxFx; i++) {
      fx.add(GangFx(
        kind, at,
        turn: _rng.nextDouble() * 6,
        velocity: Offset.fromDirection(_rng.nextDouble() * 2 * pi, speed * (0.4 + _rng.nextDouble())),
        size: 0.07 + _rng.nextDouble() * 0.07,
        life: 0.35 + _rng.nextDouble() * 0.3,
        color: color ?? kBalloonColors[_rng.nextInt(5)],
      ));
    }
  }

  void _text(Offset at, String text, Color color) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: 34,
          fontWeight: FontWeight.w900,
          shadows: const [Shadow(color: kGangInk, blurRadius: 5), Shadow(color: kGangInk, blurRadius: 5)],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    fx.add(GangFx(FxKind.text, at, velocity: const Offset(0, -0.9), life: 1.1, text: painter));
  }

  void show(GangEvent e) {
    final at = Offset(e.at.x, e.at.y);
    switch (e.kind) {
      case GangEventKind.pop:
        final big = e.balloon == BalloonKind.blimp;
        _bits(at, big ? null : kBalloonColors[e.balloon!.index], big ? 45 : 5, big ? 7 : 3.6, kind: FxKind.shred);
        if (fx.length < _maxFx) {
          fx.add(GangFx(FxKind.bang, at, size: e.size * (big ? 3 : 1.7), life: big ? 0.4 : 0.2, color: kBalloonColors[e.balloon!.index], turn: _rng.nextDouble()));
        }
        if (big) {
          fx.add(GangFx(FxKind.ring, at, size: 4, life: 0.6));
          shake = 1;
        }
      case GangEventKind.crack:
        if (e.balloon == BalloonKind.stone) _bits(at, kBalloonColors[5], 2, 2);
      case GangEventKind.bite:
        // Crumbs fly
        final hard = e.balloon == BalloonKind.stone || e.balloon == BalloonKind.blimp;
        _bits(at, hard ? kBalloonColors[5] : kBalloonColors[e.balloon!.index], 6 + e.tier * 2, 3.5, kind: FxKind.shred);
        if (hard && e.tier >= 2) _bits(at, e.tier >= 3 ? kGemColor : const Color(0xFFFFE14D), 3, 3, kind: FxKind.star);
      case GangEventKind.boom:
        fx.add(GangFx(FxKind.splat, at, size: e.size, life: 0.8, color: const [Color(0xFFFF6BB5), Color(0xFF38C6F4), Color(0xFF45D06A), Color(0xFFFF4D5E)][e.tier], tier: e.tier, turn: _rng.nextDouble() * 6));
        _bits(at, e.tier >= 3 ? null : const [Color(0xFFFF6BB5), Color(0xFF38C6F4), Color(0xFF45D06A)][e.tier], 5 + e.tier * 3, 4);
        if (e.tier >= 3) {
          fx.add(GangFx(FxKind.ring, at, size: e.size * 1.2, life: 0.35));
          shake = max(shake, 0.25);
        }
      case GangEventKind.frost:
        fx.add(GangFx(FxKind.frost, at, size: e.size, life: 0.6 + e.tier * 0.1, tier: e.tier));
      case GangEventKind.water:
        final from = Offset(e.path.first.x, e.path.first.y);
        // The jet leaves the raised trunk
        final trunk = from + Offset(at.dx < from.dx ? -0.62 : 0.62, -0.25);
        fx.add(GangFx(FxKind.water, at, size: e.size, life: 0.42, tier: e.tier, path: [trunk, at]));
        _bits(at, const Color(0xFF6FD3FF), 5 + e.tier * 3, 3.5);
      case GangEventKind.zap:
        fx.add(GangFx(FxKind.zap, at, life: 0.32 + e.tier * 0.03, tier: e.tier, path: [
          Offset(e.path.first.x, e.path.first.y - 0.62),
          for (final p in e.path.skip(1)) Offset(p.x, p.y),
        ]));
      case GangEventKind.egg:
        fx.add(GangFx(FxKind.egg, at, size: 0.2 + e.tier * 0.05, life: 0.9, tier: e.tier));
        _text(at - const Offset(0, 1.0), '+${e.amount}', kCoinColor);
        if (e.tier >= 2) _bits(at - const Offset(0, 0.6), e.tier >= 3 ? kGemColor : kCoinColor, 6, 2.5, kind: FxKind.star);
      case GangEventKind.leak:
        _text(at - const Offset(0, 0.9), '-${e.amount}', const Color(0xFFFF6B78));
        _bits(at, const Color(0xFFFFB3D1), 8, 3);
        shake = max(shake, 0.6);
      case GangEventKind.waveDone:
        _text(const Offset(GangEngine.width / 2, GangEngine.height / 2), 'Super! +${e.amount}', kCoinColor);
      case GangEventKind.confetti:
        for (var i = 0; i < 9; i++) {
          _bits(Offset(_rng.nextDouble() * GangEngine.width, _rng.nextDouble() * GangEngine.height), null, 12, 5, kind: FxKind.shred);
        }
        fx.add(GangFx(FxKind.ring, at, size: 10, life: 0.6));
        shake = 0.8;
      case GangEventKind.won:
        for (var i = 0; i < 6; i++) {
          _bits(at, null, 12, 6);
        }
      case GangEventKind.shoot || GangEventKind.lost:
        break;
    }
  }

  void placed(Guard g) {
    changed[g] = time;
    fx.add(GangFx(FxKind.ring, Offset(g.pos.x, g.pos.y), size: 1.1, life: 0.4));
  }

  void upgraded(Guard g) {
    placed(g);
    final o = Offset(g.pos.x, g.pos.y);
    fx.add(GangFx(FxKind.beam, o, life: 0.9, tier: g.tier));
    _bits(o, const Color(0xFFFFE14D), 8 + g.tier * 6, 4, kind: FxKind.star);
    // Pictures of everything that just got better
    final gains = PerkStep.ofTier(g.kind, g.tier - 1, g.level);
    for (final (i, step) in gains.indexed) {
      final x = (o.dx + (i - (gains.length - 1) / 2) * 1.25).clamp(0.7, GangEngine.width - 0.7);
      fx.add(GangFx(FxKind.perk, Offset(x, max(1.9, o.dy - 0.9)), velocity: const Offset(0, -0.4), life: 2, perk: step.perk, guard: g.kind));
    }
  }
}
