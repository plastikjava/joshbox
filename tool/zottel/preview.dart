// Preview for the browser: the real game without the rest of the app.
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:joshbox/core/app_state.dart';
import 'package:joshbox/core/sound_service.dart';
import 'package:joshbox/games/zottel_island/ui/zot_world_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final state = AppState();
  await state.init();
  final sound = SoundService(state);
  unawaited(sound.init());
  runApp(MaterialApp(debugShowCheckedModeBanner: false, title: 'Zottel Insel', home: ZotWorldScreen(appState: state, sound: sound)));
}
