import 'dart:math';
import '../models/dash_types.dart';
import 'dash_track.dart';

/// Pure Dart runner engine (zero Flutter dependencies).
class DashEngine {
  static const int maxHearts = 3;
  static const double magnetSeconds = 9;
  static const double turboSeconds = 4.5;
  static const double slideSeconds = 0.75;
  static const double _hitSafeSeconds = 2.2;
  static const double _stepHeight = 0.4;

  final DashLevel level;
  final DashTrackBuilder _builder;

  /// Position of the finish line; infinite in the endless run.
  late final double finishZ;
  late final int totalCoins;

  double z = 0;
  double x = 0;
  double y = 0;
  double _vy = 0;
  int lane = 1;
  bool airborne = false;
  double slideTimer = 0;
  bool _slideOnLanding = false;
  double _jumpBuffer = 0;

  int hearts = maxHearts;
  int coinsCollected = 0;
  bool shield = false;
  double magnetTimer = 0;
  double turboTimer = 0;
  double safeTimer = 0;
  double _pace = 1; // drops after a hit and recovers
  bool won = false;
  bool lost = false;

  final List<DashEvent> _events = [];

  DashEngine(this.level, {int? seed}) : _builder = DashTrackBuilder(seed ?? 1000 + level.number * 17) {
    if (level.isEndless) {
      finishZ = double.infinity;
      totalCoins = 0;
      _extendTrack();
    } else {
      while (_builder.z < level.speed * level.seconds) {
        _builder.addPiece(level.patterns, level.speed, level.gapSeconds);
      }
      finishZ = _builder.z + level.speed * 1.5;
      totalCoins = _builder.coins.length;
    }
  }

  List<DashObstacle> get obstacles => _builder.obstacles;
  List<DashCoin> get coins => _builder.coins;
  List<DashPowerUp> get powerUps => _builder.powerUps;

  bool get sliding => slideTimer > 0 && !airborne;
  bool get turbo => turboTimer > 0;
  bool get over => won || lost;
  double get progress => level.isEndless ? 0 : (z / finishZ).clamp(0.0, 1.0);
  int get score => z.floor() + coinsCollected * 5;

  double get _baseSpeed => level.isEndless ? min(15, level.speed + z / 260) : level.speed;
  double get speed => _baseSpeed * _pace * (turbo ? 1.4 : 1);

  /// Share of the coins needed for the second and third star.
  static const double twoStarShare = 0.4;
  static const double threeStarShare = 0.7;

  double get coinShare => totalCoins == 0 ? 0 : coinsCollected / totalCoins;
  int get stars => coinShare >= threeStarShare ? 3 : (coinShare >= twoStarShare ? 2 : 1);

  void _extendTrack() {
    while (_builder.z < z + 130) {
      final gap = max(1.3, level.gapSeconds - z / 4000);
      // Start easy, then add one more kind of piece every 60 m
      final known = min(level.patterns.length, 2 + z ~/ 60);
      final speed = min(15.0, level.speed + _builder.z / 260);
      _builder.addPiece(level.patterns.sublist(0, known), speed, gap);
    }
    obstacles.removeWhere((o) => o.end < z - 12);
    coins.removeWhere((c) => c.taken || c.z < z - 12);
    powerUps.removeWhere((p) => p.taken || p.z < z - 12);
  }

  double groundAt(int lane, double atZ) {
    var h = 0.0;
    for (final o in obstacles) {
      if (o.z > atZ) break;
      if (o.lane == lane) h = max(h, o.surfaceAt(atZ));
    }
    return h;
  }

  // --- Player input -------------------------------------------------------

  void move(int dir) {
    if (over) return;
    final target = lane + dir;
    if (target < 0 || target > 2) {
      _emit(DashEventType.bump);
      return;
    }
    // Boing: bounce off a wagon that is right next to the runner.
    if (!turbo) {
      for (final dz in const [-0.2, 0.4, 0.9]) {
        if (groundAt(target, z + dz) > y + _stepHeight) {
          x = DashTrackBuilder.laneX(lane) + dir * 0.35;
          _emit(DashEventType.bump);
          return;
        }
      }
    }
    lane = target;
    _emit(DashEventType.move);
  }

  void jump() {
    if (over) return;
    if (airborne) {
      _jumpBuffer = 0.22;
      return;
    }
    airborne = true;
    slideTimer = 0;
    _slideOnLanding = false;
    _vy = DashTrackBuilder.jumpSpeed;
    _emit(DashEventType.jump);
  }

  void slide() {
    if (over) return;
    if (airborne) {
      _vy = min(_vy, -15);
      _slideOnLanding = true;
      return;
    }
    slideTimer = slideSeconds;
    _emit(DashEventType.slide);
  }

  /// The move that is needed next in the current lane, for the big help arrows.
  DashHint? hint(double withinSeconds) {
    for (final o in obstacles) {
      if (o.z > z + speed * withinSeconds) break;
      if (o.gone || o.lane != lane || o.z < z || y > 1) continue;
      switch (o.kind) {
        case DashObstacleKind.hurdle:
          return airborne ? null : DashHint.jump;
        case DashObstacleKind.gate:
          return sliding ? null : DashHint.slide;
        case DashObstacleKind.wagon:
          if (o.ramp) return null;
          bool free(int l) => l >= 0 && l <= 2 && groundAt(l, o.z + 0.5) == 0;
          if (free(lane - 1) && (lane != 1 || !free(2) || _coinsAhead(0) >= _coinsAhead(2))) return DashHint.left;
          if (free(lane + 1)) return DashHint.right;
          return lane == 0 ? DashHint.right : DashHint.left;
      }
    }
    return null;
  }

  int _coinsAhead(int l) {
    return coins.where((c) => !c.taken && c.lane == l && c.z > z && c.z < z + 25).length;
  }

