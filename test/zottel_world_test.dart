import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:joshbox/games/zottel_island/logic/zot_world.dart';
import 'package:joshbox/games/zottel_island/models/zot_area.dart';
import 'package:joshbox/games/zottel_island/models/zot_secrets.dart';
import 'package:joshbox/games/zottel_island/models/zot_species.dart';

List<WorldEvent> _walk(ZotWorld w, [double seconds = 60]) {
  final out = <WorldEvent>[];
  for (var t = 0.0; t < seconds; t += 1 / 30) {
    out.addAll(w.update(1 / 30));
    if (out.any((e) => e.kind == WorldEventKind.wild || e.kind == WorldEventKind.boss)) break;
    if (w.route.isEmpty && w.chased == null) break;
  }
  return out;
}

void main() {
  for (final area in ZotArea.every) {
    group(area.label, () => _tests(area));
  }

  test('boots and basket', () {
    double far(double pace) {
      final w = ZotWorld(ZotArea.meadow, rng: Random(1))..pace = pace..tap(20, 8.4);
      final from = w.hero;
      w.update(0.5);
      return w.hero.distanceTo(from);
    }

    expect(far(1.4), greaterThan(far(1) * 1.3));
    final w = ZotWorld(ZotArea.meadow, rng: Random(1))..bushBerries = 5..wilds.clear();
    final b = w.area.bushes.first;
    w.tap(b.x, b.y);
    expect(_walk(w).where((e) => e.berries == 5), hasLength(1));
  });

  test('nobody attacks right after arriving', () {
    for (var s = 0; s < 20; s++) {
      final w = ZotWorld(ZotArea.meadow, start: const Point(16.4, 5), rng: Random(s));
      for (final x in w.wilds) {
        x.pos = w.hero;
      }
      expect([for (var t = 0.0; t < 2.5; t += 0.1) ...w.update(0.1)].where((e) => e.kind == WorldEventKind.wild), isEmpty);
      w.rest();
      expect([for (var t = 0.0; t < 2.5; t += 0.1) ...w.update(0.1)].where((e) => e.kind == WorldEventKind.wild), isEmpty);
    }
  });

  test('friends met so far can open every gate', () {
    final lives = <ZotElement>{};
    for (final area in ZotArea.all) {
      lives.addAll([for (final z in area.zones) for (final k in z.kinds) k.element]);
      for (final a in [area, ZotArea.caves[area.index]]) {
        expect(lives, containsAll([for (final o in ZotSecret.of(a)) if (o.need != null) o.need!]), reason: a.label);
      }
    }
    expect(lives, ZotElement.values.toSet());
  });

  test('level one is close to the camp', () => expect(ZotArea.meadow.zones.first.to, 1));
}

