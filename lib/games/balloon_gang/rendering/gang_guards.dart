import 'dart:math';
import 'package:flutter/material.dart';
import '../models/gang_types.dart';
import 'gang_brush.dart';

const _gold = Color(0xFFFFC52E);
const _steel = Color(0xFF9FB4CE);
const _red = Color(0xFFF0433F);
const _ice = Color(0xFF8FE3FF);

/// All idle movements repeat after this time in seconds.
const double kGuardLoop = 2 * pi / 3;

/// Draws a hero about [radius] around [center]. Every [tier] has its own
/// equipment. [attack] runs from 0 to 1 during a shot (0 = resting).
void drawGuard(
  Canvas canvas,
  GuardKind kind,
  Offset center,
  double radius, {
  int tier = 0,
  int level = 1,
  double attack = 0,
  double time = 0,
  bool lookLeft = false,
  bool stand = true,
  bool body = true,
}) {
  final hero = _Hero(canvas, tier, time + kind.index * 1.7, attack);
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.scale(radius);

  glow(canvas, const Offset(0.1, 1.0), 1.15, 0.36, const Color(0x66201038));
  if (stand) _stand(canvas, level);
  if (!body) {
    canvas.restore();
    return;
  }
  if (tier >= GuardKind.maxTier) {
    hero.aura(switch (kind) {
    GuardKind.octopus => const Color(0xFF55F0FF),
    GuardKind.penguin => _ice,
    GuardKind.chicken => const Color(0xFF8DEBFF),
    GuardKind.raccoon => const Color(0xFFFF8AD0),
    GuardKind.elephant => const Color(0xFF6BD8FF),
    GuardKind.sheep => const Color(0xFFC9A2FF),
    GuardKind.rat => const Color(0xFF9DF3FF),
    _ => const Color(0xFFFFE27A),
    });
  }

  canvas.save();
  final breathe = sin(hero.time * 3) * 0.018;
  canvas.translate(0, 0.84);
  canvas.scale((lookLeft ? -1 : 1) * (1 - breathe), 1 + breathe);
  canvas.translate(0, -0.84);
  switch (kind) {
    case GuardKind.hedgehog:
      hero.hedgehog();
    case GuardKind.octopus:
      hero.octopus();
    case GuardKind.penguin:
      hero.penguin();
    case GuardKind.chicken:
      hero.chicken();
    case GuardKind.raccoon:
      hero.raccoon();
    case GuardKind.owl:
      hero.owl();
    case GuardKind.squirrel:
      hero.squirrel();
    case GuardKind.rat:
      hero.rat();
    case GuardKind.elephant:
      hero.elephant();
    case GuardKind.sheep:
      hero.sheep();
  }
  canvas.restore();

  for (var i = 0; i < tier; i++) {
    final o = Offset((i - (tier - 1) / 2) * 0.4, 1.07);
    solid(canvas, starPath(o, 0.2, inner: 0.52), const Color(0xFFFFD93B), edge: 0.05);
  }
  canvas.restore();
}

/// Hazelnut about 1 around the origin; steel band and gold for the upgrades.
void drawNut(Canvas canvas, int tier) {
  final shell = tier >= 3 ? _gold : const Color(0xFFC47A3A);
  ball(canvas, 0, 0.12, 0.86, 0.86, shell, edge: 0.13);
  if (tier == 2) canvas.drawArc(const Rect.fromLTRB(-0.8, -0.05, 0.8, 0.75), 0.15, pi - 0.3, false, line(_steel, 0.2));
  solid(
    canvas,
    Path()
      ..moveTo(-0.92, -0.05)
      ..quadraticBezierTo(-0.85, -0.95, 0, -0.95)
      ..quadraticBezierTo(0.85, -0.95, 0.92, -0.05)
      ..quadraticBezierTo(0, -0.42, -0.92, -0.05)
      ..close(),
    tier >= 3 ? const Color(0xFFE8892B) : const Color(0xFF7A4A24),
    edge: 0.13,
  );
  canvas.drawLine(const Offset(0, -0.92), const Offset(0.14, -1.2), line(const Color(0xFF5A3418), 0.2));
  shine(canvas, -0.36, 0.1, 0.2, 0.12);
}

/// Two big front teeth, hanging down from the origin, about 1 high.
void drawTeeth(Canvas canvas, int tier) {
  final c = tier >= 3 ? const Color(0xFF8DEBFF) : (tier == 2 ? const Color(0xFFB9CCE4) : Colors.white);
  for (final left in const [-0.46, 0.02]) {
    final tooth = RRect.fromRectAndCorners(
      Rect.fromLTWH(left, 0, 0.44, 1),
      bottomLeft: const Radius.circular(0.14),
      bottomRight: const Radius.circular(0.14),
    );
    canvas.drawRRect(tooth, line(kGangInk, 0.2));
    canvas.drawRRect(tooth, fill(c));
    if (tier >= 2) canvas.drawLine(Offset(left + 0.12, 0.65), Offset(left + 0.32, 0.2), line(Colors.white, 0.1));
  }
}

/// Permanent levels that look the same share one stand.
int standOf(int level) => level < 5 ? 1 : level ~/ 5 * 5;

/// The stand shows the permanent level: wood, silver, gold, diamond, magic.
void _stand(Canvas canvas, int level) {
  final c = switch (standOf(level)) {
    1 => const Color(0xFFBF8A55),
    5 => const Color(0xFFC9D6E6),
    10 => _gold,
    15 => const Color(0xFF4FD8F5),
    _ => const Color(0xFFE05BF0),
  };
  const side = Rect.fromLTRB(-0.88, 0.62, 0.88, 1.2);
  canvas.drawOval(side, fill(shade(c, 0.45)));
  canvas.drawOval(side, line(shade(c, 0.68), 0.05));
  const top = Rect.fromLTRB(-0.88, 0.55, 0.88, 1.08);
  canvas.drawOval(top, vertical(top, tint(c, 0.45), c));
  canvas.drawOval(top.deflate(0.1), line(shade(c, 0.2), 0.035));
  if (level >= 15) {
    // Little stars along the front
    for (final x in const [-0.5, 0.0, 0.5]) {
      canvas.drawPath(starPath(Offset(x, 1.1 - x * x * 0.3), 0.13), fill(Colors.white));
    }
  }
}

class _Hero {
  final Canvas canvas;
  final int tier;
  final double time;
  final double attack;

  /// Up and down again during a shot.
  final double punch;
  _Hero(this.canvas, this.tier, this.time, this.attack) : punch = attack <= 0 || attack >= 1 ? 0 : sin(attack * pi);

  void aura(Color c) {
    glow(canvas, Offset.zero, 1.5, 1.5, c.withValues(alpha: 0.42));
    at(canvas, 0, 0, () {
      for (var i = 0; i < 8; i++) {
        final a = i * pi / 4;
        canvas.drawPath(
          polygon([Offset.zero, Offset.fromDirection(a - 0.13, 1.5), Offset.fromDirection(a + 0.13, 1.5)]),
          fill(c.withValues(alpha: 0.17)),
        );
      }
    }, turn: time * 0.375);
  }

