import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../logic/gang_engine.dart';
import '../logic/gang_track.dart';
import '../models/gang_levels.dart';
import '../models/gang_types.dart';
import 'gang_brush.dart';

class GangWorldColors {
  final Color light, dark, path, pathEdge, frame;
  const GangWorldColors(this.light, this.dark, this.path, this.pathEdge, this.frame);

  static GangWorldColors of(GangWorld world) => const [
        GangWorldColors(Color(0xFFA5E667), Color(0xFF55B148), Color(0xFFEBCB92), Color(0xFF9A6B3C), Color(0xFF3E8E45)),
        GangWorldColors(Color(0xFFFFEBB4), Color(0xFFEDBE6B), Color(0xFF45C6E8), Color(0xFFFFF7E0), Color(0xFF2C93BE)),
        GangWorldColors(Color(0xFFFFFFFF), Color(0xFFBBD8F3), Color(0xFF8EC4EE), Color(0xFFFFFFFF), Color(0xFF5F92C9)),
        GangWorldColors(Color(0xFF8E7BD6), Color(0xFF4A3B93), Color(0xFFD9CBFF), Color(0xFF2D2163), Color(0xFF30246B)),
      ][world.index];
}

/// The landscape of a level. It has thousands of details, so it is drawn only
/// once into a picture.
class GangGround extends StatefulWidget {
  final GangLevel level;
  const GangGround(this.level, {super.key});

  @override
  State<GangGround> createState() => _GangGroundState();
}

class _GangGroundState extends State<GangGround> {
  ui.Image? _image;
  Object? _key;

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) {
          final width = (box.maxWidth * MediaQuery.devicePixelRatioOf(context)).clamp(320.0, 2000.0).round();
          final key = (widget.level.number, width);
          if (key != _key) {
            _key = key;
            _image?.dispose();
            final recorder = ui.PictureRecorder();
            final canvas = Canvas(recorder)..scale(width / GangEngine.width);
            paintGangGround(canvas, widget.level);
            final picture = recorder.endRecording();
            _image = picture.toImageSync(width, (width * GangEngine.height / GangEngine.width).round());
            picture.dispose();
          }
          return RawImage(image: _image, fit: BoxFit.fill, filterQuality: FilterQuality.medium);
        },
      );
}

/// Draws the ground in field units (16 x 10).
void paintGangGround(Canvas canvas, GangLevel level) => _Ground(canvas, level).paint();

class _Ground {
  final Canvas canvas;
  final GangLevel level;
  final GangTrack track;
  final Random rng;
  final GangWorldColors colors;
  _Ground(this.canvas, this.level)
      : track = GangTrack(level.path),
        rng = Random(level.number * 7),
        colors = GangWorldColors.of(level.world);

  static const _field = Rect.fromLTWH(0, 0, GangEngine.width, GangEngine.height);

  double _r(double from, double to) => from + rng.nextDouble() * (to - from);
  Offset _anywhere() => Offset(_r(0, 16), _r(0, 10));
  double _away(Offset o) => track.distanceTo(Point(o.dx, o.dy));

