import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joshbox/core/app_state.dart';
import 'package:joshbox/core/sound_service.dart';
import 'package:joshbox/core/update_service.dart';
import 'package:joshbox/games/monster_blast/models/monster_levels.dart';
import 'package:joshbox/games/monster_blast/rendering/monster_painter.dart';
import 'package:joshbox/games/monster_blast/rendering/monster_scene.dart';
import 'package:joshbox/games/monster_blast/ui/monster_game_screen.dart';
import 'package:joshbox/games/monster_blast/ui/monster_level_map.dart';
import 'package:joshbox/hub/hub_screen.dart';

final _board = find.byWidgetPredicate((w) => w is CustomPaint && w.painter is MonsterPainter);

MonsterScene _scene(WidgetTester tester) => (tester.widget<CustomPaint>(_board).painter! as MonsterPainter).scene;

Future<void> _run(WidgetTester tester, double seconds) async {
  for (var t = 0.0; t < seconds; t += 0.05) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _untilIdle(WidgetTester tester) async {
  for (var i = 0; i < 200 && _scene(tester).phase != ScenePhase.idle; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
  expect(_scene(tester).phase, ScenePhase.idle);
}

Future<void> _tapCell(WidgetTester tester, int r, int c) async {
  final rect = tester.getRect(_board);
  final cell = rect.width / _scene(tester).engine.size;
  await tester.tapAt(rect.topLeft + Offset((c + 0.5) * cell, (r + 0.5) * cell));
  await tester.pump();
}

void main() {
  for (final size in const [Size(1280, 800), Size(700, 320)]) {
    testWidgets('win, out of moves and pause work at $size', (tester) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final state = AppState();
      await tester.pumpWidget(MaterialApp(
        home: MonsterGameScreen(appState: state, sound: SoundService(state), level: MonsterLevels.all.first, seed: 3),
      ));
      await _untilIdle(tester);

      // Plays the whole level with real taps
      final moves = _scene(tester).engine.moves;
      var turns = 0;
      while (!_scene(tester).engine.won && turns < moves) {
        final at = _scene(tester).engine.suggest();
        await _tapCell(tester, at.r, at.c);
        turns++;
        expect(_scene(tester).engine.moves, moves - turns);
        if (!_scene(tester).engine.won) await _untilIdle(tester);
      }
      expect(_scene(tester).engine.won, isTrue);
      await _run(tester, 6);
      expect(find.text('Geschafft!'), findsOneWidget);
      expect(state.monsterLevelProgress(1).stars, greaterThan(0));
      expect(state.monsterHighestUnlocked, 2);

      await tester.tap(find.text('Nochmal'));
      await tester.pump();
      await _untilIdle(tester);
      final scene = _scene(tester);
      expect(scene.engine.moves, moves);

      await tester.tap(find.byIcon(Icons.pause_rounded));
      await tester.pump();
      final time = scene.time;
      await _run(tester, 0.3);
      expect(scene.time, time);
      await tester.tap(find.text('Weiter'));
      await tester.pump();

      scene.engine.moves = 1;
      final at = scene.engine.suggest();
      await _tapCell(tester, at.r, at.c);
      await _run(tester, 4);
      expect(find.text('Keine Züge mehr!'), findsOneWidget);
      await tester.tap(find.text('+5 Züge'));
      await _run(tester, 0.3);
      expect(find.text('Keine Züge mehr!'), findsNothing);
      expect(scene.engine.moves, 5);
      expect(scene.engine.stars, 1);

      // Waiting shows a good move
      await _run(tester, 8);
      expect(scene.hint, isNotEmpty);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('all levels, the map and the hub fit at $size', (tester) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final state = AppState();
      final sound = SoundService(state);
      for (final level in MonsterLevels.all) {
        await tester.pumpWidget(MaterialApp(
          home: MonsterGameScreen(key: ValueKey(level.number), appState: state, sound: sound, level: level),
        ));
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.pumpWidget(const SizedBox());

      await tester.pumpWidget(MaterialApp(home: MonsterLevelMapScreen(appState: state, sound: sound)));
      await tester.tap(find.text('1'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(MonsterGameScreen), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('small screens can scroll to the last game', (tester) async {
    tester.view
      ..physicalSize = const Size(880, 400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final state = AppState();
    await tester.pumpWidget(
      MaterialApp(home: HubScreen(appState: state, sound: SoundService(state), updater: UpdateService())),
    );
    await tester.drag(find.text('Meowdoku'), const Offset(-500, 0));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('Monster Blast'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(MonsterLevelMapScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
