import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../models/zot_area.dart';
import '../models/zot_species.dart';
import 'zot_brush.dart';
import 'zot_bosses_more.dart';
import 'zot_symbols.dart';

Paint blurred(Color c, double sigma, [double? stroke]) {
  final p = Paint()
    ..color = c
    ..maskFilter = MaskFilter.blur(BlurStyle.normal, sigma);
  if (stroke != null) {
    p
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
  }
  return p;
}

/// Something that stands on the ground. Drawn from the back to the front
/// together with the figures.
typedef ZotProp = ({double y, void Function(Canvas) draw});

/// Lush meadow. Units: 1 is about the width of the hero.
/// Three colors of the ground. Caves have their own ones, by tone.
const _themeColors = <ZotTheme, List<Color>>{
  ZotTheme.meadow: [Color(0xFFB9EC6E), Color(0xFF84D158), Color(0xFF55B14C)],
  ZotTheme.beach: [Color(0xFFFFF0C4), Color(0xFFF9DE9E), Color(0xFFE9C177)],
  ZotTheme.volcano: [Color(0xFFB08A92), Color(0xFF8F6B7C), Color(0xFF6B4C64)],
  ZotTheme.storm: [Color(0xFF8CC5A8), Color(0xFF5E9E92), Color(0xFF3D7078)],
  ZotTheme.dino: [Color(0xFFE2E08A), Color(0xFFBDC865), Color(0xFF8AA050)],
  ZotTheme.sky: [Color(0xFFFFFFFF), Color(0xFFE4EEFF), Color(0xFFB4CDF8)],
};
const _caveColors = [
  [Color(0xFF6C7FB0), Color(0xFF4D5C8C), Color(0xFF343F6B)],
  [Color(0xFF4FA3B5), Color(0xFF347C95), Color(0xFF205A75)],
  [Color(0xFF9A74B8), Color(0xFF70508F), Color(0xFF4B3268)],
  [Color(0xFF9A8A6E), Color(0xFF6E6358), Color(0xFF453F48)],
  [Color(0xFFB08A6A), Color(0xFF86634F), Color(0xFF57403C)],
  [Color(0xFF5A62B8), Color(0xFF3B3F8C), Color(0xFF23245C)],
];

class MeadowGround {
  final Size size;
  final List<Offset> path;
  final Offset pond;
  final int seed;
  final double pondScale;
  final ZotTheme theme;
  const MeadowGround(this.size, this.path, this.pond, {this.seed = 5, this.pondScale = 1, this.theme = ZotTheme.meadow, this.tone = 0});

  /// Color of a cave: 0 mushrooms, 1 corals, 2 crystals.
  final int tone;

  List<Color> get _colors => _themeColors[theme] ?? _caveColors[tone];
  Color get _light => _colors[0];
  Color get _mid => _colors[1];
  Color get _dark => _colors[2];
  bool get _green => theme == ZotTheme.meadow || theme == ZotTheme.storm || theme == ZotTheme.dino;

  Path get _way {
    final w = Path()..moveTo(path.first.dx, path.first.dy);
    for (var i = 1; i < path.length - 1; i++) {
      final m = (path[i] + path[i + 1]) / 2;
      w.quadraticBezierTo(path[i].dx, path[i].dy, m.dx, m.dy);
    }
    return w..lineTo(path.last.dx, path.last.dy);
  }

  void paint(Canvas canvas) {
    final rng = Random(seed), field = Offset.zero & size;
    double r(double a, double b) => a + rng.nextDouble() * (b - a);
    Offset any() => Offset(r(0, size.width), r(0, size.height));
    canvas.drawRect(field, Paint()..shader = ui.Gradient.radial(Offset(size.width * 0.35, size.height * 0.3), size.width * 0.85, [_light, _mid, _dark], const [0, 0.5, 1]));
    for (var i = 0; i < 44; i++) {
      canvas.drawOval(Rect.fromCenter(center: any(), width: r(1.5, 4.5), height: r(0.7, 1.8)), blurred((i.isEven ? _dark : _light).withValues(alpha: 0.38), 0.3));
    }
    if (theme == ZotTheme.beach) _sand(canvas, rng);
    if (theme == ZotTheme.volcano) _rock(canvas, rng);
    if (theme == ZotTheme.cave) _caveFloor(canvas, rng);
    if (theme == ZotTheme.storm) _forest(canvas, rng);
    if (theme == ZotTheme.dino) _footprints(canvas, rng);
    if (theme == ZotTheme.sky) _clouds(canvas, rng);
    for (var i = 0; i < size.width * size.height * 8 && _green; i++) {
      final o = any(), h = r(0.08, 0.2), c = Color.lerp(_light, _dark, rng.nextDouble())!;
      canvas.drawLine(o, o + Offset(r(-0.06, 0.06), -h), line(i % 5 == 0 ? tint(c, 0.3) : shade(c, 0.1), 0.035));
    }
    // The way
    final way = _way;
    final (edge, sand, top) = const [
      (Color(0xFFB98B52), Color(0xFFEFD29B), Color(0xFFFAE6B8)),
      (Color(0xFFC79A5C), Color(0xFFE6B878), Color(0xFFF0CB90)),
      (Color(0xFF4A3548), Color(0xFFC9A79A), Color(0xFFDDBFAE)),
      (Color(0xFF2B2F55), Color(0xFF8E97C4), Color(0xFFAEB6DD)),
      (Color(0xFF46506E), Color(0xFFA7A3B8), Color(0xFFC6C2D2)),
      (Color(0xFFA5713E), Color(0xFFE0AE72), Color(0xFFEFC58E)),
      (Color(0xFF8AA6E0), Color(0xFFFFFFFF), Color(0xFFFFFFFF)),
    ][theme.index];
    canvas.drawPath(way.shift(const Offset(0, 0.1)), blurred(_green ? const Color(0x66285A28) : const Color(0x55402030), 0.12, 1.5));
    canvas.drawPath(way, line(edge, 1.36));
    canvas.drawPath(way, line(sand, 1.22));
    canvas.drawPath(way.shift(const Offset(0, -0.06)), line(top, 0.85));
    final m = way.computeMetrics().first;
    if (theme == ZotTheme.sky) {
      // A rainbow to walk on
      for (final (w, col) in const [(1.16, Color(0xFFFF8A8A)), (0.98, Color(0xFFFFC27A)), (0.78, Color(0xFFFFF0A0)), (0.58, Color(0xFFB4EBA0)), (0.38, Color(0xFFA0DCFF)), (0.18, Color(0xFFD4B8FF))]) {
        canvas.drawPath(way, line(col, w));
      }
    }
    for (var d = 0.0; d < m.length; d += 0.13) {
      final t = m.getTangentForOffset(d)!;
      final side = Offset(-t.vector.dy, t.vector.dx);
      canvas.drawCircle(t.position + side * r(-0.5, 0.5), r(0.02, 0.055), fill(rng.nextBool() ? const Color(0x88B98B52) : const Color(0xAAFFFFFF)));
      for (final s in _green ? const [-1.0, 1.0] : const <double>[]) {
        final o = t.position + side * (s * r(0.6, 0.72));
        canvas.drawLine(o, o + Offset(r(-0.07, 0.07), -r(0.12, 0.26)), line(rng.nextBool() ? _dark : _mid, 0.05));
      }
    }
    _pond(canvas, rng);
    if (theme == ZotTheme.beach) _sea(canvas);
    if (theme == ZotTheme.volcano) _lava(canvas);
    if (theme == ZotTheme.cave) _caveWall(canvas, rng);
    if (theme == ZotTheme.storm) _stormBank(canvas);
    if (theme == ZotTheme.dino) _cliffs(canvas, rng);
    if (theme == ZotTheme.sky) _blue(canvas);
    if (!_green) return;
    // Flowers in groups
    for (var g = 0; g < size.width * size.height / 7; g++) {
      final center = any();
      if (_near(m, center) < 0.9 || _inPond(center, 1.25)) continue;
      final c = const [Colors.white, Color(0xFFFFB3D1), Color(0xFFC9A6FF), Color(0xFFFFE25E)][theme == ZotTheme.storm ? 2 + g % 2 : (theme == ZotTheme.dino ? const [0, 3][g % 2] : g % 4)];
      for (var i = 0; i < 4; i++) {
        final o = center + Offset(r(-0.5, 0.5), r(-0.32, 0.32));
        if (_inPond(o, 1.15)) continue;
        canvas.drawLine(o, o + const Offset(0, 0.14), line(const Color(0xFF3D8F3E), 0.035));
        daisy(canvas, o.dx, o.dy, r(0.08, 0.13), c, r(0, 1));
      }
    }
  }

