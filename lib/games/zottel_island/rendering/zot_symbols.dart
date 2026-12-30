import 'dart:math';
import 'package:flutter/material.dart';
import '../logic/zot_battle.dart';
import '../models/zot_area.dart';
import '../models/zot_species.dart';
import 'zot_bosses_more.dart';
import 'zot_brush.dart';

/// Picture buttons and signs. All fit into a circle of radius 1 around the origin.
void pawSign(Canvas c) {
  solid(c, starPath(const Offset(0.02, 0), 1.02, points: 9, inner: 0.72), const Color(0xFFFFD23E), edge: 0.06);
  const pad = Color(0xFF7A4323);
  ball(c, 0, 0.2, 0.36, 0.29, pad, edge: 0);
  for (final (x, y) in const [(-0.4, -0.08), (-0.15, -0.34), (0.15, -0.34), (0.4, -0.08)]) {
    ball(c, x, y, 0.13, 0.17, pad, edge: 0);
  }
}

void soapBubble(Canvas c, Offset o, double r, double time) => at(c, o.dx, o.dy, () {
      final wob = sin(time * 4) * 0.03;
      final rect = Rect.fromCenter(center: Offset.zero, width: 2 + wob, height: 2 - wob);
      c.drawOval(rect, Paint()..shader = const RadialGradient(colors: [Color(0x22FFFFFF), Color(0x33BFEFFF), Color(0xAA7FD4FF), Color(0xCCE59CFF)], stops: [0, 0.6, 0.88, 1]).createShader(rect));
      c.drawArc(rect.deflate(0.1), 0.3, 1.1, false, line(const Color(0xAAFFE27A), 0.08));
      c.drawArc(rect.deflate(0.1), 2.2, 0.9, false, line(const Color(0xAAFF9AD5), 0.08));
      c.drawOval(rect, line(const Color(0xEEFFFFFF), 0.06));
      shine(c, -0.42, -0.48, 0.3, 0.14, -0.7, 0.95);
      c.drawCircle(const Offset(0.5, 0.5), 0.09, fill(const Color(0xDDFFFFFF)));
    }, sx: r);

void heart(Canvas c, Offset o, double r, [Color col = const Color(0xFFFF4B6B)]) => at(c, o.dx, o.dy, () {
      solid(c, Path()..moveTo(0, 0.85)..cubicTo(-1.5, -0.1, -0.8, -1.15, 0, -0.4)..cubicTo(0.8, -1.15, 1.5, -0.1, 0, 0.85)..close(), col, edge: 0.13);
      shine(c, -0.42, -0.36, 0.17, 0.11);
    }, sx: r);

/// A running shoe with wind behind it: get away from here.
void shoeSign(Canvas c) {
  for (final (y, l) in const [(-0.3, 0.36), (0.02, 0.5), (0.34, 0.3)]) {
    c.drawLine(Offset(-0.95, y), Offset(-0.95 + l, y), line(Colors.white, 0.11));
  }
  at(c, 0.16, 0.05, () {
    solid(c, Path()..moveTo(-0.5, -0.5)..lineTo(-0.04, -0.52)..cubicTo(0.06, -0.2, 0.3, -0.12, 0.56, -0.06)..cubicTo(0.82, 0.02, 0.8, 0.3, 0.72, 0.34)..lineTo(-0.52, 0.34)..close(), const Color(0xFFF0483F), edge: 0.08);
    bar(c, const Rect.fromLTRB(-0.58, 0.26, 0.8, 0.46), 0.1, Colors.white, edge: 0.07);
    for (final x in const [0.02, 0.18]) {
      c.drawLine(Offset(x, -0.24 + x * 0.6), Offset(x + 0.18, -0.36 + x * 0.6), line(Colors.white, 0.08));
    }
  }, turn: -0.18);
}

/// Thick rounded button with a dark lower edge. [press] from 0 to 1.
void paintButton(Canvas c, Rect r, Color col, {double press = 0, bool enabled = true}) {
  final base = enabled ? col : const Color(0xFF9AA0AE), rad = Radius.circular(r.shortestSide * 0.26), h = r.height * 0.075;
  c.drawRRect(RRect.fromRectAndRadius(r.shift(Offset(0, h)), rad), fill(shade(base, 0.55)));
  final top = r.shift(Offset(0, h * press));
  c.drawRRect(RRect.fromRectAndRadius(top, rad), vertical(top, tint(base, 0.42), base));
  c.drawRRect(RRect.fromRectAndRadius(top.deflate(r.width * 0.035), rad * 0.86), line(tint(base, 0.6), r.width * 0.028));
}

