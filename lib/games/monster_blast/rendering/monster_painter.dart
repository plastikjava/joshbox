import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../models/monster_types.dart';
import 'monster_art.dart';
import 'monster_scene.dart';

/// Look of the three worlds (ten levels each).
enum MonsterWorld {
  meadow('Monsterwiese', Color(0xFF55C7F7), Color(0xFFD3F5E4), Color(0xFF8BDB7F), Color(0xFF5DC26B), Color(0xFF2F7FB8)),
  cave('Kristallhöhle', Color(0xFF3B2C7E), Color(0xFF8A6BD8), Color(0xFF5A46A8), Color(0xFF43338A), Color(0xFF4B3A97)),
  party('Monsterparty', Color(0xFFFF8A5C), Color(0xFFFFD98A), Color(0xFFF2668B), Color(0xFFC94A86), Color(0xFFB8447C));

  final String label;
  final Color skyTop, skyBottom, hillBack, hillFront, frame;
  const MonsterWorld(this.label, this.skyTop, this.skyBottom, this.hillBack, this.hillFront, this.frame);

  static MonsterWorld ofLevel(int number) => values[((number - 1) ~/ 10).clamp(0, values.length - 1)];
}

class MonsterBackdropPainter extends CustomPainter {
  final MonsterWorld world;
  const MonsterBackdropPainter(this.world);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()..shader = ui.Gradient.linear(rect.topCenter, rect.bottomCenter, [world.skyTop, world.skyBottom]),
    );
    final rng = Random(world.index + 3);
    Paint fill(Color c) => Paint()..color = c;

    switch (world) {
      case MonsterWorld.meadow:
        canvas.drawCircle(Offset(w * 0.88, h * 0.16), h * 0.16, fill(const Color(0x44FFF6C0)));
        canvas.drawCircle(Offset(w * 0.88, h * 0.16), h * 0.1, fill(const Color(0xFFFFF0A0)));
        for (final (x, y, s) in const [(0.1, 0.2, 1.0), (0.32, 0.1, 0.7), (0.68, 0.24, 0.9)]) {
          for (final (dx, dy, r) in const [(-0.07, 0.0, 0.04), (0.0, -0.02, 0.06), (0.07, 0.0, 0.045)]) {
            canvas.drawCircle(Offset(w * x + h * dx * s, h * y + h * dy * s), h * r * s, fill(Colors.white70));
          }
        }
      case MonsterWorld.cave:
        for (var i = 0; i < 14; i++) {
          final x = w * (i + rng.nextDouble()) / 14, l = h * (0.08 + rng.nextDouble() * 0.16), b = h * 0.05;
          canvas.drawPath(
            Path()..addPolygon([Offset(x - b, 0), Offset(x + b, 0), Offset(x, l)], true),
            fill(const Color(0xFF2C2062)),
          );
        }
        for (var i = 0; i < 40; i++) {
          canvas.drawCircle(
            Offset(w * rng.nextDouble(), h * rng.nextDouble() * 0.7), 1 + rng.nextDouble() * 2,
            fill(Colors.white.withValues(alpha: 0.35)),
          );
        }
      case MonsterWorld.party:
        for (var row = 0; row < 2; row++) {
          final y = h * (0.05 + row * 0.1);
          final line = Path()..moveTo(0, y);
          for (var i = 0; i < 4; i++) {
            line.quadraticBezierTo(w * (i + 0.5) / 4, y + h * 0.12, w * (i + 1) / 4, y);
          }
          canvas.drawPath(line, Paint()..color = Colors.white70..style = PaintingStyle.stroke..strokeWidth = 3);
          for (var i = 0; i < 28; i++) {
            final t = (i + 0.5) / 28 * 4 % 1;
            final x = w * (i + 0.5) / 28, top = y + h * 0.12 * 2 * t * (1 - t), f = h * 0.02;
            canvas.drawPath(
              Path()..addPolygon([Offset(x - f, top), Offset(x + f, top), Offset(x, top + f * 2.2)], true),
              fill(kMonsterColors[(i + row) % 5]),
            );
          }
        }
        for (var i = 0; i < 40; i++) {
          canvas.save();
          canvas.translate(w * rng.nextDouble(), h * rng.nextDouble());
          canvas.rotate(rng.nextDouble() * pi);
          canvas.drawRect(const Rect.fromLTWH(-5, -2.5, 10, 5), fill(kMonsterColors[i % 5].withValues(alpha: 0.7)));
          canvas.restore();
        }
    }

    for (final (color, base, wave, phase) in [
      (world.hillBack, 0.66, 0.07, 0.4),
      (world.hillFront, 0.82, 0.05, 2.1),
    ]) {
      final hill = Path()..moveTo(0, h);
      for (var i = 0; i <= 48; i++) {
        hill.lineTo(w * i / 48, h * (base + wave * sin(i * 0.26 + phase)));
      }
      canvas.drawPath(hill..lineTo(w, h), fill(color));
    }

    // Mushrooms, crystals or presents in the corners
    for (final (x, y, s) in const [(0.05, 0.93, 1.0), (0.13, 0.97, 0.7), (0.95, 0.94, 1.0), (0.87, 0.98, 0.65)]) {
      final o = Offset(w * x, h * y);
      final u = h * 0.07 * s;
      switch (world) {
        case MonsterWorld.meadow:
          canvas.drawRRect(
            RRect.fromRectAndRadius(Rect.fromLTRB(o.dx - u * 0.35, o.dy - u, o.dx + u * 0.35, o.dy + u * 0.3), Radius.circular(u * 0.3)),
            fill(const Color(0xFFFFF1DC)),
          );
          canvas.drawArc(Rect.fromCenter(center: o - Offset(0, u * 0.8), width: u * 2.3, height: u * 2), pi, pi, true, fill(const Color(0xFFF2545B)));
          for (final dx in const [-0.6, 0.0, 0.6]) {
            canvas.drawCircle(o + Offset(u * dx, -u * (dx == 0 ? 1.4 : 1.1)), u * 0.17, fill(Colors.white));
          }
        case MonsterWorld.cave:
          for (final (dx, k, c) in const [(-0.7, 1.4, Color(0xFF55D9FF)), (0.6, 1.2, Color(0xFFFF7AD0)), (0.0, 2.1, Color(0xFF9BF0FF))]) {
            final b = o + Offset(u * dx, u * 0.3);
            final left = [b - Offset(u * 0.4, 0), b - Offset(u * 0.4, u * k * 0.75), b - Offset(0, u * k), b];
            final right = [b + Offset(u * 0.4, 0), b + Offset(u * 0.4, -u * k * 0.75), b - Offset(0, u * k), b];
            canvas.drawPath(Path()..addPolygon(left, true), fill(c));
            canvas.drawPath(Path()..addPolygon(right, true), fill(Color.lerp(c, const Color(0xFF2C2062), 0.3)!));
          }
        case MonsterWorld.party:
          final c = kMonsterColors[(x * 20).floor() % 5];
          final box = Rect.fromLTRB(o.dx - u, o.dy - u * 1.3, o.dx + u, o.dy + u * 0.4);
          canvas.drawRRect(RRect.fromRectAndRadius(box, Radius.circular(u * 0.2)), fill(c));
          canvas.drawRect(Rect.fromCenter(center: box.center, width: u * 0.4, height: box.height), fill(Colors.white));
          for (final d in const [-1.0, 1.0]) {
            canvas.drawOval(Rect.fromCenter(center: box.topCenter + Offset(u * 0.4 * d, -u * 0.2), width: u * 0.8, height: u * 0.5), fill(Colors.white));
          }
      }
    }
  }

  @override
  bool shouldRepaint(covariant MonsterBackdropPainter old) => old.world != world;
}