void _tests(ZotArea area) {
  test('after running away the same one leaves the hero alone', () {
    final w = ZotWorld(area, rng: Random(3));
    for (var i = 0; i < 40; i++) {
      w.update(0.1);
    }
    final wild = w.wilds.firstWhere((x) => !x.zone.water);
    w.wilds.removeWhere((x) => !identical(x, wild));
    bool met(double seconds, {bool near = true}) {
      for (var t = 0.0; t < seconds; t += 0.05) {
        if (near) w.hero = wild.pos;
        if (w.update(0.05).any((e) => identical(e.wild, wild))) return true;
      }
      return false;
    }

    w.afterFight();
    expect(met(5), isTrue);
    w.afterFight(fled: wild);
    expect(met(8), isFalse);
    // A tap asks for the fight again
    w.tap(wild.pos.x, wild.pos.y);
    expect(met(3, near: false), isTrue);
  });

  test('everything on the map can be reached', () {
    for (final open in const [false, true]) {
      final g = ZotGrid(area, bossBlocks: !open);
      final w = ZotWorld(area, bossWins: open ? 1 : 0, rng: Random(1));
      expect(g.free(w.campPlace.x, w.campPlace.y), isTrue);
      double miss(double x, double y) => g.way(w.campPlace, Point(x, y)).last.distanceTo(Point(x, y));
      for (final b in area.berries) {
        expect(miss(b.$1, b.$2), lessThan(0.8), reason: 'berry $b');
      }
      for (final b in area.bushes) {
        expect(miss(b.x, b.y), lessThan(1.5 * b.s), reason: 'bush ${b.x}');
      }
      for (final (x, y, _) in area.chests) {
        expect(miss(x, y + 0.8), lessThan(0.4), reason: 'chest $x');
      }
      expect(miss(area.flower.x, area.flower.y), lessThan(0.8));
      for (final t in area.trees) {
        if (t.x > (open || area.cave ? 99 : area.boss.x - 2)) continue;
        expect(miss(t.x, t.y), lessThan(1.35 * t.s), reason: 'tree ${t.x} ${t.y}');
      }
      for (final z in area.zones) {
        expect(miss(z.x, z.y), lessThan(z.water ? 2.6 : 0.6), reason: 'zone ${z.x}');
        for (var i = 0; i < 9 && !z.water; i++) {
          final x = z.x + (i % 3 - 1) * z.w / 2, y = z.y + (i ~/ 3 - 1) * 0.9;
          if (g.free(x, y)) expect(miss(x, y), lessThan(0.8));
        }
      }
    }
  });

  test('the way never leads through trees or water', () {
    final g = ZotGrid(area), r = Random(3);
    var at = ZotWorld(area).campPlace;
    for (var i = 0; i < 60; i++) {
      final way = g.way(at, Point(r.nextDouble() * area.width, r.nextDouble() * area.height));
      for (final p in way) {
        for (var k = 0; k <= 20; k++) {
          final q = at + (p - at) * (k / 20);
          // Touching a corner is fine
          expect([for (final d in const [-0.03, 0.03]) for (final e in const [-0.03, 0.03]) g.free(q.x + d, q.y + e)], contains(true), reason: '$q');
        }
        at = p;
      }
    }
  });

  test('every secret can be found', () {
    for (final wins in const [0, 1]) {
      for (final o in ZotSecret.of(area)) {
        if (wins == 0 && o.x > area.boss.x - 2 && !area.cave) continue;
        final w = ZotWorld(area, bossWins: wins, rng: Random(4))..wilds.clear();
        // Others on the way were dug out before
        w.found.addAll([for (final x in ZotSecret.of(area)) if (x != o && !x.solid) x.id]);
        w.tap(o.x, o.y - (o.solid ? 0.6 : 0));
        expect(w.wanted, o.solid ? o : null);
        final e = _walk(w).where((x) => x.kind == WorldEventKind.secret).toList();
        expect(e.map((x) => x.secret), [o], reason: o.id);
        expect(w.found.contains(o.id), !o.solid);
        // A hole stays empty, a stone can be used again
        w.tap(w.campPlace.x, w.campPlace.y);
        _walk(w);
        w.tap(o.x, o.y - (o.solid ? 0.6 : 0));
        expect(_walk(w).where((x) => x.kind == WorldEventKind.secret), hasLength(o.solid ? 1 : 0), reason: o.id);
      }
    }
  });

  test('no secret hides behind a tree', () {
    for (final o in ZotSecret.of(area)) {
      for (final t in area.trees) {
        final covers = t.y > o.y && t.y - 3.2 * t.s < o.y - 0.2 && (t.x - o.x).abs() < 1.1 * t.s + 0.3;
        expect(covers, isFalse, reason: '${o.id} (${o.x}, ${o.y}) behind ${t.x}, ${t.y}');
      }
    }
  });

  test('something glitters again and again, and can be reached', () {
    final w = ZotWorld(area, rng: Random(5))..wilds.clear();
    for (var i = 0; i < 4; i++) {
      for (var t = 0.0; t < 90 && w.glitter == null; t += 0.1) {
        w.update(0.1);
      }
      final g = w.glitter!;
      w.tap(g.x, g.y);
      expect(_walk(w).where((e) => e.kind == WorldEventKind.glitter), hasLength(1));
    }
  });

  test('the lens shows the way until nothing is left', () {
    final w = ZotWorld(area, bossWins: 1, rng: Random(1));
    expect(w.nextSecret, isNotNull);
    w.found.addAll([for (final a in ZotArea.every) for (final o in ZotSecret.of(a)) o.id]);
    w.opened.addAll(ZotCharm.values);
    expect(w.nextSecret, isNull);
  });

  test('every wild figure can be met, also in the pond', () {
    for (var i = 0; i < area.zones.length; i++) {
      final w = ZotWorld(area, rng: Random(i));
      final wild = w.wilds[i];
      w.wilds.removeWhere((x) => x != wild);
      w.tap(wild.pos.x, wild.pos.y - 0.5);
      expect(w.chased, wild);
      final e = _walk(w);
      expect(e.last.kind, WorldEventKind.wild, reason: 'zone $i');
      expect(e.last.wild, wild);
      w.afterFight(gone: wild);
      expect(w.wilds, isEmpty);
      for (var t = 0.0; t < 12; t += 0.1) {
        w.update(0.1);
      }
      expect(w.wilds, hasLength(1)); // a new one came
    }
  });

  if (area.cave) {
    test('the way out of the cave', () {
      final w = ZotWorld(area, start: Point(1.8, area.path.first.$2), rng: Random(1))..wilds.clear();
      expect(_walk(w, 1), isEmpty);
      w.tap(8, area.path.first.$2);
      _walk(w);
      w.tap(0.2, area.path.first.$2);
      expect(_walk(w).map((e) => e.kind), contains(WorldEventKind.back));
    });
    return;
  }

  test('the boss blocks the way until he is beaten', () {
    final w = ZotWorld(area, rng: Random(2))..wilds.clear();
    w.tap(area.width - 0.6, area.path.last.$2);
    _walk(w);
    expect(w.hero.x, lessThan(area.boss.x));
    w.tap(area.boss.x, area.boss.y - 1);
    expect(w.toBoss, isTrue);
    expect(_walk(w).last.kind, WorldEventKind.boss);
    w.bossMoved(1);
    w.wilds.clear();
    w.tap(area.width - 0.6, area.path.last.$2);
    expect(_walk(w).map((e) => e.kind), contains(area.last ? WorldEventKind.end : WorldEventKind.next));
    // He can be visited again
    w.tap(area.bossAside.x, area.bossAside.y - 1);
    expect(_walk(w).last.kind, WorldEventKind.boss);
  });

  test('berries, camp and losing', () {
    final w = ZotWorld(area, rng: Random(2))..wilds.clear();
    w.tap(area.berries.first.$1, area.berries.first.$2);
    final e = _walk(w);
    expect(e.where((x) => x.kind == WorldEventKind.berry), hasLength(1));
    w.tap(12, 8);
    _walk(w);
    w.tap(w.campPlace.x, w.campPlace.y);
    expect(_walk(w).map((x) => x.kind), contains(WorldEventKind.camp));
    w.tap(20, 8.4);
    _walk(w);
    w.afterFight(lost: true);
    expect(w.hero, w.campPlace);
  });
}