  void _sand(Canvas canvas, Random rng) {
    for (var i = 0; i < size.width * size.height * 5; i++) {
      canvas.drawCircle(Offset(rng.nextDouble() * size.width, rng.nextDouble() * size.height), 0.012 + rng.nextDouble() * 0.02, fill(i.isEven ? const Color(0x88C79A5C) : const Color(0xAAFFFFFF)));
    }
    // Ripples of the wind
    for (var i = 0; i < size.width * 2.4; i++) {
      final o = Offset(rng.nextDouble() * size.width, 1.8 + rng.nextDouble() * (size.height - 2)), w = 0.6 + rng.nextDouble();
      canvas.drawPath(Path()..moveTo(o.dx, o.dy)..quadraticBezierTo(o.dx + w * 0.25, o.dy - 0.12, o.dx + w * 0.5, o.dy)..quadraticBezierTo(o.dx + w * 0.75, o.dy + 0.12, o.dx + w, o.dy), line(const Color(0x66D9A860), 0.05));
    }
    for (var i = 0; i < size.width * 0.9; i++) {
      final o = Offset(rng.nextDouble() * size.width, 2 + rng.nextDouble() * (size.height - 2.4)), turn = rng.nextDouble() * 2 - 1;
      if (i % 3 == 0) {
        solid(canvas, starPath(o, 0.2, inner: 0.5), const Color(0xFFFF9A5A), edge: 0.03);
      } else {
        at(canvas, o.dx, o.dy, () => shellSign(canvas), sx: 0.13, turn: turn);
      }
    }
  }

  /// Puddles with sparks in them and mushrooms that glow.
  void _forest(Canvas canvas, Random rng) {
    for (var i = 0; i < size.width * 0.8; i++) {
      final o = Offset(rng.nextDouble() * size.width, 2.2 + rng.nextDouble() * (size.height - 2.6)), k = 0.3 + rng.nextDouble() * 0.35;
      if (i % 3 == 0) {
        canvas.drawPath(fluff(k * 1.5, k * 0.6, 8, bump: 0.1).shift(o), fill(const Color(0xFF345F7A)));
        canvas.drawPath(fluff(k * 1.36, k * 0.5, 8, bump: 0.1).shift(o + const Offset(0, 0.03)), fill(const Color(0xFF7FC0DC)));
        canvas.drawPath(polygon([o + const Offset(-0.04, -0.14), o + const Offset(-0.12, 0.02), o + const Offset(-0.02, 0.02), o + const Offset(-0.06, 0.13), o + const Offset(0.1, -0.03), o + const Offset(0.01, -0.03)]), fill(const Color(0xFFFFF3A0)));
      } else {
        glow(canvas, o, 0.5, 0.35, const Color(0x88D8A8FF));
        mushroom(canvas, o.dx, o.dy, 0.14 + k * 0.12, i.isEven ? const Color(0xFFA06BE8) : const Color(0xFF4FC8D8));
      }
    }
  }

  /// Dark clouds along the upper edge, with lightning below.
  void _stormBank(Canvas canvas) {
    canvas.drawRect(Rect.fromLTWH(0, -1, size.width, 2.4), Paint()..shader = ui.Gradient.linear(const Offset(0, 0.6), const Offset(0, 1.4), const [Color(0xFF3A3F70), Color(0x003A3F70)]));
    for (var x = 1.4; x < size.width; x += 3.7) {
      at(canvas, x, 1.0, () {
        glow(canvas, Offset.zero, 1.4, 1.4, const Color(0x88FFF3A0));
        solid(canvas, polygon(const [Offset(0.12, -1), Offset(-0.56, 0.12), Offset(-0.06, 0.12), Offset(-0.28, 1), Offset(0.56, -0.26), Offset(0.08, -0.26), Offset(0.46, -1)]), const Color(0xFFFFE25E), edge: 0.12);
      }, sx: 0.44, turn: sin(x) * 0.3);
    }
    for (final (row, col) in const [Color(0xFF7D86BC), Color(0xFF59619A), Color(0xFF3E4578)].indexed) {
      for (var x = -0.4 - row * 0.5; x < size.width + 1; x += 1.4) {
        solid(canvas, fluff(1.05, 0.5, 8, bump: 0.18).shift(Offset(x, 0.62 - row * 0.34 + sin(x * 2) * 0.08)), col, edge: 0.05);
      }
    }
  }

  /// Big feet have been here.
  void _footprints(Canvas canvas, Random rng) {
    for (var i = 0; i < size.width * 0.5; i++) {
      final o = Offset(rng.nextDouble() * size.width, 2.2 + rng.nextDouble() * (size.height - 3));
      if (i % 4 == 3) {
        at(canvas, o.dx, o.dy, () => _bone(canvas), sx: 0.4, turn: rng.nextDouble() * 3);
        continue;
      }
      at(canvas, o.dx, o.dy, () {
        final p = fill(const Color(0x667A7038));
        canvas.drawOval(const Rect.fromLTRB(-0.26, -0.06, 0.26, 0.34), p);
        for (final (x, y) in const [(-0.27, -0.2), (0.0, -0.32), (0.27, -0.2)]) {
          canvas.drawOval(Rect.fromCenter(center: Offset(x, y), width: 0.2, height: 0.3), p);
        }
      }, sx: 1.1, turn: 1.2 + rng.nextDouble() * 0.6);
    }
  }

  /// Red cliffs with old bones in them.
  void _cliffs(Canvas canvas, Random rng) {
    Path edge(double y, double k) {
      final p = Path()..moveTo(-1, -1)..lineTo(-1, y);
      for (var x = -1.0; x < size.width + 1; x += 1.5) {
        p..lineTo(x + 0.5, y + 0.18 + sin(x * k) * 0.12)..lineTo(x + 0.9, y + 0.1)..lineTo(x + 1.5, y - 0.1 + cos(x * k) * 0.08);
      }
      return p..lineTo(size.width + 1, -1)..close();
    }

    canvas.drawPath(edge(1.42, 2), blurred(const Color(0x885A4020), 0.2));
    canvas.drawPath(edge(1.24, 2), fill(const Color(0xFFA8603C)));
    canvas.drawPath(edge(0.86, 3), fill(const Color(0xFFC97E50)));
    canvas.drawPath(edge(0.46, 1), fill(const Color(0xFFE0A06A)));
    for (var x = 1.2; x < size.width; x += 4.3) {
      at(canvas, x, 0.72, () {
        for (var i = 0; i < 4; i++) {
          canvas.drawArc(Rect.fromCenter(center: Offset(i * 0.34, 0), width: 0.5, height: 0.8), -1.4, 2.5, false, line(const Color(0xFF8A5A3A), 0.15));
          canvas.drawArc(Rect.fromCenter(center: Offset(i * 0.34, 0), width: 0.5, height: 0.8), -1.4, 2.5, false, line(const Color(0xFFFFF3DC), 0.09));
        }
      }, sx: 0.9);
      at(canvas, x + 2.2, 0.62, () => _bone(canvas), sx: 0.5, turn: 0.4);
    }
  }