  /// Big shiny eyes that blink from time to time.
  void eyes(double y, double dx, double r, {Color iris = const Color(0xFF6B3E26), bool white = true, double x = 0}) {
    final closed = time % kGuardLoop < 0.1;
    for (final side in const [-1.0, 1.0]) {
      final o = Offset(x + side * dx, y);
      if (closed) {
        canvas.drawArc(Rect.fromCircle(center: o, radius: r * 0.8), 0.2, pi - 0.4, false, line(kGangInk, 0.055));
        continue;
      }
      if (white) {
        final rect = Rect.fromCenter(center: o, width: r * 2, height: r * 2.3);
        canvas.drawOval(rect, vertical(rect, const Color(0xFFDDE3F2), Colors.white));
        canvas.drawOval(rect, line(kGangInk, 0.04));
      }
      final p = o + Offset(r * 0.14, r * 0.1), k = white ? 0.7 : 1.0;
      canvas.drawCircle(p, r * k, fill(shade(iris, 0.45)));
      canvas.drawCircle(p + Offset(0, r * k * 0.25), r * k * 0.66, fill(iris));
      canvas.drawCircle(p, r * k * 0.5, fill(const Color(0xFF160C26)));
      canvas.drawCircle(p + Offset(-r * k * 0.3, -r * k * 0.36), r * k * 0.34, fill(Colors.white));
      canvas.drawCircle(p + Offset(r * k * 0.36, r * k * 0.36), r * k * 0.16, fill(const Color(0xDDFFFFFF)));
    }
  }

  void cheeks(double y, double dx) {
    for (final side in const [-1.0, 1.0]) {
      glow(canvas, Offset(side * dx, y), 0.17, 0.12, const Color(0xAAFF6F86));
    }
  }

  void smile(double x, double y, double w) =>
      canvas.drawArc(Rect.fromCenter(center: Offset(x, y), width: w, height: w * 0.7), 0.25, pi - 0.5, false, line(kGangInk, 0.05));

  void crown(double y, Color c, {double size = 1}) => at(canvas, 0, y, () {
        solid(
          canvas,
          polygon(const [
            Offset(-0.42, 0.1), Offset(-0.5, -0.36), Offset(-0.23, -0.14), Offset(0, -0.48),
            Offset(0.23, -0.14), Offset(0.5, -0.36), Offset(0.42, 0.1),
          ]),
          c,
          edge: 0.05,
        );
        for (final (x, gem) in const [(-0.24, _red), (0.0, Color(0xFF38B6FF)), (0.24, _red)]) {
          canvas.drawCircle(Offset(x, -0.01), 0.055, fill(gem));
        }
      }, sx: size);

  void goggles(double y, double dx, double r, Color glass) {
    canvas.drawLine(Offset(-0.76, y + 0.05), Offset(0.76, y + 0.05), line(const Color(0xFF5B3A29), 0.12));
    for (final side in const [-1.0, 1.0]) {
      canvas.drawCircle(Offset(side * dx, y), r, fill(const Color(0xFF7A5232)));
      canvas.drawCircle(Offset(side * dx, y), r, line(const Color(0xFF36211A), 0.04));
      final rect = Rect.fromCircle(center: Offset(side * dx, y), radius: r * 0.72);
      canvas.drawOval(rect, glossy(rect, glass));
      shine(canvas, side * dx - r * 0.2, y - r * 0.25, r * 0.28, r * 0.13);
    }
  }

  // --- Piks: spins like a saw when he shoots -------------------------------

  void hedgehog() {
    final quills = const [Color(0xFF94582F), Color(0xFF94582F), Color(0xFF7F9DC4), Color(0xFFFFB81F)][tier];
    final tips = const [Color(0xFFE9C08F), Color(0xFFF2C78F), Color(0xFFF4FAFF), Color(0xFFFFF6B8)][tier];
    // Longer quills with every step
    final long = 1.04 + tier * 0.06;
    at(canvas, 0, -0.06, () {
      for (final (r, turn, c) in [(long, 0.0, shade(quills, 0.3)), (long * 0.87, 0.2, quills), (long * 0.72, 0.05, tint(quills, 0.18))]) {
        final ring = starPath(Offset.zero, r, points: 16, inner: 0.7, turn: turn);
        canvas.drawPath(ring, fill(c));
        canvas.drawPath(ring, line(shade(quills, 0.62), 0.045));
        for (var i = 0; i < 16; i++) {
          final a = -pi / 2 + turn + i * pi / 8;
          canvas.drawLine(Offset.fromDirection(a, r * 0.84), Offset.fromDirection(a, r * 0.95), line(tips, 0.055));
        }
      }
    }, turn: Curves.easeInOut.transform(attack.clamp(0, 1)) * pi * (tier >= 3 ? 2 : 1));

    final shoes = tier >= 1 ? _red : const Color(0xFFE6B080);
    for (final side in const [-1.0, 1.0]) {
      ball(canvas, side * 0.3, 0.8, 0.24, 0.14, shoes);
      if (tier >= 1) canvas.drawLine(Offset(side * 0.3 - 0.12, 0.88), Offset(side * 0.3 + 0.14, 0.88), line(Colors.white, 0.05));
    }
    ball(canvas, 0.04, 0.24, 0.66, 0.58, const Color(0xFFFFDDB3));
    ball(canvas, -0.56, -0.18, 0.15, 0.15, const Color(0xFFE6A878));
    ball(canvas, 0.62, -0.18, 0.15, 0.15, const Color(0xFFE6A878));
    if (tier >= 2) {
      // Breastplate
      solid(canvas, polygon(const [Offset(-0.34, 0.52), Offset(0.42, 0.52), Offset(0.3, 0.8), Offset(0.04, 0.9), Offset(-0.22, 0.8)]), tier == 3 ? _gold : _steel);
      canvas.drawPath(starPath(const Offset(0.04, 0.67), 0.1), fill(tier == 3 ? _red : Colors.white));
    }
    eyes(0.08, 0.25, 0.17, x: 0.05);
    cheeks(0.34, 0.44);
    ball(canvas, 0.07, 0.29, 0.12, 0.095, const Color(0xFF3B2430), edge: 0);
    shine(canvas, 0.04, 0.26, 0.04, 0.022, -0.3, 0.9);
    smile(0.07, 0.4, 0.24);
    if (tier >= 1) {
      // Headband with two loose ends
      final band = tier == 3 ? const Color(0xFF7B3FF2) : _red;
      for (final (dy, k) in const [(0.0, 1.0), (0.1, 0.75)]) {
        at(canvas, -0.55, -0.2 + dy, () {
          solid(canvas, polygon([const Offset(0, -0.07), Offset(-0.55 * k, -0.16), Offset(-0.48 * k, 0.03), const Offset(0, 0.07)]), band, edge: 0.04);
        }, turn: sin(time * 6 + dy * 9) * 0.22 - 0.1);
      }
      final path = Path()
        ..moveTo(-0.58, -0.12)
        ..quadraticBezierTo(0.05, -0.42, 0.66, -0.12);
      canvas.drawPath(path, line(shade(band, 0.6), 0.2));
      canvas.drawPath(path, line(band, 0.13));
      if (tier == 3) solid(canvas, starPath(const Offset(0.05, -0.28), 0.16), _gold, edge: 0.04);
    }
  }

  // --- Otto: pumps himself up and whirls his arms ---------------------------

