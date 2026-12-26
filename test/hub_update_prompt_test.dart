import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joshbox/core/app_state.dart';
import 'package:joshbox/core/sound_service.dart';
import 'package:joshbox/core/update_service.dart';
import 'package:joshbox/games/neon_breaker/models/breaker_levels.dart';
import 'package:joshbox/games/neon_breaker/ui/breaker_game_screen.dart';
import 'package:joshbox/hub/hub_screen.dart';

void main() {
  testWidgets('restart prompt waits until the player is back in the hub', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final state = AppState();
    final sound = SoundService(state);
    final updater = UpdateService();
    await tester.pumpWidget(MaterialApp(home: HubScreen(appState: state, sound: sound, updater: updater)));

    final nav = tester.state<NavigatorState>(find.byType(Navigator));
    nav.push(MaterialPageRoute<void>(
      builder: (_) => BreakerGameScreen(appState: state, sound: sound, level: BreakerLevels.all.first),
    ));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    updater.patchReadyToRestart = true;
    await updater.checkAndApplyAllUpdates();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Update bereit!'), findsNothing);

    nav.pop();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Update bereit!'), findsOneWidget);

    await tester.tap(find.text('Später'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Update bereit!'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });
}