void paintButtonGlow(Canvas c, Rect r) => c.drawRRect(
      RRect.fromRectAndRadius(r.inflate(r.width * 0.05), Radius.circular(r.shortestSide * 0.26)),
      Paint()
        ..color = const Color(0xFFFFF3A0)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r.width * 0.09),
    );

/// Thumb up, sideways or down: how good a button is against this opponent.
void thumbSign(Canvas c, ZotRating r) {
  final (col, turn, flip) = switch (r) {
    ZotRating.great => (const Color(0xFF23B24A), -0.12, 1.0),
    ZotRating.good => (const Color(0xFF7CCB45), -0.05, 1.0),
    ZotRating.okay => (const Color(0xFFF5B62E), pi / 2, 1.0),
    ZotRating.bad => (const Color(0xFFEE4B3F), 0.05, -1.0),
  };
  if (r == ZotRating.great) solid(c, starPath(Offset.zero, 1.3, points: 10, inner: 0.78), const Color(0xFFFFDE3B), edge: 0.09);
  c.drawCircle(Offset.zero, 1, fill(Colors.white));
  c.drawCircle(Offset.zero, 0.87, vertical(Rect.fromCircle(center: Offset.zero, radius: 0.87), tint(col, 0.25), col));
  at(c, 0, 0, () {
    void hand(double extra, Color paint) {
      c.drawLine(const Offset(0.02, -0.02), const Offset(0.12, -0.42), line(paint, 0.25 + extra));
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-0.16, -0.1, 0.5, 0.46).inflate(extra / 2), const Radius.circular(0.16)), fill(paint));
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-0.52, -0.06, -0.24, 0.46).inflate(extra / 2), const Radius.circular(0.07)), fill(paint));
    }

    hand(0.14, shade(col, 0.55));
    hand(0, Colors.white);
    for (final y in const [0.05, 0.19, 0.33]) {
      c.drawLine(Offset(0.18, y), Offset(0.46, y), line(shade(col, 0.35), 0.045));
    }
  }, turn: turn, sx: 1, sy: flip);
}

void appleSign(Canvas c) {
  final p = Path()..moveTo(0, -0.42)..cubicTo(-0.5, -0.85, -1.05, -0.3, -0.82, 0.28)..cubicTo(-0.65, 0.8, -0.3, 0.98, 0, 0.8)..cubicTo(0.3, 0.98, 0.65, 0.8, 0.82, 0.28)..cubicTo(1.05, -0.3, 0.5, -0.85, 0, -0.42)..close();
  solid(c, p, const Color(0xFFF0433F), edge: 0.09);
  c.drawPath(Path()..moveTo(0, -0.4)..quadraticBezierTo(0.02, -0.75, 0.16, -0.95), line(const Color(0xFF7A4A28), 0.12));
  leaf(c, 0.08, -0.62, 0.62, 1.05, const Color(0xFF5CC24A), wide: 0.45);
  shine(c, -0.42, -0.14, 0.15, 0.24, 0.4);
}

/// Shows the healing at a glance: apple with a heart.
void healSign(Canvas c) {
  at(c, -0.08, 0.02, () => appleSign(c), sx: 0.92);
  heart(c, const Offset(0.5, 0.46), 0.44);
}

void _shield(Canvas c) {
  final p = Path()..moveTo(0, -0.88)..quadraticBezierTo(0.4, -0.62, 0.8, -0.62)..cubicTo(0.84, 0.2, 0.5, 0.7, 0, 0.94)..cubicTo(-0.5, 0.7, -0.84, 0.2, -0.8, -0.62)..quadraticBezierTo(-0.4, -0.62, 0, -0.88)..close();
  solid(c, p, const Color(0xFF4DB8F0), edge: 0.1);
  c.save();
  c.clipPath(p);
  c.drawRect(const Rect.fromLTRB(0, -1, 1, 1), fill(const Color(0x442B2348)));
  c.restore();
  solid(c, starPath(const Offset(0, -0.02), 0.4), const Color(0xFFFFE25E), edge: 0.06);
}