  void octopus() {
    final skin = const [Color(0xFFB57BF2), Color(0xFFB57BF2), Color(0xFFFF6BA6), Color(0xFF4F6BFF)][tier];
    final spot = const [Color(0xFFD9B8FF), Color(0xFFD9B8FF), Color(0xFFFFC1D8), Color(0xFF6BF7FF)][tier];
    final arms = tier >= 3 ? 8 : 6;
    for (var i = 0; i < arms; i++) {
      final f = i / (arms - 1) * 2 - 1; // -1 left, 1 right
      final wave = sin(time * 3 + i * 1.3) * 0.07;
      final reach = 1 + punch * 0.35;
      final arm = Path()
        ..moveTo(f * 0.42, 0.35)
        ..cubicTo(f * 0.65, 0.75, f * 0.9 * reach, 0.95 - punch * 0.3, f * 1.02 * reach + wave, 0.62 - punch * 0.55 - f.abs() * 0.1);
      canvas.drawPath(arm, line(shade(skin, 0.6), 0.31));
      canvas.drawPath(arm, line(shade(skin, 0.12), 0.21));
      canvas.drawPath(arm.shift(const Offset(-0.02, -0.03)), line(tint(skin, 0.3), 0.07));
      canvas.drawCircle(Offset(f * 1.02 * reach + wave, 0.62 - punch * 0.55 - f.abs() * 0.1), 0.07, fill(spot));
    }
    at(canvas, 0, 0.45, () {
      ball(canvas, 0, -0.55, 0.8, 0.78, skin);
      shine(canvas, -0.36, -0.98, 0.2, 0.1);
      for (final (x, y, r) in const [(0.48, -0.95, 0.09), (0.62, -0.72, 0.06), (0.3, -1.12, 0.06), (-0.66, -0.5, 0.06)]) {
        if (tier >= 3) glow(canvas, Offset(x, y), r * 2.2, r * 2.2, spot);
        canvas.drawCircle(Offset(x, y), r, fill(spot));
      }
      eyes(-0.42, 0.29, 0.23, iris: tier >= 3 ? const Color(0xFF16B8D8) : const Color(0xFF5B2D9B));
      cheeks(-0.12, 0.52);
      // The mouth is an ink cannon from step 2 on
      if (tier >= 2) {
        ball(canvas, 0, -0.03, 0.19, 0.16, tier == 3 ? _gold : const Color(0xFFFF9CC4), edge: 0.05);
        canvas.drawOval(Rect.fromCenter(center: const Offset(0, -0.03), width: 0.2, height: 0.17), fill(const Color(0xFF2A1145)));
      } else {
        ball(canvas, 0, -0.06, 0.09, 0.09, const Color(0xFF6B2FA8), edge: 0);
      }
      if (tier == 1 || tier == 2) goggles(-0.94, 0.25, 0.2, const Color(0xFF52D6FF));
      if (tier >= 3) {
        // Captain's hat
        solid(
          canvas,
          Path()
            ..moveTo(-0.62, -1.02)
            ..quadraticBezierTo(-0.78, -1.62, 0, -1.56)
            ..quadraticBezierTo(0.78, -1.62, 0.62, -1.02)
            ..quadraticBezierTo(0, -1.28, -0.62, -1.02)
            ..close(),
          Colors.white,
        );
        final brim = Path()
          ..moveTo(-0.62, -1.05)
          ..quadraticBezierTo(0, -1.33, 0.62, -1.05);
        canvas.drawPath(brim, line(const Color(0xFF16204F), 0.19));
        canvas.drawPath(brim, line(const Color(0xFF2B3E96), 0.12));
        solid(canvas, starPath(const Offset(0, -1.24), 0.17), _gold, edge: 0.04);
      }
    }, sx: 1 + punch * 0.13, sy: 1 - punch * 0.08);
  }

  // --- Pingo: throws up his wings and lets it snow --------------------------

  void penguin() {
    if (tier >= 3) {
      // Cape
      at(canvas, 0, 0, () {
        solid(
          canvas,
          Path()
            ..moveTo(-0.45, -0.05)
            ..quadraticBezierTo(-1.05, 0.4, -0.95, 0.88)
            ..quadraticBezierTo(0, 0.7, 0.95, 0.88)
            ..quadraticBezierTo(1.05, 0.4, 0.45, -0.05)
            ..close(),
          const Color(0xFF6E5BF0),
        );
      }, sx: 1 + sin(time * 3) * 0.05, sy: 1);
    }
    if (tier >= 2) {
      for (final (x, h, lean) in const [(-0.86, 0.62, -0.14), (-0.62, 0.42, -0.05), (0.88, 0.55, 0.14), (0.66, 0.36, 0.04)]) {
        iceShard(canvas, x, 0.94, h * (1 + punch * 0.5), lean);
      }
    }
    final body = tier >= 3 ? const Color(0xFF2C6FE0) : const Color(0xFF3B5BA8);
    for (final side in const [-1.0, 1.0]) {
      ball(canvas, side * 0.27, 0.84, 0.25, 0.12, const Color(0xFFFF9A24));
    }
    void wing(double side) => at(canvas, side * 0.6, 0.02, () {
          ball(canvas, 0, 0.32, 0.16, 0.4, shade(body, 0.12));
        }, turn: -side * (0.32 + punch * 2.1 + sin(time * 3) * 0.05));
    wing(-1);
    wing(1);
    ball(canvas, 0, 0.02, 0.7, 0.86, body);
    ball(canvas, 0, 0.36, 0.5, 0.48, const Color(0xFFF7FAFF), edge: 0);
    for (final side in const [-1.0, 1.0]) {
      ball(canvas, side * 0.21, -0.26, 0.29, 0.32, const Color(0xFFF7FAFF), edge: 0);
    }
    eyes(-0.24, 0.22, 0.17, iris: const Color(0xFF2F7BD8), white: false);
    cheeks(-0.02, 0.42);
    solid(canvas, Path()..moveTo(-0.17, -0.1)..quadraticBezierTo(0, -0.22, 0.17, -0.1)..quadraticBezierTo(0.05, 0.12, 0, 0.12)..quadraticBezierTo(-0.05, 0.12, -0.17, -0.1), const Color(0xFFFFA52E), edge: 0.045);
    // Scarf with a loose end
    final scarf = tier >= 3 ? const Color(0xFF9FF0FF) : _red;
    at(canvas, 0.36, 0.24, () {
      bar(canvas, const Rect.fromLTRB(-0.1, 0, 0.12, 0.44), 0.05, scarf, edge: 0.045);
      canvas.drawLine(const Offset(-0.07, 0.3), const Offset(0.09, 0.3), line(Colors.white, 0.05));
    }, turn: -0.25 + sin(time * 3) * 0.12);
    final wrap = Path()
      ..moveTo(-0.56, 0.12)
      ..quadraticBezierTo(0, 0.38, 0.56, 0.12);
    canvas.drawPath(wrap, line(shade(scarf, 0.6), 0.24));
    canvas.drawPath(wrap, line(scarf, 0.16));

    if (tier == 1 || tier == 2) {
      // Woolly hat
      final hat = tier == 1 ? const Color(0xFF35C0B8) : const Color(0xFF8B6BFF);
      solid(canvas, Path()..moveTo(-0.52, -0.52)..quadraticBezierTo(-0.5, -1.15, 0, -1.12)..quadraticBezierTo(0.5, -1.15, 0.52, -0.52)..close(), hat);
      bar(canvas, const Rect.fromLTRB(-0.58, -0.66, 0.58, -0.44), 0.11, Colors.white);
      ball(canvas, 0.02, -1.16, 0.16, 0.16, Colors.white);
    }
    if (tier >= 2) {
      // Magic wand made of ice
      at(canvas, 0.8, 0.2 - punch * 0.5, () {
        canvas.drawLine(const Offset(0, 0.6), const Offset(0, -0.3), line(const Color(0xFF3C2A66), 0.13));
        canvas.drawLine(const Offset(0, 0.6), const Offset(0, -0.3), line(const Color(0xFFB98CFF), 0.07));
        glow(canvas, const Offset(0, -0.46), 0.42, 0.42, const Color(0xAA8FE3FF));
        solid(canvas, polygon(const [Offset(0, -0.78), Offset(0.17, -0.46), Offset(0, -0.2), Offset(-0.17, -0.46)]), _ice, edge: 0.04);
      }, turn: 0.18 + punch * 0.4);
    }
    if (tier >= 3) {
      for (final (x, h, lean) in const [(-0.36, 0.36, -0.1), (0.36, 0.36, 0.1), (-0.18, 0.5, -0.04), (0.18, 0.5, 0.04), (0.0, 0.66, 0.0)]) {
        iceShard(canvas, x, -0.62, h, lean);
      }
      for (var i = 0; i < 4; i++) {
        final a = time * 0.75 + i * pi / 2;
        at(canvas, cos(a) * 1.15, sin(a) * 0.25 + 0.55, () => snowflake(canvas, 0.15, Colors.white, 0.04));
      }
    }
  }

