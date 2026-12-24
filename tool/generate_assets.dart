import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

const int sampleRate = 44100;

void main() {
  final soundDir = Directory('assets/sounds');
  soundDir.createSync(recursive: true);

  // UI & Candy Pop sounds
  _writeWav('${soundDir.path}/tap.wav', _genTone(680, 920, 0.055, vol: 0.35, type: _Wave.sine));
  _writeWav('${soundDir.path}/swap.wav', _genTone(320, 520, 0.09, vol: 0.32, type: _Wave.triangle));
  _writeWav('${soundDir.path}/invalid.wav', _genDoubleTone(210, 160, 0.18, vol: 0.35));

  // Ascending pentatonic chimes for cascades
  const popFreqs = [523.25, 587.33, 659.25, 783.99, 880.00, 1046.50];
  for (var i = 0; i < popFreqs.length; i++) {
    final f = popFreqs[i];
    _writeWav('${soundDir.path}/pop_${i + 1}.wav', _genPopChime(f, 0.16 + i * 0.02));
  }

  _writeWav('${soundDir.path}/special.wav', _genArpeggio([523.25, 659.25, 783.99, 1046.5, 1318.5], 0.048, vol: 0.42));
  _writeWav('${soundDir.path}/explosion.wav', _genExplosion(0.38));

  // Neon Breaker sounds
  _writeWav('${soundDir.path}/paddle.wav', _genTone(240, 390, 0.075, vol: 0.4, type: _Wave.triangle));
  const brickFreqs = [440.0, 523.25, 622.25, 739.99, 880.0];
  for (var i = 0; i < brickFreqs.length; i++) {
    _writeWav('${soundDir.path}/brick_${i + 1}.wav', _genBrickHit(brickFreqs[i]));
  }
  _writeWav('${soundDir.path}/brick_metal.wav', _genMetalClink());
  _writeWav('${soundDir.path}/powerup.wav', _genArpeggio([440, 554.37, 659.25, 880, 1108.73], 0.055, vol: 0.38));
  _writeWav('${soundDir.path}/laser.wav', _genTone(1400, 320, 0.11, vol: 0.25, type: _Wave.saw));
  _writeWav('${soundDir.path}/shield.wav', _genTone(300, 760, 0.22, vol: 0.4, type: _Wave.sine));
  _writeWav('${soundDir.path}/lose_ball.wav', _genTone(420, 110, 0.36, vol: 0.38, type: _Wave.triangle));

  // Win / Fail fanfares
  _writeWav('${soundDir.path}/level_win.wav', _genArpeggio([523.25, 659.25, 783.99, 1046.5, 783.99, 1046.5], 0.095, vol: 0.42, lastLong: true));
  _writeWav('${soundDir.path}/level_fail.wav', _genArpeggio([392.0, 349.23, 311.13, 261.63], 0.14, vol: 0.35, lastLong: true));

  // Meowdoku cute cat sounds
  _writeWav('${soundDir.path}/meow_happy.wav', _genMeow(happy: true));
  _writeWav('${soundDir.path}/meow_oops.wav', _genMeow(happy: false));

  // Generate launcher icons for Android mipmaps
  const icons = {
    'mdpi': 48,
    'hdpi': 72,
    'xhdpi': 96,
    'xxhdpi': 144,
    'xxxhdpi': 192,
  };
  icons.forEach((density, size) {
    final path = 'android/app/src/main/res/mipmap-$density/ic_launcher.png';
    final png = _renderLauncherIcon(size);
    File(path)
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(png);
  });

  stdout.writeln('Generated ${soundDir.listSync().length} sound files and ${icons.length} launcher icons.');
}

enum _Wave { sine, triangle, square, saw }

double _osc(_Wave type, double phase) {
  final p = phase - phase.floor();
  switch (type) {
    case _Wave.sine:
      return sin(p * 2 * pi);
    case _Wave.triangle:
      return 1.0 - 4.0 * (p - 0.5).abs();
    case _Wave.square:
      return p < 0.5 ? 1.0 : -1.0;
    case _Wave.saw:
      return 2.0 * p - 1.0;
  }
}

