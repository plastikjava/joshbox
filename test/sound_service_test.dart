import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joshbox/core/app_state.dart';
import 'package:joshbox/core/sound_service.dart';

/// Emulates the Android side of audioplayers in low latency (SoundPool) mode:
/// sources get prepared, but playback never reports completion.
class _FakeAudioPlatform {
  final Directory tempDir = Directory.systemTemp.createTempSync('joshbox_sound_test');
  final List<String> calls = [];
  int count(String method) => calls.where((c) => c == method).length;

  void install(WidgetTester tester) {
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => tempDir.path,
    );
    messenger.setMockMethodCallHandler(const MethodChannel('xyz.luan/audioplayers.global'), (_) async => null);
    messenger.setMockStreamHandler(
      const EventChannel('xyz.luan/audioplayers.global/events'),
      MockStreamHandler.inline(onListen: (_, _) {}),
    );
    final sinks = <String, MockStreamHandlerEventSink>{};
    messenger.setMockMethodCallHandler(const MethodChannel('xyz.luan/audioplayers'), (call) async {
      calls.add(call.method);
      final id = (call.arguments as Map)['playerId'] as String;
      if (call.method == 'create') {
        messenger.setMockStreamHandler(
          EventChannel('xyz.luan/audioplayers/events/$id'),
          MockStreamHandler.inline(onListen: (_, sink) {
            sinks[id] = sink;
          }),
        );
      } else if (call.method == 'setSourceUrl') {
        sinks[id]?.success({'event': 'audio.onPrepared', 'value': true});
      }
      return null;
    });
  }
}

void main() {
  testWidgets('playing many sounds leaves no per-frame work behind', (tester) async {
    final platform = _FakeAudioPlatform()..install(tester);
    final sound = SoundService(AppState());

    await tester.runAsync(() async {
      await sound.init();
      for (var i = 0; i < 60; i++) {
        sound.playBrick(1 + i % 5);
        await Future<void>.delayed(const Duration(milliseconds: 60));
      }
    });
    expect(platform.count('resume'), greaterThanOrEqualTo(50));

    // Every leaked position updater would keep one frame callback alive forever.
    await tester.pump(const Duration(milliseconds: 16));
    expect(tester.binding.transientCallbackCount, 0);

    await tester.runAsync(() async => sound.dispose());
    platform.tempDir.deleteSync(recursive: true);
  });
}