  /// Soft hills of cloud and stars that fell on them.
  void _clouds(Canvas canvas, Random rng) {
    for (var i = 0; i < size.width * 1.7; i++) {
      final o = Offset(rng.nextDouble() * size.width, 1.8 + rng.nextDouble() * (size.height - 2)), k = 0.6 + rng.nextDouble() * 0.9;
      canvas.drawPath(fluff(k, k * 0.42, 8, bump: 0.2).shift(o + const Offset(0, 0.09)), fill(const Color(0x55809FE0)));
      canvas.drawPath(fluff(k, k * 0.42, 8, bump: 0.2).shift(o), fill(i % 4 == 0 ? const Color(0xAAFFE4F4) : const Color(0xCCFFFFFF)));
    }
    for (var i = 0; i < size.width * 0.8; i++) {
      final o = Offset(rng.nextDouble() * size.width, 2 + rng.nextDouble() * (size.height - 2.4));
      solid(canvas, starPath(o, 0.13 + rng.nextDouble() * 0.07), const [Color(0xFFFFE25E), Color(0xFFFFB3D1), Color(0xFFA8D8FF)][i % 3], edge: 0.03);
    }
  }

  /// The edge of the clouds: far below is the sea.
  void _blue(Canvas canvas) {
    canvas.drawRect(Rect.fromLTWH(0, -1, size.width, 2.1), vertical(Rect.fromLTWH(0, 0, size.width, 1.2), const Color(0xFF3FA0F0), const Color(0xFFA8E0FF)));
    for (var x = 3.0; x < size.width; x += 9) {
      for (final (i, col) in const [Color(0xFFFF7A7A), Color(0xFFFFB85E), Color(0xFFFFEE7A), Color(0xFF8FE07A), Color(0xFF7AC8FF), Color(0xFFC09AFF)].indexed) {
        canvas.drawArc(Rect.fromCircle(center: Offset(x, 1.5), radius: 1.5 - i * 0.12), pi, pi, false, line(col, 0.13));
      }
    }
    for (final (row, col) in const [Color(0xFFC9DCFF), Colors.white].indexed) {
      for (var x = -0.5 + row * 0.6; x < size.width + 1; x += 1.3) {
        canvas.drawPath(fluff(0.95, 0.4, 8, bump: 0.2).shift(Offset(x, 1.12 + row * 0.2 + sin(x * 2) * 0.07)), fill(col));
      }
    }
  }

  /// The sea along the upper edge.
  void _sea(Canvas canvas) {
    Path shore(double y) {
      final p = Path()..moveTo(-1, -1)..lineTo(-1, y);
      for (var x = -1.0; x < size.width + 1; x += 1.6) {
        p.quadraticBezierTo(x + 0.4, y + 0.24 + sin(x) * 0.08, x + 0.8, y);
        p.quadraticBezierTo(x + 1.2, y - 0.16, x + 1.6, y);
      }
      return p..lineTo(size.width + 1, -1)..close();
    }

    canvas.drawPath(shore(1.42), fill(const Color(0xFFDDB673)));
    canvas.drawPath(shore(1.26), fill(Colors.white));
    canvas.drawPath(shore(1.1), vertical(Rect.fromLTWH(0, 0, size.width, 1.3), const Color(0xFF1F86D6), const Color(0xFF6FE0EE)));
    for (var x = 0.4; x < size.width; x += 1.9) {
      final y = 0.3 + (x * 7 % 5) * 0.12;
      canvas.drawPath(Path()..moveTo(x, y)..quadraticBezierTo(x + 0.3, y - 0.12, x + 0.6, y), line(const Color(0xBBFFFFFF), 0.05));
    }
  }

  void _rock(Canvas canvas, Random rng) {
    for (var i = 0; i < size.width * size.height * 2.2; i++) {
      final o = Offset(rng.nextDouble() * size.width, rng.nextDouble() * size.height), k = 0.04 + rng.nextDouble() * 0.08;
      canvas.drawOval(Rect.fromCenter(center: o, width: k * 2, height: k * 1.2), fill(i.isEven ? const Color(0x664A3548) : const Color(0x55E8C8BC)));
    }
    // Glowing cracks
    for (var i = 0; i < size.width * 0.9; i++) {
      var o = Offset(rng.nextDouble() * size.width, 1.8 + rng.nextDouble() * (size.height - 2));
      final dir = rng.nextDouble() * 6;
      final p = Path()..moveTo(o.dx, o.dy);
      for (var k = 0; k < 4; k++) {
        o += Offset.fromDirection(dir + (k.isEven ? 0.7 : -0.7), 0.24 + rng.nextDouble() * 0.2);
        p.lineTo(o.dx, o.dy);
      }
      canvas.drawPath(p, blurred(const Color(0x88FF7A2E), 0.1, 0.2));
      canvas.drawPath(p, line(const Color(0xFF4A2A38), 0.1));
      canvas.drawPath(p, line(const Color(0xFFFF9A3A), 0.045));
    }
  }

  static const _glows = [Color(0xFF8CFFD0), Color(0xFFFF9AB8), Color(0xFFE6A8FF), Color(0xFFFFE66E), Color(0xFFFFC27A), Color(0xFFFFF6C0)];

  void _caveFloor(Canvas canvas, Random rng) {
    for (var i = 0; i < size.width * size.height * 2; i++) {
      final o = Offset(rng.nextDouble() * size.width, rng.nextDouble() * size.height), k = 0.04 + rng.nextDouble() * 0.08;
      canvas.drawOval(Rect.fromCenter(center: o, width: k * 2, height: k * 1.2), fill(i.isEven ? const Color(0x55202548) : const Color(0x44DDE6FF)));
    }
    // Pools of light and little lights
    for (var i = 0; i < size.width; i++) {
      final o = Offset(rng.nextDouble() * size.width, 2 + rng.nextDouble() * (size.height - 2.4)), k = 0.5 + rng.nextDouble();
      canvas.drawOval(Rect.fromCenter(center: o, width: k * 2.4, height: k * 1.2), blurred(_glows[tone].withValues(alpha: 0.2), 0.4));
      final h = 0.12 + rng.nextDouble() * 0.12;
      if (tone == 0) {
        mushroom(canvas, o.dx, o.dy, h, const [Color(0xFF55E0B0), Color(0xFF8AA8FF)][i % 2]);
      } else if (tone == 1) {
        i % 3 == 0 ? solid(canvas, starPath(o, 0.2, inner: 0.5), const Color(0xFFFF9A7A), edge: 0.03) : at(canvas, o.dx, o.dy, () => shellSign(canvas), sx: 0.13);
      } else if (tone == 4) {
        at(canvas, o.dx, o.dy, () => _bone(canvas), sx: 0.34, turn: o.dx);
      } else if (tone == 5) {
        solid(canvas, starPath(o, 0.2), const [Color(0xFFFFE25E), Color(0xFFFFB3D1), Color(0xFFA8D8FF)][i % 3], edge: 0.03);
      } else {
        gemShard(canvas, o.dx, o.dy, h * 2, tone == 3 ? const [Color(0xFFFFD84A), Color(0xFFFFF09A), Color(0xFFFFA83E)][i % 3] : const [Color(0xFFE6A8FF), Color(0xFF8AE0FF), Color(0xFFFFB0D8)][i % 3]);
      }
    }
  }

  /// Rock with teeth along the upper edge.
  void _caveWall(Canvas canvas, Random rng) {
    Path edge(double y) {
      final p = Path()..moveTo(-1, -1)..lineTo(-1, y);
      for (var x = -1.0; x < size.width + 1; x += 0.9) {
        p.lineTo(x + 0.45, y + 0.3 + sin(x * 3) * 0.22);
        p.lineTo(x + 0.9, y - 0.1 + cos(x * 2) * 0.08);
      }
      return p..lineTo(size.width + 1, -1)..close();
    }

    canvas.drawPath(edge(1.35), blurred(const Color(0x99101430), 0.25));
    canvas.drawPath(edge(1.15), fill(shade(_dark, 0.3)));
    canvas.drawPath(edge(0.8), fill(shade(_dark, 0.55)));
    for (var x = 0.6; x < size.width; x += 1.3) {
      final o = Offset(x + rng.nextDouble() * 0.6, 0.25 + rng.nextDouble() * 0.5);
      glow(canvas, o, 0.3, 0.3, _glows[tone].withValues(alpha: 0.8));
      canvas.drawCircle(o, 0.05, fill(Colors.white));
    }
  }

