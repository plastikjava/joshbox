import 'package:flutter_test/flutter_test.dart';
import 'package:joshbox/games/dino_dash/logic/dash_engine.dart';
import 'package:joshbox/games/dino_dash/logic/dash_track.dart';
import 'package:joshbox/games/dino_dash/models/dash_types.dart';

/// Plays like a child who simply follows the coins and jumps/ducks in time.
void _follow(DashEngine e) {
  for (final c in e.coins) {
    if (c.taken || c.z < e.z + e.speed * 0.12) continue;
    if (c.z > e.z + e.speed * 0.5) break;
    if (c.lane != e.lane) e.move(c.lane > e.lane ? 1 : -1);
    break;
  }
  for (final o in e.obstacles) {
    if (o.z > e.z + e.speed * 0.36) break;
    if (o.gone || o.lane != e.lane || o.z < e.z) continue;
    if (o.kind == DashObstacleKind.hurdle && !e.airborne) e.jump();
    if (o.kind == DashObstacleKind.gate && !e.sliding && !e.airborne) e.slide();
  }
}

DashEngine _custom(List<DashPattern> patterns) => DashEngine(DashLevel(
      number: 99,
      world: DashWorld.jungle,
      speed: 9,
      gapSeconds: 2,
      seconds: 30,
      patterns: patterns,
    ));

void main() {
  test('every level can be finished with 3 stars and without losing a heart', () {
    for (final level in DashLevels.all) {
      final e = DashEngine(level);
      final log = <String>[];
      for (var t = 0.0; t < 180 && !e.over; t += 1 / 60) {
        _follow(e);
        for (final ev in e.update(1 / 60)) {
          if (ev.type == DashEventType.hit) log.add('hit at ${ev.z.toStringAsFixed(1)}');
        }
      }
      expect(log, isEmpty, reason: 'level ${level.number}');
      expect(e.won, isTrue, reason: 'level ${level.number}');
      expect(e.stars, 3, reason: 'level ${level.number}: ${e.coinShare}');
    }
  });

  test('endless run stays fair for a long time and does not grow in memory', () {
    for (var seed = 0; seed < 40; seed++) {
      final e = DashEngine(DashLevels.endless(DashWorld.space), seed: seed);
      for (var t = 0.0; t < 240 && !e.over; t += 1 / 60) {
        _follow(e);
        e.update(1 / 60);
      }
      expect(e.lost, isFalse, reason: 'seed $seed, z ${e.z}');
      expect(e.hearts, 3, reason: 'seed $seed');
      expect(e.obstacles.length, lessThan(60));
      expect(e.coins.length, lessThan(250));
    }
  });

  test('without any input the hearts run out', () {
    final e = _custom([DashPattern.jumpAll]);
    var hits = 0;
    while (!e.over) {
      hits += e.update(1 / 60).where((ev) => ev.type == DashEventType.hit).length;
    }
    expect(e.lost, isTrue);
    expect(hits, 3);
  });

  test('changing lanes into a wagon bounces back without costing a heart', () {
    final e = _custom([DashPattern.narrow]);
    final o = e.obstacles.first;
    while (e.z < o.z + 1) {
      _follow(e);
      e.update(1 / 60);
    }
    final before = e.lane;
    e.move(o.lane > before ? 1 : -1);
    expect(e.lane, before);
    expect(e.update(1 / 60).any((ev) => ev.type == DashEventType.bump), isTrue);
    expect(e.hearts, 3);
  });

  test('ramp leads onto the roof and down again', () {
    final e = _custom([DashPattern.roof]);
    var top = 0.0;
    while (e.z < e.obstacles.first.z + 26) {
      _follow(e);
      e.update(1 / 60);
      if (e.y > top) top = e.y;
    }
    expect(top, closeTo(DashObstacle.wagonHeight, 0.01));
    expect(e.y, 0);
    expect(e.hearts, 3);
  });

  test('shield absorbs one hit', () {
    final e = _custom([DashPattern.slideAll])..shield = true;
    while (e.shield) {
      e.powerUps.clear();
      e.update(1 / 60);
    }
    expect(e.hearts, 3);
  });
}
