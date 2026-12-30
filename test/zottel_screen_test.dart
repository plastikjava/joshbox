import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joshbox/core/app_state.dart';
import 'package:joshbox/core/sound_service.dart';
import 'package:joshbox/games/zottel_island/logic/zot_battle.dart';
import 'package:joshbox/games/zottel_island/logic/zot_voice.dart';
import 'package:joshbox/games/zottel_island/models/zot_save.dart';
import 'package:joshbox/games/zottel_island/models/zot_species.dart';
import 'package:joshbox/games/zottel_island/rendering/zot_battle_art.dart';
import 'package:joshbox/games/zottel_island/ui/zot_album_screen.dart';
import 'package:joshbox/games/zottel_island/ui/zot_battle_screen.dart';
import 'package:joshbox/games/zottel_island/ui/zot_care_screen.dart';
import 'package:joshbox/games/zottel_island/ui/zot_help_screen.dart';
import 'package:joshbox/games/zottel_island/ui/zot_world_screen.dart';

const _sizes = [Size(1280, 800), Size(880, 400), Size(700, 320)];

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

Future<AppState> _open(WidgetTester tester, Size size, {bool started = true}) async {
  _size(tester, size);
  final state = AppState();
  if (started) {
    state.zottel
      ..welcome(ZotKind.loewi, 3)
      ..welcome(ZotKind.pfuetzel, 2)
      ..berries = 6;
  }
  await tester.pumpWidget(MaterialApp(home: ZotWorldScreen(appState: state, sound: SoundService(state))));
  await _run(tester, 0.3);
  return state;
}

ZotWorldScreenState _world(WidgetTester tester) => tester.state(find.byType(ZotWorldScreen, skipOffstage: false));

Future<void> _tapWorld(WidgetTester tester, double x, double y) async {
  final size = tester.getSize(find.byKey(const ValueKey('island'))), v = _world(tester).view(size);
  await tester.tapAt((Offset(x, y) - v.topLeft) * (size.height / ZotWorldScreenState.viewHeight));
}

Finder _button(BattleButton b) => find.byKey(ValueKey(b));

/// Fights with real touches until the reward shows.
Future<void> _fight(WidgetTester tester, {bool catchIt = true}) async {
  final s = tester.state<ZotBattleScreenState>(find.byType(ZotBattleScreen));
  for (var i = 0; i < 400 && s.reward == null; i++) {
    await _run(tester, 0.2);
    if (s.busy) continue;
    final b = s.battle;
    if (b.phase == BattlePhase.swap) {
      final others = [for (final m in b.team) if (!identical(m, b.mine)) m];
      await tester.tap(_button(others.first.tired ? BattleButton.teamB : BattleButton.teamA));
    } else {
      await tester.tap(_button(catchIt && b.dizzy ? BattleButton.bubble : (b.energy > 0 ? BattleButton.element : BattleButton.paw)));
    }
  }
  expect(s.reward, isNotNull);
}

