import 'dart:math';
import '../models/gang_levels.dart';
import '../models/gang_types.dart';
import 'gang_track.dart';

enum GangPhase { build, wave, won, lost }

enum GangEventKind { pop, crack, shoot, boom, frost, water, zap, bite, egg, leak, waveDone, confetti, won, lost }

/// Something that happened and wants a sound or an effect.
class GangEvent {
  final GangEventKind kind;
  final Point<double> at;
  final double size;
  final int amount;
  final BalloonKind? balloon;
  final GuardKind? guard;
  final int tier;

  /// Way of a water jet or a flash, starting at the hero.
  final List<Point<double>> path;
  const GangEvent(this.kind, this.at, {this.size = 0, this.amount = 0, this.balloon, this.guard, this.tier = 0, this.path = const []});
}

class Balloon {
  BalloonKind kind;
  int hp;
  final int maxHp;
  double distance;
  double slowLeft = 0;
  double freezeLeft = 0;

  /// Can be washed back again from here on, so that every balloon gets on.
  double pushFrom = 0;
  /// Damage that still crumbles off after a bite.
  int gnawLeft = 0;
  double _gnawWait = 0;
  bool bitten = false;
  Point<double> pos;
  Balloon(this.kind, this.hp, this.distance, this.pos) : maxHp = hp;

  double get speed {
    if (kind == BalloonKind.blimp) return kind.speed * (slowLeft > 0 ? 0.75 : 1);
    if (freezeLeft > 0) return 0;
    return kind.speed * (slowLeft > 0 ? 0.5 : 1);
  }
}

class Guard {
  final GuardKind kind;
  final Point<double> pos;
  final int level;
  int tier = 0;
  int spent;
  double wait = 0;
  double aim = 0; // direction of the last shot
  double sinceShot = 10;

  /// Balloons Pinky jumps to, one after the other, before she returns.
  List<Balloon> prey = const [];
  int bites = 0;
  GuardStats stats;
  Guard(this.kind, this.pos, this.level)
      : spent = kind.cost,
        stats = GuardStats.of(kind, 0, level);

  int get sellValue => (spent * 0.75 / 5).round() * 5;
}

class Shot {
  final GuardKind from;
  final int tier;
  Point<double> pos;
  final Point<double> velocity;
  double life;
  final double fullLife;
  int pierce;
  final int damage;
  final double splash;
  final Set<Balloon> hit = {};

  /// Egon's nuts land here on the path and then roll towards the balloons.
  double? rollFrom;
  bool rolling = false;
  Shot(this.from, this.tier, this.pos, this.velocity, this.life, this.pierce, this.damage, this.splash) : fullLife = life;
}

class _Spawn {
  final double time;
  final BalloonKind kind;
  const _Spawn(this.time, this.kind);
}

/// Rules of one level, without any drawing. Field size is 16 x 10.
class GangEngine {
  static const double width = 16, height = 10;
  static const double _step = 1 / 60;
  static const double trackHalf = 0.5;
  static const double guardRadius = 0.5;
  /// Pinky needs [leapTime] for a jump and nibbles for [nibbleTime].
  static const double leapTime = 0.1, nibbleTime = 0.08;
  static const double rollSpeed = 4.5, rollTime = 1.3;

  final GangLevel level;
  final Loadout loadout;
  final GangTrack track;

  int coins;
  int hearts;
  int wave = 0; // waves already finished
  int pops = 0;
  double charge = 0;
  GangPhase phase = GangPhase.build;

  final List<Balloon> balloons = [];
  final List<Guard> guards = [];
  final List<Shot> shots = [];
  final List<_Spawn> _spawns = [];
  final List<GangEvent> _events = [];
  double _waveTime = 0;
  double _rest = 0;
  double _coinRest = 0;

  GangEngine(this.level, this.loadout)
      : track = GangTrack(level.path),
        coins = loadout.startCoins,
        hearts = loadout.startHearts;

  int get waves => level.waves.length;
  bool get finished => phase == GangPhase.won || phase == GangPhase.lost;

  int get stars {
    if (phase != GangPhase.won) return 0;
    final share = hearts / loadout.startHearts;
    return share >= 0.8 ? 3 : (share >= 0.4 ? 2 : 1);
  }

  // --- Building -----------------------------------------------------------

  bool canPlace(Point<double> p) =>
      p.x >= 0.6 &&
      p.x <= width - 0.6 &&
      p.y >= 0.6 &&
      p.y <= height - 0.6 &&
      p.distanceTo(track.end) >= 1.5 &&
      guards.every((g) => g.pos.distanceTo(p) >= guardRadius * 2) &&
      track.distanceTo(p) >= trackHalf + guardRadius * 0.9;

