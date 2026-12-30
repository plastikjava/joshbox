import 'dart:math';
import 'package:flutter/material.dart';
import '../models/gang_perks.dart';
import '../models/gang_types.dart';
import 'gang_art.dart';
import 'gang_brush.dart';
import 'gang_guards.dart' show drawNut, drawTeeth;

const kPerkGreen = Color(0xFF35C257);

void _balloon(Canvas canvas, double x, double y, double r, Color c) {
  solid(canvas, polygon([Offset(x, y + r), Offset(x - r * 0.28, y + r * 1.4), Offset(x + r * 0.28, y + r * 1.4)]), c, edge: 0.05);
  ball(canvas, x, y, r, r * 1.12, c, edge: 0.07);
  shine(canvas, x - r * 0.35, y - r * 0.45, r * 0.24, r * 0.13);
}

void _arrow(Canvas canvas, double x, double y, double turn, double size, Color c) => at(canvas, x, y, () {
      solid(
        canvas,
        polygon(const [
          Offset(0, -1), Offset(0.85, -0.05), Offset(0.36, -0.05), Offset(0.36, 0.9),
          Offset(-0.36, 0.9), Offset(-0.36, -0.05), Offset(-0.85, -0.05),
        ]),
        c,
        edge: 0.2,
      );
    }, turn: turn, sx: size);

void _quill(Canvas canvas, double x, double y, double turn, double size, Color c) => at(canvas, x, y,
    () => solid(canvas, polygon(const [Offset(1, 0), Offset(-0.7, -0.34), Offset(-0.95, 0), Offset(-0.7, 0.34)]), c, edge: 0.15),
    turn: turn, sx: size);

/// Green arrow: this gets better.
void drawUpArrow(Canvas canvas, Offset o, double r) => _arrow(canvas, o.dx, o.dy, 0, r, kPerkGreen);

/// Zigzag between two points.
Path boltPath(Offset a, Offset b, {double wild = 0.16, int seed = 0}) {
  final d = b - a, side = Offset(-d.dy, d.dx);
  final path = Path()..moveTo(a.dx, a.dy);
  for (var i = 1; i < 5; i++) {
    final p = a + d * (i / 5) + side * (wild * (i.isEven ? 1 : -1) * (0.6 + 0.4 * sin(seed * 2.7 + i * 1.9)));
    path.lineTo(p.dx, p.dy);
  }
  return path..lineTo(b.dx, b.dy);
}

