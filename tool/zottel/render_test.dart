// Writes sample pictures: flutter test tool/zottel/render_test.dart
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joshbox/games/zottel_island/models/zot_area.dart';
import 'package:joshbox/games/zottel_island/models/zot_species.dart';
import 'package:joshbox/games/zottel_island/rendering/zot_battle_art.dart';
import 'package:joshbox/games/zottel_island/rendering/zot_bosses.dart';
import 'package:joshbox/games/zottel_island/rendering/zot_bosses_more.dart';
import 'package:joshbox/games/zottel_island/rendering/zot_brush.dart';
import 'package:joshbox/games/zottel_island/rendering/zot_figures.dart';
import 'package:joshbox/games/zottel_island/rendering/zot_sprites.dart';
import 'package:joshbox/games/zottel_island/rendering/zot_symbols.dart';
import 'world_sample.dart';

final _out = Platform.environment['ZOT_OUT'] ?? 'build/zottel';

Future<void> save(String name, Size size, void Function(Canvas) draw, {double scale = 1}) async {
  final recorder = ui.PictureRecorder();
  draw(Canvas(recorder)..scale(scale));
  final image = await recorder.endRecording().toImage((size.width * scale).round(), (size.height * scale).round());
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  File('$_out/$name.png')
    ..createSync(recursive: true)
    ..writeAsBytesSync(bytes!.buffer.asUint8List());
}

const _paper = Color(0xFFDDF3D2);

void _sheet(Canvas c, Size size) => c.drawRect(Offset.zero & size, Paint()..color = _paper);

const _weak = BattleLook(
  mine: ZotKind.russel, wild: ZotKind.moosel, team: [(ZotKind.pfuetzel, 1), (ZotKind.fackli, 0.5)],
  mineHealth: 0.8, wildHealth: 0.22, energy: 2, superCharge: 0.6, catchEase: 0.9,
);
const _shot = BattleLook(
  mine: ZotKind.pusteloew, wild: ZotKind.pfuetzel, team: [(ZotKind.erbsenbande, 1), (ZotKind.rauchbaer, 0.7)],
  mineHealth: 0.45, wildHealth: 0.6, energy: 1, superCharge: 1, catchEase: 0.35, mineAttack: 0.5, shot: 0.6, wildMood: ZotMood.scared, mineLevel: 14, wildLevel: 12,
);

