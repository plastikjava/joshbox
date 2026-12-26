import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joshbox/core/app_state.dart';
import 'package:joshbox/core/sound_service.dart';
import 'package:joshbox/games/meowdoku/logic/meowdoku_generator.dart';
import 'package:joshbox/games/meowdoku/rendering/meowdoku_painter.dart';
import 'package:joshbox/games/meowdoku/ui/meowdoku_game_screen.dart';

void main() {
  for (final size in const [Size(1280, 800), Size(800, 360)]) {
    testWidgets('level can be solved by tapping the board at $size', (tester) async {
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
        await tester.tapAt(board.topLeft + Offset((level.solution[r] + 0.5) * cell, (r + 0.5) * cell));
        await tester.pump(const Duration(milliseconds: 100));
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

  testWidgets('every level board can be painted', (tester) async {
    for (final level in MeowdokuLevels.all) {
      await tester.pumpWidget(Center(
        child: SizedBox.square(dimension: 500, child: CustomPaint(painter: MeowBoardPainter(level))),
      ));
      expect(tester.takeException(), isNull);
    }
  });
}
