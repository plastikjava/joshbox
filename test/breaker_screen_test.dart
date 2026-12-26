import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joshbox/core/app_state.dart';
import 'package:joshbox/core/sound_service.dart';
import 'package:joshbox/games/neon_breaker/logic/breaker_engine.dart';
import 'package:joshbox/games/neon_breaker/models/breaker_levels.dart';
import 'package:joshbox/games/neon_breaker/rendering/breaker_painter.dart';
import 'package:joshbox/games/neon_breaker/ui/breaker_game_screen.dart';

void main() {
  testWidgets('game runs, HUD follows the engine and pause stops the game', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final state = AppState();
    await tester.pumpWidget(MaterialApp(
      home: BreakerGameScreen(appState: state, sound: SoundService(state), level: BreakerLevels.all.first),
    ));
    BreakerPainter painter() => tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((c) => c.painter)
        .whereType<BreakerPainter>()
        .single;
    final BreakerEngine engine = painter().engine;

    expect(find.textContaining('Tippen zum Starten'), findsOneWidget);
    engine.launchDockedBalls();
    for (var i = 0; i < 150; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(find.textContaining('Hier gleiten'), findsOneWidget);
    expect(engine.score, greaterThan(0));
    expect(find.text('${engine.score}'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.pause_rounded));
    await tester.pump();
    expect(find.text('Pause'), findsOneWidget);
    final frozen = painter().time;
    await tester.pump(const Duration(milliseconds: 100));
    expect(painter().time, frozen);

    await tester.tap(find.text('Weiter'));
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 16));
    expect(painter().time, greaterThan(frozen));
    await tester.pumpWidget(const SizedBox());
  });
}
