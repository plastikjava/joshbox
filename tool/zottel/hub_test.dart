// Picture of the main menu with the new tile.
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joshbox/core/app_state.dart';
import 'package:joshbox/core/sound_service.dart';
import 'package:joshbox/core/update_service.dart';
import 'package:joshbox/games/zottel_island/ui/zot_world_screen.dart';
import 'package:joshbox/hub/hub_screen.dart';

void main() {
  for (final size in const [Size(1280, 800), Size(880, 400)]) {
    testWidgets('hub at $size', (t) async {
      t.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final key = GlobalKey(), s = AppState();
      await t.pumpWidget(RepaintBoundary(key: key, child: MaterialApp(home: HubScreen(appState: s, sound: SoundService(s), updater: UpdateService()))));
      await t.pump(const Duration(seconds: 1));
      final tile = find.text('Zottel Insel');
      if (tile.evaluate().isEmpty) await t.scrollUntilVisible(tile, 200, scrollable: find.byType(Scrollable).first);
      await t.ensureVisible(tile);
      await t.pump(const Duration(seconds: 1));
      await t.runAsync(() async {
        final image = await (key.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage();
        final b = await image.toByteData(format: ui.ImageByteFormat.png);
        File('build/zottel/hub_${size.width.round()}.png').writeAsBytesSync(b!.buffer.asUint8List());
      });
      await t.tap(tile);
      for (var i = 0; i < 20; i++) {
        await t.pump(const Duration(milliseconds: 50));
      }
      expect(find.byType(ZotWorldScreen), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });
  }
}