  // --- Berta: jumps up and shows the egg ------------------------------------

  void chicken() {
    // Nest
    const nest = Rect.fromLTRB(-0.82, 0.42, 0.82, 1.02);
    canvas.drawOval(nest, fill(const Color(0xFF6E4320)));
    final egg = 0.24 + tier * 0.07;
    void eggAt(double x, double y) {
      final c = tier >= 3 ? const Color(0xFF7BE6FF) : _gold;
      if (tier >= 2) glow(canvas, Offset(x, y), egg * 2, egg * 2, c.withValues(alpha: 0.5));
      if (tier >= 3) {
        // Diamond egg with facets
        final p = polygon([Offset(x, y - egg * 1.3), Offset(x + egg * 0.95, y - egg * 0.2), Offset(x + egg * 0.6, y + egg), Offset(x - egg * 0.6, y + egg), Offset(x - egg * 0.95, y - egg * 0.2)]);
        solid(canvas, p, c, edge: 0.04);
        canvas.drawPath(polygon([Offset(x, y - egg * 1.3), Offset(x + egg * 0.35, y - egg * 0.1), Offset(x - egg * 0.35, y - egg * 0.1)]), fill(const Color(0xCCFFFFFF)));
        canvas.drawLine(Offset(x - egg * 0.95, y - egg * 0.2), Offset(x + egg * 0.95, y - egg * 0.2), line(const Color(0xAAFFFFFF), 0.03));
      } else {
        ball(canvas, x, y, egg * 0.82, egg, c, edge: 0.045);
        shine(canvas, x - egg * 0.3, y - egg * 0.45, egg * 0.2, egg * 0.1);
      }
    }

    if (punch > 0) eggAt(0, 0.5);
    at(canvas, 0, -punch * 0.75, () {
      for (final (turn, c) in const [(-0.5, Color(0xFFFFFFFF)), (-0.15, Color(0xFFFFE3B0)), (0.2, Color(0xFFFFFFFF))]) {
        at(canvas, -0.6, 0.08, () => ball(canvas, -0.18, 0, 0.32, 0.12, c, edge: 0.045), turn: turn + 0.6);
      }
      for (final (x, y, r) in const [(-0.2, -0.74, 0.15), (0.2, -0.76, 0.15), (0.0, -0.86, 0.19)]) {
        ball(canvas, x, y, r, r * 1.15, _red, edge: 0.05);
      }
      ball(canvas, 0, 0.0, 0.74, 0.74, const Color(0xFFFFF7E8));
      for (final side in const [-1.0, 1.0]) {
        at(canvas, side * 0.62, -0.02, () => ball(canvas, 0, 0.24, 0.17, 0.32, const Color(0xFFFFE2B5)),
            turn: -side * (0.12 + punch * 1.9 * (0.7 + 0.3 * sin(attack * 34))));
      }
      if (tier < 3) eyes(-0.18, 0.26, 0.17);
      cheeks(0.08, 0.46);
      ball(canvas, 0, 0.24, 0.1, 0.14, _red, edge: 0.04);
      solid(canvas, Path()..moveTo(-0.2, 0)..quadraticBezierTo(0, -0.16, 0.2, 0)..quadraticBezierTo(0.06, 0.2, 0, 0.2)..quadraticBezierTo(-0.06, 0.2, -0.2, 0), const Color(0xFFFFA92E), edge: 0.045);
      if (tier >= 2) {
        // Gold chain
        final chain = Path()..moveTo(-0.42, 0.3)..quadraticBezierTo(0, 0.68, 0.42, 0.3);
        canvas.drawPath(chain, line(const Color(0xFF9A6410), 0.11));
        canvas.drawPath(chain, line(_gold, 0.065));
        ball(canvas, 0, 0.52, 0.15, 0.15, tier >= 3 ? const Color(0xFF7BE6FF) : _gold, edge: 0.04);
      }
      if (tier == 1 || tier == 2) {
        // Straw hat
        ball(canvas, 0, -0.56, 0.72, 0.17, const Color(0xFFF2C75A));
        solid(canvas, Path()..moveTo(-0.38, -0.58)..quadraticBezierTo(-0.36, -1.02, 0, -1.02)..quadraticBezierTo(0.36, -1.02, 0.38, -0.58)..close(), const Color(0xFFF7D574));
        canvas.drawLine(const Offset(-0.36, -0.65), const Offset(0.36, -0.65), line(tier == 2 ? const Color(0xFF7B3FF2) : _red, 0.12));
      }
      if (tier >= 3) {
        // Star sunglasses and crown
        canvas.drawLine(const Offset(-0.62, -0.22), const Offset(0.62, -0.22), line(const Color(0xFF3A1446), 0.07));
        for (final side in const [-1.0, 1.0]) {
          solid(canvas, starPath(Offset(side * 0.29, -0.18), 0.3, inner: 0.62), const Color(0xFFFF4FA3), edge: 0.05);
          shine(canvas, side * 0.29 - 0.07, -0.26, 0.08, 0.035);
        }
        crown(-0.7, _gold);
      }
    });
    if (punch <= 0) eggAt(0.52, 0.62);
    // Front of the nest
    final front = Path()
      ..moveTo(-0.84, 0.66)
      ..quadraticBezierTo(0, 0.98, 0.84, 0.66)
      ..quadraticBezierTo(0.72, 1.1, 0, 1.12)
      ..quadraticBezierTo(-0.72, 1.1, -0.84, 0.66)
      ..close();
    solid(canvas, front, const Color(0xFFD9A045));
    for (var i = 0; i < 11; i++) {
      final x = -0.7 + i * 0.14;
      canvas.drawLine(Offset(x, 0.8 + (1 - x * x) * 0.1), Offset(x + (i.isEven ? 0.16 : -0.12), 0.94 + (1 - x * x) * 0.1), line(i % 3 == 0 ? const Color(0xFF9A6A22) : const Color(0xFFF7D27A), 0.035));
    }
  }

  // --- Rocco: throws from the bucket, later fires a cannon ------------------

