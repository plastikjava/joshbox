import 'dart:math';
import 'dart:typed_data';
import '../models/zot_species.dart';

/// Every figure has its own little call, calculated instead of recorded.
/// Fire growls, leaves whistle, water gurgles, bolts buzz and stones hum; grown ones are deeper.
Uint8List zotVoice(ZotKind kind) {
  const rate = 22050;
  final r = Random(kind.small.index * 31 + 7);
  final base = (430 + r.nextInt(5) * 85) * const [1.0, 0.55, 0.42, 0.36][kind.stage];
  final syllables = 2 + r.nextInt(2);
  final notes = [for (var i = 0; i < syllables; i++) base * pow(2, const [0, 3, 5, 7, 10, 12][r.nextInt(6)] / 12)];
  final each = const [0.14, 0.2, 0.26, 0.3][kind.stage] * rate;
  final samples = Float64List((each * syllables * 1.1).ceil());
  var phase = 0.0;
  for (var i = 0; i < samples.length; i++) {
    final s = min(syllables - 1, i ~/ each), t = (i - s * each) / each;
    if (t > 1) break;
    final seconds = i / rate;
    final bend = switch (kind.element) {
      ZotElement.fire => 1.12 - t * 0.3 + sin(seconds * 2 * pi * 34) * 0.05,
      ZotElement.leaf => 0.92 + t * 0.2,
      ZotElement.water => 0.8 + t * 0.5 + sin(seconds * 2 * pi * 13) * 0.09,
      ZotElement.bolt => 1.0 + (sin(seconds * 2 * pi * 22) > 0 ? 0.16 : 0) + t * 0.15,
      ZotElement.stone => 0.86 - t * 0.22,
    };
    phase += notes[s] * bend / rate;
    final saw = 2 * (phase % 1) - 1, sine = sin(phase * 2 * pi), tri = 2 * (2 * (phase % 1) - 1).abs() - 1;
    final tone = switch (kind.element) {
      ZotElement.fire => saw * 0.35 + sine * 0.65,
      ZotElement.leaf => tri * 0.7 + sine * 0.3,
      ZotElement.water => sine + sin(phase * 4 * pi) * 0.2,
      ZotElement.bolt => sine * 0.6 + (sine > 0 ? 0.25 : -0.25),
      ZotElement.stone => tri * 0.6 + sin(phase * pi) * 0.4,
    };
    samples[i] = tone * min(1, t * 14) * pow(1 - t, 0.7) * 0.42;
  }
  return _wav(samples, rate);
}

/// A clear bell for the singing game, [i] from 0 to 3.
Uint8List zotNote(int i) {
  const rate = 22050;
  final f = 523.25 * pow(2, const [0, 4, 7, 12][i] / 12), samples = Float64List((rate * 0.5).round());
  for (var k = 0; k < samples.length; k++) {
    final t = k / rate;
    samples[k] = (sin(2 * pi * f * t) + sin(4 * pi * f * t) * 0.25) * min(1, t * 90) * pow(1 - k / samples.length, 1.6) * 0.45;
  }
  return _wav(samples, rate);
}

Uint8List _wav(Float64List samples, int rate) {
  final bytes = ByteData(44 + samples.length * 2);
  void text(int at, String s) {
    for (var i = 0; i < s.length; i++) {
      bytes.setUint8(at + i, s.codeUnitAt(i));
    }
  }

  text(0, 'RIFF');
  bytes.setUint32(4, 36 + samples.length * 2, Endian.little);
  text(8, 'WAVEfmt ');
  bytes
    ..setUint32(16, 16, Endian.little)
    ..setUint16(20, 1, Endian.little)
    ..setUint16(22, 1, Endian.little)
    ..setUint32(24, rate, Endian.little)
    ..setUint32(28, rate * 2, Endian.little)
    ..setUint16(32, 2, Endian.little)
    ..setUint16(34, 16, Endian.little);
  text(36, 'data');
  bytes.setUint32(40, samples.length * 2, Endian.little);
  for (var i = 0; i < samples.length; i++) {
    bytes.setInt16(44 + i * 2, (samples[i].clamp(-1.0, 1.0) * 32767).round(), Endian.little);
  }
  return bytes.buffer.asUint8List();
}
