import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:joshbox/games/zottel_island/logic/zot_world.dart';
import 'package:joshbox/games/zottel_island/models/zot_area.dart';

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
  for (final area in ZotArea.all) {
    group(area.label, () => _tests(area));
  }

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
        if (t.x > (open ? 99 : area.boss.x - 2)) continue;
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
