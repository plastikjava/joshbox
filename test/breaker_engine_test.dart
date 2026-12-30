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

    BreakerEngine hitTwice(BreakerDifficulty difficulty) {
      final eng = BreakerEngine(BreakerLevels.all[4], difficulty, rng: Random(6));
      final full = eng.currentPaddleW;
      void shoot() => eng.hazards.add(BossHazard(x: eng.paddleX, y: BreakerEngine.paddleY - 20));
      shoot();
      expect(eng.update(0.02).any((e) => e.type == BreakerEventType.paddleZap), isTrue);
      expect(eng.currentPaddleW, lessThan(full * 0.7));
      expect(eng.lives, eng.config.startLives);
      shoot(); // right after the first one: does not count
      eng.update(0.02);
      expect(eng.lives, eng.config.startLives);
      for (var i = 0; i < 60; i++) {
        eng.update(0.02);
      }
      shoot();
      eng.update(0.02);
      return eng;
    }

    test('boss shots shrink the paddle, the second one costs a heart', () {
      final eng = hitTwice(BreakerDifficulty.normal);
      expect(eng.lives, eng.config.startLives - 1);
      for (var i = 0; i < 350; i++) {
        eng.update(0.02);
      }
      expect(eng.zapTimer, 0);
      expect(eng.currentPaddleW, eng.config.paddleWidth);
    });

    test('on easy, boss shots never cost a heart', () {
      final eng = hitTwice(BreakerDifficulty.easy);
      expect(eng.lives, eng.config.startLives);
      expect(eng.zapTimer, greaterThan(0));
    });

    test('the last heart can be lost to a boss shot', () {
      final eng = BreakerEngine(BreakerLevels.all[4], BreakerDifficulty.normal, rng: Random(7));
      eng.lives = 1;
      eng.zapTimer = 3;
      eng.hazards.add(BossHazard(x: eng.paddleX, y: BreakerEngine.paddleY - 20));
      expect(eng.update(0.02).any((e) => e.type == BreakerEventType.fail), isTrue);
      expect(eng.failed, isTrue);
    });

    test('all levels are well formed and every brick can be reached', () {
      expect(BreakerLevels.all, hasLength(50));
      for (final (i, level) in BreakerLevels.all.indexed) {
        expect(level.number, i + 1);
        expect(level.isBoss, level.number % 5 == 0);
        expect(level.starThresholds[0] < level.starThresholds[1] && level.starThresholds[1] < level.starThresholds[2], isTrue);
        final rows = level.layout;
        expect(rows.length, lessThanOrEqualTo(8));
        expect(rows.every((r) => r.length == 11), isTrue, reason: 'level ${level.number}');
        // Walk from below through everything but metal
        final seen = <(int, int)>{};
        final open = [for (var c = 0; c < 11; c++) (rows.length, c)];
        while (open.isNotEmpty) {
          final (r, c) = open.removeLast();
          if (r < 0 || r > rows.length || c < 0 || c > 10 || (r < rows.length && rows[r][c] == 'M') || !seen.add((r, c))) continue;
          open.addAll([(r - 1, c), (r + 1, c), (r, c - 1), (r, c + 1)]);
        }
        for (var r = 0; r < rows.length; r++) {
          for (var c = 0; c < 11; c++) {
            if (rows[r][c] != '.' && rows[r][c] != 'M') expect(seen, contains((r, c)), reason: 'level ${level.number}');
          }
        }
      }
    });

    test('every level can be won by following the ball', () {
      for (final level in BreakerLevels.all) {
        var won = false;
        for (var seed = 0; seed < 5 && !won; seed++) {
          final rng = Random(seed);
          final eng = BreakerEngine(level, BreakerDifficulty.easy, rng: Random(seed));
          var offset = 0.0;
          for (var t = 0; t < 60 * 420 && !eng.won && !eng.failed; t++) {
            if (t % 45 == 0) offset = (rng.nextDouble() - 0.5) * eng.currentPaddleW * 0.85;
            if (eng.hasDockedBall && t % 30 == 0) eng.launchDockedBalls();
            if (eng.balls.isNotEmpty) eng.setPaddleTarget(eng.balls.reduce((a, b) => a.y > b.y ? a : b).x + offset);
            eng.update(1 / 60);
          }
          won = eng.won;
        }
        expect(won, isTrue, reason: 'level ${level.number}');
      }
    });
  });
}
