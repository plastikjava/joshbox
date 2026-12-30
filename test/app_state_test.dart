import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:joshbox/core/app_state.dart';
import 'package:joshbox/core/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _key = 'joshbox_save_v1';

Future<AppState> _start() async {
  final state = AppState();
  await state.init();
  addTearDown(state.dispose);
  return state;
}

void main() {
  test('every balloon difficulty keeps its own stars, old saves are the easy one', () async {
    SharedPreferences.setMockInitialValues({
      _key: jsonEncode({
        'balloonProgress': {'11': const LevelProgress(stars: 3, highScore: 9).toJson()},
        'balloonGems': 70,
        'balloonUpgrades': {'hedgehog': 9},
      }),
    });
    final a = await _start();
    expect(a.balloonHighestOf(BalloonDifficulty.easy), 12);
    expect(a.balloonUpgrade('hedgehog'), 9);
    a.setBalloonDifficulty(BalloonDifficulty.medium);
    expect(a.balloonDifficulty, BalloonDifficulty.easy); // still locked
    a.recordBalloonResult(12, 1, 5, 10);
    a.setBalloonDifficulty(BalloonDifficulty.medium);
    a.recordBalloonResult(1, 2, 7, 10, BalloonDifficulty.medium);

    final b = await _start();
    expect(b.balloonDifficulty, BalloonDifficulty.medium);
    expect(b.balloonLevelProgress(1).stars, 0);
    expect(b.balloonLevelProgress(1, BalloonDifficulty.medium).stars, 2);
    expect(b.balloonHighestOf(BalloonDifficulty.medium), 2);
    expect(b.balloonHighestUnlocked, 13);
    expect(b.totalBalloonStars, 6);
    expect(b.balloonGems, 90);
    expect(b.balloonDifficultyUnlocked(BalloonDifficulty.hard), isFalse);
    b.resetProgress();
    expect(b.totalBalloonStars, 0);
    expect(b.balloonDifficulty, BalloonDifficulty.easy);
  });

  test('progress, skins and settings survive an app restart', () async {
    SharedPreferences.setMockInitialValues({});
    final a = await _start();
    a.recordCandyResult(1, 3, 500);
    a.recordBreakerResult(2, 2, 400);
    a.recordMeowResult(3, 3, 300);
    a.recordBlockAdventureResult(4, 1, 200);
    a.recordDashResult(5, 3, 77);
    a.recordDashEndlessScore(999);
    a.recordMonsterResult(7, 2, 88);
    a.recordBalloonResult(3, 2, 66, 50);
    a.recordBalloonResult(3, 0, 10, 5);
    expect(a.buyBalloonUpgrade('hedgehog', 100), isFalse);
    expect(a.buyBalloonUpgrade('hedgehog', 10), isTrue);
    a.recordCandyEndlessScore(1234);
    a.recordBlockClassicScore(4321);
    expect(a.buyOrSelectAvatar(AvatarId.robot), isTrue);
    a.setSoundEnabled(false);
    a.setMeowAutoX(false);
    a.setBreakerDifficulty(BreakerDifficulty.turbo);

    final b = await _start();
    expect(b.totalEarnedStars, 16);
    expect(b.availableStars, 10);
    expect(b.balloonLevelProgress(3).stars, 2);
    expect(b.balloonLevelProgress(3).highScore, 66);
    expect(b.balloonHighestUnlocked, 4);
    expect(b.balloonGems, 45);
    expect(b.balloonUpgrade('hedgehog'), 1);
    expect(b.monsterLevelProgress(7).highScore, 88);
    expect(b.monsterHighestUnlocked, 8);
    expect(b.dashLevelProgress(5).highScore, 77);
    expect(b.dashHighestUnlocked, 6);
    expect(b.dashEndlessHighScore, 999);
    expect(b.candyLevelProgress(1).highScore, 500);
    expect(b.candyEndlessHighScore, 1234);
    expect(b.blockClassicHighScore, 4321);
    expect(b.selectedAvatar, AvatarId.robot);
    expect(b.unlockedAvatars, contains('robot'));
    expect(b.soundEnabled, isFalse);
    expect(b.meowAutoX, isFalse);
    expect(b.breakerDifficulty, BreakerDifficulty.turbo);
  });

  test('damaged fields do not wipe the rest of the save', () async {
    SharedPreferences.setMockInitialValues({
      _key: jsonEncode({
        'spentStars': 'x',
        'avatar': 7,
        'unlockedAvatars': ['robot', 5],
        'playTimer': 'x',
        'breakerProgress': 'x',
        'candyProgress': {
          '1': {'s': 3, 'h': 100},
          '2': {'s': 'x', 'h': 50},
          '3': {'s': 3, 'h': 100},
        },
      }),
    });
    final a = await _start();
    expect(a.totalCandyStars, 6);
    expect(a.unlockedAvatars, contains('robot'));

    a.setSoundEnabled(false); // saves again
    expect((await _start()).totalCandyStars, 6);
  });

  test('unreadable save is restored from the backup', () async {
    SharedPreferences.setMockInitialValues({});
    (await _start()).recordCandyResult(1, 3, 500);
    await _start(); // a good start creates the backup

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, '{"candyProgress":{"1":');
    expect((await _start()).totalCandyStars, 3);
  });
}