  /// A river of lava along the upper edge.
  void _lava(Canvas canvas) {
    Path bank(double y) {
      final p = Path()..moveTo(-1, -1)..lineTo(-1, y);
      for (var x = -1.0; x < size.width + 1; x += 1.3) {
        p.lineTo(x + 0.5, y + 0.2 + sin(x * 2) * 0.1);
        p.lineTo(x + 1.3, y - 0.06 + cos(x) * 0.06);
      }
      return p..lineTo(size.width + 1, -1)..close();
    }

    canvas.drawPath(bank(1.4), blurred(const Color(0x99FF7A2E), 0.3));
    canvas.drawPath(bank(1.26), fill(const Color(0xFF3F2C40)));
    canvas.drawPath(bank(1.02), vertical(Rect.fromLTWH(0, 0, size.width, 1.2), const Color(0xFFE8391E), const Color(0xFFFFA52E)));
    for (var x = 0.3; x < size.width; x += 1.5) {
      final y = 0.25 + (x * 7 % 5) * 0.12;
      canvas.drawPath(Path()..moveTo(x, y)..quadraticBezierTo(x + 0.35, y - 0.14, x + 0.7, y), line(const Color(0xFFFFE27A), 0.08));
    }
  }

  double _near(ui.PathMetric m, Offset o) {
    var best = 99.0;
    for (var d = 0.0; d < m.length; d += 0.4) {
      best = min(best, (m.getTangentForOffset(d)!.position - o).distance);
    }
    return best;
  }

  Size get _pondSize => const Size(2.1, 1.15) * pondScale;
  bool _inPond(Offset o, double k) => pow((o.dx - pond.dx) / (_pondSize.width * k), 2) + pow((o.dy - pond.dy) / (_pondSize.height * k), 2) < 1;

  void _pond(Canvas canvas, Random rng) {
    Path shape(double k) => fluff(_pondSize.width * k, _pondSize.height * k, 9, bump: 0.07).shift(pond);
    canvas.drawPath(shape(1.1), fill(const [Color(0xFF6A8F3C), Color(0xFFC79A5C), Color(0xFF4A3548), Color(0xFF232B52), Color(0xFF2F5560), Color(0xFFA5713E), Color(0xFF9AB4EA)][theme.index]));
    canvas.drawPath(shape(1.05), fill(const [Color(0xFFEED9A2), Color(0xFFE6B878), Color(0xFFE8DCC8), Color(0xFFA9B2DC), Color(0xFFA7A3B8), Color(0xFFE0AE72), Colors.white][theme.index]));
    final water = shape(0.97), b = water.getBounds();
    canvas.drawPath(water, vertical(b, const Color(0xFF2C8FDC), const Color(0xFF6FD8F7)));
    canvas.save();
    canvas.clipPath(water);
    canvas.drawPath(water.shift(const Offset(0, 0.16)), line(const Color(0x88FFFFFF), 0.06));
    for (var i = 0; i < 14; i++) {
      final o = pond + Offset((rng.nextDouble() - 0.5) * 3.4 * pondScale, (rng.nextDouble() - 0.5) * 1.8 * pondScale), w = 0.2 + rng.nextDouble() * 0.4;
      canvas.drawPath(Path()..moveTo(o.dx, o.dy)..quadraticBezierTo(o.dx + w / 2, o.dy - 0.08, o.dx + w, o.dy), line(const Color(0x99E6FBFF), 0.045));
    }
    canvas.restore();
    if (theme == ZotTheme.volcano) {
      // Steam over the hot spring
      for (var i = 0; i < 9; i++) {
        canvas.drawPath(fluff(0.3 + rng.nextDouble() * 0.3, 0.16, 7, bump: 0.3).shift(pond + Offset((rng.nextDouble() - 0.5) * 3.4, (rng.nextDouble() - 0.5) * 1.4) * pondScale), blurred(const Color(0x77FFFFFF), 0.08));
      }
      return;
    }
    for (final (dx, dy, r) in const [(-1.1, 0.3, 0.3), (-0.6, 0.55, 0.22), (1.0, -0.35, 0.28)]) {
      final o = pond + Offset(dx, dy) * pondScale;
      final pad = Path()..moveTo(o.dx, o.dy)..arcTo(Rect.fromCenter(center: o, width: r * 2, height: r * 1.3), 0.4, 2 * pi - 0.7, false)..close();
      canvas.drawPath(pad.shift(const Offset(0, 0.04)), fill(const Color(0x66103A6A)));
      solid(canvas, pad, const Color(0xFF5FBF4A), edge: 0.035);
      if (r > 0.25) daisy(canvas, o.dx - 0.05, o.dy - 0.08, 0.16, const Color(0xFFFFB3D1));
    }
    for (final (dx, dy) in const [(-1.95, -0.25), (-1.8, -0.45), (1.9, 0.35), (2.05, 0.15)]) {
      final o = pond + Offset(dx, dy) * pondScale;
      canvas.drawLine(o, o + const Offset(0.04, -0.8), line(const Color(0xFF3D8F3E), 0.06));
      bar(canvas, Rect.fromLTWH(o.dx - 0.04, o.dy - 0.98, 0.16, 0.36), 0.08, const Color(0xFF8A5530), edge: 0.03);
    }
  }
}

/// Old and very big.
void _bone(Canvas c) {
  void draw(double extra, Color col) {
    c.drawLine(const Offset(-0.6, 0), const Offset(0.6, 0), line(col, 0.3 + extra));
    for (final (x, y) in const [(-0.72, -0.17), (-0.72, 0.17), (0.72, -0.17), (0.72, 0.17)]) {
      c.drawCircle(Offset(x, y), 0.22 + extra / 2, fill(col));
    }
  }

  draw(0.16, const Color(0xFF9A7A5A));
  draw(0, const Color(0xFFFFF3DC));
}

/// The tree of the area. They all carry apples.
ZotProp treeOf(ZotTheme theme, double x, double y, double s, {int seed = 1, bool full = true, int tone = 0}) => switch (theme) {
      ZotTheme.cave => _caveTree(x, y, s, seed: seed, full: full, tone: tone),
      ZotTheme.meadow => appleTree(x, y, s, seed: seed, full: full),
      ZotTheme.beach => _palm(x, y, s, seed: seed, full: full),
      ZotTheme.volcano => appleTree(x, y, s, seed: seed, full: full, leaves: const [Color(0xFFB33A3A), Color(0xFFD9542E), Color(0xFFF08A2E), Color(0xFFFFB04A)], bark: const Color(0xFF4F3A48)),
      ZotTheme.storm => appleTree(x, y, s, seed: seed, full: full, leaves: seed.isEven ? const [Color(0xFF2F5F78), Color(0xFF3F7F90), Color(0xFF57A3A0), Color(0xFF7CC5AE)] : const [Color(0xFF4F4488), Color(0xFF6A5AAE), Color(0xFF8A78CC), Color(0xFFAA9AE4)], bark: const Color(0xFF55486A)),
      ZotTheme.dino => _fernTree(x, y, s, seed: seed, full: full),
      ZotTheme.sky => appleTree(x, y, s, seed: seed, full: full, leaves: const [[Color(0xFFFFA8CC), Color(0xFFFFBEDA), Color(0xFFFFD2E6), Color(0xFFFFE6F2)], [Color(0xFF9FC4FF), Color(0xFFB6D4FF), Color(0xFFCDE2FF), Color(0xFFE6F1FF)], [Color(0xFFC6A8F4), Color(0xFFD4BCFA), Color(0xFFE2D0FF), Color(0xFFF0E6FF)]][seed % 3], bark: const Color(0xFFE8C48A)),
    };