void _muscle(Canvas c) {
  const skin = Color(0xFFFFB46B);
  final p = Path()..moveTo(-0.86, 0.72)..cubicTo(-0.95, 0.3, -0.7, 0.12, -0.42, 0.1)..cubicTo(-0.28, -0.42, 0.12, -0.36, 0.26, 0.02)..lineTo(0.34, -0.4)..cubicTo(0.12, -0.5, 0.1, -0.86, 0.42, -0.9)..cubicTo(0.82, -0.92, 0.92, -0.6, 0.84, -0.3)..cubicTo(0.86, 0.3, 0.72, 0.72, 0.2, 0.76)..close();
  solid(c, p, skin, edge: 0.1);
  c.drawArc(const Rect.fromLTRB(-0.42, -0.24, 0.24, 0.4), -2.4, 1.5, false, line(shade(skin, 0.3), 0.06));
  for (final x in const [0.44, 0.6, 0.74]) {
    c.drawLine(Offset(x, -0.72), Offset(x + 0.01, -0.5), line(shade(skin, 0.35), 0.05));
  }
  for (final (a, b) in const [(Offset(-0.62, -0.36), Offset(-0.8, -0.56)), (Offset(-0.34, -0.52), Offset(-0.4, -0.8)), (Offset(-0.02, -0.54), Offset(0.04, -0.78))]) {
    c.drawLine(a, b, line(const Color(0xFFFF5A3A), 0.1));
  }
}

void _sleep(Canvas c) {
  void z(double x, double y, double s) {
    final p = Path()..moveTo(x - s, y - s)..lineTo(x + s, y - s)..lineTo(x - s, y + s)..lineTo(x + s, y + s);
    c.drawPath(p, line(const Color(0xFF3B2F7A), s * 0.9));
    c.drawPath(p, line(const Color(0xFFFFF3A8), s * 0.5));
  }

  final moon = Path.combine(PathOperation.difference, Path()..addOval(Rect.fromCircle(center: const Offset(-0.22, 0.18), radius: 0.66)), Path()..addOval(Rect.fromCircle(center: const Offset(0.1, -0.02), radius: 0.56)));
  solid(c, moon, const Color(0xFFFFE25E), edge: 0.08);
  z(0.16, 0.2, 0.2);
  z(0.5, -0.24, 0.16);
  z(0.74, -0.62, 0.11);
}

/// Picture of a trick, without a disc.
void trickSign(Canvas c, ZotTrick t) {
  switch (t) {
    case ZotTrick.burn:
      flame(c, -0.36, 0.72, 1.0, 1, halo: false);
      flame(c, 0.38, 0.74, 0.92, 2, halo: false);
      flame(c, 0, 0.86, 1.6, 0, halo: false);
    case ZotTrick.nap:
      _sleep(c);
    case ZotTrick.heal:
      heart(c, const Offset(0, 0.06), 0.86);
      bar(c, const Rect.fromLTRB(-0.1, -0.24, 0.1, 0.42), 0.05, Colors.white, edge: 0);
      bar(c, const Rect.fromLTRB(-0.33, -0.01, 0.33, 0.19), 0.05, Colors.white, edge: 0);
    case ZotTrick.shield:
      _shield(c);
    case ZotTrick.boost:
      _muscle(c);
  }
}

const trickColors = {
  ZotTrick.burn: Color(0xFFFF9A5A), ZotTrick.nap: Color(0xFF6C7BE8), ZotTrick.heal: Color(0xFFFF9FC0), ZotTrick.shield: Color(0xFF7FD4C0), ZotTrick.boost: Color(0xFFFFD25A),
};

