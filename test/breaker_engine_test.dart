import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:joshbox/core/app_theme.dart';
import 'package:joshbox/games/neon_breaker/logic/breaker_engine.dart';
import 'package:joshbox/games/neon_breaker/models/breaker_levels.dart';
import 'package:joshbox/games/neon_breaker/models/breaker_types.dart';

void main() {
  group('BreakerEngine', () {
    test('paddle bounce enforces minimum vertical velocity (anti-horizontal-loop)', () {
      final eng = BreakerEngine(BreakerLevels.all.first, BreakerDifficulty.normal, rng: Random(1));
      final ball = eng.balls.first;
      ball.docked = false;
      ball.x = eng.paddleX + eng.currentPaddleW * 0.49;
      ball.y = BreakerEngine.paddleY - BreakerEngine.paddleH / 2 - ball.radius + 2;
      ball.vx = 10;
      ball.vy = 200;

      eng.update(0.016);

      final speed = sqrt(ball.vx * ball.vx + ball.vy * ball.vy);
      expect(ball.vy, lessThan(0));
      expect(ball.vy.abs(), greaterThanOrEqualTo(speed * 0.21));
    });

    test('shield saves missed ball once and consumes itself', () {
      final eng = BreakerEngine(BreakerLevels.all.first, BreakerDifficulty.easy, rng: Random(2));
      expect(eng.shieldActive, isTrue);
      final livesBefore = eng.lives;
      final ball = eng.balls.first;
      ball.docked = false;
      ball.x = 200;
      ball.y = BreakerEngine.worldH - 18;
      ball.vx = 0;
      ball.vy = 400;

      final events = eng.update(0.03);
      expect(events.any((e) => e.type == BreakerEventType.shieldSave), isTrue);
      expect(eng.shieldActive, isFalse);
      expect(eng.lives, livesBefore);
      expect(ball.vy, lessThan(0));
    });

    test('TNT brick explodes neighbors in chain reaction', () {
      final eng = BreakerEngine(BreakerLevels.all[3], BreakerDifficulty.normal, rng: Random(3)); // Level 4 has TNT
      final tnt = eng.bricks.firstWhere((b) => b.type == BrickType.tnt);
      final aliveBefore = eng.bricks.where((b) => b.alive).length;

      final ball = eng.balls.first;
      ball.docked = false;
      ball.x = tnt.x + tnt.w / 2;
      ball.y = tnt.y + tnt.h + ball.radius - 2;
      ball.vx = 0;
      ball.vy = -450;

      final events = eng.update(0.02);
      final aliveAfter = eng.bricks.where((b) => b.alive).length;
      expect(events.any((e) => e.type == BreakerEventType.explosion), isTrue);
      expect(aliveBefore - aliveAfter, greaterThanOrEqualTo(2));
    });

    test('armored brick decrements HP before breaking', () {
      final eng = BreakerEngine(BreakerLevels.all[3], BreakerDifficulty.normal, rng: Random(4));
      final armored = eng.bricks.firstWhere((b) => b.type == BrickType.armored);
      final initialHp = armored.hp;
      // Place laser hitting bottom of armored brick
      eng.lasers.add(LaserBolt(x: armored.x + armored.w / 2, y: armored.y + armored.h + 2));

      eng.update(0.02);
      expect(armored.hp, initialHp - 1);
      expect(armored.alive, isTrue);
    });

    test('boss defeat triggers win event on boss level', () {
      final bossLevel = BreakerLevels.all.firstWhere((l) => l.isBoss);
      final eng = BreakerEngine(bossLevel, BreakerDifficulty.normal, rng: Random(5));
      expect(eng.boss, isNotNull);
      eng.boss!.hp = 1;
      eng.lasers.add(LaserBolt(x: eng.boss!.x, y: eng.boss!.y + eng.boss!.h / 2 + 2));

      final events = eng.update(0.02);
      expect(eng.boss!.alive, isFalse);
      expect(eng.won, isTrue);
      expect(events.any((e) => e.type == BreakerEventType.win), isTrue);
    });
  });
}