  Paint _blurred(Color c, double sigma, [double? stroke]) {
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

  void paint() {
    canvas.save();
    canvas.clipRect(_field);
    canvas.drawRect(
      _field,
      Paint()..shader = ui.Gradient.radial(const Offset(5, 2.5), 14, [colors.light, Color.lerp(colors.light, colors.dark, 0.55)!, colors.dark], const [0, 0.5, 1]),
    );
    for (var i = 0; i < 26; i++) {
      canvas.drawOval(
        Rect.fromCenter(center: _anywhere(), width: _r(1.5, 4.5), height: _r(0.8, 2)),
        _blurred((i.isEven ? colors.dark : colors.light).withValues(alpha: 0.4), 0.3),
      );
    }
    _texture();
    _way();
    _smallThings();
    _border();
    // Darker towards the edges
    canvas.drawRect(
      _field,
      Paint()..shader = ui.Gradient.radial(const Offset(8, 5), 10.5, [const Color(0x00000000), const Color(0x00000000), const Color(0x55201040)], const [0, 0.68, 1]),
    );
    canvas.restore();
  }

  void _texture() {
    switch (level.world) {
      case GangWorld.meadow:
        for (var i = 0; i < 1500; i++) {
          final o = _anywhere(), h = _r(0.08, 0.2);
          final c = Color.lerp(colors.light, colors.dark, rng.nextDouble())!;
          canvas.drawLine(o, o + Offset(_r(-0.06, 0.06), -h), line(i % 5 == 0 ? tint(c, 0.25) : shade(c, 0.1), 0.035));
        }
      case GangWorld.beach:
        for (var i = 0; i < 1300; i++) {
          canvas.drawCircle(_anywhere(), _r(0.012, 0.035), fill(i.isEven ? const Color(0x66B98238) : const Color(0x99FFFFFF)));
        }
        for (var i = 0; i < 46; i++) {
          final o = _anywhere(), w = _r(0.5, 1.4);
          final ripple = Path()..moveTo(o.dx, o.dy)..quadraticBezierTo(o.dx + w / 2, o.dy - 0.14, o.dx + w, o.dy);
          canvas.drawPath(ripple, line(const Color(0x44B98238), 0.045));
          canvas.drawPath(ripple.shift(const Offset(0, 0.045)), line(const Color(0x77FFFFFF), 0.035));
        }
      case GangWorld.snow:
        for (var i = 0; i < 60; i++) {
          final o = _anywhere(), w = _r(0.6, 1.8);
          final drift = Path()..moveTo(o.dx, o.dy)..quadraticBezierTo(o.dx + w / 2, o.dy - 0.25, o.dx + w, o.dy);
          canvas.drawPath(drift, _blurred(const Color(0x665E92C8), 0.05, 0.08));
        }
        for (var i = 0; i < 260; i++) {
          canvas.drawCircle(_anywhere(), _r(0.012, 0.04), fill(i % 3 == 0 ? const Color(0xAA8FC8F5) : Colors.white));
        }
      case GangWorld.moon:
        for (var i = 0; i < 900; i++) {
          canvas.drawCircle(_anywhere(), _r(0.012, 0.04), fill(i.isEven ? const Color(0x55251A55) : const Color(0x55D5C8FF)));
        }
        for (var i = 0; i < 26; i++) {
          final o = _anywhere();
          if (_away(o) > 1) _crater(o, _r(0.16, 0.42));
        }
    }
  }

  void _crater(Offset o, double r) {
    final rect = Rect.fromCenter(center: o, width: r * 2.5, height: r * 1.7);
    canvas.drawOval(rect, fill(const Color(0xFFA898E8)));
    canvas.drawOval(rect.deflate(r * 0.16), Paint()..shader = ui.Gradient.linear(rect.topCenter, rect.bottomCenter, [const Color(0xFF2E2268), const Color(0xFF7362BE)]));
  }

  void _way() {
    final path = Path()..addPolygon([for (final p in track.points) Offset(p.x, p.y)], false);
    const w = GangEngine.trackHalf * 2;
    Paint stroke(Color c, double width) => line(c, width);

    canvas.drawPath(path.shift(const Offset(0.05, 0.12)), _blurred(const Color(0x66301848), 0.12, w + 0.3));
    canvas.drawPath(path, stroke(shade(colors.pathEdge, level.world == GangWorld.meadow || level.world == GangWorld.moon ? 0.2 : 0.12), w + 0.24));
    canvas.drawPath(path, stroke(colors.pathEdge, w + 0.12));
    canvas.drawPath(path, stroke(shade(colors.path, 0.22), w - 0.02));
    canvas.drawPath(path, _blurred(colors.path, 0.06, w - 0.2));
    canvas.drawPath(path.shift(const Offset(-0.02, -0.03)), _blurred(tint(colors.path, 0.45).withValues(alpha: 0.75), 0.12, w * 0.45));

    // Surface
    for (var d = 0.0; d < track.length; d += 0.13) {
      final p = track.at(d);
      final o = Offset(p.x + _r(-0.36, 0.36), p.y + _r(-0.36, 0.36));
      switch (level.world) {
        case GangWorld.meadow:
          final r = _r(0.03, 0.09);
          canvas.drawOval(Rect.fromCenter(center: o + const Offset(0.01, 0.02), width: r * 2.4, height: r * 1.6), fill(const Color(0x668A5A2E)));
          canvas.drawOval(Rect.fromCenter(center: o, width: r * 2.2, height: r * 1.4), fill(const Color(0xAAF9E3B8)));
        case GangWorld.beach:
          if (rng.nextInt(3) == 0) {
            canvas.drawPath(Path()..moveTo(o.dx - 0.14, o.dy)..quadraticBezierTo(o.dx - 0.07, o.dy - 0.09, o.dx, o.dy)..quadraticBezierTo(o.dx + 0.07, o.dy - 0.09, o.dx + 0.14, o.dy), line(const Color(0xAAFFFFFF), 0.035));
          }
        case GangWorld.snow:
          if (rng.nextInt(4) == 0) {
            canvas.drawLine(o, o + Offset(_r(0.12, 0.3), _r(-0.14, -0.05)), line(const Color(0xBBFFFFFF), 0.04));
          }
        case GangWorld.moon:
          canvas.drawCircle(o, _r(0.015, 0.045), fill(i3() ? const Color(0xFFFFF2A8) : const Color(0xCCFFFFFF)));
      }
    }

    // Stones, foam, snow heaps or crystals along both sides
    for (var d = 0.1; d < track.length - 0.8; d += _r(0.24, 0.5)) {
      final a = track.at(max(0, d - 0.05)), b = track.at(d + 0.05);
      final n = Offset(-(b.y - a.y), b.x - a.x) / a.distanceTo(b);
      for (final side in const [-1.0, 1.0]) {
        final o = Offset(b.x, b.y) + n * side * (GangEngine.trackHalf + 0.08 + _r(-0.03, 0.04));
        // Where the way crosses itself nothing may lie on it
        if (_away(o) < GangEngine.trackHalf - 0.02) continue;
        final r = _r(0.07, 0.14);
        switch (level.world) {
          case GangWorld.meadow:
            if (rng.nextInt(3) == 0) {
              _tuft(o, 0.24);
            } else {
              canvas.drawOval(Rect.fromCenter(center: o + const Offset(0.03, 0.05), width: r * 2.5, height: r * 1.8), fill(const Color(0x55301848)));
              ball(canvas, o.dx, o.dy, r * 1.2, r * 0.9, i3() ? const Color(0xFFCFC6BA) : const Color(0xFFAEA59E), edge: 0.025);
            }
          case GangWorld.beach:
            canvas.drawCircle(o, r * 0.9, fill(const Color(0xE6FFFFFF)));
          case GangWorld.snow:
            ball(canvas, o.dx, o.dy, r * 1.5, r * 1.05, const Color(0xFFF1F8FF), edge: 0);
          case GangWorld.moon:
            if (rng.nextInt(4) == 0) {
              glow(canvas, o, 0.3, 0.3, const Color(0x8855F0FF));
              iceShard(canvas, o.dx, o.dy + 0.08, _r(0.2, 0.34), _r(-0.06, 0.06), i3() ? const Color(0xFFFF8AE0) : const Color(0xFF6BF0FF));
            } else {
              ball(canvas, o.dx, o.dy, r, r * 0.75, const Color(0xFF7D6CC8), edge: 0.02);
            }
        }
      }
    }
  }

  bool i3() => rng.nextInt(3) == 0;

  void _tuft(Offset o, double h) {
    for (var i = -2; i <= 2; i++) {
      final blade = Path()..moveTo(o.dx + i * 0.03, o.dy + 0.04)..quadraticBezierTo(o.dx + i * 0.04, o.dy - h * 0.6, o.dx + i * h * 0.3, o.dy - h * (1 - i.abs() * 0.15));
      canvas.drawPath(blade, line(i.isEven ? const Color(0xFF3F9A3C) : const Color(0xFF6CC24E), 0.05));
    }
  }

  void _smallThings() {
    for (var i = 0; i < 90; i++) {
      final o = _anywhere();
      if (_away(o) < 0.9) continue;
      switch (level.world) {
        case GangWorld.meadow:
          if (i % 2 == 0) {
            _flower(o, const [Color(0xFFFF8FC0), Color(0xFFFFFFFF), Color(0xFFFFD83D), Color(0xFF9C8BFF)][i ~/ 2 % 4], _r(0.1, 0.15));
          } else {
            _tuft(o, _r(0.18, 0.28));
          }
        case GangWorld.beach:
          if (i % 5 == 0) {
            canvas.drawPath(starPath(o + const Offset(0.03, 0.05), 0.24, inner: 0.5), fill(const Color(0x44603010)));
            solid(canvas, starPath(o, 0.23, inner: 0.5, turn: _r(0, 1)), const Color(0xFFFF7F50), edge: 0.03);
          } else if (i % 5 == 1) {
            final shell = Path()..addArc(Rect.fromCircle(center: o, radius: 0.17), pi, pi)..lineTo(o.dx, o.dy + 0.1)..close();
            solid(canvas, shell, const Color(0xFFFFB8CF), edge: 0.03);
            for (final a in const [-0.8, 0.0, 0.8]) {
              canvas.drawLine(o + const Offset(0, 0.05), o + Offset.fromDirection(-pi / 2 + a, 0.14), line(const Color(0xFFD9708F), 0.02));
            }
          } else if (i % 5 == 2) {
            ball(canvas, o.dx, o.dy, 0.09, 0.06, const Color(0xFFD5C5AC), edge: 0.02);
          }
        case GangWorld.snow:
          if (i % 3 == 0) {
            at(canvas, o.dx, o.dy, () => snowflake(canvas, 0.16, const Color(0x997FB5E6), 0.03), turn: _r(0, 1));
          }
        case GangWorld.moon:
          if (i % 3 == 0) {
            glow(canvas, o, 0.25, 0.25, const Color(0x66FFF2A8));
            canvas.drawPath(starPath(o, _r(0.07, 0.12), points: 4, inner: 0.35), fill(const Color(0xFFFFF2A8)));
          }
      }
    }
  }

  void _flower(Offset o, Color c, double r) {
    canvas.drawOval(Rect.fromCenter(center: o + Offset(0.03, r * 0.7), width: r * 2.4, height: r), fill(const Color(0x33203010)));
    for (var k = 0; k < 5; k++) {
      final p = o + Offset.fromDirection(k * 2 * pi / 5 - pi / 2, r * 0.75);
      canvas.drawCircle(p, r * 0.56, fill(shade(c, 0.22)));
      canvas.drawCircle(p - Offset(r * 0.08, r * 0.1), r * 0.48, fill(c));
    }
    canvas.drawCircle(o, r * 0.42, fill(const Color(0xFFE88A10)));
    canvas.drawCircle(o - Offset(r * 0.08, r * 0.1), r * 0.3, fill(const Color(0xFFFFD24A)));
  }

  /// Bigger things stand at the edge, where no hero can be placed.
  void _border() {
    final spots = <(Offset, double)>[];
    for (var x = 0.3; x < 16; x += _r(0.8, 1.5)) {
      spots.add((Offset(x, _r(0.25, 0.5)), _r(0.42, 0.6)));
      spots.add((Offset(x, _r(9.85, 10.1)), _r(0.34, 0.5)));
    }
    for (var y = 1.4; y < 9.4; y += _r(0.9, 1.5)) {
      spots.add((Offset(_r(-0.05, 0.12), y), _r(0.45, 0.62)));
      spots.add((Offset(_r(15.88, 16.05), y), _r(0.45, 0.62)));
    }
    spots.sort((a, b) => a.$1.dy.compareTo(b.$1.dy));
    final end = Offset(track.end.x, track.end.y);
    for (final (i, (o, s)) in spots.indexed) {
      if (_away(o) < 0.65 + s || (o - end).distance < 1.9) continue;
      canvas.save();
      canvas.translate(o.dx, o.dy);
      canvas.scale(s);
      glow(canvas, const Offset(0.25, 0.25), 1.3, 0.6, const Color(0x88201038));
      _prop(i % 7);
      canvas.restore();
    }
  }

  void _prop(int i) {
    switch (level.world) {
      case GangWorld.meadow:
        if (i == 2) {
          // Mushroom
          bar(canvas, const Rect.fromLTRB(-0.24, -0.35, 0.24, 0.35), 0.18, const Color(0xFFFFF0D9), edge: 0.05);
          solid(canvas, Path()..moveTo(-0.75, -0.2)..quadraticBezierTo(-0.7, -1.05, 0, -1.05)..quadraticBezierTo(0.7, -1.05, 0.75, -0.2)..quadraticBezierTo(0, 0.05, -0.75, -0.2), const Color(0xFFF0363F), edge: 0.05);
          for (final (x, y, r) in const [(-0.38, -0.5, 0.13), (0.08, -0.76, 0.15), (0.42, -0.42, 0.11)]) {
            canvas.drawCircle(Offset(x, y), r, fill(Colors.white));
          }
        } else if (i == 5) {
          ball(canvas, 0, -0.1, 0.8, 0.5, const Color(0xFFB2AAA4), edge: 0.05);
          ball(canvas, 0.45, 0.12, 0.42, 0.28, const Color(0xFFC6BEB6), edge: 0.05);
        } else {
          // Round tree
          final c = i.isEven ? const Color(0xFF3FA845) : const Color(0xFF5DBB3F);
          bar(canvas, const Rect.fromLTRB(-0.16, -0.3, 0.16, 0.35), 0.08, const Color(0xFF93603A), edge: 0.05);
          for (final (x, y, r) in const [(-0.52, -0.55, 0.56), (0.52, -0.55, 0.56), (0.0, -0.4, 0.6), (0.0, -1.0, 0.66)]) {
            canvas.drawCircle(Offset(x, y), r + 0.05, fill(shade(c, 0.6)));
          }
          for (final (x, y, r) in const [(-0.52, -0.55, 0.56), (0.52, -0.55, 0.56), (0.0, -0.4, 0.6), (0.0, -1.0, 0.66)]) {
            ball(canvas, x, y, r, r, c, edge: 0);
          }
          for (var k = 0; k < 12; k++) {
            canvas.drawCircle(Offset(_r(-0.7, 0.5), _r(-1.4, -0.3)), 0.07, fill(tint(c, 0.4).withValues(alpha: 0.7)));
          }
          if (i == 1) {
            for (final (x, y) in const [(-0.5, -0.5), (0.3, -0.9), (0.45, -0.35), (-0.15, -1.2)]) {
              ball(canvas, x, y, 0.13, 0.13, const Color(0xFFF0363F), edge: 0.035);
            }
          }
        }
      case GangWorld.beach:
        if (i == 1) {
          // Parasol from above
          for (var k = 0; k < 8; k++) {
            final a = k * pi / 4;
            canvas.drawPath(Path()..moveTo(0, -0.3)..arcTo(Rect.fromCenter(center: const Offset(0, -0.3), width: 2, height: 1.7), a, pi / 4, false)..close(), fill(k.isEven ? const Color(0xFFF5475A) : Colors.white));
          }
          canvas.drawOval(Rect.fromCenter(center: const Offset(0, -0.3), width: 2, height: 1.7), line(const Color(0xFF7A2030), 0.05));
          ball(canvas, 0, -0.32, 0.12, 0.12, const Color(0xFFFFC52E), edge: 0.04);
        } else if (i == 3) {
          // Sand castle
          const sand = Color(0xFFEBBE72);
          bar(canvas, const Rect.fromLTRB(-0.8, -0.35, 0.8, 0.35), 0.08, sand, edge: 0.045);
          for (final x in const [-0.68, 0.0, 0.68]) {
            bar(canvas, Rect.fromLTRB(x - 0.24, -0.95, x + 0.24, 0.3), 0.07, tint(sand, 0.15), edge: 0.045);
          }
          canvas.drawLine(const Offset(0, -0.95), const Offset(0, -1.5), line(const Color(0xFF7A4A22), 0.06));
          solid(canvas, polygon(const [Offset(0, -1.5), Offset(0.5, -1.34), Offset(0, -1.16)]), const Color(0xFFF5475A), edge: 0.04);
          canvas.drawArc(const Rect.fromLTRB(-0.15, -0.2, 0.15, 0.4), pi, pi, true, fill(const Color(0xFF7A4A22)));
        } else if (i == 5) {
          ball(canvas, 0, -0.1, 0.62, 0.62, Colors.white, edge: 0.05);
          for (final (a, c) in const [(0.3, Color(0xFFF5475A)), (2.4, Color(0xFF2B86FA)), (4.5, Color(0xFFFFC52E))]) {
            canvas.drawPath(Path()..moveTo(0, -0.1)..arcTo(Rect.fromCircle(center: const Offset(0, -0.1), radius: 0.59), a, 1.05, false)..close(), fill(c));
          }
          shine(canvas, -0.22, -0.38, 0.16, 0.08);
        } else {
          // Palm
          final trunk = Path()..moveTo(0, 0.3)..quadraticBezierTo(-0.15, -0.4, 0.12, -1.0);
          canvas.drawPath(trunk, line(const Color(0xFF6B4220), 0.32));
          canvas.drawPath(trunk, line(const Color(0xFFB57B45), 0.22));
          for (var k = 0; k < 7; k++) {
            at(canvas, 0.12, -1.05, () {
              final leaf = Path()..moveTo(0, 0)..quadraticBezierTo(0.55, -0.42, 1.12, 0.12)..quadraticBezierTo(0.5, 0.06, 0, 0);
              solid(canvas, leaf, k.isEven ? const Color(0xFF35A853) : const Color(0xFF57C45A), edge: 0.045);
            }, turn: k * 2 * pi / 7 + 0.2);
          }
          ball(canvas, 0.02, -0.98, 0.13, 0.13, const Color(0xFF7B4A26), edge: 0.035);
          ball(canvas, 0.24, -0.94, 0.13, 0.13, const Color(0xFF7B4A26), edge: 0.035);
        }
      case GangWorld.snow:
        if (i == 2) {
          // Snowman
          ball(canvas, 0, 0, 0.56, 0.48, const Color(0xFFF4FAFF), edge: 0.045);
          ball(canvas, 0, -0.68, 0.4, 0.38, const Color(0xFFF4FAFF), edge: 0.045);
          for (final x in const [-0.13, 0.13]) {
            canvas.drawCircle(Offset(x, -0.76), 0.05, fill(kGangInk));
          }
          solid(canvas, polygon(const [Offset(0, -0.68), Offset(0.36, -0.6), Offset(0, -0.57)]), const Color(0xFFFF8A2B), edge: 0.03);
          canvas.drawLine(const Offset(-0.32, -0.36), const Offset(0.32, -0.36), line(const Color(0xFFF5475A), 0.14));
          bar(canvas, const Rect.fromLTRB(-0.26, -1.42, 0.26, -1.0), 0.05, const Color(0xFF3B2F5E), edge: 0.04);
          canvas.drawLine(const Offset(-0.42, -1.0), const Offset(0.42, -1.0), line(const Color(0xFF3B2F5E), 0.1));
        } else if (i == 5) {
          for (final (x, h, lean) in const [(-0.45, 0.9, -0.2), (0.45, 0.8, 0.2), (0.0, 1.4, 0.0)]) {
            iceShard(canvas, x, 0.25, h, lean);
          }
        } else {
          // Snowy fir
          bar(canvas, const Rect.fromLTRB(-0.13, 0, 0.13, 0.4), 0.05, const Color(0xFF7A5236), edge: 0.04);
          for (final (y, w, h) in const [(0.12, 0.85, 0.85), (-0.38, 0.68, 0.75), (-0.84, 0.5, 0.7)]) {
            solid(canvas, Path()..moveTo(-w, y)..quadraticBezierTo(-w * 0.35, y - h * 0.5, 0, y - h)..quadraticBezierTo(w * 0.35, y - h * 0.5, w, y)..quadraticBezierTo(0, y + 0.2, -w, y), const Color(0xFF2F8F7A), edge: 0.045);
            canvas.drawPath(Path()..moveTo(-w * 0.55, y - h * 0.36)..quadraticBezierTo(-w * 0.2, y - h * 0.6, 0, y - h)..quadraticBezierTo(w * 0.2, y - h * 0.6, w * 0.5, y - h * 0.4)..quadraticBezierTo(w * 0.2, y - h * 0.22, 0, y - h * 0.42)..quadraticBezierTo(-w * 0.25, y - h * 0.2, -w * 0.55, y - h * 0.36), fill(Colors.white));
          }
        }
      case GangWorld.moon:
        if (i == 1) {
          // Rocket
          for (final side in const [-1.0, 1.0]) {
            solid(canvas, Path()..moveTo(side * 0.25, -0.35)..quadraticBezierTo(side * 0.8, -0.1, side * 0.62, 0.4)..lineTo(side * 0.22, 0.12)..close(), const Color(0xFFF5475A), edge: 0.045);
          }
          solid(canvas, Path()..moveTo(-0.34, 0.2)..quadraticBezierTo(-0.55, -0.9, 0, -1.6)..quadraticBezierTo(0.55, -0.9, 0.34, 0.2)..close(), const Color(0xFFF3F5FF), edge: 0.045);
          ball(canvas, 0, -0.62, 0.2, 0.2, const Color(0xFF45C6F5), edge: 0.06);
        } else if (i == 4) {
          // Glass dome
          final dome = Path()..moveTo(-0.85, 0.15)..arcTo(const Rect.fromLTRB(-0.85, -0.95, 0.85, 1.2), pi, pi, false)..close();
          _tuft(const Offset(0, 0.05), 0.5);
          _flower(const Offset(-0.4, -0.1), const Color(0xFFFF8FC0), 0.17);
          canvas.drawPath(dome, fill(const Color(0x5593E8FF)));
          canvas.drawPath(dome, line(const Color(0xFFD5F6FF), 0.06));
          shine(canvas, -0.4, -0.55, 0.24, 0.09);
          bar(canvas, const Rect.fromLTRB(-0.95, 0.05, 0.95, 0.32), 0.1, const Color(0xFFB9B4DE), edge: 0.045);
        } else if (i.isEven) {
          final c = i == 2 ? const Color(0xFFFF7ADF) : const Color(0xFF5BE9FF);
          glow(canvas, const Offset(0, -0.4), 1.3, 1.2, c.withValues(alpha: 0.5));
          for (final (x, h, lean) in const [(-0.45, 0.9, -0.24), (0.45, 1.0, 0.24), (0.0, 1.5, 0.0)]) {
            iceShard(canvas, x, 0.25, h, lean, c);
          }
        } else {
          ball(canvas, 0, -0.05, 0.75, 0.48, const Color(0xFF8272C9), edge: 0.045);
          canvas.drawOval(const Rect.fromLTRB(-0.3, -0.25, 0.05, -0.05), fill(const Color(0x66251A55)));
        }
    }
  }
}
