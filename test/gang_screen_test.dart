import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joshbox/core/app_state.dart';
import 'package:joshbox/core/app_theme.dart';
import 'package:joshbox/core/sound_service.dart';
import 'package:joshbox/core/update_service.dart';
import 'package:joshbox/games/balloon_gang/logic/gang_engine.dart';
import 'package:joshbox/games/balloon_gang/models/gang_levels.dart';
import 'package:joshbox/games/balloon_gang/models/gang_types.dart';
import 'package:joshbox/games/balloon_gang/rendering/gang_painter.dart';
import 'package:joshbox/games/balloon_gang/rendering/gang_scene.dart';
import 'package:joshbox/games/balloon_gang/ui/gang_game_screen.dart';
import 'package:joshbox/games/balloon_gang/ui/gang_help_screen.dart';
import 'package:joshbox/games/balloon_gang/ui/gang_level_map.dart';
import 'package:joshbox/games/balloon_gang/ui/gang_team_screen.dart';
import 'package:joshbox/hub/hub_screen.dart';

final _field = find.byWidgetPredicate((w) => w is CustomPaint && w.painter is GangPainter);

GangScene _scene(WidgetTester tester) => (tester.widget<CustomPaint>(_field).painter! as GangPainter).scene;

Offset _at(WidgetTester tester, double x, double y) {
  final rect = tester.getRect(_field);
  return rect.topLeft + Offset(x, y) * (rect.width / GangEngine.width);
}

Finder _tile(GuardKind kind) => find.byKey(ValueKey('guard_${kind.id}'));

