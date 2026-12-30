// Pictures of the real screens: flutter test tool/zottel/screens_test.dart
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joshbox/core/app_state.dart';
import 'package:joshbox/core/sound_service.dart';
import 'package:joshbox/games/zottel_island/logic/zot_battle.dart';
import 'package:joshbox/games/zottel_island/models/zot_area.dart';
import 'package:joshbox/games/zottel_island/models/zot_book.dart';
import 'package:joshbox/games/zottel_island/models/zot_species.dart';
import 'package:joshbox/games/zottel_island/rendering/zot_battle_art.dart';
import 'package:joshbox/games/zottel_island/ui/zot_battle_screen.dart';
import 'package:joshbox/games/zottel_island/ui/zot_care_screen.dart';
import 'package:joshbox/games/zottel_island/ui/zot_book_screen.dart';
import 'package:joshbox/games/zottel_island/ui/zot_help_screen.dart';
import 'package:joshbox/games/zottel_island/models/zot_secrets.dart';
import 'package:joshbox/games/zottel_island/ui/zot_item_card.dart';
import 'package:joshbox/games/zottel_island/ui/zot_map_screen.dart';
import 'package:joshbox/games/zottel_island/ui/zot_puzzle_screen.dart';
import 'package:joshbox/games/zottel_island/ui/zot_team_screen.dart';
import 'package:joshbox/games/zottel_island/ui/zot_world_screen.dart';

final _out = Platform.environment['ZOT_OUT'] ?? 'build/zottel';
final _key = GlobalKey();