/// Giant mushroom, coral or crystal, depending on the cave.
ZotProp _caveTree(double x, double y, double s, {required int seed, required bool full, required int tone}) => (
      y: y,
      draw: (c) => at(c, x, y, () {
            glow(c, const Offset(0.1, 0), 1.1, 0.34, const Color(0x99101430));
            switch (tone) {
              case 0:
                final col = const [Color(0xFF3FCFA0), Color(0xFF7C8CFF), Color(0xFFB07BFF)][seed % 3];
                glow(c, const Offset(0, -1.4), 1.5, 1.2, tint(col, 0.4).withValues(alpha: 0.55));
                bar(c, const Rect.fromLTRB(-0.26, -1.3, 0.26, 0.1), 0.2, const Color(0xFFE6E9FF), edge: 0.05);
                solid(c, Path()..moveTo(-1.1, -1.05)..cubicTo(-1.05, -2.4, 1.05, -2.4, 1.1, -1.05)..quadraticBezierTo(0, -0.72, -1.1, -1.05)..close(), col, edge: 0.06);
                for (final (dx, dy, r) in const [(-0.6, -1.45, 0.14), (0.1, -1.8, 0.17), (0.65, -1.4, 0.13), (-0.15, -1.3, 0.1)]) {
                  c.drawCircle(Offset(dx, dy), r, fill(const Color(0xDDF4FFFA)));
                }
              case 1:
                final col = const [Color(0xFFFF7A8A), Color(0xFFFFA25A), Color(0xFFFF8AC8)][seed % 3];
                final p = Path();
                for (final (dx, h) in const [(-0.75, 1.3), (-0.3, 1.9), (0.25, 1.6), (0.75, 1.2)]) {
                  p..moveTo(dx * 0.2, 0)..quadraticBezierTo(dx * 0.5, -h * 0.5, dx, -h)..moveTo(dx * 0.62, -h * 0.6)..quadraticBezierTo(dx * 0.6 + 0.3, -h * 0.7, dx * 0.6 + 0.36, -h * 0.95);
                }
                c.drawPath(p, line(shade(col, 0.45), 0.36));
                c.drawPath(p, line(col, 0.26));
                c.drawPath(p.shift(const Offset(-0.05, -0.02)), line(tint(col, 0.4), 0.06));
              case 4: // ribs of somebody very big
                for (final (dx, h) in const [(-0.7, 1.5), (-0.1, 1.9), (0.5, 1.6)]) {
                  final p = Path()..moveTo(dx, 0.05)..cubicTo(dx - 0.5, -h * 0.5, dx - 0.2, -h, dx + 0.55, -h);
                  c.drawPath(p, line(const Color(0xFF8A6A50), 0.32));
                  c.drawPath(p, line(const Color(0xFFFFF3DC), 0.22));
                }
                glow(c, const Offset(0.5, -0.3), 0.7, 0.6, const Color(0x99FFB04A));
                ball(c, 0.5, -0.25, 0.36, 0.34, const Color(0xFFFFA83E), edge: 0.05);
                shine(c, 0.38, -0.38, 0.09, 0.05);
              case 5: // a tree of stars
                c.drawPath(Path()..moveTo(0, 0.05)..quadraticBezierTo(-0.2, -0.8, 0, -1.4)..moveTo(-0.06, -0.7)..quadraticBezierTo(-0.5, -0.9, -0.7, -1.3)..moveTo(-0.04, -0.5)..quadraticBezierTo(0.5, -0.7, 0.7, -1.1), line(const Color(0xFF1B1C4C), 0.3));
                c.drawPath(Path()..moveTo(0, 0.05)..quadraticBezierTo(-0.2, -0.8, 0, -1.4)..moveTo(-0.06, -0.7)..quadraticBezierTo(-0.5, -0.9, -0.7, -1.3)..moveTo(-0.04, -0.5)..quadraticBezierTo(0.5, -0.7, 0.7, -1.1), line(const Color(0xFF8A92E0), 0.19));
                for (final (i, (dx, dy, r)) in const [(0.0, -1.75, 0.6), (-0.8, -1.4, 0.44), (0.8, -1.2, 0.44)].indexed) {
                  glow(c, Offset(dx, dy), r * 1.7, r * 1.7, const Color(0x88FFF3B0));
                  solid(c, starPath(Offset(dx, dy), r), const [Color(0xFFFFE25E), Color(0xFFFFB3D1), Color(0xFFA8D8FF)][(i + seed) % 3], edge: 0.055);
                }
              default:
                final col = tone == 3 ? const [Color(0xFFFFD84A), Color(0xFFFFA83E), Color(0xFFFFF09A)][seed % 3] : const [Color(0xFFB07BFF), Color(0xFF5AC8FF), Color(0xFFFF8AD0)][seed % 3];
                glow(c, const Offset(0, -0.9), 1.4, 1.4, tint(col, 0.4).withValues(alpha: 0.5));
                for (final (dx, h, a) in const [(-0.45, 1.4, -0.35), (0.5, 1.3, 0.38), (0.0, 2.1, 0.0), (-0.75, 0.8, -0.6), (0.75, 0.75, 0.65)]) {
                  at(c, dx * 0.6, 0, () => gemShard(c, 0, 0.05, h, col), turn: a);
                }
            }
            for (final (dx, dy) in const [(-0.7, -0.95), (0.05, -0.85), (0.75, -1.0)]) {
              if (!full) continue;
              ball(c, dx, dy, 0.14, 0.14, const Color(0xFFF0433F), edge: 0.035);
              shine(c, dx - 0.04, dy - 0.05, 0.035, 0.02);
            }
          }, sx: s * 0.95),
    );

/// A crystal of height [h] that grows from the point.
void gemShard(Canvas c, double x, double y, double h, Color col) => at(c, x, y, () {
      solid(c, polygon(const [Offset(-0.13, 0), Offset(-0.18, -0.68), Offset(0, -1), Offset(0.18, -0.68), Offset(0.13, 0)]), col, edge: 0.05);
      c.drawPath(polygon(const [Offset(-0.12, -0.64), Offset(0, -0.88), Offset(-0.02, -0.1), Offset(-0.09, -0.1)]), fill(const Color(0x99FFFFFF)));
    }, sx: h);

ZotProp _palm(double x, double y, double s, {int seed = 1, bool full = true}) => (
      y: y,
      draw: (c) => at(c, x, y, () {
            final lean = seed.isEven ? 0.3 : -0.3;
            glow(c, const Offset(0.1, 0), 1.0, 0.3, const Color(0x88604018));
            final trunk = Path()..moveTo(0, 0)..quadraticBezierTo(-lean * 0.7, -1.0, lean, -1.75);
            c.drawPath(trunk, line(const Color(0xFF6B4427), 0.4));
            c.drawPath(trunk, line(const Color(0xFFC08A52), 0.3));
            final m = trunk.computeMetrics().first;
            for (var d = 0.15; d < m.length; d += 0.2) {
              final o = m.getTangentForOffset(d)!.position;
              c.drawLine(o + const Offset(-0.12, 0.03), o + const Offset(0.12, 0.03), line(const Color(0xFF8A5A30), 0.045));
            }
            for (final (a, h, dark) in const [(-2.0, 1.0, true), (2.0, 1.0, true), (-1.4, 1.15, false), (1.4, 1.15, false), (-0.75, 1.0, true), (0.75, 1.0, true), (0.0, 0.85, false)]) {
              at(c, lean, -1.75, () {
                final g = dark ? const Color(0xFF3F9E45) : const Color(0xFF62C24C);
                solid(c, Path()..moveTo(-0.06, 0)..cubicTo(-0.34, -h * 0.4, -0.24, -h * 0.85, 0.1, -h)..cubicTo(0.24, -h * 0.7, 0.22, -h * 0.3, 0.06, 0)..close(), g, edge: 0.045);
                for (final k in const [0.3, 0.5, 0.7]) {
                  c.drawLine(Offset(0, -h * k), Offset(-0.17, -h * k + 0.1), line(shade(g, 0.35), 0.03));
                  c.drawLine(Offset(0.02, -h * k), Offset(0.17, -h * k + 0.12), line(shade(g, 0.35), 0.03));
                }
              }, turn: a);
            }
            for (final (dx, dy) in const [(-0.2, 0.12), (0.2, 0.14), (0.0, 0.26)]) {
              if (!full) continue;
              ball(c, lean + dx, -1.75 + dy, 0.15, 0.15, const Color(0xFFF0433F), edge: 0.035);
              shine(c, lean + dx - 0.05, -1.75 + dy - 0.05, 0.04, 0.025);
            }
          }, sx: s),
    );