  void raccoon() {
    const fur = Color(0xFF98A5BA);
    // Striped tail
    at(canvas, -0.55, 0.55, () {
      for (var i = 0; i < 5; i++) {
        ball(canvas, -0.1 - i * 0.13, -i * 0.15, 0.2, 0.18, i.isOdd ? const Color(0xFF4A5268) : fur, edge: i == 4 ? 0.05 : 0.035);
      }
    }, turn: sin(time * 3) * 0.12);
    for (final side in const [-1.0, 1.0]) {
      ball(canvas, side * 0.3, 0.82, 0.22, 0.12, const Color(0xFF4A5268));
    }
    ball(canvas, 0, 0.4, 0.52, 0.46, fur);
    ball(canvas, 0, 0.48, 0.32, 0.32, const Color(0xFFF1F4FA), edge: 0);
    for (final side in const [-1.0, 1.0]) {
      ball(canvas, side * 0.52, -0.68, 0.23, 0.25, fur);
      ball(canvas, side * 0.52, -0.66, 0.12, 0.14, const Color(0xFFFFB3C4), edge: 0);
    }
    ball(canvas, 0, -0.18, 0.78, 0.64, fur);
    for (final side in const [-1.0, 1.0]) {
      at(canvas, side * 0.33, -0.18, () => ball(canvas, 0, 0, 0.36, 0.25, const Color(0xFF444C62), edge: 0), turn: side * 0.35);
      at(canvas, side * 0.34, -0.5, () => ball(canvas, 0, 0, 0.26, 0.08, const Color(0xFFF1F4FA), edge: 0), turn: side * 0.3);
    }
    ball(canvas, 0, 0.12, 0.34, 0.26, const Color(0xFFF7F9FD), edge: 0);
    eyes(-0.18, 0.29, 0.17);
    ball(canvas, 0, 0.02, 0.12, 0.09, const Color(0xFF2B1F33), edge: 0);
    shine(canvas, -0.03, -0.01, 0.04, 0.02, -0.3, 0.9);
    smile(0, 0.13, 0.26);

    if (tier == 1) {
      // Cap worn backwards
      solid(canvas, Path()..moveTo(-0.56, -0.58)..quadraticBezierTo(-0.5, -1.08, 0, -1.06)..quadraticBezierTo(0.5, -1.08, 0.56, -0.58)..quadraticBezierTo(0, -0.78, -0.56, -0.58)..close(), const Color(0xFFFF8A2B));
      ball(canvas, -0.62, -0.6, 0.27, 0.09, const Color(0xFFE0661A));
      ball(canvas, 0, -1.05, 0.07, 0.05, Colors.white, edge: 0.03);
    }
    if (tier >= 2) goggles(-0.66, 0.26, 0.22, tier == 3 ? const Color(0xFFFF7AD0) : const Color(0xFF7CF08A));

    if (tier < 2) {
      // Bucket and a brush or a paint ball ready to throw
      at(canvas, 0.62, 0.42, () {
        solid(canvas, polygon(const [Offset(-0.28, -0.12), Offset(0.28, -0.12), Offset(0.2, 0.42), Offset(-0.2, 0.42)]), const Color(0xFFC7D2E0));
        ball(canvas, 0, -0.12, 0.28, 0.1, const Color(0xFFFF6BB5));
        solid(canvas, Path()..moveTo(-0.24, -0.06)..lineTo(-0.02, -0.06)..lineTo(-0.05, 0.14)..quadraticBezierTo(-0.1, 0.22, -0.14, 0.12)..close(), const Color(0xFFFF6BB5), edge: 0);
      });
      at(canvas, 0.42, 0.22, () {
        canvas.drawLine(Offset.zero, const Offset(0.36, -0.12), line(shade(fur, 0.6), 0.25));
        canvas.drawLine(Offset.zero, const Offset(0.36, -0.12), line(fur, 0.16));
        ball(canvas, 0.42, -0.16, 0.15, 0.15, tier == 1 ? const Color(0xFF38C6F4) : const Color(0xFFFF6BB5), edge: 0.045);
      }, turn: 0.35 - punch * 1.35);
    } else {
      // Paint cannon with recoil
      final barrel = tier == 3 ? const Color(0xFF7B4BF0) : const Color(0xFF4FA36B);
      at(canvas, 0.28 - punch * 0.24, 0.42, () {
        bar(canvas, const Rect.fromLTRB(-0.46, -0.24, 0.62, 0.24), 0.14, barrel);
        if (tier == 3) {
          for (final (i, c) in const [Color(0xFFFF4D5E), Color(0xFFFFC52E), Color(0xFF45D06A), Color(0xFF38B6FF)].indexed) {
            canvas.drawLine(Offset(-0.24 + i * 0.17, -0.18), Offset(-0.24 + i * 0.17, 0.18), line(c, 0.11));
          }
        } else {
          canvas.drawLine(const Offset(-0.1, -0.17), const Offset(-0.1, 0.17), line(_gold, 0.09));
        }
        final wide = tier == 3 ? 0.4 : 0.31;
        ball(canvas, 0.64, 0, 0.17, wide, tier == 3 ? _gold : tint(barrel, 0.2));
        canvas.drawOval(Rect.fromCenter(center: const Offset(0.67, 0), width: 0.19, height: wide * 1.4), fill(const Color(0xFF241238)));
        if (punch > 0.2) {
          glow(canvas, const Offset(0.95, 0), 0.5 * punch, 0.5 * punch, const Color(0xFFFFF0A0));
          canvas.drawPath(starPath(const Offset(0.95, 0), 0.34, points: 7), fill(const Color(0xEEFFFFFF)));
        }
        ball(canvas, -0.05, 0.24, 0.15, 0.12, fur, edge: 0.05);
      }, turn: -0.28 - punch * 0.25);
    }
  }

  // --- Eulilia: flaps her wings, at the end she floats --------------------------

  void owl() {
    final feather = const [Color(0xFFB87842), Color(0xFFB87842), Color(0xFF8399BF), Color(0xFFFFB42B)][tier];
    final belly = tier >= 3 ? const Color(0xFFFFF3C4) : const Color(0xFFFFE0AE);
    final lift = tier >= 3 ? -0.14 + sin(time * 3) * 0.07 : 0.0;
    at(canvas, 0, lift, () {
      void wing(double side) => at(canvas, side * 0.56, -0.12, () {
            final long = 1 + tier * 0.17;
            for (var i = 3; i >= 0; i--) {
              at(canvas, 0, 0, () {
                ball(canvas, side * 0.12, 0.42 * long, 0.13, 0.36 * long, i.isEven ? feather : shade(feather, 0.14), edge: 0.045);
                if (tier >= 2) {
                  canvas.drawLine(Offset(side * 0.12, 0.5 * long), Offset(side * 0.12, 0.7 * long), line(tier == 3 ? Colors.white : const Color(0xFFEAF3FF), 0.05));
                }
              }, turn: -side * (i * (0.16 + tier * 0.05 + punch * 0.22)));
            }
          }, turn: -side * (0.05 + punch * 1.5 + (tier >= 3 ? 0.35 + sin(time * 6) * 0.16 : 0)));
      wing(-1);
      wing(1);
      for (final side in const [-1.0, 1.0]) {
        ball(canvas, side * 0.22, 0.84, 0.16, 0.09, const Color(0xFFFF9A24));
        solid(canvas, polygon([Offset(side * 0.72, -1.0), Offset(side * 0.16, -0.68), Offset(side * 0.68, -0.36)]), shade(feather, 0.12));
      }
      ball(canvas, 0, 0.06, 0.7, 0.8, feather);
      ball(canvas, 0, 0.42, 0.46, 0.42, belly, edge: 0);
      for (final (x, y) in const [(-0.18, 0.34), (0.0, 0.34), (0.18, 0.34), (-0.09, 0.5), (0.09, 0.5), (0.0, 0.66)]) {
        canvas.drawArc(Rect.fromCircle(center: Offset(x, y), radius: 0.075), 0.1, pi - 0.2, false, line(shade(feather, 0.15), 0.04));
      }
      for (final side in const [-1.0, 1.0]) {
        ball(canvas, side * 0.28, -0.22, 0.34, 0.35, const Color(0xFFFFEDC9), edge: 0.045);
      }
      eyes(-0.21, 0.27, 0.25, iris: tier >= 3 ? const Color(0xFF7B3FF2) : const Color(0xFFE8890C));
      solid(canvas, Path()..moveTo(-0.13, -0.06)..quadraticBezierTo(0, -0.16, 0.13, -0.06)..lineTo(0, 0.2)..close(), const Color(0xFFFF9A24), edge: 0.045);
      if (tier == 1) goggles(-0.68, 0.26, 0.21, const Color(0xFF6FD6FF));
      if (tier == 2) {
        // Knight's helmet
        solid(canvas, Path()..moveTo(-0.62, -0.42)..quadraticBezierTo(-0.6, -1.02, 0, -1.02)..quadraticBezierTo(0.6, -1.02, 0.62, -0.42)..quadraticBezierTo(0, -0.74, -0.62, -0.42)..close(), _steel);
        at(canvas, 0, -1.0, () => solid(canvas, Path()..moveTo(-0.06, 0)..quadraticBezierTo(-0.1, -0.5, -0.55, -0.42)..quadraticBezierTo(-0.3, -0.2, 0.08, 0.02)..close(), _red), turn: sin(time * 6) * 0.08);
        canvas.drawLine(const Offset(0, -0.98), const Offset(0, -0.6), line(tint(_steel, 0.6), 0.07));
      }
      if (tier >= 3) {
        // Wizard hat
        solid(canvas, Path()..moveTo(-0.46, -0.6)..quadraticBezierTo(-0.2, -1.1, 0.12, -1.66)..quadraticBezierTo(0.2, -1.05, 0.46, -0.6)..close(), const Color(0xFF6A3BE4));
        ball(canvas, 0, -0.6, 0.68, 0.15, const Color(0xFF7E50F2));
        for (final (x, y, r) in const [(-0.1, -0.86, 0.11), (0.16, -1.05, 0.08), (0.12, -1.66, 0.17)]) {
          canvas.drawPath(starPath(Offset(x, y), r), fill(const Color(0xFFFFE45C)));
        }
      }
    });
  }

