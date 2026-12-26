import 'dart:math';
import 'package:flutter/material.dart';
import '../logic/gang_engine.dart';
import '../models/gang_types.dart';
import 'gang_art.dart';

enum FxKind { bit, ring, frost, splat, text, bang }

class GangFx {
  final FxKind kind;
  Offset pos;
  Offset velocity;
  final double size;
  final double life;
  final Color color;
  final TextPainter? text;
  double age = 0;
  GangFx(this.kind, this.pos, {this.velocity = Offset.zero, this.size = 0.1, this.life = 0.5, this.color = Colors.white, this.text});

  double get t => (age / life).clamp(0.0, 1.0);
}

/// Short-lived effects around the engine; all positions in field units.
class GangScene {
  static const int _maxFx = 260;

  final GangEngine engine;
  final List<GangFx> fx = [];
  final Random _rng = Random();
  double time = 0;
  double shake = 0;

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
      if (f.kind == FxKind.bit) f.velocity += Offset(0, 7 * dt);
    }
    fx.removeWhere((f) => f.age >= f.life);
  }

  void _bits(Offset at, Color? color, int count, double speed) {
    for (var i = 0; i < count && fx.length < _maxFx; i++) {
      fx.add(GangFx(
        FxKind.bit, at,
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
        _bits(at, big ? null : kBalloonColors[e.balloon!.index], big ? 40 : 5, big ? 6 : 3);
        if (fx.length < _maxFx) fx.add(GangFx(FxKind.bang, at, size: e.size * 1.5, life: 0.16));
        if (big) shake = 1;
      case GangEventKind.crack:
        if (e.balloon == BalloonKind.stone) _bits(at, kBalloonColors[5], 2, 2);
      case GangEventKind.boom:
        fx.add(GangFx(FxKind.splat, at, size: e.size, life: 0.55, color: kBalloonColors[_rng.nextInt(5)]));
      case GangEventKind.frost:
        fx.add(GangFx(FxKind.frost, at, size: e.size, life: 0.45));
      case GangEventKind.egg:
        _text(at - const Offset(0, 0.7), '+${e.amount}', kCoinColor);
      case GangEventKind.leak:
        _text(at - const Offset(0, 0.9), '-${e.amount}', const Color(0xFFFF6B78));
        _bits(at, const Color(0xFFFFB3D1), 8, 3);
        shake = max(shake, 0.6);
      case GangEventKind.waveDone:
        _text(const Offset(GangEngine.width / 2, GangEngine.height / 2), 'Super! +${e.amount}', kCoinColor);
      case GangEventKind.confetti:
        for (var i = 0; i < 9; i++) {
          _bits(Offset(_rng.nextDouble() * GangEngine.width, _rng.nextDouble() * GangEngine.height), null, 9, 5);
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

  void placed(Guard g) => fx.add(GangFx(FxKind.ring, Offset(g.pos.x, g.pos.y), size: 1.1, life: 0.4));

  void upgraded(Guard g) {
    placed(g);
    _bits(Offset(g.pos.x, g.pos.y), const Color(0xFFFFE14D), 14, 3.5);
  }
}