  /// The free place closest to [p], so that small fingers do not have to be exact.
  Point<double>? findPlace(Point<double> p) {
    if (canPlace(p)) return p;
    for (var r = 0.15; r <= 1.2; r += 0.15) {
      for (var a = 0; a < 16; a++) {
        final q = p + Point(cos(a * pi / 8), sin(a * pi / 8)) * r;
        if (canPlace(q)) return q;
      }
    }
    return null;
  }

  Guard? place(GuardKind kind, Point<double> p) {
    final level = loadout.guards[kind];
    if (finished || level == null || coins < kind.cost || !canPlace(p)) return null;
    coins -= kind.cost;
    final guard = Guard(kind, p, level);
    if (kind == GuardKind.chicken) guard.wait = guard.stats.cooldown;
    guards.add(guard);
    return guard;
  }

  bool upgrade(Guard guard) {
    if (finished || guard.tier >= GuardKind.maxTier) return false;
    final cost = guard.kind.tierCost(guard.tier);
    if (coins < cost) return false;
    coins -= cost;
    guard.spent += cost;
    guard.tier++;
    guard.stats = GuardStats.of(guard.kind, guard.tier, guard.level);
    return true;
  }

  void sell(Guard guard) {
    if (!finished && guards.remove(guard)) coins += guard.sellValue;
  }

  // --- Waves --------------------------------------------------------------

  void startWave() {
    if (phase != GangPhase.build) return;
    phase = GangPhase.wave;
    _waveTime = 0;
    _spawns
      ..clear()
      ..addAll([
        for (final g in level.waves[wave])
          for (var i = 0; i < g.count; i++) _Spawn(g.start + i * g.gap, g.kind),
      ])
      ..sort((a, b) => a.time.compareTo(b.time));
  }

  bool get confettiReady => charge >= 1 && phase == GangPhase.wave && balloons.isNotEmpty;

  void fireConfetti() {
    if (!confettiReady) return;
    charge = 0;
    _emit(GangEvent(GangEventKind.confetti, const Point(width / 2, height / 2)));
    for (final b in [...balloons]) {
      _damage(b, loadout.confettiDamage * (b.kind == BalloonKind.blimp ? 8 : 1), charges: false);
    }
  }

  /// Moves the game on and returns what happened.
  List<GangEvent> update(double dt) {
    _rest += dt;
    while (_rest >= _step) {
      _rest -= _step;
      for (final g in guards) {
        g.sinceShot += _step;
      }
      if (phase == GangPhase.wave) _tick();
    }
    final events = [..._events];
    _events.clear();
    return events;
  }

  void _emit(GangEvent e) => _events.add(e);

  void _tick() {
    _waveTime += _step;
    while (_spawns.isNotEmpty && _spawns.first.time <= _waveTime) {
      final kind = _spawns.removeAt(0).kind;
      balloons.add(Balloon(kind, level.hpOf(kind, wave), 0, track.at(0)));
    }

    for (final b in [...balloons]) {
      b.distance += b.speed * level.speed * _step;
      b.slowLeft = max(0, b.slowLeft - _step);
      b.freezeLeft = max(0, b.freezeLeft - _step);
      b.pos = track.at(b.distance);
      if (b.distance >= track.length) {
        balloons.remove(b);
        hearts = max(0, hearts - b.kind.bite);
        _emit(GangEvent(GangEventKind.leak, track.end, amount: b.kind.bite, balloon: b.kind));
      }
    }
    if (hearts <= 0) {
      phase = GangPhase.lost;
      shots.clear();
      _emit(GangEvent(GangEventKind.lost, track.end));
      return;
    }

    for (final b in [...balloons]) {
      if (b.gnawLeft <= 0) continue;
      b._gnawWait -= _step;
      if (b._gnawWait > 0) continue;
      b._gnawWait = 0.2;
      final bit = max(1, (b.gnawLeft * 0.2).round());
      b.gnawLeft -= bit;
      _damage(b, bit);
    }

    for (final g in guards) {
      if (g.bites < g.prey.length && g.sinceShot >= leapTime + g.bites * (leapTime + nibbleTime)) {
        _bite(g, g.prey[g.bites++]);
      }
      g.wait -= _step;
      if (g.wait <= 0) _act(g);
    }
    _moveShots();

    if (_spawns.isEmpty && balloons.isEmpty) _waveDone();
  }

  void _waveDone() {
    wave++;
    shots.clear();
    final bonus = 30 + 3 * wave;
    coins += bonus;
    _emit(GangEvent(GangEventKind.waveDone, track.end, amount: bonus));
    phase = wave == waves ? GangPhase.won : GangPhase.build;
    if (phase == GangPhase.won) _emit(GangEvent(GangEventKind.won, track.end));
  }

