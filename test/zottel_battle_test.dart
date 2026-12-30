import 'dart:convert';
import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:joshbox/games/zottel_island/logic/zot_battle.dart';
import 'package:joshbox/games/zottel_island/logic/zot_growth.dart';
import 'package:joshbox/games/zottel_island/models/zot_area.dart';
import 'package:joshbox/games/zottel_island/models/zot_save.dart';
import 'package:joshbox/games/zottel_island/models/zot_species.dart';

enum _Player { child, trained, pro }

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
    if (who == _Player.child && r.nextDouble() < 0.7) {
      // Any button that lights up
      switch (r.nextInt(5)) {
        case 0 || 1:
          b.attack(ZotMove.paw);
        case 2:
          b.attack(b.can(ZotMove.element) ? ZotMove.element : ZotMove.paw);
        case 3:
          b.boss ? b.attack(ZotMove.paw) : b.throwBubble();
        default:
          if (others.isNotEmpty) b.swap(others[r.nextInt(others.length)]);
      }
      continue;
    }
    if (b.dizzy && wantsCatch || (!b.boss && who == _Player.pro && wantsCatch && b.catchChance > 0.6)) {
      b.throwBubble();
      continue;
    }
    if (who != _Player.child && b.effect < 1.5 && turn == 0) {
      final good = others.where((i) => effectOf(b.team[i].kind.element, b.wild.element) > 1.5 && b.team[i].health > 0.5 && b.team[i].level >= b.mine.level - 3);
      if (good.isNotEmpty) {
        b.swap(good.first);
        continue;
      }
    }
    if (b.can(ZotMove.special)) {
      b.attack(ZotMove.special);
    } else if (b.can(ZotMove.element) && b.effect >= 1) {
      b.attack(ZotMove.element);
    } else {
      b.attack(ZotMove.paw);
    }
  }
}

typedef _Run = ({int fights, int wins, int normal, int bossTries, bool firstTry, int secondTry, bool done, int level, int friends});

/// The whole meadow from the first friend to the boss.
_Run _journey(_Player who, int seed, {ZotKind? starter}) {
  final r = Random(seed), save = ZotSave();
  save.welcome(starter ?? const [ZotKind.loewi, ZotKind.pfuetzel, ZotKind.russel][seed % 3], 1);
  var fights = 0, normal = 0, wins = 0, bossTries = 0, sinceBoss = 0, secondTry = 0;
  var firstTry = false;
  // Walks to the right and meets stronger and stronger ones
  while (save.stumpWins == 0 && fights < 200) {
    fights++;
    sinceBoss++;
    final far = min(1.0, normal / (who == _Player.child ? 14 : 11)), zone = ZotArea.meadow.zones[(far * (ZotArea.meadow.zones.length - 1) * (0.55 + r.nextDouble() * 0.45)).round()];
    final toBoss = normal >= 14 && sinceBoss > 6;
    if (save.mons.values.any((m) => m.health < 0.35) || toBoss) save.heal(); // the campfire is never far
    if (save.teamMons.every((m) => m.tired)) save.heal();
    final b = toBoss
        ? ZotBattle(team: save.teamMons, wild: ZotKind.moosbart, wildLevel: ZotArea.bossLevel(0), boss: true, rng: r)
        : ZotBattle(team: save.teamMons, wild: zone.kinds[r.nextInt(zone.kinds.length)], wildLevel: zone.level(r, 0), rng: r);
    _fight(b, who, r, wantsCatch: who != _Player.child || r.nextDouble() < 0.7);
    if (toBoss) {
      bossTries++;
      sinceBoss = 0;
      if (bossTries == 1) firstTry = b.phase == BattlePhase.won;
      if (bossTries == 2) secondTry = b.phase == BattlePhase.won ? 1 : -1;
    } else {
      normal++;
      if (b.phase != BattlePhase.lost) wins++;
    }
    settle(save, b);
    save.berries += 1 + r.nextInt(3); // found on the way
    // Feeding: the child seldom and anybody, the others their team
    final list = who == _Player.child ? save.mons.values.toList() : save.teamMons;
    while (save.berries > 0 && r.nextDouble() < (who == _Player.child ? 0.55 : 0.97)) {
      if (feed(save, list[r.nextInt(list.length)]) == null) break;
    }
    for (final m in save.mons.values) {
      if (who != _Player.child || r.nextDouble() < 0.5) m.grow();
    }
    if (who == _Player.pro) {
      // Fire against the stump
      final fire = save.mons.keys.where((k) => k.element == ZotElement.fire).firstOrNull;
      if (fire != null) save.setTeam(0, fire);
    }
  }
  return (fights: fights, wins: wins, normal: normal, bossTries: bossTries, firstTry: firstTry, secondTry: secondTry, done: save.stumpWins > 0, level: save.lead!.level, friends: save.mons.length);
}

