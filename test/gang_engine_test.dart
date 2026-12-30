import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:joshbox/core/app_theme.dart';
import 'package:joshbox/games/balloon_gang/logic/gang_engine.dart';
import 'package:joshbox/games/balloon_gang/models/gang_levels.dart';
import 'package:joshbox/games/balloon_gang/models/gang_matchups.dart';
import 'package:joshbox/games/balloon_gang/models/gang_perk_text.dart';
import 'package:joshbox/games/balloon_gang/models/gang_perks.dart';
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
      // Heroes are placed at random here. The later levels are meant to need a plan,
      // but the gems for losing must always help in the end.
      final tries = level.number < 14 ? 4 : 40;
      for (var seed = 1; seed <= tries && won == null; seed++) {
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
          (s.damage + s.gnaw + s.slowTime + s.freezeTime + s.income) * s.shots * s.pierce * (1 + s.splash) * (1 + s.push) * (1 + s.chain) * s.range / s.cooldown;
      for (var level = 1; level < GuardStats.maxLevel; level++) {
        expect(power(GuardStats.of(kind, 0, level + 1)), greaterThan(power(GuardStats.of(kind, 0, level))));
      }
      for (var tier = 0; tier < GuardKind.maxTier; tier++) {
        expect(power(GuardStats.of(kind, tier + 1, 1)), greaterThan(power(GuardStats.of(kind, tier, 1))));
      }
    }
  });

  test('every upgrade can be shown as pictures', () {
    for (final kind in GuardKind.values) {
      for (var tier = 0; tier < GuardKind.maxTier; tier++) {
        final steps = PerkStep.ofTier(kind, tier, 1);
        expect(steps.length, inInclusiveRange(1, 2), reason: '$kind tier $tier');
        expect(steps.every((s) => s.now >= 0 && s.next <= 1.001), isTrue);
      }
      for (var level = 1; level < GuardStats.maxLevel; level++) {
        final steps = PerkStep.ofLevel(kind, level);
        expect(steps.length, lessThanOrEqualTo(4));
        expect(steps.any((s) => s.grows), isTrue, reason: '$kind level $level');
      }
    }
  });

  test('Elli washes balloons back, but they still get on', () {
    final e = GangEngine(GangLevels.all.first, const Loadout(guards: {GuardKind.elephant: 1}));
    e.coins = 10000;
    for (var i = 0; i < 12; i++) {
      final spot = e.findPlace(e.track.at(3.0 + i));
      if (spot != null) e.place(GuardKind.elephant, spot);
    }
    e.startWave();
    e.balloons.add(Balloon(BalloonKind.stone, 100000, 3, e.track.at(3)));
    var washed = false, last = 3.0;
    for (var t = 0; t < 3000 && e.hearts == e.loadout.startHearts; t++) {
      e.update(1 / 30);
      final stone = e.balloons.where((b) => b.kind == BalloonKind.stone).firstOrNull;
      if (stone != null) {
        washed |= stone.distance < last - 0.3;
        last = stone.distance;
      }
    }
    expect(washed, isTrue);
    expect(e.hearts, lessThan(e.loadout.startHearts));
  });

  test('the lightning of Wolli jumps to several balloons', () {
    final e = GangEngine(GangLevels.all.first, const Loadout(guards: {GuardKind.sheep: 1}));
    e.coins = 10000;
    e.place(GuardKind.sheep, e.findPlace(e.track.at(4))!);
    e.startWave();
    e.balloons.addAll([for (var i = 0; i < 6; i++) Balloon(BalloonKind.red, 1, 3.0 + i * 0.5, e.track.at(3.0 + i * 0.5))]);
    final zap = e.update(0.05).firstWhere((x) => x.kind == GangEventKind.zap);
    expect(zap.path, hasLength(5)); // the hero and four balloons
    expect(e.pops, 4);
  });

  test('the permanent levels of Piks pay off, even all alone', () {
    int wins(GangLevel level, int guardLevel) => [
          for (var seed = 1; seed <= 6; seed++)
            if (_play(level, Loadout(guards: {GuardKind.hedgehog: guardLevel}), seed).phase == GangPhase.won) seed,
        ].length;
    for (final level in GangLevels.all.skip(15)) {
      expect(wins(level, 10), greaterThanOrEqualTo(2), reason: 'level ${level.number}');
      expect(wins(level, 1), 0, reason: 'level ${level.number}');
    }
  });

  test('the harder modes need the permanent levels, but can be won', () {
    int wins(BalloonDifficulty mode, int n, int guardLevel) => [
          for (var seed = 1; seed <= 6; seed++)
            if (_play(
                  GangLevels.of(mode)[n - 1],
                  Loadout(guards: {for (final k in GuardKind.values) k: guardLevel}, coins: 3, hearts: 3, confetti: 2),
                  seed,
                ).phase ==
                GangPhase.won)
              seed,
        ].length;
    // Right after opening a mode its first level works out
    expect(wins(BalloonDifficulty.medium, 1, 6), greaterThanOrEqualTo(3));
    expect(wins(BalloonDifficulty.hard, 1, 11), greaterThanOrEqualTo(3));
    for (final n in [18, 21, 24]) {
      expect(wins(BalloonDifficulty.medium, n, 3), 0, reason: 'medium $n');
      expect(wins(BalloonDifficulty.medium, n, 16), greaterThanOrEqualTo(2), reason: 'medium $n');
      expect(wins(BalloonDifficulty.hard, n, 6), lessThanOrEqualTo(1), reason: 'hard $n');
      expect(wins(BalloonDifficulty.hard, n, 20), greaterThanOrEqualTo(2), reason: 'hard $n');
    }
  });

  test('the texts about upgrades have the right numbers', () {
    String text(Perk p, GuardKind k, int from, int to) => perkText(p, k, GuardStats.of(k, from, 1), GuardStats.of(k, to, 1));
    expect(text(Perk.pierce, GuardKind.hedgehog, 1, 2), 'Fliegt durch: Jeder Stachel trifft bis zu 3 statt 1 Ballons.');
    expect(text(Perk.faster, GuardKind.hedgehog, 0, 1), 'Schneller: greift alle 0,58 statt 0,8 Sekunden an.');
    expect(text(Perk.coins, GuardKind.chicken, 0, 1), 'Mehr Münzen: Jedes Ei bringt 15 statt 10 Münzen.');
    for (final kind in GuardKind.values) {
      for (var tier = 0; tier < GuardKind.maxTier; tier++) {
        expect(perksBetween(GuardStats.of(kind, tier, 1), GuardStats.of(kind, tier + 1, 1)), isNotEmpty);
      }
    }
  });

  test('Pinky picks stone balloons, and they crumble after the bite', () {
    final e = GangEngine(GangLevels.all.first, const Loadout(guards: {GuardKind.rat: 1}));
    e.coins = 10000;
    e.place(GuardKind.rat, e.findPlace(e.track.at(5))!);
    e.startWave();
    final red = Balloon(BalloonKind.red, 1, 5, e.track.at(5));
    final stone = Balloon(BalloonKind.stone, 20, 4, e.track.at(4));
    e.balloons.addAll([red, stone]);
    e.update(0.2);
    expect(stone.bitten, isTrue);
    expect(e.balloons, contains(red));
    final afterBite = stone.hp;
    expect(afterBite, 14);
    e.update(1.2);
    expect(stone.hp, lessThan(afterBite));

    // The whole bite, nothing more
    e.guards.clear();
    e.update(2);
    expect(stone.hp, 4);

    // Eaten up: no pink balloons come out
    final before = e.balloons.length;
    e.charge = 1;
    for (var i = 0; i < 3; i++) {
      e.charge = 1;
      e.fireConfetti();
    }
    expect(e.balloons.any((b) => b.kind == BalloonKind.pink), isFalse);
    expect(e.balloons.length, lessThan(before));
  });

  test('the help screen tells the truth about the heroes', () {
    // Damage per coin against far more balloons than four heroes can stop
    double power(GuardKind kind, BalloonGroup group, int tier, int guardLevel) {
      final e = GangEngine(GangLevels.all[15], Loadout(guards: {kind: guardLevel}))
        ..coins = 1000000
        ..hearts = 1000000;
      for (var i = 1; i <= 4; i++) {
        final g = e.place(kind, e.findPlace(e.track.at(e.track.length * i / 5))!)!;
        while (g.tier < tier) {
          e.upgrade(g);
        }
      }
      final spent = e.guards.fold(0, (a, g) => a + g.spent);
      final (balloon, hp, count, gap) = switch (group) {
        BalloonGroup.colorful => (BalloonKind.green, 1, 300, 0.35),
        BalloonGroup.fast => (BalloonKind.pink, 1, 300, 0.35),
        BalloonGroup.stone => (BalloonKind.stone, 22, 100, 0.8),
        BalloonGroup.blimp => (BalloonKind.blimp, 100000, 3, 6.0),
      };
      e.startWave();
      final crowd = [for (var i = 0; i < count; i++) Balloon(balloon, hp, -i * gap * balloon.speed, e.track.at(0))];
      e.balloons.addAll(crowd);
      var damage = 0;
      for (var t = 0; t < 45 * 60; t++) {
        for (final x in e.update(1 / 60)) {
          if (x.kind == GangEventKind.pop) damage += x.balloon == BalloonKind.stone ? 22 : 1;
        }
      }
      if (group == BalloonGroup.blimp) damage = crowd.fold(0, (a, b) => a + hp - b.hp);
      return damage / spent;
    }

    for (final group in BalloonGroup.values) {
      final score = <GuardKind, double>{};
      // Pingo and Eulilia are judged by how they work, Berta does not fight
      final kinds = GuardKind.values.where((k) => k != GuardKind.chicken && k != GuardKind.penguin && k != GuardKind.owl);
      for (final (tier, level) in const [(0, 1), (1, 1), (3, 1), (0, 10), (1, 10), (3, 10)]) {
        final all = {for (final k in kinds) k: power(k, group, tier, level)};
        final mean = all.values.reduce((a, b) => a + b) / all.length;
        all.forEach((k, v) => score[k] = (score[k] ?? 0) + v / mean / 6);
      }
      for (final a in kinds) {
        for (final b in kinds) {
          if (matchOf(a, group)!.index > matchOf(b, group)!.index) {
            expect(score[a], greaterThan(score[b]!), reason: '${a.label} should beat ${b.label} against ${group.label}: $score');
          }
        }
      }
    }
  });

  test('the nuts of Egon roll towards the balloons', () {
    final e = GangEngine(GangLevels.all.first, const Loadout(guards: {GuardKind.squirrel: 1}));
    e.coins = 10000;
    e.place(GuardKind.squirrel, e.findPlace(e.track.at(6))!);
    e.startWave();
    e.balloons.addAll([for (var i = 0; i < 4; i++) Balloon(BalloonKind.red, 1, 5.0 - i * 0.6, e.track.at(5.0 - i * 0.6))]);
    double? last;
    for (var t = 0; t < 70; t++) {
      e.update(1 / 60);
      final nut = e.shots.where((s) => s.rolling).firstOrNull;
      if (nut == null) continue;
      if (last != null) expect(nut.rollFrom, lessThan(last));
      last = nut.rollFrom;
    }
    expect(last, isNotNull);
    expect(e.pops, 3);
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