  void _act(Guard g) {
    final s = g.stats;
    if (g.kind == GuardKind.chicken) {
      g.wait = s.cooldown;
      g.sinceShot = 0;
      coins += s.income;
      _emit(GangEvent(GangEventKind.egg, g.pos, amount: s.income, tier: g.tier));
      return;
    }
    final target = _target(g);
    if (target == null) return;
    g.wait = s.cooldown;
    g.sinceShot = 0;

    if (g.kind == GuardKind.penguin) {
      _emit(GangEvent(GangEventKind.frost, g.pos, size: s.range, tier: g.tier));
      for (final b in _within(g.pos, s.range)) {
        b.slowLeft = max(b.slowLeft, s.slowTime);
        b.freezeLeft = max(b.freezeLeft, s.freezeTime);
        if (s.damage > 0) _damage(b, s.damage);
      }
      return;
    }

    if (g.kind == GuardKind.elephant) {
      g.aim = atan2(target.pos.y - g.pos.y, target.pos.x - g.pos.x);
      _emit(GangEvent(GangEventKind.water, target.pos, size: s.splash, tier: g.tier, path: [g.pos, target.pos]));
      for (final b in _within(target.pos, s.splash)) {
        if (b.kind != BalloonKind.blimp && b.distance >= b.pushFrom) {
          b.pushFrom = b.distance + 0.8;
          b.distance = max(0, b.distance - s.push * (b.kind == BalloonKind.stone ? 0.5 : 1));
          b.pos = track.at(b.distance);
        }
        _damage(b, s.damage);
      }
      return;
    }

    if (g.kind == GuardKind.rat) {
      g.aim = atan2(target.pos.y - g.pos.y, target.pos.x - g.pos.x);
      final others = _within(g.pos, s.range).where((b) => b != target).toList()
        ..sort((a, b) {
          final byTaste = _taste(b).compareTo(_taste(a));
          return byTaste != 0 ? byTaste : b.distance.compareTo(a.distance);
        });
      g.prey = [target, ...others.take(s.shots - 1)];
      g.bites = 0;
      return;
    }

    if (g.kind == GuardKind.sheep) {
      g.aim = atan2(target.pos.y - g.pos.y, target.pos.x - g.pos.x);
      final hit = [target];
      while (hit.length < s.chain) {
        Balloon? next;
        for (final b in _within(hit.last.pos, 2.2)) {
          if (hit.contains(b)) continue;
          if (next == null || b.pos.distanceTo(hit.last.pos) < next.pos.distanceTo(hit.last.pos)) next = b;
        }
        if (next == null) break;
        hit.add(next);
      }
      _emit(GangEvent(GangEventKind.zap, target.pos, tier: g.tier, path: [g.pos, for (final b in hit) b.pos]));
      for (final b in hit) {
        _damage(b, s.damage);
      }
      return;
    }

    if (g.kind == GuardKind.squirrel) {
      for (var i = 0; i < s.shots; i++) {
        // Lands a little closer to the cake than the balloon
        final from = min(track.length - 0.5, target.distance + 1.1 + i * 0.9);
        final to = track.at(from), time = 0.32 + i * 0.12;
        if (i == 0) g.aim = atan2(to.y - g.pos.y, to.x - g.pos.x);
        shots.add(Shot(g.kind, g.tier, g.pos, (to - g.pos) * (1 / time), time, s.pierce, s.damage, 0)..rollFrom = from);
      }
      _emit(GangEvent(GangEventKind.shoot, g.pos, guard: g.kind, tier: g.tier));
      return;
    }

    final speed = switch (g.kind) { GuardKind.owl => 24.0, GuardKind.raccoon => 9.0, GuardKind.octopus => 10.0, _ => 15.0 };
    // Aim at the place where the balloon will be.
    var aim = target.pos;
    for (var i = 0; i < 2; i++) {
      aim = track.at(target.distance + target.speed * level.speed * g.pos.distanceTo(aim) / speed);
    }
    g.aim = atan2(aim.y - g.pos.y, aim.x - g.pos.x);
    _emit(GangEvent(GangEventKind.shoot, g.pos, guard: g.kind, tier: g.tier));
    for (var i = 0; i < s.shots; i++) {
      final angle = g.aim + (g.kind == GuardKind.octopus ? i * 2 * pi / s.shots : (i - (s.shots - 1) / 2) * 0.22);
      final reach = g.kind == GuardKind.raccoon ? g.pos.distanceTo(aim) : s.range * 1.25;
      shots.add(Shot(g.kind, g.tier, g.pos, Point(cos(angle), sin(angle)) * speed, reach / speed, s.pierce, s.damage, s.splash));
    }
  }