/// Frame and empty cells behind the pieces.
class MonsterBoardPainter extends CustomPainter {
  final int size;
  final MonsterWorld world;
  const MonsterBoardPainter(this.size, this.world);

  /// Frame width as a part of the whole square.
  static const double border = 0.022;

  @override
  void paint(Canvas canvas, Size box) {
    final w = box.width, b = w * border;
    final outer = RRect.fromRectAndRadius(Offset.zero & box, Radius.circular(w * 0.05));
    canvas.drawRRect(outer.shift(Offset(0, b * 0.6)), Paint()..color = const Color(0x44201035));
    canvas.drawRRect(outer, Paint()..color = world.frame);
    canvas.drawRRect(
      outer.deflate(b * 0.3),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = b * 0.25,
    );
    final inner = Rect.fromLTRB(b, b, w - b, w - b);
    canvas.drawRRect(RRect.fromRectAndRadius(inner, Radius.circular(w * 0.034)), Paint()..color = const Color(0xFF2E2350));
    final cell = inner.width / size;
    for (var r = 0; r < size; r++) {
      for (var c = 0; c < size; c++) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(b + c * cell, b + r * cell, cell, cell).deflate(cell * 0.025),
            Radius.circular(cell * 0.18),
          ),
          Paint()..color = (r + c).isEven ? const Color(0xFF43356F) : const Color(0xFF3B2E64),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant MonsterBoardPainter old) => old.size != size || old.world != world;
}

