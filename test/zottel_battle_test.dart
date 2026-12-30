import 'dart:convert';
import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:joshbox/games/zottel_island/logic/zot_battle.dart';
import 'package:joshbox/games/zottel_island/logic/zot_growth.dart';
import 'package:joshbox/games/zottel_island/models/zot_area.dart';
import 'package:joshbox/games/zottel_island/models/zot_save.dart';
import 'package:joshbox/games/zottel_island/models/zot_secrets.dart';
import 'package:joshbox/games/zottel_island/models/zot_species.dart';
import 'package:joshbox/games/zottel_island/models/zot_tasks.dart';

enum _Player { child, trained, pro }

/// Presses whatever has the best thumb. Shows that the thumbs tell the truth.
void _byThumbs(ZotBattle b, {bool wantsCatch = true, bool swaps = true}) {
  if (wantsCatch && b.boss == null && b.rateBubble.index >= ZotRating.good.index) {
    b.throwBubble();
    return;
  }
  if (b.canEat && b.rateApple == ZotRating.great) {
    b.eatApple();
    return;
  }
  if (swaps && b.effect < 1) {
    for (var i = 0; i < b.team.length; i++) {
      if (b.canSwap(i) && b.rateSwap(i) == ZotRating.great && b.team[i].level >= b.mine.level - 4) {
        b.swap(i);
        return;
      }
    }
  }
  final moves = [for (final m in ZotMove.values) if (b.can(m)) m]..sort((x, y) => b.rate(y).index != b.rate(x).index ? b.rate(y).index - b.rate(x).index : y.index - x.index);
  b.attack(moves.first);
}

/// Plays one fight. The child mostly presses any button.
void _fight(ZotBattle b, _Player who, Random r, {bool wantsCatch = true}) {
  for (var turn = 0; !b.finished; turn++) {
    expect(turn, lessThan(300), reason: 'the fight never ends');
    final others = [for (var i = 0; i < b.team.length; i++) if (b.canSwap(i)) i];
    double worth(int i) => effectOf(b.team[i].kind.element, b.wild.element) * (0.4 + b.team[i].health) * b.team[i].attack;
    if (b.phase == BattlePhase.swap) {
      if (who != _Player.child) others.sort((x, y) => worth(y).compareTo(worth(x)));
      b.swap(who == _Player.child ? others[r.nextInt(others.length)] : others.first);
      continue;
    }
    if (r.nextDouble() < const {_Player.child: 0.65, _Player.trained: 0.2, _Player.pro: 0.0}[who]!) {
      switch (r.nextInt(8)) {
        case 0 || 1 || 2:
          b.attack(ZotMove.paw);
        case 3 || 4:
          b.attack(b.can(ZotMove.element) ? ZotMove.element : ZotMove.paw);
        case 5:
          b.attack(b.can(ZotMove.trick) ? ZotMove.trick : ZotMove.paw);
        case 6:
          b.boss != null ? b.attack(ZotMove.paw) : b.throwBubble();
        default:
          if (b.canEat && r.nextBool()) {
            b.eatApple();
          } else if (others.isNotEmpty) {
            b.swap(others[r.nextInt(others.length)]);
          }
      }
      continue;
    }
    _byThumbs(b, wantsCatch: wantsCatch);
  }
}

class _Area {
  int normal = 0, wins = 0, tries = 0, level = 0;
  bool first = false;
  int second = 0;
}