/// Fern as high as a tree, like in the time of the dinosaurs.
ZotProp _fernTree(double x, double y, double s, {int seed = 1, bool full = true}) => (
      y: y,
      draw: (c) => at(c, x, y, () {
            glow(c, const Offset(0.1, 0), 1.1, 0.32, const Color(0x88404018));
            solid(c, Path()..moveTo(-0.34, 0.06)..quadraticBezierTo(-0.1, -0.8, -0.2, -1.6)..lineTo(0.2, -1.6)..quadraticBezierTo(0.12, -0.8, 0.38, 0.06)..quadraticBezierTo(0, 0.16, -0.34, 0.06)..close(), const Color(0xFF8A6238), edge: 0.05);
            for (var i = 0; i < 6; i++) {
              c.drawArc(Rect.fromCenter(center: Offset(0, -0.2 - i * 0.22), width: 0.4, height: 0.2), 0.3, pi - 0.6, false, line(const Color(0xFF5F4022), 0.05));
            }
            for (final (a, h, dark) in const [(-1.9, 1.15, true), (1.9, 1.15, true), (-1.35, 1.3, false), (1.35, 1.3, false), (-0.8, 1.1, true), (0.8, 1.1, true), (-0.28, 0.95, false), (0.28, 0.95, false)]) {
              final g = dark ? const Color(0xFF4F9238) : const Color(0xFF74B848);
              at(c, 0, -1.6, () {
                for (var k = 1; k <= 8; k++) {
                  final o = Offset(0, -h * k / 8.5), l = 0.34 * sin(k / 9.2 * pi) + 0.08;
                  for (final side in const [-1.0, 1.0]) {
                    leaf(c, o.dx, o.dy + 0.06, l, side * 1.15, g, wide: 0.42);
                  }
                }
                c.drawLine(Offset.zero, Offset(0, -h), line(shade(g, 0.4), 0.06));
              }, turn: a);
            }
            for (final (dx, dy) in const [(-0.24, 0.1), (0.24, 0.12), (0.0, 0.26)]) {
              if (!full) continue;
              ball(c, dx, -1.6 + dy, 0.15, 0.15, const Color(0xFFF0433F), edge: 0.035);
              shine(c, dx - 0.05, -1.65 + dy, 0.04, 0.025);
            }
          }, sx: s),
    );

ZotProp chest(double x, double y, {required bool open, double time = 0}) => (
      y: y,
      draw: (c) => at(c, x, y - 0.42, () {
            glow(c, const Offset(0, 0.85), 1.1, 0.35, const Color(0x88203818));
            if (!open) glow(c, Offset.zero, 1.7, 1.5, Color.fromRGBO(255, 230, 120, 0.45 + sin(time * 4) * 0.2));
            chestSign(c, open: open);
          }, sx: 0.5),
    );

ZotProp healFlower(double x, double y, {required bool open, double time = 0}) => (
      y: y,
      draw: (c) => at(c, x, y - 0.75, () {
            if (open) glow(c, const Offset(0, -0.2), 1.5, 1.5, Color.fromRGBO(255, 170, 210, 0.5 + sin(time * 4) * 0.15));
            at(c, 0, 0.95, () {
              c.translate(0, -0.95);
              flowerSign(c, open: open);
            }, turn: sin(time * 2) * 0.05);
          }, sx: 0.85),
    );

/// Points to the next area.
ZotProp waySign(double x, double y, ZotArea to, {bool left = false}) => (
      y: y,
      draw: (c) => at(c, x, y, () {
            glow(c, Offset.zero, 0.7, 0.22, const Color(0x88203818));
            bar(c, const Rect.fromLTRB(-0.09, -1.5, 0.09, 0.05), 0.05, const Color(0xFF9A6A3F), edge: 0.045);
            at(c, 0, -1.25, () => solid(c, polygon(const [Offset(-0.8, -0.42), Offset(0.6, -0.42), Offset(1.05, 0), Offset(0.6, 0.42), Offset(-0.8, 0.42)]), const Color(0xFFD9A05E), edge: 0.05), sx: left ? -1 : 1, sy: 1);
            at(c, left ? 0.12 : -0.12, -1.25, () => areaSign(c, to.theme, to.index), sx: 0.36);
          }),
    );

ZotProp appleTree(double x, double y, double s, {int seed = 1, bool full = true, List<Color> leaves = const [Color(0xFF3F9E45), Color(0xFF55B649), Color(0xFF6FCB4F), Color(0xFF7FD657)], Color bark = const Color(0xFF9A6A3F)}) => (
      y: y,
      draw: (c) => at(c, x, y, () {
            glow(c, const Offset(0.1, 0), 1.25, 0.38, const Color(0x88203818));
            solid(c, Path()..moveTo(-0.2, -0.9)..cubicTo(-0.12, -0.4, -0.2, -0.1, -0.42, 0.06)..quadraticBezierTo(0, 0.16, 0.42, 0.06)..cubicTo(0.2, -0.1, 0.12, -0.4, 0.2, -0.9)..close(), bark, edge: 0.05);
            c.drawLine(const Offset(-0.05, -0.6), const Offset(-0.08, -0.15), line(const Color(0xFF6B4427), 0.04));
            for (final (dx, dy, r, col) in [(-0.55, -1.25, 0.62, leaves[0]), (0.58, -1.25, 0.62, leaves[0]), (0.0, -1.35, 0.78, leaves[1]), (-0.2, -1.85, 0.58, leaves[2]), (0.3, -1.75, 0.5, leaves[3])]) {
              solid(c, fluff(r, r * 0.82, 11, bump: 0.12, turn: dx).shift(Offset(dx, dy)), col, edge: 0.05);
            }
            final rng = Random(seed);
            for (var i = 0; i < 30; i++) {
              final a = rng.nextDouble() * 2 * pi, k = sqrt(rng.nextDouble());
              final o = Offset(cos(a) * 0.95 * k, -1.5 + sin(a) * 0.72 * k);
              c.drawArc(Rect.fromCenter(center: o, width: 0.17, height: 0.13), pi, pi, false, line(i.isEven ? tint(leaves[3], 0.45).withValues(alpha: 0.6) : shade(leaves[0], 0.35).withValues(alpha: 0.47), 0.035));
            }
            for (final (dx, dy) in const [(-0.6, -1.15), (0.1, -1.2), (0.62, -1.4), (-0.25, -1.75), (0.35, -1.95)]) {
              if (!full) continue;
              ball(c, dx, dy, 0.12, 0.12, const Color(0xFFF0433F), edge: 0.03);
              shine(c, dx - 0.04, dy - 0.04, 0.03, 0.02);
            }
          }, sx: s),
    );

ZotProp berryBush(double x, double y, double s, {bool full = true, ZotTheme theme = ZotTheme.meadow}) => (
      y: y,
      draw: (c) => at(c, x, y, () {
            glow(c, const Offset(0.05, -0.02), 0.85, 0.24, const Color(0x88203818));
            for (final (dx, dy, r, col) in [(-0.36, -0.28, 0.36, _bush[theme.index]), (0.38, -0.28, 0.36, _bush[theme.index]), (0.0, -0.42, 0.46, tint(_bush[theme.index], 0.15))]) {
              solid(c, fluff(r, r * 0.84, 9, bump: 0.14).shift(Offset(dx, dy)), col, edge: 0.045);
            }
            for (final (dx, dy) in const [(-0.42, -0.3), (-0.12, -0.56), (0.18, -0.36), (0.46, -0.34), (-0.1, -0.2)]) {
              if (!full) continue;
              glow(c, Offset(dx, dy), 0.2, 0.2, const Color(0x99FFD0F0));
              berry(c, Offset(dx, dy), 0.1);
            }
          }, sx: s),
    );

void berry(Canvas c, Offset o, double r) {
  for (final (dx, dy) in const [(-0.55, 0.1), (0.55, 0.1), (0.0, 0.65), (0.0, -0.4)]) {
    ball(c, o.dx + dx * r, o.dy + dy * r, r * 0.72, r * 0.72, const Color(0xFFE0409A), edge: r * 0.18);
    c.drawCircle(o + Offset(dx * r - r * 0.22, dy * r - r * 0.24), r * 0.17, fill(const Color(0xDDFFFFFF)));
  }
  leaf(c, o.dx, o.dy - r * 0.8, r * 1.1, 0.9, const Color(0xFF5CC24A), wide: 0.5);
}