void main() {
  for (final who in _Player.values) {
    test('the meadow has the right difficulty for ${who.name}', () {
      const n = 240;
      final runs = [for (var s = 0; s < n; s++) _journey(who, s)];
      final wins = runs.fold(0, (a, x) => a + x.wins) / runs.fold(0, (a, x) => a + x.normal);
      final first = runs.where((x) => x.firstTry).length / n;
      final later = runs.where((x) => x.secondTry != 0), second = later.isEmpty ? 1.0 : later.where((x) => x.secondTry > 0).length / later.length;
      final tries = runs.fold(0, (a, x) => a + x.bossTries) / n, most = runs.map((x) => x.bossTries).reduce(max);
      final fights = runs.fold(0, (a, x) => a + x.fights) / n, level = runs.fold(0, (a, x) => a + x.level) / n;
      final friends = runs.fold(0, (a, x) => a + x.friends) / n;
      // ignore: avoid_print
      print('${who.name}: normal ${(wins * 100).round()} %, boss first ${(first * 100).round()} %, second ${(second * 100).round()} %, tries $tries (max $most), fights $fights, level $level, friends $friends');
      expect(runs.every((x) => x.done), isTrue, reason: 'nobody may get stuck');
      switch (who) {
        case _Player.child:
          expect(wins, greaterThanOrEqualTo(0.85));
          expect(first, inInclusiveRange(0.2, 0.4));
          expect(second, greaterThanOrEqualTo(0.6));
        case _Player.trained:
          expect(wins, greaterThanOrEqualTo(0.92));
        case _Player.pro:
          // Somebody who does everything right and brings fire may win at once
          expect(wins, greaterThanOrEqualTo(0.92));
          expect(first, greaterThanOrEqualTo(0.8));
      }
    });
  }

  test('every starter gets through the meadow', () {
    for (final k in const [ZotKind.loewi, ZotKind.pfuetzel, ZotKind.russel]) {
      expect([for (var s = 0; s < 40; s++) _journey(_Player.child, s, starter: k)].every((x) => x.done), isTrue);
    }
  });

  test('an untrained team loses against the stump', () {
    int wins(_Player who) => [
          for (var s = 0; s < 100; s++)
            () {
              final b = ZotBattle(team: [for (final k in const [ZotKind.fackli, ZotKind.loewi, ZotKind.erbsi]) ZotMon(k, level: 2)], wild: ZotKind.moosbart, wildLevel: ZotArea.bossLevel(0), boss: true, rng: Random(s));
              _fight(b, who, Random(s + 500));
              return b.phase == BattlePhase.won ? 1 : 0;
            }(),
        ].fold(0, (a, b) => a + b);
    expect(wins(_Player.child), lessThanOrEqualTo(2));
    expect(wins(_Player.pro), lessThanOrEqualTo(10));
  });

  test('levels, stars and growing up never make weaker', () {
    for (final k in ZotKind.values) {
      for (var l = 1; l < ZotGrowth.maxLevel; l++) {
        for (var s = 0; s <= ZotGrowth.maxStars; s++) {
          expect(ZotGrowth.hp(k, l + 1, s), greaterThan(ZotGrowth.hp(k, l, s)));
          expect(ZotGrowth.attack(k, l + 1, s), greaterThan(ZotGrowth.attack(k, l, s)));
          if (s > 0) expect(ZotGrowth.hp(k, l, s), greaterThan(ZotGrowth.hp(k, l, s - 1)));
          if (!k.grown) expect(ZotGrowth.hp(k.big, l, s), greaterThan(ZotGrowth.hp(k, l, s)));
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

  test('the save survives writing, damage and news from later versions', () {
    final save = ZotSave()
      ..welcome(ZotKind.pfuetzel, 12)
      ..welcome(ZotKind.moosel, 3)
      ..welcome(ZotKind.pfuetzel, 1)
      ..berries = 7
      ..stumpWins = 1
      ..hints.add('walk');
    save.mons[ZotKind.pfuetzel]!.grow();
    save.setTeam(0, ZotKind.moosel);
    final json = jsonDecode(jsonEncode(save.toJson())) as Map<String, dynamic>;
    (json['mons'] as Map<String, dynamic>)
      ..['krabbo'] = {'level': 4}
      ..['erbsi'] = 'broken'
      ..['loewi'] = {'kind': 'moosbart', 'level': 'x', 'xp': -5, 'stars': 99};
    final copy = ZotSave()..load(json);
    expect(copy.mons[ZotKind.pfuetzel]!.kind, ZotKind.regenriese);
    expect(copy.mons[ZotKind.pfuetzel]!.stars, 1);
    expect(copy.team, [ZotKind.moosel, ZotKind.pfuetzel]);
    expect((copy.berries, copy.stumpWins, copy.hints.single), (7, 1, 'walk'));
    expect(copy.mons.containsKey(ZotKind.erbsi), isFalse);
    expect(copy.mons[ZotKind.loewi]!.kind, ZotKind.loewi);
    expect(copy.mons[ZotKind.loewi]!.stars, ZotGrowth.maxStars);
    expect((copy.toJson()['mons'] as Map)['krabbo'], {'level': 4});
    expect((ZotSave()..load('nonsense')).started, isFalse);
  });
}