Future<void> _run(WidgetTester tester, double seconds) async {
  for (var t = 0.0; t < seconds; t += 0.05) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void _size(WidgetTester tester, Size size) {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  for (final size in const [Size(1280, 800), Size(880, 400), Size(700, 320)]) {
    testWidgets('a level can be played with real touches at $size', (tester) async {
      _size(tester, size);
      final state = AppState();
      await tester.pumpWidget(MaterialApp(
        home: GangGameScreen(appState: state, sound: SoundService(state), level: GangLevels.all.first),
      ));
      await _run(tester, 0.2);
      final engine = _scene(tester).engine;

      // Drag, dropped right on the path: moves to the next free place
      final drag = await tester.startGesture(tester.getCenter(_tile(GuardKind.hedgehog)));
      for (var i = 1; i <= 10; i++) {
        await drag.moveTo(Offset.lerp(tester.getCenter(_tile(GuardKind.hedgehog)), _at(tester, 9, 5), i / 10)!);
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(_scene(tester).ghost, GuardKind.hedgehog);
      await drag.up();
      await tester.pump();
      expect(engine.guards, hasLength(1));

      // Tap the hero, then the field
      await tester.tap(_tile(GuardKind.hedgehog));
      await tester.pump();
      await tester.tapAt(_at(tester, 6.5, 4));
      await tester.pump();
      expect(engine.guards, hasLength(2));
      expect(engine.coins, 50);

      // Locked hero and missing coins do nothing
      await tester.tap(_tile(GuardKind.owl));
      await tester.tap(_tile(GuardKind.hedgehog));
      await tester.pump();
      await tester.tapAt(_at(tester, 2, 8));
      await tester.pump();
      expect(engine.guards, hasLength(2));

      await tester.tap(find.text('Start'));
      await _run(tester, 3);
      expect(engine.balloons, isNotEmpty);
      await tester.tap(find.byIcon(Icons.pause_rounded));
      await tester.pump();
      final before = engine.balloons.first.distance;
      await _run(tester, 0.5);
      expect(engine.balloons.first.distance, before);
      await tester.tap(find.text('Weiter'));
      await tester.pump();
      await tester.tap(find.text('Turbo'));

      // Upgrade with a tap on the hero
      engine.coins += 1000;
      await tester.tapAt(_at(tester, engine.guards.last.pos.x, engine.guards.last.pos.y));
      await tester.pump();
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.byKey(const ValueKey('upgrade')));
        await tester.pump();
      }
      expect(engine.guards.last.tier, 3);
      expect(find.text('Super stark!'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pump();

      for (var i = 0; i < 4000 && !engine.finished; i++) {
        if (engine.phase == GangPhase.build) await tester.tap(find.text('Start'));
        if (engine.confettiReady) {
          await tester.tap(find.byKey(const ValueKey('confetti')));
          expect(engine.charge, lessThan(1));
        }
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(engine.phase, GangPhase.won);
      await _run(tester, 3);
      expect(find.text('Torte gerettet!'), findsOneWidget);
      expect(find.textContaining('Neuer Held: Otto!'), findsOneWidget);
      expect(state.balloonHighestUnlocked, 2);
      expect(state.balloonGems, gemsForWin(1, engine.stars));

      // Permanent upgrade
      await tester.tap(find.text('Helden'));
      await _run(tester, 1);
      expect(find.byType(GangTeamScreen), findsOneWidget);
      final gems = state.balloonGems;
      await tester.tap(find.byKey(const ValueKey('buy_hedgehog')));
      await tester.pump();
      expect(state.balloonUpgrade('hedgehog'), 1);
      expect(state.balloonGems, gems - GuardStats.gemCost(1));
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('losing pays gems and all levels, map and shop fit at $size', (tester) async {
      _size(tester, size);
      final state = AppState();
      final sound = SoundService(state);
      await tester.pumpWidget(MaterialApp(home: GangGameScreen(appState: state, sound: sound, level: GangLevels.all.first)));
      await _run(tester, 0.2);
      _scene(tester).engine.hearts = 1;
      await tester.tap(find.text('Start'));
      await _run(tester, 32);
      expect(find.text('Oh nein, die Torte!'), findsOneWidget);
      expect(state.balloonGems, greaterThan(0));
      expect(state.balloonHighestUnlocked, 1);
      await tester.tap(find.text('Nochmal'));
      await tester.pump();
      expect(_scene(tester).engine.hearts, 20);

      await tester.pumpWidget(MaterialApp(home: GangLevelMapScreen(appState: state, sound: sound)));
      await tester.tap(find.text('1'));
      await _run(tester, 1);
      expect(find.byType(GangGameScreen), findsOneWidget);
      await tester.pumpWidget(const SizedBox());

      state.unlockAll();
      for (final level in GangLevels.all) {
        await tester.pumpWidget(MaterialApp(
          home: GangGameScreen(key: ValueKey(level.number), appState: state, sound: sound, level: level),
        ));
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.pumpWidget(MaterialApp(home: GangTeamScreen(appState: state, sound: sound)));
      await tester.pumpWidget(const SizedBox());
    });
  }

  for (final size in const [Size(1280, 800), Size(700, 320)]) {
    testWidgets('help opens from the map and from a paused level at $size', (tester) async {
      _size(tester, size);
      final state = AppState();
      final sound = SoundService(state);
      await tester.pumpWidget(MaterialApp(home: GangLevelMapScreen(appState: state, sound: sound)));
      await tester.tap(find.byIcon(Icons.help_outline_rounded));
      await _run(tester, 1);
      expect(find.byType(GangHelpScreen), findsOneWidget);
      for (final kind in GuardKind.values) {
        expect(find.text(kind.label), findsOneWidget);
      }
      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await _run(tester, 1);
      expect(find.byType(GangHelpScreen), findsNothing);
      await tester.pumpWidget(const SizedBox());

      await tester.pumpWidget(MaterialApp(home: GangGameScreen(appState: state, sound: sound, level: GangLevels.all.first)));
      await _run(tester, 0.2);
      await tester.tap(find.text('Start'));
      await _run(tester, 0.5);
      final engine = _scene(tester).engine;
      await tester.tap(find.byIcon(Icons.pause_rounded));
      await _run(tester, 0.5);
      final where = engine.balloons.first.distance;
      await tester.tap(find.text('Hilfe'));
      await _run(tester, 3);
      expect(find.byType(GangHelpScreen), findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await _run(tester, 1);
      // The level is still paused at the same place
      expect(find.text('Pause'), findsOneWidget);
      expect(engine.balloons.first.distance, where);
      await tester.tap(find.text('Weiter'));
      await _run(tester, 0.5);
      expect(engine.balloons.first.distance, greaterThan(where));
      await tester.pumpWidget(const SizedBox());
    });
  }

  for (final size in const [Size(1280, 800), Size(700, 320)]) {
    testWidgets('difficulties are chosen on the map at $size', (tester) async {
      _size(tester, size);
      final state = AppState();
      final sound = SoundService(state);
      await tester.pumpWidget(MaterialApp(home: GangLevelMapScreen(appState: state, sound: sound)));
      final medium = find.byKey(const ValueKey('difficulty_medium'));
      await tester.tap(medium);
      await _run(tester, 1);
      expect(state.balloonDifficulty, BalloonDifficulty.easy);
      expect(find.textContaining('Level 12 auf Leicht'), findsOneWidget);
      await _run(tester, 4);

      state.recordBalloonResult(12, 3, 1, 0);
      await tester.pump();
      await tester.tap(medium);
      await _run(tester, 0.5);
      expect(state.balloonDifficulty, BalloonDifficulty.medium);
      expect(find.text('0/72'), findsOneWidget);
      await tester.tap(find.text('1'));
      await _run(tester, 1);
      final engine = _scene(tester).engine;
      expect(engine.level.mode, BalloonDifficulty.medium);

      // The result counts for this difficulty only
      engine.hearts = 1;
      await tester.tap(find.text('Start'));
      await _run(tester, 40);
      expect(find.text('Oh nein, die Torte!'), findsOneWidget);
      expect(state.balloonHighestOf(BalloonDifficulty.medium), 1);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('winning level 12 opens the next difficulty at $size', (tester) async {
      _size(tester, size);
      final state = AppState();
      await tester.pumpWidget(MaterialApp(
        home: GangGameScreen(appState: state, sound: SoundService(state), level: GangLevels.all[11]),
      ));
      await _run(tester, 0.2);
      final engine = _scene(tester).engine..wave = 12;
      await tester.tap(find.text('Start'));
      for (var i = 0; i < 2000 && !engine.finished; i++) {
        engine.hearts = 20;
        await tester.pump(const Duration(milliseconds: 50));
      }
      await _run(tester, 3);
      expect(find.textContaining('Neu: Mittel!'), findsOneWidget);
      expect(state.balloonDifficultyUnlocked(BalloonDifficulty.medium), isTrue);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('the help explains all upgrades at $size', (tester) async {
      _size(tester, size);
      final state = AppState();
      await tester.pumpWidget(MaterialApp(home: GangHelpScreen(appState: state, sound: SoundService(state))));
      await tester.tap(find.text('Upgrades'));
      await tester.pump();
      for (final kind in GuardKind.values) {
        await tester.tap(find.byKey(ValueKey('help_${kind.id}')));
        await tester.pump();
        for (final name in kind.tierNames) {
          await tester.scrollUntilVisible(find.text(name), 60, scrollable: find.byType(Scrollable).last);
        }
        await tester.scrollUntilVisible(find.textContaining('von Stufe 1 bis 20'), 60, scrollable: find.byType(Scrollable).last);
      }
      await tester.tap(find.byKey(const ValueKey('help_team')));
      await tester.pump();
      expect(find.textContaining('Sparschwein'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('the hub opens the game', (tester) async {
    _size(tester, const Size(1280, 800));
    final state = AppState();
    await tester.pumpWidget(
      MaterialApp(home: HubScreen(appState: state, sound: SoundService(state), updater: UpdateService())),
    );
    await tester.tap(find.text('Ballon Bande'));
    await _run(tester, 1);
    expect(find.byType(GangLevelMapScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
