import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joshbox/core/app_state.dart';
import 'package:joshbox/core/sound_service.dart';
import 'package:joshbox/games/zottel_island/logic/zot_battle.dart';
import 'package:joshbox/games/zottel_island/logic/zot_voice.dart';
import 'package:joshbox/games/zottel_island/models/zot_area.dart';
import 'package:joshbox/games/zottel_island/models/zot_book.dart';
import 'package:joshbox/games/zottel_island/models/zot_save.dart';
import 'package:joshbox/games/zottel_island/models/zot_secrets.dart';
import 'package:joshbox/games/zottel_island/models/zot_species.dart';
import 'package:joshbox/games/zottel_island/rendering/zot_battle_art.dart';
import 'package:joshbox/games/zottel_island/ui/zot_battle_screen.dart';
import 'package:joshbox/games/zottel_island/ui/zot_book_screen.dart';
import 'package:joshbox/games/zottel_island/ui/zot_care_screen.dart';
import 'package:joshbox/games/zottel_island/ui/zot_help_screen.dart';
import 'package:joshbox/games/zottel_island/ui/zot_item_card.dart';
import 'package:joshbox/games/zottel_island/ui/zot_map_screen.dart';
import 'package:joshbox/games/zottel_island/ui/zot_puzzle_screen.dart';
import 'package:joshbox/games/zottel_island/ui/zot_team_screen.dart';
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

    testWidgets('book and help at $size', (tester) async {
      final state = await _open(tester, size), save = state.zottel;
      save
        ..welcome(ZotKind.erbsi, 1)
        ..discover('trick:heal');
      expect(ZotBookScreen.calls(save), isTrue);
      await tester.tap(find.byKey(const ValueKey('book_button')));
      await _run(tester, 0.6);
      final book = tester.state<ZotBookScreenState>(find.byType(ZotBookScreen));
      // A present waits: three friends
      expect(book.chapter, BookChapter.tasks);
      final berries = save.berries;
      await tester.tapAt(book.row(0, size).center);
      await _run(tester, 0.3);
      expect(save.berries, greaterThan(berries));
      for (final k in BookChapter.values) {
        await tester.tapAt(tester.getCenter(find.byKey(ValueKey(k))));
        await _run(tester, 0.7);
        expect(book.chapter, k);
        final family = k == BookChapter.zottel;
        for (var i = 0; i < book.places; i++) {
          final r = book.cell(i, size);
          expect(r.width, greaterThan(40));
          await tester.tapAt(r.center);
          await _run(tester, 0.1);
          expect(family ? book.chosen ~/ 4 : book.chosen, i);
          for (var j = 0; j < 4 && family; j++) {
            await tester.tapAt(book.step(j, size).center);
            await _run(tester, 0.05);
            expect(book.chosen, i * 4 + j);
          }
        }
        expect(tester.takeException(), isNull);
      }
      expect(save.fresh, isEmpty);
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

  for (final size in _sizes) {
    testWidgets('apples, charms and map at $size', (tester) async {
      final state = await _open(tester, size), save = state.zottel;
      expect(find.byKey(const ValueKey('map')), findsNothing);
      save
        ..apples = 2
        ..charms.add(ZotCharm.claw)
        ..bossWins[ZotBoss.stump] = 1;
      save.mons[ZotKind.pfuetzel]!.health = 0.2;
      await tester.tap(find.byKey(const ValueKey('apple')));
      await _run(tester, 0.3);
      expect(save.apples, 1);
      expect(save.mons[ZotKind.pfuetzel]!.health, closeTo(0.8, 0.001));
      await tester.tap(find.byKey(const ValueKey('face_1')));
      await _run(tester, 0.8);
      await tester.tap(find.byKey(const ValueKey('apple')));
      await tester.tap(find.byKey(const ValueKey(ZotCharm.claw)));
      await _run(tester, 0.5);
      expect(find.byType(ZotItemCard), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('item_wear')));
      await _run(tester, 0.4);
      expect(find.byType(ZotItemCard), findsNothing);
      await tester.tap(find.byKey(const ValueKey(ZotCharm.feather))); // not found yet
      await _run(tester, 0.3);
      expect((save.apples, save.mons[ZotKind.pfuetzel]!.health, save.mons[ZotKind.pfuetzel]!.charm), (0, 1, ZotCharm.claw));
      // Every charm can be reached by turning the pages
      final seen = <ZotCharm>{};
      for (var i = 0; i < 3; i++) {
        seen.addAll([for (final k in ZotCharm.values) if (find.byKey(ValueKey(k)).evaluate().isNotEmpty) k]);
        await tester.tap(find.byKey(const ValueKey('more_charms')));
        await _run(tester, 0.2);
      }
      expect(seen, ZotCharm.values.toSet());
      await tester.tap(find.byKey(const ValueKey('back')));
      await _run(tester, 0.6);

      for (final (i, allowed) in const [(2, false), (1, true)]) {
        await tester.tap(find.byKey(const ValueKey('map')));
        await _run(tester, 0.6);
        await tester.tapAt(tester.state<ZotMapScreenState>(find.byType(ZotMapScreen)).spot(i, size).center);
        await _run(tester, 0.7);
        if (!allowed) {
          expect(find.byType(ZotMapScreen), findsOneWidget);
          await tester.tap(find.byKey(const ValueKey('back')));
          await _run(tester, 0.6);
        }
      }
      expect(_world(tester).world.area, ZotArea.beach);
      expect((ZotSave()..load(save.toJson())).area, 1);
      // On foot back to the meadow
      _world(tester).world
        ..wilds.clear()
        ..hero = const Point(1.6, 8.4)
        ..tap(0.4, 8.4);
      await _run(tester, 1.5);
      expect(_world(tester).world.area, ZotArea.meadow);
      expect(_world(tester).world.hero.x, greaterThan(38));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('trick, apple and thumbs in a fight at $size', (tester) async {
      _size(tester, size);
      final state = AppState()..zottel.welcome(ZotKind.pfuetzel, 9)..zottel.welcome(ZotKind.moosel, 9);
      state.zottel
        ..apples = 1
        ..lead!.health = 0.2;
      final battle = ZotBattle(team: state.zottel.teamMons, wild: ZotKind.fackli, wildLevel: 3, apples: 1, rng: Random(1));
      await tester.pumpWidget(MaterialApp(home: ZotBattleScreen(appState: state, sound: SoundService(state), battle: battle)));
      await _run(tester, 1.4);
      final s = tester.state<ZotBattleScreenState>(find.byType(ZotBattleScreen));
      expect((s.rates[BattleButton.element], s.rates[BattleButton.apple], s.rates[BattleButton.teamA]), (ZotRating.great, ZotRating.great, ZotRating.bad));
      final places = battleButtons(size).values.toList();
      for (final (i, r) in places.indexed) {
        expect(Offset.zero & size, predicate<Rect>((all) => all.contains(r.topLeft) && all.contains(r.bottomRight)));
        expect(places.skip(i + 1).any(r.overlaps), isFalse);
      }
      await tester.tap(_button(BattleButton.apple));
      await _run(tester, 4);
      expect(battle.apples, 0);
      expect(s.rates, isNot(contains(BattleButton.apple)));
      final before = battle.energy;
      await tester.tap(_button(BattleButton.trick));
      await _run(tester, 4);
      expect((battle.energy, battle.tricks), (before - 1, 1));
      expect(state.zottel.known, containsAll(['trick:heal', 'rule:thumb']));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('flower, trees and chests on the map', (tester) async {
    final state = await _open(tester, _sizes.first), save = state.zottel, w = _world(tester).world;
    w.wilds.clear();
    save.lead!.health = 0.3;
    w
      ..hero = Point(w.area.flower.x - 2, w.area.flower.y)
      ..tap(w.area.flower.x, w.area.flower.y);
    await _run(tester, 1.5);
    expect(save.anyTired, isFalse);
    expect(w.flowerIn, greaterThan(50));
    final (x, y, charm) = w.area.chests.first;
    w
      ..hero = Point(x + 2, y + 0.2)
      ..tap(x, y);
    await _run(tester, 1.5);
    expect(save.charms, {charm});
    expect(save.lead!.charm, charm);
    await _run(tester, 1);
    await tester.tap(find.byKey(const ValueKey('item_ok')));
    await _run(tester, 0.5);
    expect(find.byType(ZotItemCard), findsNothing);
    final tree = w.area.trees.first, apples = save.apples;
    w
      ..hero = Point(tree.x + 2, tree.y + 0.8)
      ..tap(tree.x + 0.4, tree.y + 0.6);
    await _run(tester, 1.5);
    expect(save.apples, greaterThan(apples));
    await tester.pumpWidget(const SizedBox());
  });

  for (final size in _sizes) {
    testWidgets('team overview at $size', (tester) async {
      final state = await _open(tester, size), save = state.zottel;
      save
        ..welcome(ZotKind.erbsi, 5)
        ..welcome(ZotKind.moosel, 24);
      save.mons[ZotKind.moosel]!.charm = ZotCharm.claw;
      await tester.tap(find.byKey(const ValueKey('team')));
      await _run(tester, 0.6);
      final page = tester.state<ZotTeamScreenState>(find.byType(ZotTeamScreen)), all = Offset.zero & size;
      final places = [for (final k in ZotKind.smallOnes) page.cell(k, size), for (var i = 0; i < 3; i++) page.slot(i, size), for (var i = 0; i < 6; i++) page.tab(i, size), tester.getRect(find.byKey(const ValueKey('to_care')))];
      for (final (i, r) in places.indexed) {
        expect(all.contains(r.topLeft) && all.contains(r.bottomRight - const Offset(0.1, 0.1)), isTrue);
        expect(r.shortestSide, greaterThan(34));
        expect(places.skip(i + 1).any(r.overlaps), isFalse, reason: '$i');
      }
      for (final k in ZotKind.smallOnes) {
        await tester.tapAt(page.cell(k, size).center);
        await _run(tester, 0.1);
        expect(page.selected, k);
      }
      for (var i = 5; i >= 0; i--) {
        await tester.tapAt(page.tab(i, size).center);
        await _run(tester, 0.1);
        expect(page.filter, i == 0 ? null : ZotElement.values[i - 1]);
      }
      // Moosel takes the place of the second one
      await tester.tapAt(page.cell(ZotKind.moosel, size).center);
      await _run(tester, 1.6);
      await tester.tapAt(page.slot(1, size).center);
      await _run(tester, 0.3);
      expect(save.team, [ZotKind.loewi, ZotKind.moosel, ZotKind.erbsi]);
      await tester.tap(find.byKey(const ValueKey('to_care')));
      await _run(tester, 0.6);
      expect(tester.state<ZotCareScreenState>(find.byType(ZotCareScreen)).mon.kind, ZotKind.moosel);
      await tester.tap(find.byKey(const ValueKey('back')));
      await _run(tester, 0.6);
      expect(find.byType(ZotTeamScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });

    for (final puzzle in ZotPuzzle.values) {
      testWidgets('${puzzle.label} at $size', (tester) async {
        _size(tester, size);
        for (var level = 1; level <= 3; level++) {
          final state = AppState();
          bool? result;
          await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: Builder(builder: (context) => GestureDetector(onTap: () async {
            result = await Navigator.of(context).push(MaterialPageRoute<bool>(builder: (_) => ZotPuzzleScreen(appState: state, sound: SoundService(state), puzzle: puzzle, level: level, rng: Random(level))));
          }, child: const ColoredBox(color: Colors.white, child: SizedBox.expand())))));
          await tester.tapAt(size.center(Offset.zero));
          await _run(tester, 0.5);
          final p = tester.state<ZotPuzzleScreenState>(find.byType(ZotPuzzleScreen)), all = Offset.zero & size, back = tester.getRect(find.byKey(const ValueKey('back')));
          for (var i = 0; i < p.spots; i++) {
            final r = p.spot(i, size);
            expect(all.contains(r.topLeft) && all.contains(r.bottomRight), isTrue);
            expect(r.shortestSide, greaterThan(44));
            expect(r.overlaps(back), isFalse);
          }
          Future<void> tap(int i) async {
            for (var n = 0; n < 200 && p.busy && p.solvedAt < 0; n++) {
              await _run(tester, 0.1);
            }
            await tester.tapAt(p.spot(i, size).center);
            await _run(tester, 0.1);
          }

          switch (puzzle) {
            case ZotPuzzle.memory:
              // First a wrong pair: both close again
              final other = [for (var i = 1; i < p.spots; i++) i].firstWhere((i) => p.memory.cards[i] != p.memory.cards[0]);
              await tap(0);
              await tap(other);
              await _run(tester, 1.6);
              expect(p.memory.open, isEmpty);
              expect(p.memory.done, isEmpty);
              for (final k in p.memory.cards.toSet()) {
                for (var i = 0; i < p.spots; i++) {
                  if (p.memory.cards[i] == k) await tap(i);
                }
              }
            case ZotPuzzle.shadow:
              await tap(p.shadow.options.indexWhere((k) => k != p.shadow.answer));
              expect(p.shadow.round, 0);
              for (var n = 0; n < p.shadow.rounds; n++) {
                await _run(tester, 1.7);
                await tap(p.shadow.options.indexOf(p.shadow.answer));
              }
            case ZotPuzzle.melody:
              await tap((p.melody.notes.first + 1) % 4);
              expect(p.melody.at, 0);
              while (!p.solved) {
                await tap(p.melody.notes[p.melody.at]);
              }
            case ZotPuzzle.odd || ZotPuzzle.count || ZotPuzzle.row:
              final game = p.round!;
              await tap((game.answer + 1) % game.choices);
              expect(game.round, 0);
              for (var n = 0; n < game.rounds; n++) {
                await _run(tester, 1.7);
                await tap(game.answer);
              }
            case ZotPuzzle.swap:
              for (var i = 0; i < p.spots; i++) {
                if (p.swap.pieces[i] == i) continue;
                await tap(p.swap.pieces.indexOf(i));
                await tap(i);
              }
            case ZotPuzzle.pipes:
              for (final i in p.pipes.way) {
                for (var n = 0; n < 4 && p.pipes.isWrong(i); n++) {
                  await tap(i);
                }
              }
          }
          expect(p.solved, isTrue);
          await _run(tester, 4.6);
          expect(result, isTrue);
          expect(tester.takeException(), isNull);
        }
        await tester.pumpWidget(const SizedBox());
      });
    }
  }

  testWidgets('digging, gates, a cave and back again', (tester) async {
    final state = await _open(tester, _sizes.first), save = state.zottel;
    var w = _world(tester).world..wilds.clear();
    ZotSecret at(String id) => w.secrets.firstWhere((o) => o.id == id);
    Future<void> visit(ZotSecret o, [double seconds = 2]) async {
      w
        ..wilds.clear()
        ..hero = Point(o.x + 1.4, o.y + 0.8)
        ..tap(o.x, o.solid ? o.y - 0.5 : o.y);
      await _run(tester, seconds);
    }

    await visit(at('m_dig1'));
    expect(save.treasures, {ZotTreasure.boots});
    expect(find.byType(ZotItemCard), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('item_ok')));
    await _run(tester, 0.6);
    expect(w.pace, greaterThan(1));
    // Nobody with fire yet
    await visit(at('m_cave'), 1);
    expect(save.found, isNot(contains('m_cave')));
    save.welcome(ZotKind.fackli, 2);
    await visit(at('m_cave'), 1);
    expect(save.found, contains('m_cave'));
    await _run(tester, 2.5);
    w = _world(tester).world;
    expect(w.area, ZotArea.glowCave);
    expect(save.known, contains('area:cave0'));
    // The app starts again in front of the cave
    expect((ZotSave()..load(save.toJson())).area, 0);
    w
      ..wilds.clear()
      ..hero = const Point(1.5, 7)
      ..tap(0.3, 7);
    await _run(tester, 1.5);
    w = _world(tester).world;
    expect(w.area, ZotArea.meadow);
    expect(w.hero.distanceTo(Point(at('m_cave').x, at('m_cave').y)), lessThan(1.5));
    // The stone with the puzzle
    await visit(at('m_puzzle1'));
    expect(find.byType(ZotPuzzleScreen), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('back')));
    await _run(tester, 0.6);
    expect(save.found, isNot(contains('m_puzzle1')));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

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
    expect(save.winsOver(ZotBoss.stump), 1);
    await _run(tester, 1.2);
    await tester.tap(find.byKey(const ValueKey('go_on')));
    await _run(tester, 0.8);
    expect(w.bossWins, 1);
    expect((ZotSave()..load(save.toJson())).winsOver(ZotBoss.stump), 1);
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
    expect(save.winsOver(ZotBoss.stump), 0);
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