/// Lucky charms from the treasure chests.
void charmSign(Canvas c, ZotCharm k) {
  const gold = Color(0xFFFFCB24);
  switch (k) {
    case ZotCharm.heart:
      final chain = Path()..moveTo(-0.7, -0.9)..quadraticBezierTo(-0.62, -0.2, 0, -0.1)..quadraticBezierTo(0.62, -0.2, 0.7, -0.9);
      c.drawPath(chain, line(shade(gold, 0.5), 0.2));
      c.drawPath(chain, line(gold, 0.11));
      heart(c, const Offset(0, 0.36), 0.56);
    case ZotCharm.claw:
      for (final (x, y, s) in const [(-0.5, 0.1, 0.8), (0.0, 0.0, 1.0), (0.5, 0.1, 0.8)]) {
        at(c, x, y, () => solid(c, Path()..moveTo(-0.24, -0.6)..quadraticBezierTo(0, -0.74, 0.24, -0.6)..quadraticBezierTo(0.26, 0.3, -0.12, 0.86)..quadraticBezierTo(-0.1, 0.2, -0.24, -0.6)..close(), const Color(0xFFFFF3D8), edge: 0.09), sx: s);
      }
      bar(c, const Rect.fromLTRB(-0.86, -0.78, 0.86, -0.42), 0.16, const Color(0xFFB5652E), edge: 0.08);
    case ZotCharm.spark:
      solid(c, polygon(const [Offset(-0.5, -0.62), Offset(0.5, -0.62), Offset(0.86, -0.16), Offset(0, 0.88), Offset(-0.86, -0.16)]), const Color(0xFFB06BFF), edge: 0.09);
      c.drawPath(polygon(const [Offset(-0.5, -0.62), Offset(0, -0.62), Offset(-0.26, -0.16), Offset(-0.86, -0.16)]), fill(const Color(0x88FFFFFF)));
      c.drawPath(Path()..moveTo(-0.84, -0.16)..lineTo(0.84, -0.16)..moveTo(-0.26, -0.16)..lineTo(0, 0.8)..lineTo(0.26, -0.16), line(const Color(0x88FFFFFF), 0.05));
      c.drawPath(starPath(const Offset(0.6, -0.68), 0.3, points: 4, inner: 0.35), fill(Colors.white));
    case ZotCharm.shell:
      ball(c, 0, 0, 0.86, 0.86, const Color(0xFF8A97AE), edge: 0.1);
      c.drawCircle(Offset.zero, 0.6, line(const Color(0xFF55607A), 0.08));
      for (final o in const [Offset(-0.2, -0.2), Offset(0.2, -0.2), Offset(-0.2, 0.2), Offset(0.2, 0.2)]) {
        c.drawCircle(o, 0.11, fill(const Color(0xFF3A4258)));
      }
      shine(c, -0.46, -0.5, 0.2, 0.1);
    case ZotCharm.feather:
      at(c, 0, 0, () {
        solid(c, Path()..moveTo(0, 0.6)..cubicTo(-0.62, 0.2, -0.5, -0.7, 0.06, -1.0)..cubicTo(0.56, -0.6, 0.54, 0.2, 0, 0.6)..close(), const Color(0xFF6FD8F0), edge: 0.09);
        c.drawLine(const Offset(0.02, -0.76), const Offset(0, 1.0), line(Colors.white, 0.08));
        for (final y in const [-0.4, -0.1, 0.2]) {
          c.drawLine(Offset(0.02, y + 0.12), Offset(-0.26, y - 0.1), line(const Color(0xAAFFFFFF), 0.05));
          c.drawLine(Offset(0.02, y + 0.12), Offset(0.28, y - 0.1), line(const Color(0xAAFFFFFF), 0.05));
        }
      }, turn: 0.5);
    case ZotCharm.clover:
      c.drawPath(Path()..moveTo(0, 0.1)..quadraticBezierTo(0.06, 0.6, 0.34, 0.94), line(const Color(0xFF2F8A3E), 0.13));
      for (var i = 0; i < 4; i++) {
        at(c, 0, -0.1, () => heart(c, const Offset(0, -0.42), 0.4, const Color(0xFF4FBF4A)), turn: pi / 4 + i * pi / 2);
      }
  }
}

/// Treasure chest around the origin, stands on y = 0.9.
void chestSign(Canvas c, {bool open = false}) {
  const wood = Color(0xFFB5703A), gold = Color(0xFFFFCB24);
  if (open) {
    solid(c, Path()..moveTo(-0.86, -0.2)..cubicTo(-0.9, -1.0, 0.9, -1.0, 0.86, -0.2)..close(), shade(wood, 0.45), edge: 0.08);
    c.drawOval(const Rect.fromLTRB(-0.72, -0.34, 0.72, 0.1), fill(const Color(0xFF4A2A20)));
    bar(c, const Rect.fromLTRB(-0.88, -0.14, 0.88, 0.88), 0.1, wood, edge: 0.08);
  } else {
    bar(c, const Rect.fromLTRB(-0.88, -0.1, 0.88, 0.88), 0.1, wood, edge: 0.08);
    solid(c, Path()..moveTo(-0.92, 0.02)..cubicTo(-0.96, -0.86, 0.96, -0.86, 0.92, 0.02)..close(), tint(wood, 0.12), edge: 0.08);
  }
  for (final x in const [-0.58, 0.58]) {
    bar(c, Rect.fromLTRB(x - 0.1, open ? -0.12 : -0.56, x + 0.1, 0.86), 0.03, gold, edge: 0.045);
  }
  bar(c, const Rect.fromLTRB(-0.2, -0.08, 0.2, 0.34), 0.08, gold, edge: 0.06);
  c.drawCircle(const Offset(0, 0.08), 0.07, fill(kInk));
  c.drawLine(const Offset(0, 0.1), const Offset(0, 0.22), line(kInk, 0.06));
}