  /// What Pinky likes best: fresh stone, then blimps, then everything else.
  static int _taste(Balloon b) => switch (b.kind) {
        BalloonKind.stone => b.gnawLeft < b.hp ? 3 : 1,
        BalloonKind.blimp => 2,
        _ => 0,
      };

  void _bite(Guard g, Balloon b) {
    if (!balloons.contains(b)) return;
    _emit(GangEvent(GangEventKind.bite, b.pos, balloon: b.kind, guard: g.kind, tier: g.tier));
    if (b.kind != BalloonKind.stone && b.kind != BalloonKind.blimp) {
      _damage(b, g.stats.damage);
      return;
    }
    final now = (g.stats.gnaw / 3).ceil();
    b
      ..bitten = true
      ..gnawLeft += g.stats.gnaw - now
      .._gnawWait = 0.2;
    _damage(b, now);
  }

  List<Balloon> _within(Point<double> p, double range) =>
      [for (final b in balloons) if (b.pos.distanceTo(p) <= range + b.kind.radius * 0.6) b];

  Balloon? _target(Guard g) {
    Balloon? best;
    for (final b in _within(g.pos, g.stats.range)) {
      if (b.pos.x < -0.3 || b.pos.x > width + 0.3 || b.pos.y < -0.3 || b.pos.y > height + 0.3) continue;
      // Eulilia takes the strongest balloon, Pinky likes stone, everybody else the first one.
      final better = best == null ||
          switch (g.kind) {
            GuardKind.owl when b.kind != best.kind => b.kind.index > best.kind.index,
            GuardKind.rat when _taste(b) != _taste(best) => _taste(b) > _taste(best),
            _ => b.distance > best.distance,
          };
      if (better) best = b;
    }
    return best;
  }

  void _moveShots() {
    for (final shot in [...shots]) {
      shot.life -= _step;
      final from = shot.rollFrom;
      if (from == null) {
        shot.pos += shot.velocity * _step;
      } else if (shot.rolling) {
        shot.rollFrom = from - rollSpeed * _step;
        shot.pos = track.at(shot.rollFrom!);
        if (shot.rollFrom! <= 0) shot.life = 0;
      } else {
        // Still in the air, flies over everything
        shot.pos += shot.velocity * _step;
        if (shot.life <= 0) {
          shot.rolling = true;
          shot.life = rollTime;
        }
        continue;
      }
      if (shot.splash > 0) {
        if (shot.life <= 0) {
          _emit(GangEvent(GangEventKind.boom, shot.pos, size: shot.splash, tier: shot.tier));
          for (final b in _within(shot.pos, shot.splash)) {
            _damage(b, shot.damage);
          }
        }
      } else {
        for (final b in [...balloons]) {
          if (shot.pierce <= 0) break;
          if (shot.hit.contains(b) || b.pos.distanceTo(shot.pos) > b.kind.radius + 0.2) continue;
          shot.hit
            ..add(b)
            ..addAll(_damage(b, shot.damage));
          shot.pierce--;
        }
      }
      if (shot.life <= 0 || shot.pierce <= 0) shots.remove(shot);
    }
  }

  /// Returns the balloons that came out of [b].
  List<Balloon> _damage(Balloon b, int damage, {bool charges = true}) {
    var left = damage;
    while (left > 0) {
      final hit = min(left, b.hp);
      b.hp -= hit;
      left -= hit;
      if (b.hp > 0) {
        _emit(GangEvent(GangEventKind.crack, b.pos, balloon: b.kind));
        return const [];
      }
      final popped = b.kind;
      pops++;
      _coinRest += level.coinsPerPop(wave);
      if (_coinRest >= 1) {
        _coinRest--;
        coins++;
      }
      if (charges) charge = min(1, charge + 1 / (loadout.confettiPops * level.confettiFactor));
      _emit(GangEvent(GangEventKind.pop, b.pos, balloon: popped, size: popped.radius));
      switch (popped) {
        case BalloonKind.red:
          balloons.remove(b);
          return const [];
        case BalloonKind.stone when b.bitten:
          // Eaten up, nothing comes out
          balloons.remove(b);
          return const [];
        case BalloonKind.stone:
          return _burst(b, BalloonKind.pink, 2);
        case BalloonKind.blimp:
          coins += 50;
          return _burst(b, BalloonKind.stone, 4);
        default:
          b.kind = BalloonKind.values[popped.index - 1];
          b.hp = 1;
      }
    }
    return const [];
  }

  List<Balloon> _burst(Balloon b, BalloonKind kind, int count) {
    balloons.remove(b);
    final out = [
      for (var i = 0; i < count; i++) () {
        final d = max(0.0, b.distance - i * 0.55);
        return Balloon(kind, level.hpOf(kind, wave), d, track.at(d))..pushFrom = b.pushFrom;
      }(),
    ];
    balloons.addAll(out);
    return out;
  }
}