/// Draws [perk] about [r] around [c]. [t] runs from 0 to 1 and repeats.
/// Colours and shapes fit the attack of [kind].
void drawPerk(Canvas canvas, Perk perk, Offset c, double r, {GuardKind? kind, double t = 0.25}) {
  final swing = sin(t * 2 * pi);
  const red = Color(0xFFF2494F), blue = Color(0xFF2F8BF5), yellow = Color(0xFFFFC52E);
  canvas.save();
  canvas.translate(c.dx, c.dy);
  canvas.scale(r);
  switch (perk) {
    case Perk.faster:
      // Running hare
      for (final (y, x) in const [(-0.1, -0.95), (0.2, -1.0), (0.5, -0.85)]) {
        canvas.drawLine(Offset(x + swing * 0.06, y), Offset(x + 0.32, y), line(const Color(0xFF7FB6E8), 0.1));
      }
      at(canvas, 0.05, -swing.abs() * 0.12, () {
        const fur = Color(0xFFD9A46C);
        for (final (x, turn) in [(-0.32, 0.7 + swing * 0.5), (0.34, -0.7 - swing * 0.5)]) {
          at(canvas, x, 0.4, () => ball(canvas, 0, 0.18, 0.12, 0.28, shade(fur, 0.1)), turn: turn);
        }
        ball(canvas, -0.56, 0.12, 0.15, 0.15, Colors.white);
        ball(canvas, -0.06, 0.24, 0.52, 0.32, fur);
        for (final turn in const [-1.0, -0.65]) {
          at(canvas, 0.42, -0.3, () => ball(canvas, 0, -0.36, 0.11, 0.38, fur), turn: turn);
        }
        ball(canvas, 0.56, -0.12, 0.31, 0.27, fur);
        canvas.drawCircle(const Offset(0.64, -0.18), 0.065, fill(kGangInk));
        canvas.drawCircle(const Offset(0.86, -0.08), 0.055, fill(const Color(0xFFFF6F86)));
      });
    case Perk.farther:
      // Growing circle around the hero
      final k = 0.86 + swing * 0.06;
      canvas.drawCircle(Offset.zero, k, fill(const Color(0x5538B6FF)));
      canvas.drawCircle(Offset.zero, k, line(const Color(0xFF1F7FD0), 0.1));
      for (var i = 0; i < 4; i++) {
        final a = i * pi / 2 + pi / 4;
        _arrow(canvas, cos(a) * k * 0.66, sin(a) * k * 0.66, a + pi / 2, 0.24, yellow);
      }
      ball(canvas, 0, 0, 0.24, 0.24, red);
    case Perk.stronger:
      // Dumbbell
      at(canvas, 0, 0, () {
        bar(canvas, const Rect.fromLTRB(-0.6, -0.11, 0.6, 0.11), 0.08, const Color(0xFFC9D6E6));
        for (final side in const [-1.0, 1.0]) {
          bar(canvas, Rect.fromCenter(center: Offset(side * 0.48, 0), width: 0.27, height: 1.15), 0.1, red);
          bar(canvas, Rect.fromCenter(center: Offset(side * 0.76, 0), width: 0.22, height: 0.78), 0.09, shade(red, 0.15));
        }
      }, turn: -0.35 + swing * 0.14);
    case Perk.pierce:
      // Flies through two balloons
      _balloon(canvas, -0.3, -0.05, 0.36, red);
      _balloon(canvas, 0.42, -0.05, 0.36, blue);
      final c = kind == GuardKind.octopus ? const Color(0xFF7B3FC4) : const Color(0xFF94582F);
      canvas.drawLine(const Offset(-0.98, 0), const Offset(0.6, 0), line(Colors.white, 0.2));
      canvas.drawLine(const Offset(-0.98, 0), const Offset(0.6, 0), line(c, 0.1));
      if (kind == GuardKind.squirrel) {
        at(canvas, 0.8 + swing * 0.08, 0, () => drawNut(canvas, 0), sx: 0.3);
      } else {
        _quill(canvas, 0.82 + swing * 0.08, 0, 0, 0.32, c);
      }
    case Perk.shots:
      if (kind == GuardKind.octopus) {
        // In all directions
        for (var i = 0; i < 8; i++) {
          final a = i * pi / 4, d = 0.68 + swing * 0.08;
          canvas.drawLine(Offset(cos(a) * 0.4, sin(a) * 0.4), Offset(cos(a) * d, sin(a) * d), line(const Color(0xFF7B3FC4), 0.1));
          ball(canvas, cos(a) * d, sin(a) * d, 0.17, 0.17, const Color(0xFF7B3FC4), edge: 0.06);
        }
        ball(canvas, 0, 0, 0.3, 0.3, const Color(0xFFB57BF2));
      } else if (kind == GuardKind.squirrel) {
        for (final (x, y) in const [(-0.45, 0.4), (0.45, 0.4), (0.0, -0.36)]) {
          at(canvas, x, y - swing * 0.05, () => drawNut(canvas, 0), sx: 0.42);
        }
      } else if (kind == GuardKind.rat) {
        for (final (x, y) in const [(-0.5, 0.1), (0.5, 0.1), (0.0, -0.85)]) {
          at(canvas, x, y - swing * 0.05, () => drawTeeth(canvas, 0), sx: 0.72);
        }
      } else {
        for (final side in const [-1.0, 0.0, 1.0]) {
          final x = (side == 0 ? 0.3 : 0.05) + swing * 0.08, y = side * 0.58;
          canvas.drawLine(Offset(x - 1.0, y * 0.45), Offset(x - 0.5, y * 0.8), line(const Color(0xFF7FB6E8), 0.09));
          _quill(canvas, x, y, side * 0.32, 0.6, const Color(0xFF94582F));
        }
      }
    case Perk.splash:
      final c = kind == GuardKind.elephant ? const Color(0xFF3DB8F5) : const Color(0xFFFF6BB5);
      at(canvas, 0, 0, () {
        solid(canvas, starPath(Offset.zero, 0.92, points: 9, inner: 0.68, turn: 0.2), c, edge: 0.07);
        ball(canvas, 0, 0, 0.52, 0.52, tint(c, 0.2), edge: 0);
        for (final (x, y, r) in const [(0.85, -0.62, 0.12), (-0.88, 0.55, 0.14), (-0.75, -0.75, 0.1)]) {
          ball(canvas, x, y, r, r, c, edge: 0.05);
        }
        shine(canvas, -0.25, -0.3, 0.2, 0.1);
      }, sx: 0.94 + swing * 0.06);
    case Perk.slow:
      // Snail with a snowflake
      at(canvas, swing * 0.06, 0.05, () {
        const skin = Color(0xFF9AD7F2);
        for (final x in const [0.58, 0.8]) {
          canvas.drawLine(Offset(x, 0.0), Offset(x + 0.06, -0.38), line(shade(skin, 0.6), 0.12));
          canvas.drawCircle(Offset(x + 0.06, -0.42), 0.1, fill(kGangInk));
        }
        solid(
          canvas,
          Path()
            ..moveTo(-0.95, 0.68)
            ..quadraticBezierTo(-0.5, 0.36, 0.3, 0.4)
            ..quadraticBezierTo(0.45, -0.1, 0.72, -0.08)
            ..quadraticBezierTo(1.02, 0.0, 0.92, 0.36)
            ..quadraticBezierTo(0.85, 0.7, 0.5, 0.7)
            ..close(),
          skin,
          edge: 0.07,
        );
        ball(canvas, -0.16, -0.06, 0.58, 0.56, const Color(0xFF4C8FE8), edge: 0.07);
        at(canvas, -0.16, -0.06, () => snowflake(canvas, 0.4, Colors.white, 0.08));
      });
    case Perk.freeze:
      // Balloon in a block of ice
      _balloon(canvas, 0, -0.08, 0.46, red);
      final block = RRect.fromRectAndRadius(const Rect.fromLTRB(-0.82, -0.82, 0.82, 0.82), const Radius.circular(0.18));
      canvas.drawRRect(block, fill(const Color(0x8898E4FF)));
      canvas.drawRRect(block, line(const Color(0xFF2F8BC8), 0.09));
      canvas.drawLine(const Offset(-0.6, -0.2), const Offset(-0.2, -0.62), line(const Color(0xDDFFFFFF), 0.1));
      at(canvas, 0.5, 0.5, () => snowflake(canvas, 0.36, Colors.white, 0.09), turn: swing * 0.3);
    case Perk.coins:
      for (final (x, y) in const [(-0.42, 0.42), (0.42, 0.42)]) {
        drawCoin(canvas, Offset(x, y), 0.46);
      }
      drawCoin(canvas, Offset(0, -0.34 - swing * 0.08), 0.5);
    case Perk.push:
      // Water pushes the balloon back
      const water = Color(0xFF3DB8F5);
      final x = 0.36 + swing * 0.1;
      final jet = Path()
        ..moveTo(-0.95, 0.5)
        ..quadraticBezierTo(-0.5, -0.1, x - 0.3, 0);
      canvas.drawPath(jet, line(shade(water, 0.5), 0.36));
      canvas.drawPath(jet, line(water, 0.25));
      canvas.drawPath(jet, line(const Color(0xCCFFFFFF), 0.08));
      _balloon(canvas, x, -0.06, 0.4, red);
      _arrow(canvas, x, 0.74, pi / 2, 0.3, yellow);
      _arrow(canvas, x, -0.78, pi / 2, 0.3, yellow);
    case Perk.chain:
      // Lightning jumps from one balloon to the next
      const points = [Offset(-0.6, 0.5), Offset(0.0, -0.5), Offset(0.6, 0.42)];
      for (final (i, c) in const [red, blue, Color(0xFF38B54A)].indexed) {
        _balloon(canvas, points[i].dx, points[i].dy, 0.32, c);
      }
      for (final (a, b) in [(const Offset(-1, -0.5), points[0]), (points[0], points[1]), (points[1], points[2])]) {
        final bolt = boltPath(a, b, seed: (t * 6).floor());
        canvas.drawPath(bolt, line(const Color(0xFF7A3FE0), 0.17));
        canvas.drawPath(bolt, line(const Color(0xFFFFF06A), 0.08));
      }
    case Perk.gnaw:
      // Teeth bite a piece out of a stone balloon
      _balloon(canvas, -0.22, 0.08, 0.66, kBalloonColors[BalloonKind.stone.index]);
      for (final (x, y) in const [(0.12, -0.72), (0.42, -0.42), (0.52, -0.02)]) {
        canvas.drawCircle(Offset(x, y), 0.25, fill(const Color(0xFFEAF5FF)));
      }
      at(canvas, 0.55, -0.85 + swing * 0.08, () => drawTeeth(canvas, 0), turn: 0.6, sx: 0.8);
      for (final (x, y) in const [(0.8, 0.35), (0.6, 0.6), (0.9, 0.7)]) {
        ball(canvas, x, y + swing * 0.06, 0.09, 0.08, const Color(0xFF9C98AD), edge: 0.04);
      }
    case Perk.hearts:
      drawHeart(canvas, const Offset(0, 0.12), 0.86 + swing * 0.04);
  }
  canvas.restore();
}