Float64List _genTone(double fStart, double fEnd, double dur, {double vol = 0.4, _Wave type = _Wave.sine}) {
  final n = (dur * sampleRate).round();
  final out = Float64List(n);
  double phase = 0;
  for (var i = 0; i < n; i++) {
    final t = i / n;
    final freq = fStart + (fEnd - fStart) * t;
    phase += freq / sampleRate;
    final env = _envAD(t, 0.04, 1.0);
    out[i] = _osc(type, phase) * env * vol;
  }
  return out;
}

Float64List _genDoubleTone(double f1, double f2, double dur, {double vol = 0.35}) {
  final n = (dur * sampleRate).round();
  final out = Float64List(n);
  double phase = 0;
  for (var i = 0; i < n; i++) {
    final t = i / n;
    final f = t < 0.48 ? f1 : f2;
    phase += f / sampleRate;
    final localT = t < 0.48 ? t / 0.48 : (t - 0.48) / 0.52;
    final env = _envAD(localT, 0.08, 1.0);
    out[i] = (_osc(_Wave.triangle, phase) * 0.7 + _osc(_Wave.sine, phase * 1.5) * 0.3) * env * vol;
  }
  return out;
}

Float64List _genPopChime(double freq, double dur) {
  final n = (dur * sampleRate).round();
  final out = Float64List(n);
  double p1 = 0, p2 = 0;
  for (var i = 0; i < n; i++) {
    final t = i / n;
    final chirp = freq * (1.0 + 0.12 * exp(-t * 18));
    p1 += chirp / sampleRate;
    p2 += (chirp * 2.0) / sampleRate;
    final env = pow(1.0 - t, 1.7).toDouble() * min(1.0, t / 0.03);
    out[i] = (sin(p1 * 2 * pi) * 0.72 + sin(p2 * 2 * pi) * 0.28) * env * 0.45;
  }
  return out;
}

Float64List _genBrickHit(double freq) {
  final dur = 0.095;
  final n = (dur * sampleRate).round();
  final out = Float64List(n);
  double p = 0;
  for (var i = 0; i < n; i++) {
    final t = i / n;
    final f = freq * (1.0 + 0.25 * (1.0 - t));
    p += f / sampleRate;
    final env = pow(1.0 - t, 2.0).toDouble() * min(1.0, t / 0.03);
    out[i] = (_osc(_Wave.triangle, p) * 0.65 + sin(p * 4 * pi) * 0.35) * env * 0.42;
  }
  return out;
}

Float64List _genMetalClink() {
  final dur = 0.16;
  final n = (dur * sampleRate).round();
  final out = Float64List(n);
  for (var i = 0; i < n; i++) {
    final t = i / n;
    final s = i / sampleRate;
    final env = exp(-t * 10.0) * min(1.0, t / 0.02);
    final sig = sin(2 * pi * 1280 * s) * 0.5 +
        sin(2 * pi * 1970 * s) * 0.3 +
        sin(2 * pi * 2840 * s) * 0.2;
    out[i] = sig * env * 0.36;
  }
  return out;
}

Float64List _genExplosion(double dur) {
  final n = (dur * sampleRate).round();
  final out = Float64List(n);
  final rng = Random(42);
  double lp = 0;
  double p = 0;
  for (var i = 0; i < n; i++) {
    final t = i / n;
    final white = rng.nextDouble() * 2 - 1;
    final alpha = 0.32 * (1.0 - t * 0.78);
    lp += (white - lp) * alpha;
    final subFreq = 125 * exp(-t * 3.5);
    p += subFreq / sampleRate;
    final env = exp(-t * 4.2) * min(1.0, t / 0.015);
    out[i] = (lp * 0.85 + sin(p * 2 * pi) * 0.45) * env * 0.55;
  }
  return out;
}