const _bush = [Color(0xFF3F9E45), Color(0xFF6FAE3F), Color(0xFFB8503A), Color(0xFF3F8F9A), Color(0xFF4A6F9A), Color(0xFF7A9A3A), Color(0xFFA8C4F8)];
const _grasses = [
  [Color(0xFF3F9E45), Color(0xFF57B94A), Color(0xFF7FD657), Color(0xFF2F8A44)],
  [Color(0xFF8FB04A), Color(0xFFB7C75A), Color(0xFFDDD67A), Color(0xFF6F9A42)],
  [Color(0xFFC9442E), Color(0xFFE8702E), Color(0xFFFFA63E), Color(0xFF9A2F3A)],
  [Color(0xFF3F9FA8), Color(0xFF5AC8C0), Color(0xFF9AF0D8), Color(0xFF3A6FA0)],
  [Color(0xFF3F7F90), Color(0xFF6A5AAE), Color(0xFF7CC5AE), Color(0xFF34597A)],
  [Color(0xFF6F9A3A), Color(0xFF93B84A), Color(0xFFC4CF62), Color(0xFF5A7F34)],
  [Color(0xFFFFB3D8), Color(0xFFB8D4FF), Color(0xFFFFFFFF), Color(0xFFCDB6FA)],
];

/// Grass so high that figures stand up to the hips in it.
ZotProp tallGrass(double x, double y, double w, {double time = 0, int seed = 1, ZotTheme theme = ZotTheme.meadow}) => (
      y: y,
      draw: (c) {
        final rng = Random(seed);
        final n = (w * 11).round();
        for (var i = 0; i < n; i++) {
          final dx = x - w / 2 + w * i / n + rng.nextDouble() * 0.08, h = 0.42 + rng.nextDouble() * 0.3;
          final lean = (rng.nextDouble() - 0.5) * 0.3 + sin(time * 2 + dx * 2) * 0.06, dy = y + rng.nextDouble() * 0.12;
          final col = _grasses[theme.index][rng.nextInt(4)];
          c.drawPath(
            Path()..moveTo(dx - 0.06, dy)..quadraticBezierTo(dx - 0.04, dy - h * 0.6, dx + lean, dy - h)..quadraticBezierTo(dx + 0.08, dy - h * 0.5, dx + 0.07, dy)..close(),
            fill(col),
          );
        }
      },
    );

ZotProp stone(double x, double y, double s, {ZotTheme theme = ZotTheme.meadow}) => (
      y: y,
      draw: (c) => at(c, x, y, () {
            glow(c, const Offset(0.05, 0), 0.62, 0.18, const Color(0x88203818));
            solid(c, Path()..moveTo(-0.5, 0.02)..cubicTo(-0.55, -0.35, -0.2, -0.56, 0.05, -0.52)..cubicTo(0.4, -0.5, 0.56, -0.2, 0.5, 0.02)..quadraticBezierTo(0, 0.12, -0.5, 0.02)..close(), const [Color(0xFFB6BECC), Color(0xFFD9C3A8), Color(0xFF6A5A70), Color(0xFF6A74A8), Color(0xFF7C84A0), Color(0xFFC48A62), Color(0xFFF4F7FF)][theme.index], edge: 0.05);
            c.drawPath(Path()..moveTo(0.1, -0.4)..lineTo(0.02, -0.22)..lineTo(0.14, -0.1), line(const [Color(0xFF7C8598), Color(0xFFA08468), Color(0xFFFF9A3A), Color(0xFFB8F0FF), Color(0xFFFFE25E), Color(0xFF8A5A3A), Color(0xFFA8C0F0)][theme.index], 0.035));
            if (theme == ZotTheme.meadow) solid(c, fluff(0.26, 0.1, 7, bump: 0.25).shift(const Offset(-0.12, -0.44)), const Color(0xFF7CC043), edge: 0.035);
          }, sx: s),
    );

/// The place where the figures rest.
ZotProp campfire(double x, double y, double s, double time) => (
      y: y,
      draw: (c) => at(c, x, y, () {
            glow(c, const Offset(0, -0.2), 1.9, 1.3, Color.fromRGBO(255, 190, 80, 0.5 + sin(time * 6) * 0.06));
            for (var i = 0; i < 9; i++) {
              final a = i * 2 * pi / 9;
              ball(c, cos(a) * 0.62, sin(a) * 0.27, 0.15, 0.11, const Color(0xFFB6BECC), edge: 0.035);
            }
            for (final t in const [-0.35, 0.35]) {
              at(c, 0, -0.03, () {
                bar(c, const Rect.fromLTRB(-0.48, -0.09, 0.48, 0.09), 0.09, const Color(0xFF9A6A3F), edge: 0.04);
                ball(c, 0.46, 0, 0.06, 0.09, const Color(0xFFF3CF92), edge: 0.025);
              }, turn: t);
            }
            flame(c, -0.16, 0, 0.62, time + 1, halo: false);
            flame(c, 0.18, 0, 0.55, time + 2, halo: false);
            flame(c, 0, 0.02, 0.95, time, halo: false);
          }, sx: s),
    );

/// Barrier in front of an area that does not exist yet. [shake] from 0 to 1.
ZotProp barrier(double x, double y, double s, {double shake = 0}) => (
      y: y,
      draw: (c) => at(c, x, y, () {
            glow(c, Offset.zero, 0.5, 1.6, const Color(0x66203818));
            for (final dy in const [-1.1, 0.0, 1.1]) {
              bar(c, Rect.fromLTRB(-0.12, dy - 1.0, 0.12, dy + 0.06), 0.06, const Color(0xFF9A6A3F), edge: 0.045);
            }
            at(c, sin(shake * 30) * 0.08 * (1 - shake), 0, () {
              for (final up in const [0.86, 0.42]) {
                for (var i = 0; i < 6; i++) {
                  final y0 = -1.5 + i * 0.45;
                  bar(c, Rect.fromLTRB(-0.17, y0 - up, 0.17, y0 + 0.45 - up), 0.04, i.isEven ? const Color(0xFFF0483F) : Colors.white, edge: 0.03);
                }
              }
            });
            for (final dy in const [-0.6, 0.75]) {
              solid(c, polygon([Offset(-0.95, dy), Offset(-0.62, dy - 0.75), Offset(-0.5, dy - 0.75), Offset(-0.17, dy)]), const Color(0xFFFF8F2E), edge: 0.04);
              solid(c, polygon([Offset(-0.83, dy - 0.27), Offset(-0.74, dy - 0.48), Offset(-0.38, dy - 0.48), Offset(-0.29, dy - 0.27)]), Colors.white, edge: 0.02);
              bar(c, Rect.fromLTRB(-1.05, dy - 0.05, -0.07, dy + 0.08), 0.05, const Color(0xFFE0702B), edge: 0.035);
            }
          }, sx: s),
    );

/// Earth that glitters: dig here. [found] leaves a hole.
ZotProp digSpot(double x, double y, {required bool found, double time = 0}) => (
      y: y - 0.3,
      draw: (c) {
        solid(c, fluff(0.52, 0.24, 9, bump: 0.12).shift(Offset(x, y)), const Color(0xFFB98B52), edge: 0.04);
        c.drawOval(Rect.fromCenter(center: Offset(x, y - 0.01), width: 0.62, height: 0.26), fill(Color(found ? 0xFF4A2F20 : 0xFFD9AE72)));
        if (found) return;
        for (final (dx, dy, turn) in const [(0.0, -0.06, 0.785), (0.0, -0.06, -0.785)]) {
          at(c, x + dx, y + dy, () => c.drawLine(const Offset(-0.17, 0), const Offset(0.17, 0), line(const Color(0xFFE0452E), 0.09)), turn: turn);
        }
        for (var i = 0; i < 4; i++) {
          final k = max(0.0, sin(time * 3 + i * 1.6));
          if (k > 0.05) c.drawPath(starPath(Offset(x + sin(i * 2.2) * 0.5, y - 0.35 - cos(i * 1.4).abs() * 0.4), 0.2 * k, points: 4, inner: 0.3), fill(const Color(0xFFFFF3A8)));
        }
      },
    );