/// The flower that makes everybody fit. Closed while it rests.
void flowerSign(Canvas c, {bool open = true}) {
  c.drawPath(Path()..moveTo(0, 0)..quadraticBezierTo(0.1, 0.5, 0, 0.95), line(const Color(0xFF2F8A3E), 0.13));
  leaf(c, 0, 0.8, 0.6, -1.1, const Color(0xFF5CC24A), wide: 0.45);
  leaf(c, 0, 0.8, 0.6, 1.1, const Color(0xFF5CC24A), wide: 0.45);
  if (!open) {
    for (final a in const [-0.35, 0.35, 0.0]) {
      at(c, 0, 0.1, () => ball(c, 0, -0.32, 0.17, 0.38, const Color(0xFFD98AB4), edge: 0.06), turn: a);
    }
    return;
  }
  for (var i = 0; i < 8; i++) {
    at(c, 0, -0.2, () => ball(c, 0, -0.5, 0.21, 0.3, i.isEven ? const Color(0xFFFF8FC0) : const Color(0xFFFFB9DA), edge: 0.05), turn: i * pi / 4);
  }
  ball(c, 0, -0.2, 0.34, 0.34, const Color(0xFFFFF0B0), edge: 0.05);
  heart(c, const Offset(0, -0.18), 0.22);
}

/// The three areas as little round pictures.
void areaSign(Canvas c, ZotTheme t) {
  final disc = Rect.fromCircle(center: Offset.zero, radius: 1);
  c.save();
  c.clipPath(Path()..addOval(disc));
  switch (t) {
    case ZotTheme.meadow:
      c.drawRect(disc, fill(const Color(0xFF8FD8FF)));
      c.drawOval(const Rect.fromLTRB(-1.6, 0.1, 1.4, 2), fill(const Color(0xFF84D158)));
      c.drawOval(const Rect.fromLTRB(-0.6, 0.35, 2, 2), fill(const Color(0xFF55B14C)));
      daisy(c, -0.4, 0.34, 0.4, Colors.white);
      daisy(c, 0.36, 0.56, 0.32, const Color(0xFFFFB3D1));
    case ZotTheme.beach:
      c.drawRect(disc, fill(const Color(0xFFBDEBFF)));
      ball(c, 0.5, -0.5, 0.24, 0.24, const Color(0xFFFFE25E), edge: 0);
      c.drawRect(const Rect.fromLTRB(-1, -0.05, 1, 1), fill(const Color(0xFF3AA8E8)));
      c.drawOval(const Rect.fromLTRB(-1.6, 0.3, 1.2, 2), fill(const Color(0xFFF7DFA2)));
      at(c, -0.1, 0.62, () => shellSign(c), sx: 0.36);
      c.drawPath(Path()..moveTo(-0.62, 0.6)..quadraticBezierTo(-0.7, 0, -0.44, -0.4), line(const Color(0xFF9A6A3F), 0.13));
      for (final a in const [-1.7, -0.9, 0.0, 0.9, 1.7]) {
        leaf(c, -0.44, -0.38, 0.56, a, const Color(0xFF4FAE4A), wide: 0.25);
      }
    case ZotTheme.volcano:
      c.drawRect(disc, fill(const Color(0xFFFFB56B)));
      flame(c, 0, -0.24, 0.6, 0, halo: false);
      solid(c, polygon(const [Offset(-1.1, 1), Offset(-0.26, -0.3), Offset(0.26, -0.3), Offset(1.1, 1)]), const Color(0xFF6A5A70), edge: 0.07);
      c.drawPath(Path()..moveTo(0.04, -0.28)..quadraticBezierTo(-0.1, 0.1, 0.12, 0.5), line(const Color(0xFFFF7A1F), 0.2));
  }
  c.restore();
  c.drawOval(disc, line(Colors.white, 0.12));
}

void mapSign(Canvas c) {
  for (final (x, col, up) in const [(-0.6, Color(0xFFBFE58A), 0.1), (0.0, Color(0xFFFBE6AE), -0.1), (0.6, Color(0xFFFFB98A), 0.1)]) {
    solid(c, polygon([Offset(x - 0.31, -0.7 + up), Offset(x + 0.31, -0.7 - up), Offset(x + 0.31, 0.75 - up), Offset(x - 0.31, 0.75 + up)]), col, edge: 0.07);
  }
  final way = Path()..moveTo(-0.7, 0.36)..quadraticBezierTo(-0.3, -0.1, 0.02, 0.2)..quadraticBezierTo(0.3, 0.44, 0.58, -0.2);
  c.drawPath(way, line(Colors.white, 0.13));
  c.drawPath(way, line(const Color(0xFFE0452E), 0.07));
  c.drawPath(starPath(const Offset(0.6, -0.26), 0.24), fill(const Color(0xFFF0433F)));
}