Float64List _genArpeggio(List<double> freqs, double stepDur, {double vol = 0.4, bool lastLong = false}) {
  final durations = List<double>.generate(
    freqs.length,
    (i) => (lastLong && i == freqs.length - 1) ? stepDur * 2.8 : stepDur * 1.45,
  );
  final totalDur = stepDur * (freqs.length - 1) + durations.last;
  final n = (totalDur * sampleRate).round();
  final out = Float64List(n);
  for (var idx = 0; idx < freqs.length; idx++) {
    final start = (idx * stepDur * sampleRate).round();
    final len = (durations[idx] * sampleRate).round();
    final f = freqs[idx];
    double p = 0;
    for (var i = 0; i < len && start + i < n; i++) {
      final t = i / len;
      p += f / sampleRate;
      final env = min(1.0, t / 0.05) * pow(1.0 - t, 1.45).toDouble();
      final s = sin(p * 2 * pi) * 0.68 + _osc(_Wave.triangle, p * 2.0) * 0.22 + sin(p * 3 * pi) * 0.1;
      out[start + i] += s * env * vol * 0.7;
    }
  }
  for (var i = 0; i < n; i++) {
    out[i] = out[i].clamp(-0.98, 0.98);
  }
  return out;
}

double _envAD(double t, double attack, double decayPow) {
  if (t < attack) return t / attack;
  return pow(1.0 - (t - attack) / (1.0 - attack), decayPow).toDouble();
}

Float64List _genMeow({required bool happy}) {
  final dur = happy ? 0.28 : 0.26;
  final n = (dur * sampleRate).round();
  final out = Float64List(n);
  double phase = 0;
  for (var i = 0; i < n; i++) {
    final t = i / n;
    // Cute gliding pitch contour mimicking a playful synthesized meow
    final double freq;
    if (happy) {
      freq = t < 0.32
          ? _lerp(560, 980, t / 0.32)
          : _lerp(980, 740, (t - 0.32) / 0.68);
    } else {
      freq = t < 0.25
          ? _lerp(460, 500, t / 0.25)
          : _lerp(500, 290, (t - 0.25) / 0.75);
    }
    phase += freq / sampleRate;
    final env = _envAD(t, 0.12, 1.35);
    final vibrato = 1.0 + 0.025 * sin(t * 2 * pi * 6.0);
    final tone = sin(phase * vibrato * 2 * pi) * 0.58 +
        sin(phase * vibrato * 4 * pi) * 0.26 +
        sin(phase * vibrato * 6 * pi) * 0.1;
    out[i] = tone * env * (happy ? 0.42 : 0.34);
  }
  return out;
}

void _writeWav(String path, Float64List samples) {
  final dataLen = samples.length * 2;
  final buf = ByteData(44 + dataLen);

  void writeStr(int offset, String s) {
    for (var i = 0; i < s.length; i++) {
      buf.setUint8(offset + i, s.codeUnitAt(i));
    }
  }

  writeStr(0, 'RIFF');
  buf.setUint32(4, 36 + dataLen, Endian.little);
  writeStr(8, 'WAVE');
  writeStr(12, 'fmt ');
  buf.setUint32(16, 16, Endian.little);
  buf.setUint16(20, 1, Endian.little); // PCM
  buf.setUint16(22, 1, Endian.little); // mono
  buf.setUint32(24, sampleRate, Endian.little);
  buf.setUint32(28, sampleRate * 2, Endian.little);
  buf.setUint16(32, 2, Endian.little);
  buf.setUint16(34, 16, Endian.little);
  writeStr(36, 'data');
  buf.setUint32(40, dataLen, Endian.little);

  for (var i = 0; i < samples.length; i++) {
    final s = (samples[i].clamp(-1.0, 1.0) * 32767.0).round();
    buf.setInt16(44 + i * 2, s, Endian.little);
  }
  File(path).writeAsBytesSync(buf.buffer.asUint8List());
}