void main() {
  for (final size in _sizes) {
    testWidgets('first friend, walk, catch and back at $size', (tester) async {
      final state = await _open(tester, size, started: false);
      expect(find.byKey(const ValueKey('care')), findsNothing);
      await tester.tapAt(Offset(size.width / 2, size.height * 0.6)); // the one in the middle
      await _run(tester, 1.8);
      expect(state.zottel.lead!.kind, ZotKind.pfuetzel);

      final world = _world(tester).world, wild = world.wilds.first;
      world.wilds.removeWhere((w) => w != wild);
      await _tapWorld(tester, 8.5, 7.6);
      await _run(tester, 0.4);
      expect(world.walking, isTrue);
      // One is placed on the way
      await _run(tester, 2);
      wild
        ..pos = Point(world.hero.x + 2, world.hero.y)
        ..goal = Point(world.hero.x + 2, world.hero.y);
      await tester.pump(const Duration(milliseconds: 16));
      await _tapWorld(tester, wild.pos.x, wild.pos.y - 0.5);
      await _run(tester, 2.5);
      expect(find.byType(ZotBattleScreen), findsOneWidget);
      await _fight(tester);
      final s = tester.state<ZotBattleScreenState>(find.byType(ZotBattleScreen));
      expect(s.battle.phase, isIn([BattlePhase.caught, BattlePhase.won, BattlePhase.lost]));
      await _run(tester, 1.2);
      await tester.tap(find.byKey(const ValueKey('go_on')));
      await _run(tester, 0.8);
      expect(find.byType(ZotBattleScreen), findsNothing);
      if (s.battle.phase == BattlePhase.caught) expect(state.zottel.mons, hasLength(2));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('feeding, team and growing up at $size', (tester) async {
      final state = await _open(tester, size), save = state.zottel;
      save
        ..welcome(ZotKind.erbsi, 9)
        ..welcome(ZotKind.moosel, 4)
        ..berries = 30;
      await tester.tap(find.byKey(const ValueKey('care')));
      await _run(tester, 0.8);
      final care = tester.state<ZotCareScreenState>(find.byType(ZotCareScreen));
      expect(care.mon.kind, ZotKind.loewi);
      await tester.tap(find.byKey(const ValueKey('berries')));
      await _run(tester, 0.6);
      expect(save.berries, 29);
      // Berry by drag
      await tester.dragFrom(tester.getCenter(find.byKey(const ValueKey('berries'))), tester.getCenter(find.byKey(const ValueKey('figure'))) - tester.getCenter(find.byKey(const ValueKey('berries'))));
      await _run(tester, 0.6);
      expect(save.berries, 28);
      // Choose the one at home, then a place in the team
      await tester.tap(find.byKey(const ValueKey('home_moosel')));
      await _run(tester, 0.2);
      await tester.tap(find.byKey(const ValueKey('team_1')));
      await _run(tester, 0.2);
      expect(save.team, [ZotKind.loewi, ZotKind.moosel, ZotKind.erbsi]);
      await tester.tap(find.byKey(const ValueKey('team_2')));
      await _run(tester, 0.2);
      expect(care.mon.kind, ZotKind.erbsi);
      while (!care.mon.canGrow) {
        await tester.tap(find.byKey(const ValueKey('berries')));
        await _run(tester, 0.1);
      }
      final finger = await tester.startGesture(tester.getCenter(find.byKey(const ValueKey('figure'))));
      await _run(tester, 0.4);
      expect(care.hatch, inExclusiveRange(0, 1));
      expect(care.mon.kind, ZotKind.erbsi);
      await _run(tester, 1.5);
      await finger.up();
      expect(care.mon.kind, ZotKind.erbsenbande);
      await tester.tap(find.byKey(const ValueKey('back')));
      await _run(tester, 0.6);
      expect(find.byType(ZotCareScreen), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('album and help at $size', (tester) async {
      await _open(tester, size);
      await tester.tap(find.byKey(const ValueKey('album')));
      await _run(tester, 0.6);
      expect(find.byType(ZotAlbumScreen), findsOneWidget);
      for (var i = 0; i < 14; i++) {
        await tester.tapAt(Offset(size.width * (0.2 + (i ~/ 2) * 0.12), size.height * (i.isEven ? 0.3 : 0.7)));
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.tap(find.byKey(const ValueKey('back')));
      await _run(tester, 0.6);
      await tester.tap(find.byKey(const ValueKey('help')));
      await _run(tester, 8);
      expect(find.byType(ZotHelpScreen), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('back')));
      await _run(tester, 0.6);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('beating the stump opens the way and stays saved', (tester) async {
    final state = await _open(tester, _sizes.first), save = state.zottel;
    for (final m in save.mons.values) {
      m.level = 25;
    }
    final w = _world(tester).world..hero = const Point(36, 8.3);
    w.wilds.clear();
    await _run(tester, 2);
    await _tapWorld(tester, w.area.boss.x, w.area.boss.y - 1);
    await _run(tester, 2.5);
    await _fight(tester);
    expect(save.stumpWins, 1);
    await _run(tester, 1.2);
    await tester.tap(find.byKey(const ValueKey('go_on')));
    await _run(tester, 0.8);
    expect(w.bossWins, 1);
    expect((ZotSave()..load(save.toJson())).stumpWins, 1);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('losing costs nothing and ends at the campfire', (tester) async {
    final state = await _open(tester, _sizes.first), save = state.zottel;
    final w = _world(tester).world..hero = const Point(36, 8.3);
    w.wilds.clear();
    await _run(tester, 2);
    await _tapWorld(tester, w.area.boss.x, w.area.boss.y - 1);
    await _run(tester, 2.5);
    await _fight(tester);
    expect(save.stumpWins, 0);
    await _run(tester, 1.2);
    await tester.tap(find.byKey(const ValueKey('go_on')));
    await _run(tester, 0.8);
    expect(w.hero, w.campPlace);
    expect(save.anyTired, isFalse);
    expect(save.berries, 6);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('running away works', (tester) async {
    final state = AppState()..zottel.welcome(ZotKind.loewi, 3);
    _size(tester, _sizes.first);
    final sound = SoundService(state);
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (context) => TextButton(
      onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ZotBattleScreen(appState: state, sound: sound, battle: ZotBattle(team: state.zottel.teamMons, wild: ZotKind.erbsi, wildLevel: 1)))),
      child: const Text('x'),
    ))));
    await tester.tap(find.text('x'));
    await _run(tester, 1.5);
    await tester.tap(_button(BattleButton.away));
    await _run(tester, 0.6);
    expect(find.byType(ZotBattleScreen), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  test('every figure has its own voice', () {
    final all = [for (final k in ZotKind.values) zotVoice(k)];
    for (final v in all) {
      expect(String.fromCharCodes(v.take(4)), 'RIFF');
      expect(v.length, inInclusiveRange(8000, 60000));
    }
    expect({for (final v in all) Object.hashAll(v)}, hasLength(all.length));
  });
}