  // --- Elli: lifts her trunk and splashes -----------------------------------

  void elephant() {
    final skin = const [Color(0xFF9DB4D6), Color(0xFF9DB4D6), Color(0xFF9DB4D6), Color(0xFF45B7E8)][tier];
    const water = Color(0xFF4CC4FA);
    if (tier >= 3) {
      // Two fountains
      for (final side in const [-1.0, 1.0]) {
        final jet = Path()
          ..moveTo(side * 0.4, 0.2)
          ..quadraticBezierTo(side * 0.75, -1.5, side * 1.25, -0.35);
        canvas.drawPath(jet, line(shade(water, 0.35), 0.24));
        canvas.drawPath(jet, line(water, 0.16));
        canvas.drawPath(jet, line(const Color(0xCCFFFFFF), 0.05));
        at(canvas, side * 1.25, -0.2 + sin(time * 6 + side) * 0.1, () => ball(canvas, 0, 0, 0.11, 0.14, water, edge: 0.04));
      }
    }
    for (final side in const [-1.0, 1.0]) {
      ball(canvas, side * 0.32, 0.76, 0.24, 0.2, shade(skin, 0.1));
      for (final dx in const [-0.1, 0.02, 0.14]) {
        canvas.drawCircle(Offset(side * 0.32 + dx, 0.88), 0.045, fill(Colors.white));
      }
    }
    ball(canvas, 0, 0.4, 0.56, 0.46, skin);
    if (tier >= 1) {
      // Swim ring
      const ring = Rect.fromLTRB(-0.72, 0.36, 0.72, 0.8);
      canvas.drawOval(ring, line(kGangInk, 0.3));
      canvas.drawOval(ring, line(tier == 3 ? _gold : _red, 0.21));
      for (final a in const [0.35, 1.2, 1.95, 2.8]) {
        canvas.drawArc(ring, a, 0.28, false, line(Colors.white, 0.18));
      }
    }
    // Ears flap
    for (final side in const [-1.0, 1.0]) {
      at(canvas, side * 0.5, -0.25, () {
        ball(canvas, side * 0.36, 0, 0.42, 0.5, skin);
        ball(canvas, side * 0.38, 0.03, 0.27, 0.34, const Color(0xFFFFB9CB), edge: 0);
      }, turn: side * (sin(time * 3) * 0.09 - punch * 0.45));
    }
    ball(canvas, 0, -0.22, 0.64, 0.6, skin);
    eyes(-0.26, 0.28, 0.18, iris: const Color(0xFF2F7BD8));
    cheeks(-0.0, 0.44);

    // The trunk swings up during a shot
    final tip = Offset.lerp(const Offset(0.5, 0.42), const Offset(1.12, -0.42), punch)!;
    final trunk = Path()
      ..moveTo(0, -0.04)
      ..cubicTo(0.0, 0.5 - punch * 0.1, 0.36 + punch * 0.3, 0.72 - punch * 0.4, tip.dx, tip.dy);
    canvas.drawPath(trunk, line(shade(skin, 0.6), 0.37));
    canvas.drawPath(trunk, line(skin, 0.27));
    canvas.drawPath(trunk.shift(const Offset(-0.03, -0.05)), line(tint(skin, 0.4), 0.07));
    if (tier >= 2) {
      ball(canvas, tip.dx, tip.dy, 0.23, 0.2, _gold);
      canvas.drawOval(Rect.fromCenter(center: tip, width: 0.22, height: 0.18), fill(const Color(0xFF24507A)));
    } else {
      canvas.drawCircle(tip, 0.08, fill(shade(skin, 0.5)));
    }
    if (punch > 0.3) glow(canvas, tip, 0.42, 0.42, const Color(0xCCBFEFFF));

    if (tier == 1) {
      // Bathing cap with a flower
      solid(canvas, Path()..moveTo(-0.54, -0.5)..quadraticBezierTo(-0.46, -1.0, 0, -1.0)..quadraticBezierTo(0.46, -1.0, 0.54, -0.5)..quadraticBezierTo(0, -0.74, -0.54, -0.5)..close(), const Color(0xFFFFD84A));
      canvas.drawPath(starPath(const Offset(0.3, -0.8), 0.18, inner: 0.7), fill(const Color(0xFFFF6BB5)));
      canvas.drawCircle(const Offset(0.3, -0.8), 0.06, fill(Colors.white));
    } else if (tier == 2) {
      // Fire helmet
      solid(canvas, Path()..moveTo(-0.5, -0.56)..quadraticBezierTo(-0.46, -1.12, 0, -1.12)..quadraticBezierTo(0.46, -1.12, 0.5, -0.56)..close(), _red);
      ball(canvas, 0, -0.56, 0.7, 0.14, shade(_red, 0.12));
      solid(canvas, starPath(const Offset(0, -0.8), 0.2), _gold, edge: 0.04);
    } else if (tier >= 3) {
      crown(-0.72, _gold);
      ball(canvas, 0, -1.28, 0.1, 0.13, water, edge: 0.04);
    }
  }

  // --- Wolli: his wool puffs up and crackles ---------------------------------