void main() {
  // The real font, otherwise tests show boxes instead of digits
  setUpAll(() async {
    final flutter = File(Platform.resolvedExecutable).parent.parent.parent.parent.parent.parent.path;
    final font = [
      File('$flutter/bin/cache/artifacts/material_fonts/Roboto-Black.ttf'),
      File('C:/Users/plast/flutter/bin/cache/artifacts/material_fonts/Roboto-Black.ttf'),
    ].firstWhere((f) => f.existsSync());
    await (FontLoader('Roboto')..addFont(Future.value(ByteData.sublistView(font.readAsBytesSync())))).load();
  });

  final pictures = <String, (Size, double, void Function(Canvas))>{
    'neu': (const Size(1800, 1720), 1, (c) {
      _sheet(c, const Size(1800, 1720));
      for (final k in ZotKind.values.skip(12).take(18)) {
        final i = k.index - 12, n = i ~/ 2;
        drawZot(c, k, Offset(180.0 + n % 5 * 360, (k.grown ? 800 : 370) + (n ~/ 5) * 860), k.grown ? 128 : 112);
      }
    }),
    'letzte': (const Size(2000, 1290), 1, (c) {
      _sheet(c, const Size(2000, 1290));
      for (final k in ZotKind.values.skip(30).take(15)) {
        final n = k.index - 30;
        drawZot(c, k, Offset(190.0 + n % 5 * 400, 395 + n ~/ 5 * 430), 125);
      }
      for (final (i, k) in ZotKind.values.skip(30).take(15).indexed) {
        drawZotFace(c, k, Offset(40.0 + i * 70, 30), 28);
      }
    }),
    'neu2': (const Size(2000, 1720), 1, (c) {
      _sheet(c, const Size(2000, 1720));
      for (final k in ZotKind.values.skip(45).take(20)) {
        final i = k.index - 45, n = i ~/ 2;
        drawZot(c, k, Offset(200.0 + n % 5 * 400, (k.grown ? 800 : 370) + (n ~/ 5) * 860), k.grown ? 128 : 112);
      }
    }),
    'letzte2': (const Size(2000, 900), 1, (c) {
      _sheet(c, const Size(2000, 900));
      for (final k in ZotKind.values.skip(65).take(10)) {
        final n = k.index - 65;
        drawZot(c, k, Offset(200.0 + n % 5 * 400, 420 + n ~/ 5 * 440), 130);
      }
    }),
    'sterne': (const Size(2000, 2150), 1, (c) {
      _sheet(c, const Size(2000, 2150));
      for (final k in ZotKind.values.skip(75)) {
        final n = k.index - 75;
        drawZot(c, k, Offset(200.0 + n % 5 * 400, 395 + n ~/ 5 * 430), 125);
      }
    }),
    'posen2': (const Size(1800, 1000), 1, (c) {
      _sheet(c, const Size(1800, 1000));
      for (final (n, k) in ZotKind.values.skip(45).take(20).indexed) {
        for (final (i, (attack, mood)) in const [(0.5, ZotMood.normal), (0.0, ZotMood.hurt), (0.0, ZotMood.tired), (0.0, ZotMood.joy)].indexed) {
          drawZot(c, k, Offset(60.0 + n % 10 * 180 + i ~/ 9, 130.0 + (n ~/ 10 * 4 + i) * 122), 42, attack: attack, mood: mood);
        }
        drawZotFace(c, k, Offset(140.0 + n % 10 * 180, 60.0 + n ~/ 10 * 488), 32);
      }
    }),
    'bosse2': (const Size(1800, 1300), 1, (c) {
      _sheet(c, const Size(1800, 1300));
      for (final (i, b) in const [ZotBoss.owl, ZotBoss.rex, ZotBoss.dragon].indexed) {
        drawBoss(c, b, Offset(300.0 + i * 600, 580), 200);
        drawBoss(c, b, Offset(160.0 + i * 600, 1150), 130, shell: true, heat: 2, element: ZotElement.fire);
        drawBoss(c, b, Offset(450.0 + i * 600, 1150), 130, mood: ZotMood.joy, element: ZotElement.bolt);
      }
    }),
    'zeichen': (const Size(1800, 500), 1, (c) {
      _sheet(c, const Size(1800, 500));
      void put(int i, double y, void Function() draw) {
        c.save();
        c.translate(60.0 + i * 98, y);
        c.scale(40);
        draw();
        c.restore();
      }

      for (final t in ZotTreasure.values) {
        put(t.index, 60, () => treasureSign(c, t));
        put(t.index, 160, () => effectSigns(t).first(c));
      }
      for (final t in ZotCharm.values) {
        put(t.index, 260, () => charmSign(c, t));
      }
      for (final t in ZotElement.values) {
        put(12 + t.index, 260, () => elementSign(c, t, Offset.zero, 1));
      }
      for (final (i, a) in [...ZotArea.all, ...ZotArea.caves].indexed) {
        put(i, 380, () => areaSign(c, a.theme, a.index));
      }
    }),
    'figuren': (const Size(2040, 860), 1, (c) {
      _sheet(c, const Size(2040, 860));
      for (final k in ZotKind.values.take(12)) {
        drawZot(c, k, Offset(170.0 + k.index ~/ 2 * 340, k.grown ? 800 : 350), k.grown ? 128 : 112);
      }
    }),
    'posen': (const Size(1800, 1000), 1, (c) {
      _sheet(c, const Size(1800, 1000));
      for (final k in ZotKind.values.take(12)) {
        for (final (i, (attack, mood)) in const [(0.5, ZotMood.normal), (0.0, ZotMood.hurt), (0.0, ZotMood.scared), (0.0, ZotMood.tired), (0.0, ZotMood.joy)].indexed) {
          drawZot(c, k, Offset(75.0 + k.index * 150, 180.0 + i * 196), 50, attack: attack, mood: mood);
        }
      }
    }),
    'brummstumpf': (const Size(1800, 640), 1, (c) {
      _sheet(c, const Size(1800, 640));
      drawBrummstumpf(c, const Offset(330, 560), 210);
      drawBrummstumpf(c, const Offset(900, 560), 210, yawn: 1);
      drawBrummstumpf(c, const Offset(1470, 560), 210, mood: ZotMood.joy);
    }),
    'wiese': (const Size(1280, 800), 1.4, (c) {
      c.scale(80);
      paintWorldGround(c);
      paintWorld(c);
    }),
    'kampf_1': (const Size(1280, 800), 1.4, (c) => paintBattle(c, const Size(1280, 800), _weak)),
    'kampf_2': (const Size(1280, 800), 1.4, (c) => paintBattle(c, const Size(1280, 800), _shot)),
    'vorgezeichnet_wiese': (const Size(1280, 800), 1.4, (c) {
      c.scale(80);
      paintWorldGround(c);
      paintWorld(c, sprites: ZotSprites(112));
    }),
    'vorgezeichnet_kampf': (const Size(1280, 800), 1.4, (c) => paintBattle(c, const Size(1280, 800), _shot, sprites: ZotSprites(1.4))),
    'kampf_handy': (const Size(880, 400), 1.6, (c) => paintBattle(c, const Size(880, 400), _weak)),
  };
  for (final MapEntry(key: name, value: (size, scale, draw)) in pictures.entries) {
    testWidgets(name, (tester) => tester.runAsync(() => save(name, size, draw, scale: scale)));
  }
}