Future<void> _run(WidgetTester t, double seconds) async {
  for (var s = 0.0; s < seconds; s += 0.05) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _shot(WidgetTester t, String name) => t.runAsync(() async {
      final image = await (_key.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage();
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      File('$_out/$name.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(bytes!.buffer.asUint8List());
    });

AppState _state() {
  final s = AppState();
  s.zottel
    ..welcome(ZotKind.loewi, 8)
    ..welcome(ZotKind.pfuetzel, 7)
    ..welcome(ZotKind.pusteloew, 1)
    ..welcome(ZotKind.moosel, 10)
    ..welcome(ZotKind.fackli, 5)
    ..berries = 14
    ..hints.addAll(['walk', 'paw', 'bubble', 'feed', 'grow']);
  s.zottel.mons[ZotKind.pfuetzel]!.health = 0.4;
  return s;
}

Future<void> _put(WidgetTester t, Size size, Widget w) async {
  t.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(RepaintBoundary(key: _key, child: MaterialApp(debugShowCheckedModeBanner: false, home: w)));
}

void main() {
  setUpAll(() async {
    final font = File('C:/Users/plast/flutter/bin/cache/artifacts/material_fonts/Roboto-Black.ttf');
    await (FontLoader('Roboto')..addFont(Future.value(ByteData.sublistView(font.readAsBytesSync())))).load();
  });
  for (final (tag, size) in const [('tablet', Size(1280, 800)), ('handy', Size(880, 400))]) {
    testWidgets('$tag world', (t) async {
      final empty = AppState();
      await _put(t, size, ZotWorldScreen(key: UniqueKey(), appState: empty, sound: SoundService(empty)));
      await _run(t, 1.5);
      await _shot(t, '${tag}_1_start');
      final s = _state();
      await _put(t, size, ZotWorldScreen(key: UniqueKey(), appState: s, sound: SoundService(s)));
      await _run(t, 1);
      await _shot(t, '${tag}_2_welt');
      final w = t.state<ZotWorldScreenState>(find.byType(ZotWorldScreen)).world;
      for (final (i, x) in const [14.0, 24.0, 36.5].indexed) {
        w
          ..stop()
          ..hero = Point(x, 8.2)
          ..buddy = Point(x - 1, 8.3)
          ..afterFight();
        await _run(t, 2.6);
        await _shot(t, '${tag}_3_welt$i');
      }
      await t.pumpWidget(const SizedBox());
    });
    testWidgets('$tag battle', (t) async {
      final s = _state(), sound = SoundService(s);
      final b = ZotBattle(team: s.zottel.teamMons, wild: ZotKind.erbsi, wildLevel: 9, rng: Random(4));
      await _put(t, size, ZotBattleScreen(key: UniqueKey(), appState: s, sound: sound, battle: b));
      await _run(t, 1.4);
      await _shot(t, '${tag}_4_kampf');
      await t.tap(find.byKey(const ValueKey(BattleButton.element)));
      await _run(t, 0.55);
      await _shot(t, '${tag}_4_schuss');
      await _run(t, 0.35);
      await _shot(t, '${tag}_4_treffer');
      await _run(t, 3);
      b.dizzy = true;
      b.wildHp = 3;
      b.fails = 1;
      await t.tap(find.byKey(const ValueKey(BattleButton.bubble)));
      await _run(t, 0.9);
      await _shot(t, '${tag}_4_blase');
      await _run(t, 4);
      await _shot(t, '${tag}_5_gefangen');
      final boss = ZotBattle(team: s.zottel.teamMons, wild: ZotKind.moosbart, wildLevel: 10, boss: ZotBoss.stump)..yawning = true;
      await _put(t, size, ZotBattleScreen(key: UniqueKey(), appState: s, sound: sound, battle: boss));
      await _run(t, 1.4);
      await _shot(t, '${tag}_6_boss');
      boss.yawning = false;
      boss.wildHp = 1;
      await t.tap(find.byKey(const ValueKey(BattleButton.element)));
      await _run(t, 4.4);
      await _shot(t, '${tag}_6_sieg');
      final lost = ZotBattle(team: s.zottel.teamMons, wild: ZotKind.moosbart, wildLevel: 30, boss: ZotBoss.stump);
      for (final m in s.zottel.teamMons) {
        m.health = 0.01;
      }
      await _put(t, size, ZotBattleScreen(key: UniqueKey(), appState: s, sound: sound, battle: lost));
      await _run(t, 1);
      for (final m in s.zottel.teamMons.skip(1)) {
        m.health = 0;
      }
      for (var i = 0; i < 3 && lost.phase == BattlePhase.choose; i++) {
        await t.tap(find.byKey(const ValueKey(BattleButton.paw)));
        await _run(t, 4);
      }
      await _run(t, 2);
      await _shot(t, '${tag}_7_verloren');
      await t.pumpWidget(const SizedBox());
    });
    testWidgets('$tag rest', (t) async {
      final s = _state(), sound = SoundService(s);
      s.zottel
        ..bossWins[ZotBoss.stump] = 1
        ..apples = 3
        ..charms.addAll([ZotCharm.heart, ZotCharm.claw])
        ..known.addAll([for (final t in ['rule:thumb', 'rule:wheel', 'trick:boost', 'trick:heal', 'thing:apple', 'thing:berry', 'charm:heart', 'area:meadow', 'boss:stump', 'seen:erbsi']) t]);
      s.zottel.wear(ZotCharm.claw, s.zottel.mons[ZotKind.loewi]!);
      await _put(t, size, ZotCareScreen(key: UniqueKey(), appState: s, sound: sound, start: ZotKind.loewi));
      await _run(t, 1);
      await _shot(t, '${tag}_8_fuettern');
      await _put(t, size, ZotCareScreen(key: UniqueKey(), appState: s, sound: sound, start: ZotKind.moosel));
      await _run(t, 7);
      await _shot(t, '${tag}_8_wachsen');
      await _put(t, size, ZotBookScreen(key: UniqueKey(), appState: s, sound: sound));
      for (final k in BookChapter.values) {
        await t.tapAt(t.getCenter(find.byKey(ValueKey(k))));
        await _run(t, 1);
        await _shot(t, '${tag}_9_buch_${k.name}');
      }
      s.zottel
        ..treasures.addAll([ZotTreasure.boots, ZotTreasure.lens])
        ..found.addAll(['m_dig1', 'm_cave'])
        ..known.addAll(['treasure:boots', 'treasure:lens', 'charm:feather', 'zot:erbsenkoenig', 'area:cave0', 'thing:puzzle', 'thing:gate', 'thing:dig', 'thing:glitter'])
        ..fresh.clear();
      await _put(t, size, ZotTeamScreen(key: UniqueKey(), appState: s, sound: sound));
      await _run(t, 1);
      await _shot(t, '${tag}_c_team');
      final page = t.state<ZotTeamScreenState>(find.byType(ZotTeamScreen));
      await t.tapAt(page.cell(ZotKind.radi, size).center);
      await _run(t, 0.5);
      await _shot(t, '${tag}_c_team_neu');
      await _put(t, size, ZotItemCard(key: UniqueKey(), appState: s, sound: sound, item: ZotTreasure.basket, found: true));
      await _run(t, 1);
      await _shot(t, '${tag}_c_schatz');
      await _put(t, size, ZotItemCard(key: UniqueKey(), appState: s, sound: sound, item: ZotCharm.feather, candidate: ZotKind.loewi));
      await _run(t, 1);
      await _shot(t, '${tag}_c_bringer');
      for (final p in ZotPuzzle.values) {
        await _put(t, size, ZotPuzzleScreen(key: UniqueKey(), appState: s, sound: sound, puzzle: p, level: 2, rng: Random(3)));
        await _run(t, 1.2);
        if (p == ZotPuzzle.memory) {
          await t.tapAt(t.state<ZotPuzzleScreenState>(find.byType(ZotPuzzleScreen)).spot(1, size).center);
          await _run(t, 0.6);
        }
        await _shot(t, '${tag}_d_${p.name}');
      }
      await _put(t, size, ZotBookScreen(key: UniqueKey(), appState: s, sound: sound));
      await t.tapAt(t.getCenter(find.byKey(const ValueKey(BookChapter.things))));
      await _run(t, 0.3);
      await t.tapAt(t.state<ZotBookScreenState>(find.byType(ZotBookScreen)).cell(17, size).center);
      await _run(t, 0.6);
      await _shot(t, '${tag}_c_buch_schatz');
      await _put(t, size, ZotWorldScreen(key: UniqueKey(), appState: s, sound: sound));
      await _run(t, 1);
      for (final a in ZotArea.caves) {
        s.zottel.area = a.index;
        t.state<ZotWorldScreenState>(find.byType(ZotWorldScreen)).enterCave(a.index);
        await _run(t, 1.5);
        await _shot(t, '${tag}_e_hoehle${a.index}');
      }
      s.zottel.area = 0;
      await _put(t, size, ZotWorldScreen(key: UniqueKey(), appState: s, sound: sound));
      await _run(t, 1);
      for (final o in ZotSecret.of(ZotArea.meadow)) {
        final w = t.state<ZotWorldScreenState>(find.byType(ZotWorldScreen)).world..wilds.clear();
        w
          ..stop()
          ..hero = Point(o.x + 1.6, o.y + 0.9)
          ..buddy = Point(o.x + 2.6, o.y + 0.9);
        await _run(t, 2.2);
        await _shot(t, '${tag}_f_${o.id}');
      }
      await _put(t, size, ZotMapScreen(key: UniqueKey(), appState: s, sound: sound));
      await _run(t, 1);
      await _shot(t, '${tag}_9_karte');
      s.zottel.bossWins.addAll({for (final b in ZotBoss.values) b: 1});
      s.zottel.bossWins.remove(ZotBoss.dragon);
      for (final k in ZotKind.smallOnes) {
        if (k.index > 40) s.zottel.welcome(k, 30);
      }
      for (final area in [1, 2, 3, 4, 5]) {
        s.zottel.area = area;
        await _put(t, size, ZotWorldScreen(key: UniqueKey(), appState: s, sound: sound));
        await _run(t, 1);
        final w = t.state<ZotWorldScreenState>(find.byType(ZotWorldScreen)).world;
        for (final (i, x) in const [4.0, 21.0, 38.0].indexed) {
          w
            ..stop()
            ..hero = Point(x, i == 1 ? 2.4 : 9.4)
            ..buddy = Point(x - 1, 9.5)
            ..afterFight();
          await _run(t, 2.6);
          await _shot(t, '${tag}_a${area}_$i');
        }
        final boss = ZotBoss.values[area];
        final b = ZotBattle(team: s.zottel.teamMons, wild: boss.body, wildLevel: boss.level(0), boss: boss, apples: 2, rng: Random(1))
          ..shell = true
          ..heat = area == 2 || area == 5 ? 3 : 0;
        for (final m in s.zottel.teamMons) {
          m.health = 0.6;
        }
        await _put(t, size, ZotBattleScreen(key: UniqueKey(), appState: s, sound: sound, battle: b, theme: ZotArea.all[area].theme));
        await _run(t, 1.4);
        await _shot(t, '${tag}_b${area}_boss');
        await t.tap(find.byKey(const ValueKey(BattleButton.trick)));
        await _run(t, 0.5);
        await _shot(t, '${tag}_b${area}_trick');
        await _run(t, 5);
        await _shot(t, '${tag}_b${area}_nachher');
      }
      await _put(t, size, ZotMapScreen(key: UniqueKey(), appState: s, sound: sound));
      await _run(t, 1);
      await _shot(t, '${tag}_9_karte_voll');
      s.zottel.known.addAll([for (final k in ZotKind.values) 'zot:${k.id}', for (final c in ZotCharm.values) 'charm:${c.name}', for (final x in ZotTreasure.values) 'treasure:${x.name}']);
      s.zottel.charms.addAll(ZotCharm.values);
      await _put(t, size, ZotTeamScreen(key: UniqueKey(), appState: s, sound: sound));
      await _run(t, 1);
      await _shot(t, '${tag}_c_team_voll');
      await _put(t, size, ZotCareScreen(key: UniqueKey(), appState: s, sound: sound, start: ZotKind.loewi));
      await _run(t, 1);
      await _shot(t, '${tag}_8_voll');
      await _put(t, size, ZotBookScreen(key: UniqueKey(), appState: s, sound: sound));
      for (final k in BookChapter.values) {
        await t.tapAt(t.getCenter(find.byKey(ValueKey(k))));
        await _run(t, 1);
        await _shot(t, '${tag}_9_voll_${k.name}');
      }
      await _put(t, size, ZotHelpScreen(key: UniqueKey(), appState: s, sound: sound));
      await _run(t, 1);
      await _shot(t, '${tag}_9_hilfe');
      await t.pumpWidget(const SizedBox());
    });
  }
}