  void sheep() {
    final wool = const [Color(0xFFFFFFFF), Color(0xFFFFFFFF), Color(0xFFA9B6D6), Color(0xFF8A63E8)][tier];
    const face = Color(0xFF5A4A6E);
    const spark = Color(0xFFFFE94F);
    if (punch > 0.15) glow(canvas, Offset.zero, 1.6, 1.45, const Color(0xCCFFF3A0));
    for (final side in const [-1.0, 1.0]) {
      bar(canvas, Rect.fromCenter(center: Offset(side * 0.3, 0.76), width: 0.22, height: 0.34), 0.08, face);
    }
    at(canvas, 0, 0.1, () {
      // Outline first, so that the curls melt together
      final curls = [
        for (var i = 0; i < 10; i++)
          (Offset(cos(i * pi / 5) * 0.62, sin(i * pi / 5) * 0.52 + 0.04), 0.27 + (i % 3) * 0.02),
      ];
      for (final (o, r) in curls) {
        canvas.drawCircle(o, r + 0.055, fill(shade(wool, 0.62)));
      }
      for (final (o, r) in curls) {
        ball(canvas, o.dx, o.dy, r, r, wool, edge: 0);
      }
      ball(canvas, 0, 0.02, 0.66, 0.56, wool, edge: 0);
      for (final (x, y) in const [(-0.5, 0.3), (0.52, 0.32), (-0.05, 0.5)]) {
        canvas.drawArc(Rect.fromCircle(center: Offset(x, y), radius: 0.12), 0.4, 3.6, false, line(shade(wool, 0.22), 0.045));
      }
    }, sx: 1 + punch * 0.16);

    // Ears and face
    for (final side in const [-1.0, 1.0]) {
      at(canvas, side * 0.42, -0.24, () => ball(canvas, side * 0.2, 0, 0.24, 0.12, face), turn: side * (0.35 - punch * 0.6));
    }
    ball(canvas, 0, -0.1, 0.46, 0.5, face);
    eyes(-0.18, 0.2, 0.17, iris: tier >= 3 ? const Color(0xFFB06BFF) : const Color(0xFF3B9E5B));
    cheeks(0.1, 0.3);
    ball(canvas, 0, 0.12, 0.09, 0.06, const Color(0xFFFFA3B5), edge: 0);
    canvas.drawArc(Rect.fromCenter(center: const Offset(0, 0.2), width: 0.22, height: 0.16), 0.25, pi - 0.5, false, line(Colors.white, 0.045));
    // Curly fringe
    for (final (x, y, r) in const [(-0.26, -0.56, 0.2), (0.26, -0.56, 0.2), (0.0, -0.66, 0.25)]) {
      ball(canvas, x, y, r, r * 0.9, wool, edge: 0.05);
    }

    if (tier == 1 || tier == 2) {
      // Antennas
      for (final side in const [-1.0, 1.0]) {
        canvas.drawLine(Offset(side * 0.16, -0.78), Offset(side * 0.36, -1.14), line(kGangInk, 0.09));
        glow(canvas, Offset(side * 0.37, -1.18), 0.3, 0.3, const Color(0xAAFFE94F));
        ball(canvas, side * 0.37, -1.18, 0.13, 0.13, spark, edge: 0.045);
      }
      if (punch > 0.2) _bolt(const Offset(-0.34, -1.18), const Offset(0.34, -1.18), 0.09);
    }
    if (tier >= 3) {
      // Horns made of lightning
      for (final side in const [-1.0, 1.0]) {
        at(canvas, side * 0.3, -0.7, () {
          solid(canvas, polygon(const [Offset(-0.12, 0.1), Offset(0.12, -0.3), Offset(0.02, -0.32), Offset(0.34, -0.82), Offset(0.3, -0.42), Offset(0.42, -0.42), Offset(0.12, 0.12)]), _gold, edge: 0.05);
        }, sx: side, sy: 1);
      }
    }
    if (tier >= 2) {
      // Little flashes all over the wool
      for (final (x, y, turn) in const [(-0.74, 0.2, 0.3), (0.74, 0.14, -0.3), (-0.42, 0.52, -0.2), (0.44, 0.54, 0.2)]) {
        if (tier == 2 && y > 0.5) continue;
        at(canvas, x, y, () => solid(canvas, _flash, spark, edge: 0.16), turn: turn, sx: 0.19 + sin(time * 6 + x * 5) * 0.02);
      }
    }
    if (punch > 0.15) {
      for (var i = 0; i < 4 + tier * 2; i++) {
        final a = i * 2 * pi / (4 + tier * 2) + 0.4;
        _bolt(Offset(cos(a) * 0.82, sin(a) * 0.72), Offset(cos(a) * (0.9 + punch * 0.4), sin(a) * (0.8 + punch * 0.36)), 0.07);
      }
    }
  }

  static final Path _flash = polygon(const [Offset(0.3, -1), Offset(-0.6, 0.15), Offset(-0.05, 0.15), Offset(-0.3, 1), Offset(0.6, -0.2), Offset(0.05, -0.2)]);

  void _bolt(Offset a, Offset b, double w) {
    final d = b - a, side = Offset(-d.dy, d.dx) * 0.22;
    final path = Path()
      ..moveTo(a.dx, a.dy)
      ..lineTo(a.dx + d.dx * 0.35 + side.dx, a.dy + d.dy * 0.35 + side.dy)
      ..lineTo(a.dx + d.dx * 0.62 - side.dx, a.dy + d.dy * 0.62 - side.dy)
      ..lineTo(b.dx, b.dy);
    canvas.drawPath(path, line(const Color(0xFF7A3FE0), w * 2));
    canvas.drawPath(path, line(const Color(0xFFFFF27A), w));
  }

  // --- Egon: swings back and throws a nut ------------------------------------

  void squirrel() {
    final fur = const [Color(0xFFE0813A), Color(0xFFE0813A), Color(0xFFC85A34), Color(0xFFFFA62B)][tier];
    final light = tint(fur, 0.55);
    // Bushy tail behind the body, whips along with the throw
    at(canvas, -0.38, 0.72, () {
      const curls = [
        (Offset(-0.12, -0.05), 0.25), (Offset(-0.36, -0.3), 0.32), (Offset(-0.48, -0.68), 0.37),
        (Offset(-0.42, -1.1), 0.38), (Offset(-0.14, -1.4), 0.3),
      ];
      for (final (o, r) in curls) {
        canvas.drawCircle(o, r + 0.06, fill(shade(fur, 0.62)));
      }
      for (final (o, r) in curls) {
        ball(canvas, o.dx, o.dy, r, r, fur, edge: 0);
      }
      final stripe = Path()
        ..moveTo(-0.2, -0.15)
        ..cubicTo(-0.55, -0.5, -0.6, -1.0, -0.2, -1.38);
      canvas.drawPath(stripe, line(light, 0.17));
      if (tier >= 3) {
        for (final (o, r) in const [(Offset(-0.62, -0.72), 0.13), (Offset(-0.3, -1.42), 0.12), (Offset(-0.3, -0.5), 0.1)]) {
          canvas.drawPath(starPath(o, r), fill(const Color(0xFFFFFBE0)));
        }
      }
    }, turn: sin(time * 3) * 0.06 - punch * 0.28);

    for (final side in const [-1.0, 1.0]) {
      ball(canvas, side * 0.27, 0.82, 0.24, 0.12, shade(fur, 0.12));
    }
    ball(canvas, 0, 0.42, 0.48, 0.46, fur);
    ball(canvas, 0.02, 0.48, 0.3, 0.33, const Color(0xFFFFEBD0), edge: 0);
    if (tier >= 2) {
      // Belt full of nuts
      final belt = Path()
        ..moveTo(-0.44, 0.28)
        ..quadraticBezierTo(0, 0.72, 0.4, 0.66);
      canvas.drawPath(belt, line(const Color(0xFF4A2C1C), 0.17));
      canvas.drawPath(belt, line(const Color(0xFF8A5A34), 0.1));
      for (final (x, y) in const [(-0.3, 0.42), (-0.06, 0.58), (0.2, 0.66)]) {
        at(canvas, x, y, () => drawNut(canvas, tier >= 3 ? 3 : 0), sx: 0.11);
      }
    }
    // Pointed ears with tufts
    for (final side in const [-1.0, 1.0]) {
      solid(canvas, Path()..moveTo(side * 0.6, -0.42)..quadraticBezierTo(side * 0.68, -0.95, side * 0.52, -1.14)..quadraticBezierTo(side * 0.24, -0.92, side * 0.16, -0.62)..close(), fur);
      solid(canvas, Path()..moveTo(side * 0.49, -0.55)..quadraticBezierTo(side * 0.55, -0.82, side * 0.48, -0.93)..quadraticBezierTo(side * 0.33, -0.8, side * 0.28, -0.62)..close(), const Color(0xFFFFB9A0), edge: 0);
      canvas.drawLine(Offset(side * 0.52, -1.1), Offset(side * 0.6, -1.26), line(shade(fur, 0.5), 0.08));
    }
    ball(canvas, 0, -0.2, 0.68, 0.56, fur);
    for (final side in const [-1.0, 1.0]) {
      ball(canvas, side * 0.24, 0.06, 0.31, 0.24, const Color(0xFFFFEBD0), edge: 0);
    }
    eyes(-0.22, 0.27, 0.19);
    cheeks(0.06, 0.48);
    ball(canvas, 0, -0.02, 0.09, 0.07, const Color(0xFF3B2430), edge: 0);
    smile(0, 0.08, 0.24);
    bar(canvas, const Rect.fromLTRB(-0.08, 0.16, 0.08, 0.31), 0.03, Colors.white, edge: 0.035);

    if (tier == 1) {
      // Acorn cap as a hat
      solid(canvas, Path()..moveTo(-0.6, -0.52)..quadraticBezierTo(-0.5, -1.08, 0, -1.08)..quadraticBezierTo(0.5, -1.08, 0.6, -0.52)..quadraticBezierTo(0, -0.76, -0.6, -0.52)..close(), const Color(0xFF8A5A30));
      canvas.drawLine(const Offset(0, -1.06), const Offset(0.1, -1.28), line(const Color(0xFF5A3418), 0.11));
      for (final (x, y) in const [(-0.28, -0.78), (0.0, -0.88), (0.28, -0.78)]) {
        canvas.drawArc(Rect.fromCircle(center: Offset(x, y), radius: 0.1), 0.2, pi - 0.4, false, line(const Color(0xFFC99358), 0.05));
      }
    } else if (tier == 2) {
      // Cooking pot as a helmet
      bar(canvas, const Rect.fromLTRB(-0.52, -1.08, 0.52, -0.58), 0.14, _steel);
      bar(canvas, const Rect.fromLTRB(-0.62, -0.66, 0.62, -0.52), 0.06, tint(_steel, 0.35));
      canvas.drawLine(const Offset(-0.6, -0.82), const Offset(-0.95, -0.92), line(const Color(0xFF3B4660), 0.14));
      shine(canvas, -0.28, -0.88, 0.14, 0.05);
    } else if (tier >= 3) {
      crown(-0.68, _gold);
    }

    // The nut flies off in the first half of the throw
    at(canvas, 0.4, 0.3, () {
      canvas.drawLine(Offset.zero, const Offset(0.34, -0.14), line(shade(fur, 0.62), 0.26));
      canvas.drawLine(Offset.zero, const Offset(0.34, -0.14), line(fur, 0.17));
      if (attack <= 0 || attack < 0.35 || attack >= 0.85) {
        if (tier >= 3) glow(canvas, const Offset(0.5, -0.3), 0.5, 0.5, const Color(0xAAFFE27A));
        at(canvas, 0.5, -0.3, () => drawNut(canvas, tier), sx: 0.24 + tier * 0.035);
      }
    }, turn: 0.2 - punch * 1.5);
  }

