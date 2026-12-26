import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joshbox/core/app_state.dart';
import 'package:joshbox/core/sound_service.dart';
import 'package:joshbox/games/meowdoku/logic/meowdoku_generator.dart';
import 'package:joshbox/games/meowdoku/models/meowdoku_types.dart';
import 'package:joshbox/games/meowdoku/rendering/meowdoku_painter.dart';
import 'package:joshbox/games/meowdoku/ui/meowdoku_game_screen.dart';

void main() {
  for (final size in const [Size(1280, 800), Size(800, 360)]) {
    testWidgets('level can be solved by double tapping the board at $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final state = AppState();
      final level = MeowdokuLevels.all.first;
      await tester.pumpWidget(MaterialApp(
        home: MeowdokuGameScreen(appState: state, sound: SoundService(state), level: level),
      ));
      final board = tester.getRect(find.byWidgetPredicate((w) => w is CustomPaint && w.painter is MeowdokuPainter));
      final cell = board.width / level.size;
      for (var r = 0; r < level.size; r++) {
        for (var tap = 0; tap < 2; tap++) {
          await tester.tapAt(board.topLeft + Offset((level.solution[r] + 0.5) * cell, (r + 0.5) * cell));
          await tester.pump(const Duration(milliseconds: 50));
        }
      }
      expect(state.meowLevelProgress(1).stars, 3);

      await tester.pump(const Duration(seconds: 2));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text('Nochmal'));
      await tester.pump();
      expect(find.text('0 von ${level.size} Katzen'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('single tap sets a cross, double tap a cat', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final state = AppState();
    await tester.pumpWidget(MaterialApp(
      home: MeowdokuGameScreen(appState: state, sound: SoundService(state), level: MeowdokuLevels.all.first),
    ));
    final finder = find.byWidgetPredicate((w) => w is CustomPaint && w.painter is MeowdokuPainter);
    final board = tester.getRect(finder);
    final engine = (tester.widget<CustomPaint>(finder).painter! as MeowdokuPainter).engine;
    final cell = board.width / engine.size;
    final good = engine.level.solution[0];
    final wrong = [for (var c = 0; c < engine.size; c++) if (c != good) c];
    CellMark mark() => engine.grid[0][good];
    Future<void> tap({int? col}) async {
      await tester.tapAt(board.topLeft + Offset(((col ?? good) + 0.5) * cell, cell / 2));
      await tester.pump(const Duration(milliseconds: 50));
    }

    Future<void> wait() async {
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    await tap();
    expect(mark(), CellMark.cross);
    await wait();
    await tap();
    expect(mark(), CellMark.empty, reason: 'slow second tap removes the cross');
    await wait();

    // Double tap works on an empty cell and is a single step for undo
    await tap();
    await tap();
    expect(mark(), CellMark.cat);
    await tester.tap(find.text('Zurück'));
    await tester.pump();
    expect(mark(), CellMark.empty);

    // ... and on a crossed cell
    await tap();
    await wait();
    await tap();
    await tap();
    expect(mark(), CellMark.cat);
    await wait();
    await tap();
    expect(mark(), CellMark.cat, reason: 'a single tap never deletes a cat');
    await tap();
    expect(mark(), CellMark.empty, reason: 'double tap takes the cat away again');
    await wait();

    // Quick taps on two different cells are two crosses
    await tap();
    await tap(col: wrong[0]);
    expect(mark(), CellMark.cross);
    expect(engine.grid[0][wrong[0]], CellMark.cross);

    // The cat tool still needs only one tap and tolerates a double tap
    await tester.tap(find.text('Katze'));
    await wait();
    await tap();
    await tap();
    expect(mark(), CellMark.cat);

    // Wrong cells: visible signal, one heart each, then the game is over
    for (final (i, col) in [wrong[1], wrong[2]].indexed) {
      await tap(col: col);
      expect(engine.hearts, 2 - i);
      expect(find.textContaining('Zeile'), findsOneWidget);
      for (var k = 0; k < 4; k++) {
        await wait();
      }
      expect(engine.grid[0][col], CellMark.cross);
    }
    final row2 = engine.level.solution[1] == 0 ? 1 : 0;
    await tester.tapAt(board.topLeft + Offset((row2 + 0.5) * cell, 1.5 * cell));
    for (var k = 0; k < 4; k++) {
      await wait();
    }
    expect(find.text('Alle Herzen weg!'), findsOneWidget);
    await tester.tap(find.text('Nochmal!'));
    await tester.pump();
    expect(engine.hearts, 3);
    expect(engine.catsPlaced, 0);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('every level board can be painted', (tester) async {
    for (final level in MeowdokuLevels.all) {
      await tester.pumpWidget(Center(
        child: SizedBox.square(dimension: 500, child: CustomPaint(painter: MeowBoardPainter(level))),
      ));
      expect(tester.takeException(), isNull);
    }
  });
}
