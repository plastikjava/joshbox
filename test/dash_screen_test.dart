import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joshbox/core/app_state.dart';
import 'package:joshbox/core/app_theme.dart';
import 'package:joshbox/core/sound_service.dart';
import 'package:joshbox/core/update_service.dart';
import 'package:joshbox/games/dino_dash/logic/dash_engine.dart';
import 'package:joshbox/games/dino_dash/logic/dash_track.dart';
import 'package:joshbox/games/dino_dash/models/dash_types.dart';
import 'package:joshbox/games/dino_dash/rendering/dash_painter.dart';
import 'package:joshbox/games/dino_dash/ui/dash_game_screen.dart';
import 'package:joshbox/games/dino_dash/ui/dash_level_map.dart';
import 'package:joshbox/hub/hub_screen.dart';

DashEngine _engine(WidgetTester tester) => tester
    .widgetList<CustomPaint>(find.byType(CustomPaint))
    .map((c) => c.painter)
    .whereType<DashPainter>()
    .single
    .engine;

Future<void> _run(WidgetTester tester, double seconds) async {
  for (var t = 0.0; t < seconds; t += 0.05) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void _setSize(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('swipes and taps steer the dino, pause stops it', (tester) async {
    _setSize(tester, const Size(1280, 800));
    final state = AppState();
    await tester.pumpWidget(MaterialApp(
      home: DashGameScreen(appState: state, sound: SoundService(state), level: DashLevels.all.first),
    ));
    final engine = _engine(tester);
    const center = Offset(640, 500);

    await tester.dragFrom(center, const Offset(-60, 0));
    expect(engine.lane, 1, reason: 'no steering during the countdown');
    await _run(tester, 3);
    expect(engine.z, greaterThan(0));

    await tester.dragFrom(center, const Offset(-60, 5));
    expect(engine.lane, 0);
    await tester.dragFrom(center, const Offset(60, 5));
    expect(engine.lane, 1);
    await tester.tapAt(const Offset(1200, 500));
    expect(engine.lane, 2);

    // A long swipe still changes only one lane; the next swipe works again
    final finger = await tester.startGesture(const Offset(1000, 500));
    for (var i = 0; i < 20; i++) {
      await finger.moveBy(const Offset(-40, 3));
    }
    await finger.up();
    expect(engine.lane, 1);
    expect(engine.airborne, isFalse);
    await tester.dragFrom(center, const Offset(300, 0));
    expect(engine.lane, 2);
    await tester.tapAt(const Offset(80, 500));
    expect(engine.lane, 1);
    await tester.dragFrom(center, const Offset(0, -60));
    expect(engine.airborne, isTrue);
    await _run(tester, 0.9);
    expect(engine.airborne, isFalse);
    await tester.dragFrom(center, const Offset(0, 60));
    expect(engine.sliding, isTrue);

    await tester.tap(find.byIcon(Icons.pause_rounded));
    await tester.pump();
    final z = engine.z;
    await _run(tester, 0.3);
    expect(engine.z, z);
    await tester.tap(find.text('Weiter'));
    await _run(tester, 0.3);
    expect(engine.z, greaterThan(z));
    await tester.pumpWidget(const SizedBox());
  });

  for (final size in const [Size(1280, 800), Size(700, 320)]) {
    testWidgets('finish, fail and restart work at $size', (tester) async {
      _setSize(tester, size);
      final state = AppState();
      await tester.pumpWidget(MaterialApp(
        home: DashGameScreen(appState: state, sound: SoundService(state), level: DashLevels.all.first),
      ));
      await _run(tester, 3);
      _engine(tester)
        ..obstacles.clear()
        ..z = _engine(tester).finishZ - 2;
      await _run(tester, 3);
      expect(find.text('Geschafft!'), findsOneWidget);
      expect(state.dashLevelProgress(1).stars, greaterThan(0));
      expect(state.dashHighestUnlocked, 2);

      await tester.tap(find.text('Nochmal'));
      await _run(tester, 3);
      final engine = _engine(tester);
      expect(engine.hearts, 3);
      engine.hearts = 1;
      for (var i = 0; i < 400 && !engine.over; i++) {
        engine.powerUps.clear();
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(engine.lost, isTrue);
      await _run(tester, 2);
      expect(find.text('Autsch!'), findsOneWidget);
      await tester.tap(find.text('Nochmal!'));
      await tester.pump();
      expect(_engine(tester).hearts, 3);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('level map fits at $size and opens a level', (tester) async {
      _setSize(tester, size);
      final state = AppState()..recordDashResult(1, 2, 10);
      await tester.pumpWidget(MaterialApp(home: DashLevelMapScreen(appState: state, sound: SoundService(state))));
      expect(find.text('Dschungel'), findsOneWidget);
      await tester.tap(find.text('2'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(DashGameScreen), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('hub shows the new game', (tester) async {
    _setSize(tester, const Size(1280, 800));
    final state = AppState();
    await tester.pumpWidget(
      MaterialApp(home: HubScreen(appState: state, sound: SoundService(state), updater: UpdateService())),
    );
    expect(find.text('Dino Dash'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('leaving an endless run keeps the record', (tester) async {
    _setSize(tester, const Size(1280, 800));
    final state = AppState();
    await tester.pumpWidget(MaterialApp(
      home: DashGameScreen(
        appState: state,
        sound: SoundService(state),
        level: DashLevels.endless(DashWorld.winter),
      ),
    ));
    await _run(tester, 5);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    expect(state.dashEndlessHighScore, greaterThan(10));
  });

  test('dinos can be bought with stars', () {
    final state = AppState()..recordDashResult(1, 3, 1);
    expect(state.buyOrSelectDashSkin(DashSkinId.trixi), isFalse);
    state.recordDashResult(2, 3, 1);
    expect(state.buyOrSelectDashSkin(DashSkinId.trixi), isTrue);
    expect(state.selectedDashSkin, DashSkinId.trixi);
    expect(state.availableStars, 0);
  });
}