  // --- Simulation ---------------------------------------------------------

  List<DashEvent> update(double dt) {
    var rest = dt;
    while (rest > 0 && !over) {
      final step = min(rest, 1 / 90);
      _step(step);
      rest -= step;
    }
    if (level.isEndless && !over) _extendTrack();
    final result = List.of(_events);
    _events.clear();
    return result;
  }

  void _step(double dt) {
    magnetTimer = max(0, magnetTimer - dt);
    turboTimer = max(0, turboTimer - dt);
    safeTimer = max(0, safeTimer - dt);
    _jumpBuffer = max(0, _jumpBuffer - dt);
    if (!airborne) slideTimer = max(0, slideTimer - dt);
    _pace = min(1, _pace + dt * 0.55);

    z += speed * dt;
    final dx = DashTrackBuilder.laneX(lane) - x;
    final maxStep = 13 * dt;
    x += dx.abs() <= maxStep ? dx : maxStep * dx.sign;

    _hitWagon(_laneAtX);
    final here = _laneAtX;
    _moveVertically(here, dt);
    _checkBarriers(here);
    if (over) return;
    _collect(dt);
    if (z >= finishZ) {
      won = true;
      _emit(DashEventType.won);
    }
  }

  int get _laneAtX => (x / 2.2).round() + 1;

  void _hitWagon(int here) {
    for (final o in obstacles) {
      if (o.z > z) break;
      if (o.lane != here || o.surfaceAt(z) <= y + _stepHeight) continue;
      if (z - o.z > 1.5 && safeTimer <= 0) {
        // Touched from the side: bounce back into the free lane instead of losing a heart.
        final side = x < DashTrackBuilder.laneX(o.lane) ? -1 : 1;
        lane = (o.lane + side).clamp(0, 2);
        x = DashTrackBuilder.laneX(o.lane) + side * 1.15;
        _emit(DashEventType.bump);
        return;
      }
      _collide(o);
    }
  }

  void _moveVertically(int here, double dt) {
    final ground = groundAt(here, z);
    if (airborne) {
      _vy -= DashTrackBuilder.gravity * dt;
      y += _vy * dt;
      if (_vy <= 0 && y <= ground) {
        y = ground;
        airborne = false;
        _vy = 0;
        _emit(DashEventType.land);
        if (_slideOnLanding) {
          _slideOnLanding = false;
          slide();
        } else if (_jumpBuffer > 0) {
          _jumpBuffer = 0;
          jump();
        }
      }
    } else if (ground < y - 0.05) {
      airborne = true;
      _vy = 0;
    } else {
      y = ground;
    }
  }

  void _checkBarriers(int here) {
    for (final o in obstacles) {
      if (o.z > z + 0.35) break;
      if (o.gone || o.lane != here || o.z < z - 0.35) continue;
      final blocked = switch (o.kind) {
        DashObstacleKind.hurdle => y < 0.45,
        DashObstacleKind.gate => !sliding,
        DashObstacleKind.wagon => false,
      };
      if (blocked) _collide(o);
      if (lost) return;
    }
  }

  void _collide(DashObstacle o) {
    if (turbo) {
      o.gone = true;
      _emit(DashEventType.smash, at: o);
      return;
    }
    if (safeTimer > 0) {
      // Still blinking after the last hit: wagons vanish, barriers are passed through.
      if (o.kind == DashObstacleKind.wagon) {
        o.gone = true;
        _emit(DashEventType.smash, at: o);
      }
      return;
    }
    o.gone = true;
    if (shield) {
      shield = false;
      safeTimer = 1;
      _emit(DashEventType.shieldBreak, at: o);
      return;
    }
    hearts--;
    _pace = 0.4;
    safeTimer = _hitSafeSeconds;
    _emit(DashEventType.hit, at: o);
    if (hearts <= 0) {
      lost = true;
      _emit(DashEventType.lost);
    }
  }

  void _collect(double dt) {
    final cy = y + (sliding ? 0.35 : 0.75);
    for (final c in coins) {
      if (c.z > z + 24) break;
      if (c.taken || c.z < z - 2) continue;
      if (magnetTimer > 0 && c.z < z + 9) {
        final vx = x - c.x, vy = cy - c.y, vz = z - c.z;
        final d = sqrt(vx * vx + vy * vy + vz * vz);
        final f = min(1.0, (speed + 14) * dt / max(d, 0.01));
        c
          ..x += vx * f
          ..y += vy * f
          ..z += vz * f;
      }
      if ((c.z - z).abs() < 0.8 && (c.x - x).abs() < 0.9 && (c.y - cy).abs() < 1.0) {
        c.taken = true;
        coinsCollected++;
        _events.add(DashEvent(DashEventType.coin, c.x, c.y, c.z));
      }
    }
    for (final p in powerUps) {
      if (p.z > z + 1) break;
      if (p.taken || p.z < z - 1 || (DashTrackBuilder.laneX(p.lane) - x).abs() > 1.1 || y > 1.4) continue;
      p.taken = true;
      switch (p.kind) {
        case DashPowerKind.magnet:
          magnetTimer = magnetSeconds;
        case DashPowerKind.shield:
          shield = true;
        case DashPowerKind.turbo:
          turboTimer = turboSeconds;
          safeTimer = max(safeTimer, turboSeconds + 0.8);
        case DashPowerKind.heart:
          hearts = min(maxHearts, hearts + 1);
      }
      _emit(DashEventType.powerUp);
    }
  }

  void _emit(DashEventType type, {DashObstacle? at}) => _events.add(
        at == null
            ? DashEvent(type, x, y, z)
            : DashEvent(type, DashTrackBuilder.laneX(at.lane), 0.8, max(at.z, z)),
      );
}