/// Stone with a puzzle on it.
ZotProp puzzleStone(double x, double y, {required bool solved, double time = 0}) => (
      y: y,
      draw: (c) => at(c, x, y, () {
            glow(c, const Offset(0, 0), 0.9, 0.26, const Color(0x88203818));
            if (!solved) glow(c, const Offset(0, -0.75), 1.15, 1.15, Color.fromRGBO(200, 150, 255, 0.5 + sin(time * 4) * 0.2));
            solid(c, Path()..moveTo(-0.62, 0.06)..lineTo(-0.56, -0.95)..cubicTo(-0.5, -1.6, 0.5, -1.6, 0.56, -0.95)..lineTo(0.62, 0.06)..quadraticBezierTo(0, 0.16, -0.62, 0.06)..close(), const Color(0xFFAEB6CC), edge: 0.06);
            c.drawCircle(const Offset(0, -0.8), 0.42, fill(const Color(0xFF6C7490)));
            at(c, 0, -0.8, () => puzzleSign(c, solved ? const Color(0xFF55C94F) : const Color(0xFFB07BFF)), sx: 0.32 * (solved ? 1 : 1 + sin(time * 4) * 0.06));
          }, sx: 1.05),
    );

/// What only a friend of the right element can clear away. [gone] from 0 to 1.
void _obstacle(Canvas c, ZotElement need, double time, double gone) {
  final k = 1 - gone;
  switch (need) {
    case ZotElement.fire: // thorns, burn away
      for (var i = 0; i < 7; i++) {
        final a = i * 0.95, o = Offset(sin(a) * 0.35, -0.55 + cos(a) * 0.3);
        final p = Path()..moveTo(o.dx - 0.7 * k, o.dy + sin(a * 2) * 0.35)..quadraticBezierTo(o.dx, o.dy - 0.75 * k, o.dx + 0.7 * k, o.dy + cos(a * 2) * 0.35);
        c.drawPath(p, line(const Color(0xFF2F4A2A), 0.16 * k));
        c.drawPath(p, line(const Color(0xFF6B8F3E), 0.09 * k));
        for (final m in p.computeMetrics()) {
          for (var d = 0.15; d < m.length; d += 0.3) {
            final t = m.getTangentForOffset(d)!;
            c.drawPath(polygon([t.position + t.vector * 0.06, t.position - t.vector * 0.06, t.position + Offset(-t.vector.dy, t.vector.dx) * 0.2 * k]), fill(const Color(0xFFD8344A)));
          }
        }
      }
      if (gone > 0) flame(c, 0, 0, 1.6 * sin(gone * pi), time);
    case ZotElement.water: // flames, are put out
      for (final (x, h) in const [(-0.55, 0.9), (0.55, 0.9), (-0.2, 1.3), (0.25, 1.2)]) {
        if (k > 0.05) flame(c, x, 0.05, h * k, time + x * 3);
      }
      if (gone > 0) {
        for (var i = 0; i < 5; i++) {
          c.drawPath(fluff(0.3, 0.2, 7, bump: 0.3).shift(Offset(sin(i * 2.0) * 0.6, -0.4 - gone * 1.2 - i * 0.1)), fill(Colors.white.withValues(alpha: 0.7 * k)));
        }
      }
    case ZotElement.leaf: // heavy rocks, roots lift them away
      for (final (x, y, r) in const [(-0.45, -0.25, 0.46), (0.45, -0.22, 0.44), (0.02, -0.75, 0.46)]) {
        final far = Offset(x * (1 + gone * 1.6), y - sin(gone * pi) * 0.8);
        if (k > 0.05) ball(c, far.dx, far.dy, r * k, r * 0.86 * k, const Color(0xFF8A8FA8), edge: 0.06);
      }
      leaf(c, -0.06, -0.1, 0.3 + gone * 1.3, -0.4, const Color(0xFF7FD657), wide: 0.5);
      leaf(c, 0.06, -0.1, 0.3 + gone * 1.3, 0.4, const Color(0xFF7FD657), wide: 0.5);
    case ZotElement.bolt: // an iron door with a dark lamp, wants power
      final lit = gone > 0;
      for (final s in const [-1.0, 1.0]) {
        if (k < 0.03) continue;
        final x = s * (0.36 + gone * 0.7);
        bar(c, Rect.fromLTRB(x - 0.36 * k, -1.3, x + 0.36 * k, 0.05), 0.06 * k, const Color(0xFF7C88A8), edge: 0.05);
        for (final dy in const [-1.1, -0.15]) {
          c.drawCircle(Offset(x, dy), 0.06 * k, fill(const Color(0xFF454F6E)));
        }
      }
      if (k > 0.03) {
        if (lit) glow(c, const Offset(0, -0.7), 1.2, 1.2, Color.fromRGBO(255, 235, 110, k));
        ball(c, 0, -0.7, 0.27 * k, 0.27 * k, lit ? const Color(0xFFFFE25E) : const Color(0xFF454F6E), edge: 0.05);
      }
    case ZotElement.stone: // water shoots out of the ground, a rock closes the hole
      for (var i = 0; i < 9; i++) {
        final t = (time * 0.9 + i / 9) % 1, side = (i % 3 - 1) * 0.55;
        if (k > 0.05) waterDrop(c, side * t * 1.3, -sin(t * pi) * 1.5 * k, 0.17 * k);
      }
      if (k > 0.05) solid(c, Path()..moveTo(-0.26, 0.05)..quadraticBezierTo(-0.14, -0.7 * k, -0.4, -1.25 * k)..quadraticBezierTo(0, -1.65 * k, 0.4, -1.25 * k)..quadraticBezierTo(0.14, -0.7 * k, 0.26, 0.05)..close(), const Color(0xFF6CC6F8), edge: 0.05);
      if (gone > 0) ball(c, 0, -1.6 + min(1, gone * 1.6) * 1.45, 0.44, 0.38, const Color(0xFF8A8FA8), edge: 0.06);
  }
}

/// A treasure behind an obstacle, or the way into a cave.
ZotProp gateOf(double x, double y, ZotElement need, {required bool cave, required double gone, double time = 0}) => (
      y: y,
      draw: (c) => at(c, x, y, () {
            glow(c, Offset.zero, 1.2, 0.34, const Color(0x88203818));
            if (cave) {
              solid(c, Path()..moveTo(-1.3, 0.1)..cubicTo(-1.4, -1.1, -0.8, -2.1, 0, -2.1)..cubicTo(0.9, -2.1, 1.4, -1.0, 1.3, 0.1)..close(), const Color(0xFF8D93B0), edge: 0.07);
              for (final (dx, dy, r) in const [(-0.95, -0.5, 0.2), (0.9, -0.9, 0.24), (-0.5, -1.65, 0.2)]) {
                c.drawOval(Rect.fromCenter(center: Offset(dx, dy), width: r * 2, height: r * 1.3), fill(const Color(0xFF737A9A)));
              }
              solid(c, Path()..moveTo(-0.72, 0.1)..cubicTo(-0.8, -1.7, 0.8, -1.7, 0.72, 0.1)..close(), const Color(0xFF1C2148), edge: 0.06);
              glow(c, const Offset(0, -0.4), 0.7, 0.8, const Color(0x888CFFE0));
              gemShard(c, -0.36, 0.04, 0.6, const Color(0xFFB07BFF));
              gemShard(c, 0.4, 0.04, 0.46, const Color(0xFF5AC8FF));
            } else {
              at(c, 0, -0.42, () => chestSign(c, open: gone >= 1), sx: 0.5);
            }
            if (gone < 1) _obstacle(c, need, time, gone);
            if (gone == 0) elementSign(c, need, Offset(0, (cave ? -2.4 : -1.75) + sin(time * 3) * 0.06), 0.3);
          }),
    );