// ---------- Pure Dart PNG Launcher Icon Renderer ----------

Uint8List _renderLauncherIcon(int size) {
  final rgba = Uint8List(size * size * 4);
  final s = size.toDouble();
  final cx = s * 0.5;
  final cy = s * 0.5;

  // Star vertices (5-point outer/inner)
  final starPts = <List<double>>[];
  final outerR = s * 0.255;
  final innerR = s * 0.115;
  final starCy = cy + s * 0.01;
  for (var i = 0; i < 10; i++) {
    final angle = -pi / 2 + i * pi / 5;
    final r = i.isEven ? outerR : innerR;
    starPts.add([cx + cos(angle) * r, starCy + sin(angle) * r]);
  }

  for (var y = 0; y < size; y++) {
    for (var x = 0; x < size; x++) {
      final px = x + 0.5;
      final py = y + 0.5;
      final nx = px / s;
      final ny = py / s;

      // Rounded rect mask (badge)
      final margin = s * 0.04;
      final rad = s * 0.22;
      final dBadge = _sdRoundedBox(px - cx, py - cy, s * 0.5 - margin, s * 0.5 - margin, rad);
      if (dBadge > 1.0) continue; // transparent outside

      final alphaBadge = (1.0 - (dBadge + 0.5).clamp(0.0, 1.0)).clamp(0.0, 1.0);

      // Background deep cosmic gradient
      var r = _lerp(18, 42, ny);
      var g = _lerp(24, 18, ny) + _lerp(0, 32, nx * (1 - ny));
      var b = _lerp(72, 118, (nx + ny) * 0.5);

      // Subtle glowing border
      if (dBadge > -s * 0.045) {
        final borderMix = ((dBadge + s * 0.045) / (s * 0.032)).clamp(0.0, 1.0);
        final br = _lerp(0, 255, nx);
        final bg = _lerp(235, 70, nx);
        final bb = _lerp(255, 190, nx);
        r = _lerp(r, br, borderMix * 0.9);
        g = _lerp(g, bg, borderMix * 0.9);
        b = _lerp(b, bb, borderMix * 0.9);
      }

      // Colorful arcade blocks behind top corners
      final brickCols = [
        [0.24, 0.23, 0.14, 0.075, 255.0, 90.0, 130.0],
        [0.50, 0.20, 0.15, 0.075, 60.0, 225.0, 255.0],
        [0.76, 0.23, 0.14, 0.075, 100.0, 240.0, 130.0],
        [0.25, 0.78, 0.17, 0.07, 255.0, 175.0, 45.0],
        [0.75, 0.78, 0.17, 0.07, 190.0, 110.0, 255.0],
      ];
      for (final br in brickCols) {
        final db = _sdRoundedBox(px - br[0] * s, py - br[1] * s, br[2] * s * 0.5, br[3] * s * 0.5, s * 0.025);
        if (db < 1.0) {
          final m = (1.0 - (db + 0.5).clamp(0.0, 1.0)).clamp(0.0, 1.0);
          final hi = (1.0 - ((py - (br[1] - br[3] * 0.45) * s) / (br[3] * s))).clamp(0.0, 1.0);
          r = _lerp(r, (br[4] + hi * 45).clamp(0, 255), m);
          g = _lerp(g, (br[5] + hi * 45).clamp(0, 255), m);
          b = _lerp(b, (br[6] + hi * 45).clamp(0, 255), m);
        }
      }

      // Soft golden halo behind star
      final distStarCenter = sqrt((px - cx) * (px - cx) + (py - starCy) * (py - starCy));
      final halo = exp(-pow(distStarCenter / (s * 0.28), 2).toDouble());
      r = _lerp(r, 255, halo * 0.42);
      g = _lerp(g, 220, halo * 0.36);
      b = _lerp(b, 80, halo * 0.18);

      // 5-point golden star
      if (_pointInPoly(px, py, starPts)) {
        final sheen = ((cy - py) / (outerR * 2) + 0.5).clamp(0.0, 1.0);
        r = 255;
        g = _lerp(185, 245, sheen);
        b = _lerp(20, 120, sheen);
      }

      // Top glossy curved highlight
      if (ny < 0.36 && dBadge < -s * 0.04) {
        final gloss = ((0.36 - ny) / 0.36) * 0.13;
        r = _lerp(r, 255, gloss);
        g = _lerp(g, 255, gloss);
        b = _lerp(b, 255, gloss);
      }

      final idx = (y * size + x) * 4;
      rgba[idx] = r.round().clamp(0, 255);
      rgba[idx + 1] = g.round().clamp(0, 255);
      rgba[idx + 2] = b.round().clamp(0, 255);
      rgba[idx + 3] = (alphaBadge * 255).round().clamp(0, 255);
    }
  }

  return _encodePng(size, size, rgba);
}

