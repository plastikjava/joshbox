import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:joshbox/games/zottel_island/logic/zot_world.dart';
import 'package:joshbox/games/zottel_island/models/zot_area.dart';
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
  const area = ZotArea.meadow;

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
    var at = const Point(5.5, 7.5);
    for (var i = 0; i < 60; i++) {
      final way = g.way(at, Point(r.nextDouble() * area.width, r.nextDouble() * area.height));
      for (final p in way) {
        for (var k = 0; k <= 20; k++) {
          final q = at + (p - at) * (k / 20);
          expect(g.free(q.x, q.y), isTrue, reason: '$q');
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

  test('all meadow figures live here, and level one is close to the camp', () {
    expect({for (final z in area.zones) ...z.kinds}, {ZotKind.loewi, ZotKind.erbsi, ZotKind.moosel, ZotKind.fackli, ZotKind.pfuetzel});
    expect(area.zones.first.to, 1);
  });

  test('the stump blocks the way until he is beaten', () {
    final w = ZotWorld(area, rng: Random(2))..wilds.clear();
    w.tap(43, 7.6);
    _walk(w);
    expect(w.hero.x, lessThan(area.boss.x));
    w.tap(area.boss.x, area.boss.y - 1);
    expect(w.toBoss, isTrue);
    expect(_walk(w).last.kind, WorldEventKind.boss);
    w.bossMoved(1);
    w.wilds.clear();
    w.tap(43, 7.6);
    expect(_walk(w).map((e) => e.kind), contains(WorldEventKind.end));
    // He can be visited again
    w.tap(area.bossAside.x, area.bossAside.y - 1);
    expect(_walk(w).last.kind, WorldEventKind.boss);
  });

  test('berries, camp and losing', () {
    final w = ZotWorld(area, rng: Random(2))..wilds.clear();
    w.tap(area.berries.first.$1, area.berries.first.$2);
    final e = _walk(w);
    expect(e.where((x) => x.kind == WorldEventKind.berry), hasLength(1));
    w.tap(9, 9);
    _walk(w);
    w.tap(w.campPlace.x, w.campPlace.y);
    expect(_walk(w).map((x) => x.kind), contains(WorldEventKind.camp));
    w.tap(20, 8.4);
    _walk(w);
    w.afterFight(lost: true);
    expect(w.hero, w.campPlace);
  });
}