  // --- Pinky: leaps onto the balloon and gnaws --------------------------------

  void rat() {
    const fur = Color(0xFFF2A3C4), skin = Color(0xFFFFC4D2), cream = Color(0xFFFFEFF4);
    // Mouth opens and shuts quickly while gnawing
    final chomp = attack <= 0 || attack >= 1 ? 0.0 : sin(attack * pi * 5).abs();

    final wag = sin(time * 3) * 0.12 - punch * 0.3;
    final tail = Path()
      ..moveTo(-0.3, 0.74)
      ..cubicTo(-0.95, 0.95, -1.25, 0.3 + wag, -0.88, -0.05 + wag)
      ..quadraticBezierTo(-0.68, -0.28 + wag, -0.95, -0.5 + wag);
    canvas.drawPath(tail, line(shade(fur, 0.62), 0.2));
    canvas.drawPath(tail, line(const Color(0xFFFF86A8), 0.11));

    if (tier >= 3) {
      // Cape
      solid(canvas, Path()..moveTo(-0.34, 0.12)..quadraticBezierTo(-0.95 - punch * 0.2, 0.5, -0.8, 0.95)..quadraticBezierTo(0, 0.75, 0.8, 0.95)..quadraticBezierTo(0.95, 0.5, 0.34, 0.12)..close(), const Color(0xFF7A4BE0));
    }
    for (final side in const [-1.0, 1.0]) {
      ball(canvas, side * 0.26, 0.84, 0.23, 0.11, skin);
    }
    ball(canvas, 0, 0.42, 0.46, 0.45, fur);
    ball(canvas, 0, 0.5, 0.29, 0.31, cream, edge: 0);

    // Big round ears
    for (final side in const [-1.0, 1.0]) {
      at(canvas, side * 0.56, -0.72, () {
        ball(canvas, 0, 0, 0.4, 0.42, fur);
        ball(canvas, 0, 0.03, 0.26, 0.28, const Color(0xFFFF86A8), edge: 0);
      }, turn: side * (0.06 * sin(time * 3) + punch * 0.25));
    }
    ball(canvas, 0, -0.2, 0.66, 0.54, fur);

    // Teeth below the snout, the lower jaw drops while biting
    if (chomp > 0.05) ball(canvas, 0, 0.26 + chomp * 0.14, 0.23, 0.13 + chomp * 0.1, const Color(0xFF8A2348));
    at(canvas, 0, 0.13, () => drawTeeth(canvas, tier), sx: 0.36 + chomp * 0.06, sy: 0.3 + tier * 0.02 + chomp * 0.08);
    for (final side in const [-1.0, 1.0]) {
      ball(canvas, side * 0.17, 0.06, 0.24, 0.17, cream, edge: 0);
      for (final dy in const [-0.05, 0.05]) {
        canvas.drawLine(Offset(side * 0.34, 0.04 + dy), Offset(side * 0.82, dy * 3.2 - 0.02), line(shade(fur, 0.5), 0.03));
      }
    }
    eyes(-0.26, 0.27, 0.18, iris: const Color(0xFF7A3FE0));
    cheeks(0.02, 0.48);
    ball(canvas, 0, -0.05, 0.13, 0.1, const Color(0xFFFF4F86), edge: 0.04);
    shine(canvas, -0.04, -0.08, 0.04, 0.025);

    if (tier == 1) {
      // Piece of cheese as a hat
      solid(canvas, polygon(const [Offset(-0.5, -0.6), Offset(0.52, -0.6), Offset(0.52, -0.86), Offset(-0.34, -1.12)]), const Color(0xFFFFCB3D));
      canvas.drawLine(const Offset(-0.38, -0.82), const Offset(0.5, -0.76), line(const Color(0xFFFFE58C), 0.06));
      for (final (x, y, r) in const [(-0.2, -0.72, 0.08), (0.14, -0.68, 0.06), (0.3, -0.84, 0.07), (-0.06, -0.93, 0.06)]) {
        canvas.drawCircle(Offset(x, y), r, fill(const Color(0xFFE09A1C)));
      }
    } else if (tier == 2) {
      // Miner's helmet with a lamp
      solid(canvas, Path()..moveTo(-0.54, -0.55)..quadraticBezierTo(-0.5, -1.14, 0, -1.14)..quadraticBezierTo(0.5, -1.14, 0.54, -0.55)..close(), _gold);
      bar(canvas, const Rect.fromLTRB(-0.66, -0.64, 0.66, -0.5), 0.07, shade(_gold, 0.12));
      glow(canvas, const Offset(0, -0.84), 0.5, 0.5, const Color(0xBBFFF6B0));
      ball(canvas, 0, -0.84, 0.17, 0.17, const Color(0xFFFFFBE0));
    } else if (tier >= 3) {
      crown(-0.66, _gold);
    }
    // Paws in front of the belly
    for (final side in const [-1.0, 1.0]) {
      ball(canvas, side * (0.2 + punch * 0.22), 0.5 - punch * 0.2, 0.12, 0.1, skin, edge: 0.045);
    }
  }
}