/// The whole island from the first friend to the last boss.
({List<_Area> areas, ZotSave save, bool done}) _journey(_Player who, int seed, {ZotKind? starter, int areas = 6}) {
  final r = Random(seed), save = ZotSave(), out = <_Area>[];
  save.welcome(starter ?? const [ZotKind.loewi, ZotKind.pfuetzel, ZotKind.russel][seed % 3], 1);
  for (final area in ZotArea.all.take(areas)) {
    final a = _Area();
    out.add(a);
    var fights = 0, sinceBoss = 0;
    while (save.winsOver(area.guard) == 0 && fights < 150) {
      fights++;
      sinceBoss++;
      final far = min(1.0, a.normal / (who == _Player.child ? 14 : 11)), zone = area.zones[(far * (area.zones.length - 1) * (0.55 + r.nextDouble() * 0.45)).round()];
      final toBoss = a.normal >= 14 && sinceBoss > 6;
      // Flower and campfire are never far, apples grow on the way
      if (save.mons.values.any((m) => m.health < 0.35) || toBoss || save.teamMons.every((m) => m.tired)) save.heal();
      if (r.nextDouble() < 0.5) save.apples = min(save.maxApples, save.apples + 1);
      final b = toBoss
          ? ZotBattle(team: save.teamMons, wild: area.guard.body, wildLevel: area.guard.level(0), boss: area.guard, apples: save.apples, mercy: save.count('lost:${area.guard.name}'), gear: save.treasures, rng: r)
          : ZotBattle(team: save.teamMons, wild: zone.kinds[r.nextInt(zone.kinds.length)], wildLevel: zone.level(r, 0), apples: save.apples, gear: save.treasures, rng: r);
      _fight(b, who, r, wantsCatch: who != _Player.child || r.nextDouble() < 0.7);
      if (toBoss) {
        a.tries++;
        sinceBoss = 0;
        if (a.tries == 1) {
          a.first = b.phase == BattlePhase.won;
          a.level = save.teamMons.map((m) => m.level).reduce(max);
        }
        if (a.tries == 2) a.second = b.phase == BattlePhase.won ? 1 : -1;
      } else {
        a.normal++;
        if (b.phase != BattlePhase.lost) a.wins++;
      }
      settle(save, b);
      for (final c in area.chests) {
        if (a.normal > 9 && save.charms.add(c.$3)) save.wear(c.$3, save.teamMons[r.nextInt(save.team.length)]);
      }
      // Secrets are found one by one, the child overlooks more of them
      final hidden = [...ZotSecret.of(area), ...ZotSecret.of(ZotArea.caves[area.index])].where((x) => !save.found.contains(x.id)).toList();
      if (hidden.isNotEmpty && r.nextDouble() < (who == _Player.child ? 0.2 : 0.45)) {
        final x = hidden[r.nextInt(hidden.length)];
        save
          ..found.add(x.id)
          ..berries += x.berries
          ..apples = min(save.maxApples, save.apples + x.apples);
        if (x.gift != null) save.treasures.add(x.gift!);
      }
      for (final t in ZotTask.current(save)) {
        t.take(save);
      }
      save.berries += 1 + r.nextInt(3); // found on the way
      // Feeding: the child seldom and anybody, the others their team
      final list = who == _Player.child ? save.mons.values.toList() : save.teamMons;
      while (save.berries > 0 && r.nextDouble() < (who == _Player.child ? 0.55 : 0.97)) {
        if (feed(save, list[r.nextInt(list.length)]) == null) break;
      }
      for (final m in save.mons.values) {
        if (who != _Player.child || r.nextDouble() < 0.5) m.grow();
      }
      // New friends join the team: against the boss, or just because they are new
      if (who == _Player.child) {
        if (r.nextDouble() < 0.12) save.setTeam(r.nextInt(3), save.mons.keys.elementAt(r.nextInt(save.mons.length)));
      } else {
        final good = save.mons.values.where((m) => m.kind.element.strong.contains(area.guard.body.element)).toList()..sort((x, y) => y.level.compareTo(x.level));
        if (good.isNotEmpty && who == _Player.pro) save.setTeam(0, good.first.kind);
      }
    }
    if (save.winsOver(area.guard) == 0) return (areas: out, save: save, done: false);
  }
  return (areas: out, save: save, done: true);
}