double _lerp(double a, double b, double t) => a + (b - a) * t;

double _sdRoundedBox(double px, double py, double bx, double by, double r) {
  final qx = px.abs() - bx + r;
  final qy = py.abs() - by + r;
  final outX = max(qx, 0.0);
  final outY = max(qy, 0.0);
  return sqrt(outX * outX + outY * outY) + min(max(qx, qy), 0.0) - r;
}

bool _pointInPoly(double x, double y, List<List<double>> poly) {
  var inside = false;
  for (var i = 0, j = poly.length - 1; i < poly.length; j = i++) {
    final xi = poly[i][0], yi = poly[i][1];
    final xj = poly[j][0], yj = poly[j][1];
    final intersect = ((yi > y) != (yj > y)) && (x < (xj - xi) * (y - yi) / (yj - yi + 1e-12) + xi);
    if (intersect) inside = !inside;
  }
  return inside;
}

Uint8List _encodePng(int width, int height, Uint8List rgba) {
  final raw = BytesBuilder();
  for (var y = 0; y < height; y++) {
    raw.addByte(0); // filter type 0
    raw.add(Uint8List.sublistView(rgba, y * width * 4, (y + 1) * width * 4));
  }
  final compressed = zlib.encode(raw.toBytes());

  final out = BytesBuilder();
  out.add([137, 80, 78, 71, 13, 10, 26, 10]); // PNG signature

  void addChunk(String type, List<int> data) {
    final lenBuf = ByteData(4)..setUint32(0, data.length, Endian.big);
    out.add(lenBuf.buffer.asUint8List());
    final typeBytes = type.codeUnits;
    out.add(typeBytes);
    out.add(data);
    final crcInput = Uint8List(typeBytes.length + data.length)
      ..setAll(0, typeBytes)
      ..setAll(typeBytes.length, data);
    final crcBuf = ByteData(4)..setUint32(0, _crc32(crcInput), Endian.big);
    out.add(crcBuf.buffer.asUint8List());
  }

  final ihdr = ByteData(13)
    ..setUint32(0, width, Endian.big)
    ..setUint32(4, height, Endian.big)
    ..setUint8(8, 8) // bit depth
    ..setUint8(9, 6) // RGBA
    ..setUint8(10, 0)
    ..setUint8(11, 0)
    ..setUint8(12, 0);
  addChunk('IHDR', ihdr.buffer.asUint8List());
  addChunk('IDAT', compressed);
  addChunk('IEND', const []);
  return out.toBytes();
}

int _crc32(Uint8List data) {
  var crc = 0xFFFFFFFF;
  for (final b in data) {
    crc ^= b;
    for (var i = 0; i < 8; i++) {
      if ((crc & 1) != 0) {
        crc = (crc >> 1) ^ 0xEDB88320;
      } else {
        crc >>= 1;
      }
    }
  }
  return crc ^ 0xFFFFFFFF;
}