/// Pieces and effects.
class MonsterPainter extends CustomPainter {
  final MonsterScene scene;
  final MonsterArt art;
  MonsterPainter({required this.scene, required this.art, required ValueNotifier<double> clock}) : super(repaint: clock);

  @override
  void paint(Canvas canvas, Size box) {
    final engine = scene.engine;
    final n = engine.size;
    final cell = box.width / n;
    final t = scene.time;
    Offset at(double r, num c) => Offset((c + 0.5) * cell, (r + 0.5) * cell);

    canvas.save();
    canvas.clipRect(Offset.zero & box);
    for (var r = n - 1; r >= 0; r--) {
      for (var c = 0; c < n; c++) {
        final p = engine.grid[r][c];
        if (p == null) continue;
        final y = scene.rowOf(p, r);
        if (y <= -1) continue;
        var sx = 1.0, sy = 1.0, angle = 0.0, dy = 0.0;

        // Squash when landing
        final landed = t - (scene.motion[p.id]?.landedAt ?? -10);
        if (landed < 0.28 && !p.isFixed) {
          final k = sin(landed / 0.28 * pi) * 0.13;
          sx += k * 0.7;
          sy -= k;
          dy = k * cell * 0.5;
        }
        if (identical(p, scene.result?.created)) {
          final k = ((scene.resultTime - 0.1) / 0.12).clamp(0.0, 1.0);
          if (k == 0) continue;
          sx = sy = 0.4 + 0.75 * k;
        } else if (p.isBooster) {
          final k = 1 + sin(t * 4 + p.id) * 0.035;
          sx *= k;
          sy *= k;
        } else if (p.kind == PieceKind.balloon || p.kind == PieceKind.chick) {
          angle = sin(t * 2.2 + p.id) * 0.07;
        }
        if (scene.hint.contains(p.id)) {
          final k = 1 + sin(t * 7).abs() * 0.09;
          sx *= k;
          sy *= k;
        }
        final nudged = t - scene.nudgedAt;
        if (p.id == scene.nudgedId && nudged < 0.35) angle += sin(nudged * 45) * 0.16 * (1 - nudged / 0.35);

        final o = at(y, c) + Offset(0, dy);
        if (scene.hint.contains(p.id)) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(Rect.fromCircle(center: o, radius: cell * 0.5), Radius.circular(cell * 0.2)),
            Paint()..color = Colors.white.withValues(alpha: 0.35 + 0.3 * sin(t * 7).abs()),
          );
        }
        final blink = (t * 0.35 + p.id * 0.377) % 1 < 0.045;
        art.draw(canvas, p, o, cell, scaleX: sx, scaleY: sy, blink: blink, angle: angle);
        final badge = scene.phase == ScenePhase.idle ? scene.badges[p.id] : null;
        if (badge != null) _drawBadge(canvas, badge, o, cell, t);
      }
    }
    _drawRemoved(canvas, cell, at);
    canvas.restore();
    for (final f in scene.fx) {
      final age = t - f.born;
      if (age >= 0) _drawFx(canvas, f.fx, age, cell, box, at);
    }
  }

  void _drawBadge(Canvas canvas, PieceKind kind, Offset o, double cell, double t) {
    final c = o + Offset(cell * 0.27, cell * 0.27);
    final r = cell * (0.185 + 0.012 * sin(t * 5));
    canvas.drawCircle(c, r, Paint()..color = const Color(0xFF33244D));
    canvas.drawCircle(c, r * 0.86, Paint()..color = Colors.white);
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.scale(r * 1.5 / 100);
    if (kind == PieceKind.rocketH) canvas.rotate(-pi / 4);
    canvas.drawPicture(art.get(kind));
    canvas.restore();
  }

  void _drawRemoved(Canvas canvas, double cell, Offset Function(double, num) at) {
    final result = scene.result;
    if (result == null) return;
    final target = result.createdAt;
    for (final x in result.removed.reversed) {
      final age = scene.resultTime - x.delay;
      final from = at(x.at.r.toDouble(), x.at.c);
      if (target != null && x.piece.isCube) {
        // A big group flows together into the booster
        final k = Curves.easeIn.transform((scene.resultTime / 0.18).clamp(0.0, 1.0));
        if (k >= 1) continue;
        art.draw(canvas, x.piece, Offset.lerp(from, at(target.r.toDouble(), target.c), k)!, cell, scaleX: 1 - k * 0.5, scaleY: 1 - k * 0.5);
      } else if (age < 0) {
        art.draw(canvas, x.piece, from, cell);
      } else {
        final k = age / MonsterScene.removeSeconds;
        if (k >= 1) continue;
        final s = k < 0.3 ? 1 + k * 0.5 : (1 - k) * 1.6;
        art.draw(canvas, x.piece, from, cell, scaleX: s, scaleY: s);
      }
    }
  }

  void _drawFx(Canvas canvas, BlastFx f, double age, double cell, Size box, Offset Function(double, num) at) {
    final o = at(f.at.r.toDouble(), f.at.c);
    final color = kMonsterColors[f.color];
    switch (f.kind) {
      case BlastFxKind.pop:
        _burst(canvas, o, age, cell, 7, f.at.r * 8 + f.at.c, [color, Color.lerp(color, Colors.white, 0.5)!]);
        final k = age / 0.3;
        if (k < 1) canvas.drawCircle(o, cell * (0.3 + 0.35 * k), Paint()..color = Colors.white.withValues(alpha: 0.55 * (1 - k)));
      case BlastFxKind.crateHit:
        _burst(canvas, o, age, cell, 8, f.at.r * 8 + f.at.c, const [Color(0xFFE3A55E), Color(0xFF8A5530)], square: true);
      case BlastFxKind.balloonPop:
        _burst(canvas, o, age, cell, 9, f.at.r * 8 + f.at.c, const [Color(0xFFFF7FC0), Color(0xFFFFC4E3)]);
      case BlastFxKind.rocketH || BlastFxKind.rocketV:
        final horizontal = f.kind == BlastFxKind.rocketH;
        final fly = age / 0.035 * cell;
        final fade = (1 - age / 0.45).clamp(0.0, 1.0);
        final board = Offset.zero & box;
        canvas.save();
        canvas.clipRect(board);
        for (final d in const [-1.0, 1.0]) {
          final dir = horizontal ? Offset(d, 0) : Offset(0, d);
          final head = o + dir * fly;
          if (fade > 0) {
            for (final (w, c) in [(0.62, const Color(0xFFFFC93C)), (0.3, Colors.white)]) {
              canvas.drawLine(
                o, head,
                Paint()
                  ..color = c.withValues(alpha: fade * 0.85)
                  ..strokeWidth = cell * w * fade
                  ..strokeCap = StrokeCap.round,
              );
            }
          }
          if (board.contains(head)) {
            canvas.save();
            canvas.translate(head.dx, head.dy);
            canvas.scale(cell / 100);
            canvas.drawPicture(art.get(horizontal ? PieceKind.rocketH : PieceKind.rocketV));
            canvas.restore();
          }
        }
        canvas.restore();
      case BlastFxKind.bomb || BlastFxKind.bigBomb:
        final reach = cell * (f.kind == BlastFxKind.bigBomb ? 4.2 : 2.0);
        final k = (age / 0.5).clamp(0.0, 1.0);
        if (k >= 1) return;
        final e = Curves.easeOut.transform(k);
        canvas.drawCircle(o, reach * e, Paint()..color = const Color(0xFFFFB52E).withValues(alpha: 0.5 * (1 - k)));
        canvas.drawCircle(o, reach * 0.65 * e, Paint()..color = const Color(0xFFFFF3B0).withValues(alpha: 0.8 * (1 - k)));
        canvas.drawCircle(
          o, reach * e,
          Paint()
            ..color = Colors.white.withValues(alpha: 1 - k)
            ..style = PaintingStyle.stroke
            ..strokeWidth = cell * 0.18 * (1 - k),
        );
        _burst(canvas, o, age, cell * 1.9, 14, 5, const [Color(0xFFFFB52E), Color(0xFFFF5C61), Color(0xFFFFF3B0)]);
      case BlastFxKind.rainbow:
        final target = f.to;
        if (target == null) return;
        final k = age / 0.45;
        if (k >= 1) return;
        final end = at(target.r.toDouble(), target.c);
        final mid = Offset.lerp(o, end, 0.5)! + Offset(end.dy - o.dy, o.dx - end.dx) * 0.18;
        final beam = Path()
          ..moveTo(o.dx, o.dy)
          ..quadraticBezierTo(mid.dx, mid.dy, end.dx, end.dy);
        for (final (w, c) in [(0.2, color), (0.08, Colors.white)]) {
          canvas.drawPath(
            beam,
            Paint()
              ..color = c.withValues(alpha: 1 - k)
              ..style = PaintingStyle.stroke
              ..strokeWidth = cell * w,
          );
        }
        canvas.drawPath(starPath(end, cell * 0.35 * (1 - k)), Paint()..color = Colors.white);
    }
  }

  void _burst(Canvas canvas, Offset o, double age, double cell, int count, int seed, List<Color> colors, {bool square = false}) {
    final k = age / 0.6;
    if (k >= 1) return;
    for (var i = 0; i < count; i++) {
      final a = (i + (seed * 0.37) % 1) * 2 * pi / count;
      final far = cell * (0.55 + ((seed + i * 5) % 7) * 0.09);
      final p = o + Offset(cos(a), sin(a)) * far * Curves.easeOut.transform(k) + Offset(0, cell * 0.9 * k * k);
      final r = cell * (0.06 + (i % 3) * 0.022) * (1 - k * 0.7);
      final paint = Paint()..color = colors[i % colors.length].withValues(alpha: 1 - k * k);
      if (square) {
        canvas.save();
        canvas.translate(p.dx, p.dy);
        canvas.rotate(a + k * 6);
        canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: r * 3.4, height: r * 1.5), paint);
        canvas.restore();
      } else {
        canvas.drawCircle(p, r, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant MonsterPainter old) => old.scene != scene || old.art != art;
}
