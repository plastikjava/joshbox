import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:joshbox/games/balloon_gang/logic/gang_engine.dart';
import 'package:joshbox/games/balloon_gang/models/gang_levels.dart';
import 'package:joshbox/games/balloon_gang/models/gang_types.dart';

/// Plays a level like a child that puts heroes on random places near the path.
GangEngine _play(GangLevel level, Loadout loadout, int seed) {
  final e = GangEngine(level, loadout);
  final rng = Random(seed);
  void spend() {
    for (var i = 0; i < 40; i++) {
      final ups = e.guards.where((g) => g.tier < GuardKind.maxTier && g.kind.tierCost(g.tier) <= e.coins).toList();
      if (e.guards.length > 1 && rng.nextBool()) {
        if (ups.isEmpty) return;
        e.upgrade(ups[rng.nextInt(ups.length)]);
        continue;
      }
      final kinds = loadout.guards.keys
          .where((k) => k.cost <= e.coins && (k != GuardKind.chicken || e.guards.where((g) => g.kind == k).length < 2))
          .toList();
      if (kinds.isEmpty) return;
      final p = Point(rng.nextDouble() * 16, rng.nextDouble() * 10);
      if (e.track.distanceTo(p) < 1.8) e.place(kinds[rng.nextInt(kinds.length)], p);
    }
  }

  while (!e.finished) {
    spend();
    e.startWave();
    for (var t = 0; e.phase == GangPhase.wave; t++) {
      expect(t, lessThan(600), reason: 'wave ${e.wave + 1} of level ${level.number} never ends');
      e.update(0.5);
      if (t % 10 == 0) e.fireConfetti();
    }
  }
  return e;
}

void main() {
  test('every level has a usable field', () {
    expect(GangLevels.all, hasLength(GangLevels.count));
    for (final level in GangLevels.all) {
      final e = GangEngine(level, const Loadout());
      expect(e.track.length, greaterThan(18), reason: 'level ${level.number}');
      var free = 0;
      for (var x = 0.5; x < 16; x++) {
        for (var y = 0.5; y < 10; y++) {
          if (e.canPlace(Point(x, y))) free++;
        }
      }
      expect(free, greaterThan(30), reason: 'level ${level.number}');
      expect(level.waves.length, greaterThanOrEqualTo(10));
      expect(level.waves.every((w) => w.every((g) => g.count > 0)), isTrue);
      expect(level.waves.last.any((g) => g.kind == BalloonKind.blimp), level.hasBoss);
    }
  });

  test('doing nothing loses the cake', () {
    final e = GangEngine(GangLevels.all.first, const Loadout());
    while (!e.finished) {
      e.startWave();
      e.update(1);
    }
    expect(e.phase, GangPhase.lost);
    expect(e.stars, 0);
  });

  test('levels can be won with the upgrades earned on the way', () {
    var gems = 0;
    final guards = <GuardKind, int>{};
    for (final level in GangLevels.all) {
      for (final k in GuardKind.values) {
        if (k.unlockAfter < level.number) guards.putIfAbsent(k, () => 1);
      }
      GangEngine? won;
      for (var seed = 1; seed <= 4 && won == null; seed++) {
        final e = _play(level, Loadout(guards: {...guards}), level.number * 10 + seed);
        if (e.phase == GangPhase.won) won = e;
        gems += won == null ? gemsForLoss(level.number, e.wave, e.waves) : gemsForWin(level.number, e.stars);
        while (true) {
          final weakest = guards.keys.reduce((a, b) => guards[b]! < guards[a]! ? b : a);
          if (guards[weakest] == GuardStats.maxLevel || GuardStats.gemCost(guards[weakest]!) > gems) break;
          gems -= GuardStats.gemCost(guards[weakest]!);
          guards[weakest] = guards[weakest]! + 1;
        }
      }
      expect(won, isNotNull, reason: 'level ${level.number}');
    }
  });

  test('permanent levels and upgrades never make a hero weaker', () {
    for (final kind in GuardKind.values) {
      double power(GuardStats s) =>
          (s.damage + s.slowTime + s.freezeTime + s.income) * s.shots * s.pierce * (1 + s.splash) * s.range / s.cooldown;
      for (var level = 1; level < GuardStats.maxLevel; level++) {
        expect(power(GuardStats.of(kind, 0, level + 1)), greaterThan(power(GuardStats.of(kind, 0, level))));
      }
      for (var tier = 0; tier < GuardKind.maxTier; tier++) {
        expect(power(GuardStats.of(kind, tier + 1, 1)), greaterThan(power(GuardStats.of(kind, tier, 1))));
      }
    }
  });

  test('placing, upgrading and selling follow the coins', () {
    final e = GangEngine(GangLevels.all.first, const Loadout());
    final onPath = e.track.at(8);
    expect(e.place(GuardKind.hedgehog, onPath), isNull);
    expect(e.place(GuardKind.owl, const Point(6, 5)), isNull); // not unlocked
    final spot = e.findPlace(onPath)!;
    final guard = e.place(GuardKind.hedgehog, spot)!;
    expect(e.coins, 150);
    expect(e.canPlace(spot), isFalse);
    expect(e.upgrade(guard), isTrue);
    expect(e.coins, 70);
    expect(e.upgrade(guard), isFalse);
    e.sell(guard);
    expect(e.coins, 70 + 135);
    expect(e.guards, isEmpty);
  });
}