class PerkPainter extends CustomPainter {
  final Perk perk;
  final GuardKind? kind;

  /// Shows the green arrow.
  final bool grows;
  final Animation<double>? clock;
  const PerkPainter(this.perk, {this.kind, this.grows = false, this.clock}) : super(repaint: clock);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero), r = size.shortestSide / 2;
    final t = clock == null ? 0.25 : clock!.value * 5 % 1;
    canvas.drawCircle(c, r * 0.97, fill(const Color(0xFFEAF5FF)));
    canvas.drawCircle(c, r * 0.95, line(kGangInk, r * 0.09));
    drawPerk(canvas, perk, c, r * 0.68, kind: kind, t: t);
    if (grows) {
      drawUpArrow(canvas, c + Offset(r * 0.76, -r * (0.6 + (clock == null ? 0 : 0.14 * sin(t * 2 * pi)))), r * 0.4);
    }
  }

  @override
  bool shouldRepaint(covariant PerkPainter old) => old.perk != perk || old.kind != kind || old.grows != grows || old.clock != clock;
}

/// Orange is what there is, green is what the upgrade adds.
class PerkBarPainter extends CustomPainter {
  final double now;
  final double next;
  final Animation<double>? clock;
  const PerkBarPainter(this.now, this.next, {this.clock}) : super(repaint: clock);

  @override
  void paint(Canvas canvas, Size size) {
    final all = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(size.height / 2));
    canvas.save();
    canvas.clipRRect(all);
    canvas.drawRRect(all, fill(const Color(0xFFDDD6E8)));
    if (next > now) {
      final glow = clock == null ? 1.0 : 0.65 + 0.35 * sin(clock!.value * 5 * 2 * pi);
      canvas.drawRect(Rect.fromLTRB(0, 0, size.width * next, size.height), Paint()..color = Color.lerp(const Color(0xFF9BEBAE), kPerkGreen, glow)!);
    }
    canvas.drawRect(Rect.fromLTRB(0, 0, size.width * now, size.height), fill(const Color(0xFFFFB51E)));
    canvas.restore();
    canvas.drawRRect(all.deflate(1), line(kGangInk, 2));
  }

  @override
  bool shouldRepaint(covariant PerkBarPainter old) => old.now != now || old.next != next || old.clock != clock;
}