void main() {
  for (final who in _Player.values) {
    test('the island has the right difficulty for ${who.name}', () {
      const n = 200;
      final runs = [for (var s = 0; s < n; s++) _journey(who, s)];
      expect(runs.every((x) => x.done), isTrue, reason: 'nobody may get stuck');
      for (var i = 0; i < ZotArea.all.length; i++) {
        final a = [for (final x in runs) x.areas[i]];
        final wins = a.fold(0, (s, x) => s + x.wins) / a.fold(0, (s, x) => s + x.normal), first = a.where((x) => x.first).length / n;
        final later = a.where((x) => x.second != 0), second = later.isEmpty ? 1.0 : later.where((x) => x.second > 0).length / later.length;
        // ignore: avoid_print
        print('SIM ${who.name} ${ZotArea.all[i].label}: normal ${(wins * 100).round()} %, boss first ${(first * 100).round()} %, second ${(second * 100).round()} %, most tries ${a.map((x) => x.tries).reduce(max)}, level at boss ${(a.fold(0, (s, x) => s + x.level) / n).toStringAsFixed(1)}');
        switch (who) {
          case _Player.child:
            expect(wins, greaterThanOrEqualTo(0.85));
            expect(first, inInclusiveRange(0.2, 0.5));
            expect(second, greaterThanOrEqualTo(i == 0 ? 0.6 : 0.5)); // he gets a bit weaker each time
          case _Player.trained:
            expect(wins, greaterThanOrEqualTo(0.92));
          case _Player.pro:
            expect(wins, greaterThanOrEqualTo(0.92));
            expect(first, greaterThanOrEqualTo(0.7));
        }
      }
    });
  }

  test('every starter gets through the meadow', () {
    for (final k in const [ZotKind.loewi, ZotKind.pfuetzel, ZotKind.russel]) {
      expect([for (var s = 0; s < 40; s++) _journey(_Player.child, s, starter: k, areas: 1)].every((x) => x.done), isTrue);
    }
  });

  test('an untrained team loses against the stump', () {
    int wins(_Player who) => [
          for (var s = 0; s < 100; s++)
            () {
              final b = ZotBattle(team: [for (final k in const [ZotKind.fackli, ZotKind.loewi, ZotKind.erbsi]) ZotMon(k, level: 2)], wild: ZotKind.moosbart, wildLevel: 10, boss: ZotBoss.stump, rng: Random(s));
              _fight(b, who, Random(s + 500));
              return b.phase == BattlePhase.won ? 1 : 0;
            }(),
        ].fold(0, (a, b) => a + b);
    expect(wins(_Player.child), lessThanOrEqualTo(2));
    expect(wins(_Player.pro), lessThanOrEqualTo(10));
  });

  test('who follows the thumbs fights better than who presses anything', () {
    int wins(bool thumbs, ZotBoss boss) => [
          for (var s = 0; s < 200; s++)
            () {
              final r = Random(s), kinds = [...ZotKind.smallOnes]..shuffle(r);
              final b = ZotBattle(team: [for (final k in kinds.take(3)) ZotMon(k.next, level: boss.base - 3)], wild: boss.body, wildLevel: boss.base, boss: boss, apples: 1, rng: r);
              while (!b.finished) {
                if (b.phase == BattlePhase.swap) {
                  b.swap([0, 1, 2].firstWhere(b.canSwap));
                } else if (thumbs) {
                  _byThumbs(b);
                } else {
                  final m = [for (final m in ZotMove.values) if (b.can(m)) m];
                  b.attack(m[r.nextInt(m.length)]);
                }
              }
              return b.phase == BattlePhase.won ? 1 : 0;
            }(),
        ].fold(0, (a, b) => a + b);
    for (final boss in ZotBoss.values) {
      final (good, any) = (wins(true, boss), wins(false, boss));
      // ignore: avoid_print
      print('SIM ${boss.label}: thumbs $good, anything $any of 200');
      expect(good, greaterThan(any + 15));
    }
  });

  group('tricks', () {
    ZotBattle fight(ZotKind k, {ZotKind wild = ZotKind.moosel, ZotBoss? boss, int level = 10, int apples = 0}) =>
        ZotBattle(team: [ZotMon(k, level: level)], wild: wild, wildLevel: 5, boss: boss, apples: apples, rng: Random(2));

    test('are learned at level four and cost energy', () {
      expect(fight(ZotKind.fackli, level: 3).can(ZotMove.trick), isFalse);
      final b = fight(ZotKind.fackli)..attack(ZotMove.trick);
      expect(b.energy, 1);
      expect(b.status.wildBurn, ZotBattle.burnRounds - 1);
      expect(b.wildHealth, lessThan(1));
    });
    test('nap: two free rounds, then awake for a while', () {
      final b = fight(ZotKind.erbsi);
      b.attack(ZotMove.trick);
      b.attack(ZotMove.paw);
      expect(b.mine.health, 1);
      expect(b.rate(ZotMove.trick), ZotRating.bad);
      b.attack(ZotMove.paw);
      expect(b.mine.health, lessThan(1));
    });
    test('heal, apple, shield and muscles', () {
      final h = fight(ZotKind.pfuetzel, wild: ZotKind.fackli, apples: 1)..mine.health = 0.2;
      expect((h.rate(ZotMove.trick), h.rateApple), (ZotRating.great, ZotRating.great));
      h.attack(ZotMove.trick);
      expect(h.mine.health, greaterThan(0.2)); // also after the answer
      h.mine.health = 0.2;
      expect(h.eatApple(), isNotEmpty);
      expect(h.mine.health, greaterThan(0.4));
      expect(h.canEat, isFalse);
      double lost(bool shield) {
        final b = fight(ZotKind.eimerich, boss: ZotBoss.volcano)..heat = ZotBattle.maxHeat;
        if (shield) expect(b.rate(ZotMove.trick), ZotRating.great);
        b.attack(shield ? ZotMove.trick : ZotMove.paw);
        return 1 - b.mine.health;
      }

      expect(lost(true), lessThan(lost(false) * 0.5));
      double hit(bool boost) {
        final b = fight(ZotKind.loewi, boss: ZotBoss.kraken);
        if (boost) b.attack(ZotMove.trick);
        final before = b.wildHp;
        b.attack(ZotMove.paw);
        return before - b.wildHp;
      }

      expect(hit(true), greaterThan(hit(false) * 1.7));
    });
    test('the shell of Brüllarm only breaks, water cools Grollberg', () {
      final k = fight(ZotKind.loewi, boss: ZotBoss.kraken)..shell = true;
      expect((k.rate(ZotMove.paw), k.rate(ZotMove.element)), (ZotRating.great, ZotRating.bad));
      k.attack(ZotMove.paw);
      expect((k.wildHealth, k.shell), (1, false));
      final v = fight(ZotKind.eimerich, wild: ZotKind.glutbrocken, boss: ZotBoss.volcano)..heat = ZotBattle.maxHeat;
      v.attack(ZotMove.element);
      expect(v.heat, 2); // cooled by two, then a bit warmer again
    });
  });

  test('charms work and only one figure wears each', () {
    final save = ZotSave()..welcome(ZotKind.loewi, 5)..welcome(ZotKind.erbsi, 5);
    final (a, b) = (save.mons[ZotKind.loewi]!, save.mons[ZotKind.erbsi]!);
    save.wear(ZotCharm.heart, a);
    expect(a.charm, isNull); // not found yet
    save.charms.addAll(ZotCharm.values);
    final hp = a.maxHp, power = a.attack;
    save.wear(ZotCharm.heart, a);
    expect(a.maxHp, greaterThan(hp));
    save.wear(ZotCharm.claw, a);
    expect(a.attack, greaterThan(power));
    save.wear(ZotCharm.claw, b);
    expect((a.charm, b.charm), (null, ZotCharm.claw));
    save.wear(ZotCharm.claw, b);
    expect(b.charm, isNull);
    expect(ZotBattle(team: [a..charm = ZotCharm.spark], wild: ZotKind.erbsi, wildLevel: 1).energy, ZotBattle.maxEnergy);
    expect(ZotBattle(team: [a..charm = ZotCharm.shell], wild: ZotKind.erbsi, wildLevel: 1).status.mineShield, 1);
    expect({for (final x in ZotArea.all) for (final c in x.chests) c.$3}, ZotCharm.values.toSet());
  });

  test('four steps for every species, each at its level', () {
    expect((ZotKind.values.length, ZotKind.smallOnes.length), (100, 25));
    for (final small in ZotKind.smallOnes) {
      final m = ZotMon(small, level: 9);
      expect(m.grow(), isFalse);
      m.level = 10;
      expect((m.grow(), m.kind.stage, m.canGrow), (true, 1, false));
      m.level = 24;
      expect((m.grow(), m.kind.stage, m.kind.next), (true, 2, small.family.last));
      expect((m.kind.small, m.kind.element, m.kind.trick), (small, small.element, small.trick));
      m.level = 42;
      expect((m.grow(), m.kind.stage, m.kind.next, m.canGrow), (true, 3, m.kind, false));
      expect(small.family.toSet(), hasLength(4));
    }
    // The last step also comes back out of the save
    final save = ZotSave()..welcome(ZotKind.radi, 30);
    save.mons[ZotKind.radi]!
      ..grow()
      ..grow();
    final copy = ZotSave()..load(jsonDecode(jsonEncode(save.toJson())));
    expect(copy.mons[ZotKind.radi]!.kind, ZotKind.primaradi);
    expect(copy.known, containsAll(['zot:radi', 'zot:radieska', 'zot:primaradi']));
  });

  test('all treasures are hidden once and really help', () {
    final all = [for (final a in ZotArea.every) ...ZotSecret.of(a)];
    expect(all.map((x) => x.id).toSet(), hasLength(all.length));
    expect([for (final x in all) if (x.gift != null) x.gift!]..sort((a, b) => a.index - b.index), ZotTreasure.values);
    expect(all.where((x) => x.kind == SecretKind.puzzle).every((x) => x.puzzle != null), isTrue);
    expect(all.map((x) => x.puzzle).nonNulls.toSet(), ZotPuzzle.values.toSet());

    ZotBattle fight(Set<ZotTreasure> gear) => ZotBattle(team: [ZotMon(ZotKind.loewi, level: 5)], wild: ZotKind.moosel, wildLevel: 5, gear: gear, rng: Random(1));
    expect(fight({ZotTreasure.wand}).catchChance, greaterThan(fight({}).catchChance));
    double left(Set<ZotTreasure> gear) => (fight(gear)..attack(ZotMove.paw)).wildHp;
    expect(left({ZotTreasure.crown}), lessThan(left({})));

    ZotSave after(Set<ZotTreasure> gear) {
      final save = ZotSave()..welcome(ZotKind.loewi, 30)..treasures.addAll(gear);
      save.lead!.health = 0.5;
      final b = ZotBattle(team: save.teamMons, wild: ZotKind.moosel, wildLevel: 1, rng: Random(1));
      while (!b.finished) {
        b.attack(ZotMove.paw);
      }
      expect(b.phase, BattlePhase.won);
      settle(save, b);
      return save;
    }

    expect(after({ZotTreasure.coin}).berries, after({}).berries + 3);
    expect(after({ZotTreasure.stone}).lead!.health, greaterThan(after({}).lead!.health));
    final (plain, spoon) = (ZotSave()..welcome(ZotKind.loewi, 9)..berries = 1, ZotSave()..welcome(ZotKind.loewi, 9)..berries = 1..treasures.add(ZotTreasure.spoon));
    feed(plain, plain.lead!);
    feed(spoon, spoon.lead!);
    expect(spoon.lead!.xp, greaterThan(plain.lead!.xp));
    spoon
      ..treasures.add(ZotTreasure.bag)
      ..apples = 15
      ..found.add('m_dig1');
    final copy = ZotSave()..load(jsonDecode(jsonEncode(spoon.toJson())));
    expect(copy.apples, 15);
    expect(copy.treasures, {ZotTreasure.spoon, ZotTreasure.bag});
    expect(copy.found, {'m_dig1'});
  });

  test('the book has a page for everything', () {
    for (final id in ['thing:dig', 'thing:puzzle', 'thing:gate', 'thing:glitter', for (final t in ZotTreasure.values) 'treasure:${t.name}', for (final a in ZotArea.every) 'area:${a.id}', for (final k in ZotKind.values) 'zot:${k.id}']) {
      expect(ZotSave().discover(id), isTrue);
    }
  });

  test('tasks give their present once', () {
    final save = ZotSave()..welcome(ZotKind.loewi, 1);
    final t = ZotTask.all.first;
    expect((t.take(save), t.have(save)), (false, 1));
    save..welcome(ZotKind.erbsi, 1)..welcome(ZotKind.moosel, 1);
    expect(ZotTask.current(save).first, t);
    expect((t.take(save), t.take(save)), (true, false));
    expect(save.apples, 2);
    expect(ZotTask.all.map((t) => t.id).toSet(), hasLength(ZotTask.all.length));
  });

  test('every figure lives somewhere or is a first friend', () {
    for (final k in ZotKind.smallOnes) {
      expect(ZotArea.homesOf(k), isNotEmpty, reason: k.label);
    }
  });

  test('levels, stars and growing up never make weaker', () {
    for (final k in ZotKind.values) {
      for (var l = 1; l < ZotGrowth.maxLevel; l++) {
        for (var s = 0; s <= ZotGrowth.maxStars; s++) {
          expect(ZotGrowth.hp(k, l + 1, s), greaterThan(ZotGrowth.hp(k, l, s)));
          expect(ZotGrowth.attack(k, l + 1, s), greaterThan(ZotGrowth.attack(k, l, s)));
          if (s > 0) expect(ZotGrowth.hp(k, l, s), greaterThan(ZotGrowth.hp(k, l, s - 1)));
          if (!k.top) expect(ZotGrowth.hp(k.next, l, s), greaterThan(ZotGrowth.hp(k, l, s)));
        }
      }
    }
  });

  test('the elements go around in a circle', () {
    expect(effectOf(ZotElement.fire, ZotElement.leaf), 1.6);
    expect(effectOf(ZotElement.leaf, ZotElement.water), 1.6);
    expect(effectOf(ZotElement.water, ZotElement.fire), 1.6);
    expect(effectOf(ZotElement.leaf, ZotElement.fire), 0.7);
    expect(effectOf(ZotElement.leaf, ZotElement.leaf), 1);
  });

  test('lightning and stone fit in, and everybody has somebody to fear', () {
    expect(effectOf(ZotElement.bolt, ZotElement.water), 1.6);
    expect(effectOf(ZotElement.stone, ZotElement.bolt), 1.6);
    expect(effectOf(ZotElement.leaf, ZotElement.stone), 1.6);
    expect(effectOf(ZotElement.bolt, ZotElement.stone), 0.7);
    for (final e in ZotElement.values) {
      expect((e.strong.isNotEmpty, e.weak.isNotEmpty, e.strong.contains(e)), (true, true, false));
      expect(e.weak.every((x) => x.strong.contains(e)), isTrue);
    }
  });

  test('the new charms and treasures help', () {
    ZotBattle fight({ZotCharm? charm, Set<ZotTreasure> gear = const {}, ZotKind wild = ZotKind.moosel, int apples = 0, double health = 1}) =>
        ZotBattle(team: [ZotMon(ZotKind.loewi, level: 10)..charm = charm..health = health], wild: wild, wildLevel: 10, apples: apples, gear: gear, rng: Random(1));
    double after(ZotBattle b, ZotMove m) {
      b.attack(m);
      return b.mine.health;
    }

    expect(fight(charm: ZotCharm.magnet).catchChance, greaterThan(fight().catchChance));
    expect(after(fight(gear: {ZotTreasure.umbrella}), ZotMove.paw), greaterThan(after(fight(), ZotMove.paw)));
    expect(after(fight(charm: ZotCharm.drop, health: 0.6), ZotMove.paw), greaterThan(after(fight(health: 0.6), ZotMove.paw)));
    expect(fight(gear: {ZotTreasure.battery}).energy, ZotBattle.maxEnergy);
    final bell = fight(charm: ZotCharm.bell, health: 0.01)..attack(ZotMove.paw);
    expect((bell.phase, bell.mine.health), (BattlePhase.choose, 0.4));
    bell.mine.health = 0.01;
    bell.attack(ZotMove.paw);
    expect(bell.phase, BattlePhase.lost); // only once
    double left(ZotBattle b) => (b..attack(ZotMove.element)).wildHp;
    expect(left(fight(charm: ZotCharm.prism)), lessThan(left(fight())));
    expect(left(fight(gear: {ZotTreasure.rainbow}, wild: ZotKind.pfuetzel)), lessThan(left(fight(wild: ZotKind.pfuetzel))));
    final book = fight(charm: ZotCharm.book), before = book.energy;
    book.attack(ZotMove.trick);
    expect(book.energy, before);
    double charge(Set<ZotTreasure> gear) => (fight(gear: gear)..attack(ZotMove.paw)).charge;
    expect(charge({ZotTreasure.fang}), greaterThan(charge({})));
    final save = ZotSave()..welcome(ZotKind.loewi, 5)..apples = 1..treasures.add(ZotTreasure.honey);
    save.lead!.health = 0.1;
    expect(save.useApple(save.lead!), isTrue);
    expect(save.lead!.health, 1);
  });

  test('the dragon changes its element after every big blow', () {
    final b = ZotBattle(team: [ZotMon(ZotKind.loewi, level: 70)..charm = ZotCharm.shell], wild: ZotBoss.dragon.body, wildLevel: 5, boss: ZotBoss.dragon, rng: Random(3))..heat = ZotBattle.maxHeat;
    final before = b.wildElement;
    b.attack(ZotMove.trick);
    expect(b.wildElement, isNot(before));
    expect(b.status.element, b.wildElement);
  });

  test('a wild figure gets dizzy first, and the second bubble always works', () {
    for (var s = 0; s < 60; s++) {
      final b = ZotBattle(team: [ZotMon(ZotKind.loewi, level: 25)], wild: ZotKind.erbsi, wildLevel: 1, rng: Random(s));
      b.attack(ZotMove.element);
      expect(b.dizzy, isTrue);
      expect(b.phase, BattlePhase.choose);
      b.throwBubble();
      if (!b.finished) b.throwBubble();
      expect(b.phase, BattlePhase.caught);
    }
  });

  test('swapping, energy and falling asleep', () {
    final a = ZotMon(ZotKind.loewi), c = ZotMon(ZotKind.fackli);
    final b = ZotBattle(team: [a, c], wild: ZotKind.moosel, wildLevel: 1, rng: Random(1));
    expect(b.energy, 2);
    a.health = 0.01;
    final steps = b.attack(ZotMove.paw);
    expect(b.energy, 3);
    expect(steps.last.kind, StepKind.tired);
    expect(b.phase, BattlePhase.swap);
    expect(b.attack(ZotMove.paw), isEmpty);
    expect(b.canSwap(0), isFalse);
    expect(b.swap(1), hasLength(1)); // free, the other one does not strike
    expect(b.mine, c);
    c.health = 0.01;
    b.attack(ZotMove.paw);
    expect(b.phase, BattlePhase.lost);
    final save = ZotSave()..welcome(ZotKind.loewi, 1);
    settle(save, b);
    expect(save.lead!.health, 1);
    expect(save.lead!.xp, greaterThan(0)); // losing teaches something too
  });

  test('the same species again gives stars, then berries', () {
    final save = ZotSave();
    expect(save.welcome(ZotKind.erbsi, 3), CatchGift.friend);
    for (var i = 0; i < ZotGrowth.maxStars; i++) {
      expect(save.welcome(ZotKind.erbsi, 3), CatchGift.star);
    }
    expect(save.welcome(ZotKind.erbsi, 3), CatchGift.berries);
    expect(save.mons, hasLength(1));
  });

  test('the save from the first version still works', () {
    final old = ZotSave()..load({
      'mons': {'loewi': {'kind': 'pusteloew', 'level': 14, 'xp': 3, 'stars': 2}}, 'team': ['loewi'], 'berries': 9, 'stump': 2, 'hints': ['walk', 'paw'],
    });
    expect((old.lead!.kind, old.lead!.level, old.berries, old.winsOver(ZotBoss.stump)), (ZotKind.pusteloew, 14, 9, 2));
    expect(old.known, containsAll(['zot:loewi', 'zot:pusteloew']));
    expect(old.fresh, isEmpty);
  });

  test('the save survives writing, damage and news from later versions', () {
    final save = ZotSave()
      ..welcome(ZotKind.pfuetzel, 12)
      ..welcome(ZotKind.moosel, 3)
      ..welcome(ZotKind.pfuetzel, 1)
      ..berries = 7
      ..bossWins[ZotBoss.stump] = 1
      ..apples = 3
      ..charms.add(ZotCharm.claw)
      ..area = 2
      ..hints.add('walk');
    save.mons[ZotKind.pfuetzel]!.grow();
    save.setTeam(0, ZotKind.moosel);
    save.wear(ZotCharm.claw, save.mons[ZotKind.moosel]!);
    final json = jsonDecode(jsonEncode(save.toJson())) as Map<String, dynamic>;
    (json['mons'] as Map<String, dynamic>)
      ..['blitzel'] = {'level': 4}
      ..['erbsi'] = 'broken'
      ..['loewi'] = {'kind': 'moosbart', 'level': 'x', 'xp': -5, 'stars': 99};
    final copy = ZotSave()..load(json);
    expect(copy.mons[ZotKind.pfuetzel]!.kind, ZotKind.regenriese);
    expect(copy.mons[ZotKind.pfuetzel]!.stars, 1);
    expect(copy.team, [ZotKind.moosel, ZotKind.pfuetzel]);
    expect((copy.berries, copy.winsOver(ZotBoss.stump), copy.hints.single), (7, 1, 'walk'));
    expect((copy.apples, copy.mons[ZotKind.moosel]!.charm, copy.fresh.contains('zot:moosel')), (3, ZotCharm.claw, true));
    expect(copy.area, 1); // the kraken still blocks the way
    expect(copy.mons.containsKey(ZotKind.erbsi), isFalse);
    expect(copy.mons[ZotKind.loewi]!.kind, ZotKind.loewi);
    expect(copy.mons[ZotKind.loewi]!.stars, ZotGrowth.maxStars);
    expect((copy.toJson()['mons'] as Map)['blitzel'], {'level': 4});
    expect((ZotSave()..load('nonsense')).started, isFalse);
  });
}

