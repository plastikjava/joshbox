import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../logic/zot_battle.dart';
import '../models/zot_area.dart';
import '../models/zot_species.dart';
import 'zot_bosses_more.dart';
import 'zot_brush.dart';
import 'zot_figures_storm.dart' show boltShape;
import 'zot_ground.dart' show gemShard;
import 'zot_sprites.dart';
import 'zot_symbols.dart';

/// Everything the battle picture shows at one moment.
class BattleLook {
  final ZotKind mine, wild;
  final ZotBoss? boss;

  /// The other members of the team with their health.
  final List<(ZotKind, double)> team;
  final double time;
  final double mineAttack, wildAttack;
  final ZotMood mineMood, wildMood;
  final double mineHealth, wildHealth; // 0 to 1
  final int energy; // 0 to 3
  final double superCharge; // 0 to 1
  final double catchEase; // 0 = hard, 1 = easy
  final int mineLevel, wildLevel;
  final double yawn; // 0 to 1

  /// Flying element attack from 0 to 1, 0 = none.
  final double shot;
  final bool shotFromWild, shotBig;

  /// Star at the place of a hit from 0 to 1, 0 = none. [strong] makes it bigger.
  final double impact;
  final bool impactOnWild;
  final double strong;

  /// 0 = high above, 1 = has landed.
  final double enter;

  /// Seconds since the bubble was thrown.
  final double? bubble;
  final bool caught;

  /// Shield, fire, sleep and all that.
  final BattleStatus status;
  final int apples;
  final bool knowsTrick;

  /// How good every button is right now. Those without one get no thumb.
  final Map<BattleButton, ZotRating> rates;

  /// A trick or an apple on its way from 0 to 1.
  final double trickTime;
  final ZotTrick? trick;
  final bool trickMine, eating;

  /// Which buttons work right now.
  final bool choosing, swapOnly;
  const BattleLook({
    required this.mine,
    required this.wild,
    this.boss,
    this.team = const [],
    this.time = 0.5,
    this.mineAttack = 0,
    this.wildAttack = 0,
    this.mineMood = ZotMood.normal,
    this.wildMood = ZotMood.normal,
    this.mineHealth = 1,
    this.wildHealth = 1,
    this.energy = 3,
    this.superCharge = 0,
    this.catchEase = 0,
    this.mineLevel = 5,
    this.wildLevel = 4,
    this.yawn = 0,
    this.shot = 0,
    this.shotFromWild = false,
    this.shotBig = false,
    this.impact = 0,
    this.impactOnWild = true,
    this.strong = 1,
    this.enter = 1,
    this.bubble,
    this.caught = false,
    this.status = const BattleStatus(),
    this.apples = 0,
    this.knowsTrick = true,
    this.rates = const {},
    this.trickTime = 0,
    this.trick,
    this.trickMine = true,
    this.eating = false,
    this.choosing = true,
    this.swapOnly = false,
  });
}

/// When the bubble lands, and how long it wobbles.
const double bubbleFly = 0.5, bubbleWobble = 0.45;
double bubbleTime(bool caught) => bubbleFly + bubbleWobble * (caught ? 3 : 2) + (caught ? 0.5 : 0.35);

enum BattleButton { paw, element, trick, special, bubble, apple, teamA, teamB, away }

/// Places of all buttons. Works for wide phones and for tablets.
Map<BattleButton, Rect> battleButtons(Size size) {
  final s = size.height / 800, k = min(s, size.width / 1250), b = 144 * k, gap = 18 * k, y = size.height - b - 34 * s;
  final small = 114 * k;
  var x = (size.width - (b * 5 + small * 3 + gap * 8.4)) / 2;
  final out = <BattleButton, Rect>{};
  for (final n in const [BattleButton.paw, BattleButton.element, BattleButton.trick, BattleButton.special, BattleButton.bubble]) {
    if (n == BattleButton.bubble) x += gap * 0.7;
    out[n] = Rect.fromLTWH(x, y, b, b);
    x += b + gap;
  }
  x += gap * 0.7;
  for (final n in const [BattleButton.apple, BattleButton.teamA, BattleButton.teamB]) {
    out[n] = Rect.fromLTWH(x, y + (b - small) / 2, small, small);
    x += small + gap;
  }
  out[BattleButton.away] = Rect.fromLTWH(28 * s, 24 * s, 88 * s, 88 * s);
  return out;
}

/// Hills and sky. Does not move, so it can be kept as a picture.
void paintBattleMeadow(Canvas c, Size size, [ZotTheme theme = ZotTheme.meadow]) {
  final s = size.height / 800, w = size.width;
  if (theme != ZotTheme.meadow) return _paintBattleFar(c, size, theme);
  c.drawRect(Offset.zero & size, Paint()..shader = ui.Gradient.linear(Offset.zero, Offset(0, 440 * s), const [Color(0xFF58B9F5), Color(0xFFBDE9FF), Color(0xFFFFF3CF)], const [0, 0.65, 1]));
  glow(c, Offset(w * 0.5, 120 * s), 300 * s, 300 * s, const Color(0x99FFFFFF));
  for (final (x, y, k) in const [(0.16, 170.0, 0.9), (0.4, 80.0, 0.6), (0.74, 60.0, 0.75), (0.93, 190.0, 1.0)]) {
    at(c, w * x, y * s, () {
      c.drawPath(fluff(100, 34, 9, bump: 0.3), fill(const Color(0xF2FFFFFF)));
      c.drawPath(fluff(56, 34, 8, bump: 0.25).shift(const Offset(-8, -26)), fill(const Color(0xF2FFFFFF)));
    }, sx: k * s);
  }
  void hill(double y, double amp, double phase, Color a, Color b) {
    final p = Path()..moveTo(0, size.height);
    for (var i = 0; i <= 48; i++) {
      final x = i / 48;
      p.lineTo(x * w, (y + sin(x * 7 + phase) * amp + sin(x * 15 + phase * 2) * amp * 0.3) * s);
    }
    p..lineTo(w, size.height)..close();
    c.drawPath(p, vertical(Rect.fromLTRB(0, (y - amp) * s, w, (y + 180) * s), a, b));
  }

  hill(310, 46, 0.4, const Color(0xFFA6DFC4), const Color(0xFF7CC7A0));
  hill(365, 34, 2.6, const Color(0xFF93D979), const Color(0xFF62B85B));
  // Little trees on the hill
  final rng = Random(4);
  for (var i = 0; i < 26; i++) {
    final x = (i + rng.nextDouble()) / 26, k = (16 + rng.nextDouble() * 14) * s;
    final o = Offset(x * w, (392 + sin(x * 7 + 2.6) * 24) * s);
    c.drawLine(o, o + Offset(0, k), line(const Color(0xFF7A5232), k * 0.24));
    c.drawPath(fluff(k * 0.8, k * 0.9, 8).shift(o - Offset(0, k * 0.5)), vertical(Rect.fromCenter(center: o - Offset(0, k * 0.5), width: k * 2, height: k * 2), const Color(0xFF6CC65A), const Color(0xFF3A9150)));
  }
  hill(425, 14, 1.2, const Color(0xFFB4E96A), const Color(0xFF63B94E));
  for (var i = 0; i < 700; i++) {
    final y = 440 + pow(rng.nextDouble(), 1.4) * 360, near = (y - 420) / 380, o = Offset(rng.nextDouble() * w, y * s), h = (8 + near * 20) * s;
    c.drawLine(o, o + Offset((rng.nextDouble() - 0.5) * h, -h), line(i % 4 == 0 ? const Color(0xFFCDF587) : const Color(0x994DA345), (1.5 + near * 3) * s));
  }
  for (var i = 0; i < 40; i++) {
    final y = 450 + rng.nextDouble() * 170, o = Offset(rng.nextDouble() * w, y * s);
    daisy(c, o.dx, o.dy, (5 + (y - 440) / 28) * s, const [Colors.white, Color(0xFFFFB3D1), Color(0xFFC9A6FF)][i % 3]);
  }
}

void _paintBattleCave(Canvas c, Size size) {
  final s = size.height / 800, w = size.width, rng = Random(9), all = Offset.zero & size;
  c.drawRect(all, Paint()..shader = ui.Gradient.linear(Offset.zero, Offset(0, size.height), const [Color(0xFF1E2450), Color(0xFF4A4F96), Color(0xFF6A78B8), Color(0xFF3E4A80)], const [0, 0.5, 0.56, 1]));
  glow(c, Offset(w * 0.5, 300 * s), 520 * s, 260 * s, const Color(0x777FE8E0));
  for (var i = 0; i < 26; i++) {
    final x = i / 25 * w, h = (50 + rng.nextDouble() * 130) * s, k = (26 + rng.nextDouble() * 26) * s;
    c.drawPath(polygon([Offset(x - k, -2), Offset(x + k, -2), Offset(x + k * 0.1, h)]), fill(i.isEven ? const Color(0xFF151A3E) : const Color(0xFF232A5A)));
  }
  for (var i = 0; i < 15; i++) {
    final x = (i + rng.nextDouble()) / 15 * w, h = (60 + rng.nextDouble() * 90) * s, col = const [Color(0xFFB07BFF), Color(0xFF5AC8FF), Color(0xFF55E0B0), Color(0xFFFF8AD0)][i % 4];
    glow(c, Offset(x, 420 * s), h, h, tint(col, 0.3).withValues(alpha: 0.4));
    i.isEven ? gemShard(c, x, 446 * s, h, col) : mushroom(c, x, 440 * s, h * 0.42, col);
  }
  for (var i = 0; i < 160; i++) {
    final y = 455 + rng.nextDouble() * 345, k = (y - 400) / 60 * s;
    c.drawOval(Rect.fromCenter(center: Offset(rng.nextDouble() * w, y * s), width: k * 4, height: k * 1.6), fill(i.isEven ? const Color(0x44202548) : const Color(0x33DDE6FF)));
  }
}

/// Forest in the thunderstorm, valley of the dinosaurs, or above the clouds.
void _paintBattleNew(Canvas c, Size size, ZotTheme theme) {
  final s = size.height / 800, w = size.width, rng = Random(11), storm = theme == ZotTheme.storm, dino = theme == ZotTheme.dino;
  final sky = storm ? const [Color(0xFF2F3468), Color(0xFF6A74B4), Color(0xFFB9B8DC)] : (dino ? const [Color(0xFF6FC3E8), Color(0xFFFFE9B0), Color(0xFFFFD08A)] : const [Color(0xFF2F8FEA), Color(0xFF8FD4FF), Color(0xFFFFE8F4)]);
  c.drawRect(Offset.zero & size, Paint()..shader = ui.Gradient.linear(Offset.zero, Offset(0, 440 * s), sky, const [0, 0.65, 1]));
  Path hill(double y, double amp, double phase) {
    final p = Path()..moveTo(0, size.height);
    for (var i = 0; i <= 48; i++) {
      p.lineTo(i / 48 * w, (y + sin(i / 48 * 8 + phase) * amp + sin(i / 48 * 17 + phase) * amp * 0.3) * s);
    }
    return p..lineTo(w, size.height)..close();
  }

  void cloud(double x, double y, double k, Color col) => at(c, w * x, y * s, () {
        c.drawPath(fluff(110, 38, 9, bump: 0.3), fill(col));
        c.drawPath(fluff(62, 40, 8, bump: 0.25).shift(const Offset(-10, -30)), fill(tint(col, 0.12)));
      }, sx: k * s);
  if (storm) {
    for (final (x, y, h, a) in const [(0.2, 215.0, 90.0, 0.2), (0.52, 180.0, 70.0, -0.15), (0.83, 220.0, 95.0, 0.1)]) {
      glow(c, Offset(w * x, y * s), 150 * s, 180 * s, const Color(0x77FFF3A0));
      at(c, w * x, y * s, () => boltShape(c, edge: 0.06), sx: h * s * 0.8, turn: a);
    }
    for (final (x, y, k) in const [(0.05, 80.0, 1.3), (0.24, 100.0, 1.2), (0.42, 60.0, 1.3), (0.6, 80.0, 1.4), (0.8, 100.0, 1.3), (0.98, 70.0, 1.3)]) {
      cloud(x, y, k, const Color(0xFF4B5290));
    }
    c.drawPath(hill(350, 30, 1), fill(const Color(0xFF4A5A8C)));
    for (var i = 0; i < 34; i++) {
      final x = (i + rng.nextDouble()) / 34 * w, h = (90 + rng.nextDouble() * 90) * s, col = Color.lerp(const Color(0xFF2F5670), const Color(0xFF4F8A88), rng.nextDouble())!;
      for (var k = 0; k < 3; k++) {
        c.drawPath(polygon([Offset(x - h * (0.3 - k * 0.06), 436 * s - h * 0.28 * k), Offset(x, 436 * s - h * (0.5 + 0.28 * k)), Offset(x + h * (0.3 - k * 0.06), 436 * s - h * 0.28 * k)]), fill(tint(col, k * 0.06)));
      }
    }
  } else if (dino) {
    glow(c, Offset(w * 0.2, 120 * s), 190 * s, 190 * s, const Color(0xAAFFF6C0));
    c.drawCircle(Offset(w * 0.2, 120 * s), 50 * s, fill(const Color(0xFFFFF0A8)));
    for (final (x, h, k) in const [(0.08, 200.0, 150.0), (0.36, 130.0, 190.0), (0.68, 220.0, 170.0), (0.95, 170.0, 190.0)]) {
      final r = Rect.fromLTRB(w * x - k * s, (440 - h) * s, w * x + k * s, 440 * s);
      c.drawPath(polygon([r.bottomLeft, r.topLeft + Offset(k * 0.35 * s, 0), r.topRight - Offset(k * 0.35 * s, 0), r.bottomRight]), vertical(r, const Color(0xFFE09A66), const Color(0xFFC07850)));
      for (final f in const [0.25, 0.5, 0.75]) {
        c.drawLine(Offset(r.left + k * (0.4 - f * 0.3) * s, r.top + r.height * f), Offset(r.right - k * (0.4 - f * 0.3) * s, r.top + r.height * f), line(const Color(0x66904E30), 6 * s));
      }
    }
    // Somebody with a long neck looks over the ferns
    final neck = Path()..moveTo(w * 0.44, 440 * s)..cubicTo(w * 0.5, 400 * s, w * 0.5, 320 * s, w * 0.505, 240 * s);
    c.drawPath(neck, line(const Color(0xFF7FA878), 44 * s));
    c.drawOval(Rect.fromCenter(center: Offset(w * 0.505 + 20 * s, 232 * s), width: 96 * s, height: 56 * s), fill(const Color(0xFF7FA878)));
    c.drawCircle(Offset(w * 0.505 + 22 * s, 222 * s), 5 * s, fill(kInk));
    for (var i = 0; i < 22; i++) {
      final x = (i + rng.nextDouble()) / 22 * w, h = (60 + rng.nextDouble() * 60) * s;
      for (final a in const [-1.1, -0.6, 0.0, 0.6, 1.1]) {
        leaf(c, x, 442 * s, h, a, i.isEven ? const Color(0xFF5F9A40) : const Color(0xFF7DB44C), wide: 0.24);
      }
    }
  } else {
    glow(c, Offset(w * 0.5, 130 * s), 320 * s, 260 * s, const Color(0x99FFFFFF));
    for (final (i, col) in const [Color(0xFFFF8A8A), Color(0xFFFFC27A), Color(0xFFFFF08A), Color(0xFFA0E88A), Color(0xFF8AD0FF), Color(0xFFCDA8FF)].indexed) {
      c.drawArc(Rect.fromCircle(center: Offset(w * 0.5, 470 * s), radius: (370 - i * 20) * s), pi, pi, false, line(col, 21 * s));
    }
    for (final (x, y, k) in const [(0.1, 170.0, 1.1), (0.9, 150.0, 1.2), (0.3, 80.0, 0.7), (0.72, 60.0, 0.6)]) {
      cloud(x, y, k, const Color(0xFFF4F8FF));
    }
    // An island that floats
    for (final (x, y) in const [(0.2, 310.0), (0.82, 290.0)]) {
      solid(c, polygon([Offset(w * x - 80 * s, y * s), Offset(w * x + 80 * s, y * s), Offset(w * x + 20 * s, (y + 70) * s), Offset(w * x - 10 * s, (y + 84) * s)]), const Color(0xFFC09A78), edge: 4 * s);
      solid(c, fluff(90, 20, 10, bump: 0.12).transform((Matrix4.identity()..translateByDouble(w * x, y * s, 0, 1)..scaleByDouble(s, s, 1, 1)).storage), const Color(0xFF8FDC7A), edge: 4 * s);
    }
    for (var i = 0; i < 18; i++) {
      cloud(i / 17, 420 + (i % 3) * 10, 0.9, i.isEven ? const Color(0xFFDCE9FF) : const Color(0xFFFFE8F4));
    }
  }
  final (top, low) = storm ? (const Color(0xFF7FB9A4), const Color(0xFF3D7078)) : (dino ? (const Color(0xFFDCDC82), const Color(0xFF8AA050)) : (Colors.white, const Color(0xFFB4CDF8)));
  c.drawPath(hill(428, 9, 1.4), vertical(Rect.fromLTRB(0, 420 * s, w, size.height), top, low));
  for (var i = 0; i < (theme == ZotTheme.sky ? 60 : 480); i++) {
    final y = 446 + pow(rng.nextDouble(), 1.4) * 354, near = (y - 420) / 380, o = Offset(rng.nextDouble() * w, y * s), h = (8 + near * 20) * s;
    if (theme == ZotTheme.sky) {
      c.drawPath(fluff(h * 3.4, h * 1.1, 8, bump: 0.2).shift(o), fill(i % 3 == 0 ? const Color(0x88FFE0F0) : const Color(0xAAFFFFFF)));
    } else {
      c.drawLine(o, o + Offset((rng.nextDouble() - 0.5) * h, -h), line(storm ? (i % 4 == 0 ? const Color(0xFFA8E0C4) : const Color(0x99346A70)) : (i % 4 == 0 ? const Color(0xFFF0F0A8) : const Color(0x99768A3C)), (1.5 + near * 3) * s));
    }
  }
  for (var i = 0; i < 12; i++) {
    final o = Offset((i + rng.nextDouble()) / 12 * w, (460 + rng.nextDouble() * 120) * s);
    if (storm) mushroom(c, o.dx, o.dy, 13 * s, i.isEven ? const Color(0xFFA06BE8) : const Color(0xFF4FC8D8));
    if (dino) daisy(c, o.dx, o.dy, 9 * s, const Color(0xFFFFE25E));
    if (theme == ZotTheme.sky) solid(c, starPath(o, 14 * s), i.isEven ? const Color(0xFFFFE25E) : const Color(0xFFFFB3D1), edge: 2.5 * s);
  }
}

/// The beach with the sea, or the mountain that smokes.
void _paintBattleFar(Canvas c, Size size, ZotTheme theme) {
  if (theme == ZotTheme.cave) return _paintBattleCave(c, size);
  if (theme.index > ZotTheme.cave.index) return _paintBattleNew(c, size, theme);
  final s = size.height / 800, w = size.width, beach = theme == ZotTheme.beach, rng = Random(7);
  c.drawRect(Offset.zero & size, Paint()..shader = ui.Gradient.linear(Offset.zero, Offset(0, 440 * s), beach ? const [Color(0xFF3FB2F5), Color(0xFFA8E6FF), Color(0xFFFFF6D8)] : const [Color(0xFF4A2F5E), Color(0xFFC2576A), Color(0xFFFFB56B)], const [0, 0.65, 1]));
  if (beach) {
    glow(c, Offset(w * 0.82, 110 * s), 210 * s, 210 * s, const Color(0xCCFFF3A8));
    c.drawCircle(Offset(w * 0.82, 110 * s), 54 * s, fill(const Color(0xFFFFF0A0)));
  }
  for (final (x, y, k) in const [(0.16, 150.0, 0.9), (0.42, 70.0, 0.6), (0.68, 170.0, 0.7)]) {
    at(c, w * x, y * s, () {
      c.drawPath(fluff(100, 34, 9, bump: 0.3), fill(beach ? const Color(0xF2FFFFFF) : const Color(0x886A4568)));
      c.drawPath(fluff(56, 34, 8, bump: 0.25).shift(const Offset(-8, -26)), fill(beach ? const Color(0xF2FFFFFF) : const Color(0x886A4568)));
    }, sx: k * s);
  }
  if (beach) {
    final sea = Rect.fromLTRB(0, 300 * s, w, 450 * s);
    c.drawRect(sea, vertical(sea, const Color(0xFF1F86D6), const Color(0xFF6FE0EE)));
    for (var i = 0; i < 60; i++) {
      final y = 308 + rng.nextDouble() * 112, l = (10 + (y - 300) * 0.3) * s, o = Offset(rng.nextDouble() * w, y * s);
      c.drawLine(o, o + Offset(l, 0), line(const Color(0xAAFFFFFF), (1.5 + (y - 300) / 60) * s));
    }
    // An island far away
    c.drawPath(Path()..moveTo(w * 0.42, 302 * s)..quadraticBezierTo(w * 0.5, 252 * s, w * 0.58, 302 * s)..close(), fill(const Color(0xFF6FBF7A)));
  } else {
    for (final (x, h, k, col) in const [(0.5, 300.0, 1.0, Color(0xFF6B4660)), (0.14, 170.0, 0.7, Color(0xFF7D526A)), (0.88, 190.0, 0.75, Color(0xFF7D526A))]) {
      final top = Offset(w * x, (430 - h) * s), half = 330 * k * s;
      if (k == 1) glow(c, top, 170 * s, 130 * s, const Color(0xCCFF8A2E));
      c.drawPath(polygon([Offset(top.dx - half, 440 * s), top - Offset(46 * k * s, 0), top + Offset(46 * k * s, 0), Offset(top.dx + half, 440 * s)]), vertical(Rect.fromLTRB(0, top.dy, w, 440 * s), col, tint(col, 0.2)));
      for (final (dx, len) in const [(-16.0, 0.34), (10.0, 0.62), (30.0, 0.26)]) {
        final run = Path()..moveTo(top.dx + dx * k * s, top.dy)..quadraticBezierTo(top.dx + dx * 1.4 * k * s, top.dy + h * len * 0.5 * s, top.dx + dx * 3 * k * s, top.dy + h * len * s);
        c.drawPath(run, line(const Color(0xFFFF6A1F), 13 * k * s));
        c.drawPath(run, line(const Color(0xFFFFD25A), 5 * k * s));
      }
    }
  }
  final ground = Path()..moveTo(0, size.height);
  for (var i = 0; i <= 48; i++) {
    ground.lineTo(i / 48 * w, (428 + sin(i / 48 * 9) * 9) * s);
  }
  ground..lineTo(w, size.height)..close();
  if (beach) c.drawPath(ground.shift(Offset(0, -7 * s)), fill(Colors.white));
  c.drawPath(ground, vertical(Rect.fromLTRB(0, 420 * s, w, size.height), beach ? const Color(0xFFFFF0C4) : const Color(0xFFA37A86), beach ? const Color(0xFFE9C177) : const Color(0xFF5E4058)));
  for (var i = 0; i < 260; i++) {
    final y = 440 + pow(rng.nextDouble(), 1.4) * 360, near = (y - 420) / 380;
    c.drawCircle(Offset(rng.nextDouble() * w, y * s), (1.5 + near * 4) * s, fill(beach ? (i.isEven ? const Color(0x88C79A5C) : const Color(0xCCFFFFFF)) : (i.isEven ? const Color(0x884A3548) : const Color(0x66E8C8BC))));
  }
  for (var i = 0; i < 12; i++) {
    final o = Offset((i + rng.nextDouble()) / 12 * w, (456 + rng.nextDouble() * 130) * s);
    if (beach) {
      i.isEven ? solid(c, starPath(o, 15 * s, inner: 0.5), const Color(0xFFFF9A5A), edge: 2.5 * s) : at(c, o.dx, o.dy, () => shellSign(c), sx: 15 * s, turn: rng.nextDouble() - 0.5);
    } else {
      flame(c, o.dx, o.dy, (14 + rng.nextDouble() * 16) * s, i.toDouble());
    }
  }
}

(Offset mine, Offset wild) battleSpots(Size size) {
  final s = size.height / 800, half = min(size.width * 0.27, 360 * s);
  return (Offset(size.width / 2 - half, 566 * s), Offset(size.width / 2 + half, 496 * s));
}

void paintBattle(Canvas c, Size size, BattleLook b, {bool background = true, ZotSprites? sprites, ZotTheme theme = ZotTheme.meadow}) {
  final z = sprites ?? ZotSprites.direct();
  final s = size.height / 800;
  if (background) paintBattleMeadow(c, size, theme);
  final (mine, wild) = battleSpots(size);
  final foe = b.status.element ?? b.wild.element;
  // Round clearings below the figures
  for (final (o, r) in [(mine, 200.0), (wild, 175.0)]) {
    final rect = Rect.fromCenter(center: o - Offset(0, 6 * s), width: r * 2 * s, height: r * 0.56 * s);
    z.still(c, ('clearing', rect), rect.inflate(16 * s), (c) {
      c.drawOval(rect.shift(Offset(0, 12 * s)), fill(const Color(0xFF9A7443)));
      c.drawOval(rect, vertical(rect, const Color(0xFFFBE8BC), const Color(0xFFE6C487)));
      c.drawOval(rect.deflate(10 * s), line(const Color(0x66B98B52), 3 * s));
    });
  }
  final mineSize = (b.mine.grown ? 142 : 124) * s, wildSize = (b.boss != null ? 150 : (b.wild.grown ? 128 : 110)) * s;
  final lunge = sin(b.mineAttack.clamp(0, 1) * pi), lunge2 = sin(b.wildAttack.clamp(0, 1) * pi);
  if (b.choosing && b.bubble == null && b.boss == null) _catchRing(c, wild - Offset(0, wildSize * 0.95), wildSize * 1.42, b.catchEase, b.time);
  final middle = wild - Offset(0, wildSize * 0.95);

  // The wild one, maybe inside of a bubble
  final flown = b.bubble, inside = flown != null && flown >= bubbleFly;
  final stay = bubbleFly + bubbleWobble * (b.caught ? 3 : 2);
  final free = inside && !b.caught && flown > stay;
  if (b.boss case final boss?) {
    z.boss(c, boss, wild - Offset(lunge2 * 60 * s, 0), wildSize, time: b.time, attack: b.wildAttack, warn: b.yawn, heat: b.status.heat, shell: b.status.shell, element: boss == ZotBoss.dragon ? foe : null, mood: b.wildMood);
  } else if (!inside || free) {
    z.zot(c, b.wild, wild - Offset(lunge2 * (b.shotFromWild ? 24 : 90) * s, 0), wildSize, time: b.time + 0.8, attack: b.wildAttack, mood: b.wildMood, faceLeft: true);
  }
  if (flown != null) {
    if (!inside) {
      final t = flown / bubbleFly, o = Offset.lerp(mine + Offset(40 * s, -160 * s), middle, t)! - Offset(0, sin(t * pi) * 150 * s);
      soapBubble(c, o, (40 + t * 70) * s, b.time);
    } else if (free) {
      final t = ((flown - stay) / 0.35).clamp(0.0, 1.0);
      for (var i = 0; i < 12; i++) {
        c.drawCircle(middle + Offset.fromDirection(i * pi / 6, wildSize * (1 + t * 0.7)), 9 * s * (1 - t), fill(const Color(0xFF9BE8FF)));
      }
    } else {
      final done = b.caught && flown > stay, w = (flown - bubbleFly) / bubbleWobble;
      at(c, middle.dx, middle.dy + (done ? 0 : 24 * s), () {
        at(c, 0, 0, () => z.zot(c, b.wild, Offset(0, wildSize * 0.5), wildSize * 0.55, time: b.time, mood: done ? ZotMood.joy : ZotMood.scared, faceLeft: true, shadow: false));
        soapBubble(c, Offset.zero, wildSize * 0.95, b.time);
      }, turn: done ? 0 : sin(w * pi * 2) * 0.28);
      if (done) {
        for (var i = 0; i < 8; i++) {
          final t = (flown - stay) / 0.5, o = middle + Offset.fromDirection(i * pi / 4 + 0.3, wildSize * (0.9 + t * 0.6));
          solid(c, starPath(o, 22 * s * (1.2 - t * 0.6)), const Color(0xFFFFD23E), edge: 3 * s);
        }
      }
    }
  }
  final drop = Curves.bounceOut.transform(b.enter.clamp(0, 1));
  z.zot(c, b.mine, mine + Offset(lunge * (b.shot > 0 && !b.shotFromWild ? 24 : 90) * s, -(1 - drop) * 420 * s), mineSize, time: b.time, attack: b.mineAttack, mood: b.mineMood);
  final mineBody = mine + Offset(20 * s, -130 * s);
  _aura(c, z, mineBody - Offset(20 * s, 0), mineSize, b.time, shield: b.status.mineShield, burn: b.status.mineBurn, boost: b.status.mineBoost);
  if (!inside) _aura(c, z, middle, wildSize, b.time, shield: b.status.wildShield, burn: b.status.wildBurn, boost: b.status.wildBoost, nap: b.status.nap > 0);
  if (b.trickTime > 0 && b.trickTime < 1) {
    final from = b.trickMine ? mineBody : middle, over = b.trick == ZotTrick.burn || b.trick == ZotTrick.nap;
    final to = over ? (b.trickMine ? middle : mineBody) : from, t = b.trickTime;
    final o = b.eating
        ? Offset.lerp(battleButtons(size)[BattleButton.apple]!.center, mineBody - Offset(0, 40 * s), Curves.easeIn.transform(min(1, t * 2)))!
        : Offset.lerp(from, to, Curves.easeInOut.transform(t))! - Offset(0, sin(t * pi) * 130 * s);
    final k = (b.eating ? (t < 0.5 ? 1.0 : 0.0) : sin(min(1, t * 1.3) * pi / 2)) * 62 * s;
    if (k > 1) at(c, o.dx, o.dy, () => b.eating ? appleSign(c) : trickSign(c, b.trick ?? ZotTrick.heal), sx: k);
    if ((b.eating && t > 0.5) || b.trick == ZotTrick.heal) {
      for (var i = 0; i < 6; i++) {
        final f = ((b.eating ? t * 2 - 1 : t) * 1.4 - i * 0.07).clamp(0.0, 1.0);
        if (f > 0 && f < 1) heart(c, from + Offset((i - 2.5) * 46 * s, (40 - f * 190) * s), 20 * s * sin(f * pi));
      }
    }
  }
  if (b.shot > 0 && b.shot < 1) {
    final from = b.shotFromWild ? middle : mineBody + Offset(90 * s, -20 * s), to = b.shotFromWild ? mineBody : middle;
    final o = Offset.lerp(from, to, b.shot)! - Offset(0, sin(b.shot * pi) * 70 * s);
    at(c, o.dx, o.dy, () => _shot(c, b.shotFromWild ? foe : b.mine.element, Offset.zero, (b.shotBig ? 78 : 44) * s, b.time), sx: b.shotFromWild ? -1 : 1, sy: 1);
  }
  if (b.impact > 0 && b.impact < 1) {
    final o = b.impactOnWild ? middle : mineBody, k = sin(b.impact * pi) * (b.strong > 1 ? 105 : (b.strong < 1 ? 38 : 66)) * s;
    at(c, o.dx, o.dy, () {
      solid(c, starPath(Offset.zero, 1, points: 9, inner: 0.58), const Color(0xFFFFE25E), edge: 0.07);
      c.drawPath(starPath(Offset.zero, 0.55, points: 9, inner: 0.58), fill(Colors.white));
    }, sx: max(k, 0.01), turn: b.time * 2);
  }
  for (final (o, e, health, level, boss) in [
    (mine - Offset(0, mineSize * 2.42 + 40 * s), b.mine.element, b.mineHealth, b.mineLevel, false),
    (wild - Offset(0, b.boss != null ? wildSize * 2.42 + 14 * s : wildSize * 2.42 + 40 * s), foe, b.wildHealth, b.wildLevel, b.boss != null),
  ]) {
    final wide = boss ? 360.0 : 236.0;
    z.still(c, ('bar', boss, o, e, (health * 100).round(), level), Rect.fromCenter(center: o, width: (wide + 84) * s, height: 130 * s), (c) => _healthBar(c, o, s, e, health, level, wide));
  }

  // Buttons
  final at_ = battleButtons(size);
  final tray = at_[BattleButton.paw]!.expandToInclude(at_[BattleButton.teamB]!).inflate(20 * s);
  c.drawRRect(RRect.fromRectAndRadius(tray, Radius.circular(54 * s)), fill(const Color(0x66203050)));
  final act = b.choosing && !b.swapOnly;
  void face(BattleButton k, Color col, void Function(Rect r) sign, {bool enabled = true, double glowing = 0}) {
    final r = at_[k]!;
    if (glowing > 0 && act) z.still(c, ('glow', r), r.inflate(r.width * 0.36), (c) => paintButtonGlow(c, r), alpha: glowing);
    z.still(c, ('button', r, col, enabled && act), r.inflate(r.width * 0.1), (c) => paintButton(c, r, col, enabled: enabled && act));
    sign(r);
  }

  final pulse = 0.55 + sin(b.time * 4) * 0.35;
  face(BattleButton.paw, const Color(0xFFF2A65A), (r) => z.still(c, 'paw', r, (c) => at(c, r.center.dx, r.center.dy, () => pawSign(c), sx: r.width * 0.37)));
  double glowOf(BattleButton k) => b.rates[k] == ZotRating.great ? pulse : 0;
  face(BattleButton.element, b.mine.element.color, enabled: b.energy > 0, glowing: b.energy > 0 ? glowOf(BattleButton.element) : 0, (r) {
    z.still(c, ('sign', b.mine.element), r, (c) => elementSign(c, b.mine.element, r.center - Offset(0, r.width * 0.11), r.width * 0.3));
    _energy(c, r, b.energy, 3);
  });
  final trick = b.knowsTrick && b.energy > 0;
  face(BattleButton.trick, trickColors[b.mine.trick]!, enabled: trick, glowing: trick ? glowOf(BattleButton.trick) : 0, (r) {
    final o = r.center - Offset(0, r.width * 0.09);
    z.sign(c, ('trick', b.mine.trick), o, r.width * 0.29, (c) => trickSign(c, b.mine.trick), alpha: b.knowsTrick ? 1 : 0.35);
    if (b.knowsTrick) {
      _energy(c, r, min(b.energy, 1), 1);
    } else {
      levelStar(c, r.bottomRight - Offset(r.width * 0.24, r.width * 0.24), r.width * 0.2, ZotTrick.level);
    }
  });
  final ready = b.superCharge >= 1 && b.mine.grown;
  face(BattleButton.special, const Color(0xFF9B6BFF), enabled: ready, glowing: ready ? pulse : 0, (r) {
    at(c, r.center.dx, r.center.dy, () {
      for (var i = 0; i < 12; i++) {
        final lit = b.mine.grown && i / 12 < b.superCharge;
        at(c, 0, 0, () => c.drawPath(polygon(const [Offset(-0.09, -0.68), Offset(0.09, -0.68), Offset(0, -0.98)]), fill(lit ? const Color(0xFFFFE25E) : const Color(0x55FFFFFF))), turn: i * pi / 6);
      }
    }, sx: r.width * 0.45);
    if (b.mine.grown) {
      z.face(c, b.mine, r.center, r.width * 0.28, time: b.time);
    } else {
      // Comes with growing up: only a shadow so far
      c.drawCircle(r.center, r.width * 0.28, fill(const Color(0x55FFFFFF)));
      z.shadowOf(c, b.mine.next, r.center + Offset(0, r.width * 0.2), r.width * 0.18);
    }
  });
  face(BattleButton.bubble, const Color(0xFF3FC6D8), enabled: b.boss == null, glowing: b.catchEase > 0.6 ? pulse : 0, (r) {
    z.still(c, 'bubble', r, (c) => soapBubble(c, r.center, r.width * 0.36, 0));
    if (b.boss == null) at(c, r.center.dx, r.center.dy + r.width * 0.18, () => z.zot(c, b.wild, Offset.zero, r.width * 0.19, time: b.time, mood: ZotMood.joy, shadow: false));
  });
  face(BattleButton.apple, const Color(0xFF8FD46A), enabled: b.apples > 0 && b.mineHealth < 0.995, glowing: b.apples > 0 ? glowOf(BattleButton.apple) : 0, (r) {
    z.sign(c, 'heal', r.center, r.width * 0.34, healSign);
    _count(c, r.bottomRight - Offset(r.width * 0.14, r.width * 0.12), r.width * 0.19, b.apples);
  });
  for (final (i, (k, health)) in b.team.take(2).indexed) {
    final asleep = health <= 0, good = !asleep && (k.element.strong.contains(foe) || b.swapOnly) && b.choosing;
    final r = at_[i == 0 ? BattleButton.teamA : BattleButton.teamB]!;
    final o = r.center - Offset(0, good ? sin(b.time * 4).abs() * 10 * s : 0);
    if (good) glow(c, o, r.width * 0.72, r.width * 0.72, const Color(0xCCFFF3A0));
    z.face(c, k, o, r.width * 0.46, time: b.time + i, mood: asleep ? ZotMood.tired : (good ? ZotMood.joy : ZotMood.normal));
    healthRing(c, o, r.width * 0.53, health);
    at(c, o.dx + r.width * 0.34, o.dy + r.width * 0.34, () {
      z.still(c, ('small', k.element), Rect.fromCircle(center: Offset.zero, radius: r.width * 0.2), (c) => elementSign(c, k.element, Offset.zero, r.width * 0.17));
    });
  }
  // Thumbs: how good is it against this one?
  if (act || b.swapOnly) {
    for (final MapEntry(:key, :value) in b.rates.entries) {
      final r = at_[key]!, big = value == ZotRating.great, team = key == BattleButton.teamA || key == BattleButton.teamB;
      final o = r.topRight + Offset(-r.width * (team ? 0.06 : 0.1), r.width * (team ? 0.0 : 0.06) - (big ? sin(b.time * 4).abs() * 7 * s : 0));
      z.sign(c, ('thumb', value), o, (big ? 30 : 26) * s, (c) => thumbSign(c, value));
    }
  }
  final a = at_[BattleButton.away]!;
  z.still(c, 'away', a.inflate(a.width * 0.1), (c) {
    paintButton(c, a, const Color(0xFF7A8AA8));
    at(c, a.center.dx, a.center.dy, () => shoeSign(c), sx: a.width * 0.36);
  });
}

/// Small and red = hard to catch, big and green = easy.
void _catchRing(Canvas c, Offset o, double r, double ease, double time) {
  if (ease <= 0) return;
  final col = ease < 0.5 ? Color.lerp(const Color(0xFFFF4A3A), const Color(0xFFFFC62E), ease * 2)! : Color.lerp(const Color(0xFFFFC62E), const Color(0xFF45D95E), ease * 2 - 1)!, k = r * (0.62 + ease * 0.38);
  at(c, o.dx, o.dy, () {
    for (var i = 0; i < 16; i++) {
      c.drawArc(Rect.fromCircle(center: Offset.zero, radius: k), i * pi / 8, pi / 13, false, line(Colors.white, r * 0.085));
      c.drawArc(Rect.fromCircle(center: Offset.zero, radius: k), i * pi / 8, pi / 13, false, line(col, r * 0.05));
    }
  }, turn: time * 0.5);
}

void _shot(Canvas c, ZotElement e, Offset o, double r, double time) {
  for (var i = 4; i >= 0; i--) {
    final p = o - Offset(i * r * 0.62, sin(time * 9 + i) * r * 0.25 - i * r * 0.12), k = r * (1 - i * 0.16);
    switch (e) {
      case ZotElement.fire:
        flame(c, p.dx - k * 0.7, p.dy, k * 1.9, time + i, turn: pi / 2);
      case ZotElement.leaf:
        leaf(c, p.dx, p.dy, k * 1.7, time * 7 + i * 1.3, const Color(0xFF7FD657));
      case ZotElement.water:
        waterDrop(c, p.dx, p.dy, k * 0.7, turn: pi / 2);
      case ZotElement.bolt:
        glow(c, p, k * 1.3, k * 1.3, const Color(0x88FFF3A0));
        at(c, p.dx, p.dy, () => boltShape(c), sx: k * 0.95, turn: pi / 2 + sin(time * 14 + i) * 0.5);
      case ZotElement.stone:
        at(c, p.dx, p.dy, () => solid(c, polygon([for (var q = 0; q < 7; q++) Offset.fromDirection(q * 2 * pi / 7, q.isEven ? 1 : 0.84)]), i.isEven ? const Color(0xFFA9805C) : const Color(0xFF8B8494), edge: 0.12), sx: k * 0.72, turn: time * 6 + i);
    }
  }
}

/// Health around a face.
void healthRing(Canvas c, Offset o, double r, double health) {
  final rect = Rect.fromCircle(center: o, radius: r);
  c.drawOval(rect, line(const Color(0xAA2B2348), r * 0.15));
  if (health > 0) c.drawArc(rect, -pi / 2, -2 * pi * health, false, line(healthColor(health), r * 0.13));
}

Color healthColor(double health) => health > 0.5 ? const Color(0xFF55D84F) : (health > 0.25 ? const Color(0xFFFFC62E) : const Color(0xFFFF4F4F));

/// What the fight has left on a figure.
void _aura(Canvas c, ZotSprites z, Offset o, double size, double time, {int shield = 0, int burn = 0, bool boost = false, bool nap = false}) {
  if (burn > 0) {
    for (final (x, y, k) in const [(-0.7, 0.75, 0.55), (0.62, 0.8, 0.6), (-0.2, 0.95, 0.45), (0.3, 0.98, 0.4)]) {
      flame(c, o.dx + x * size, o.dy + y * size, k * size, time + x);
    }
  }
  if (shield > 0) {
    final r = Rect.fromCenter(center: o, width: size * 2.5, height: size * 2.6);
    c.drawOval(r, fill(const Color(0x3355C8FF)));
    c.drawOval(r, line(Color.fromRGBO(160, 230, 255, 0.75 + sin(time * 4) * 0.2), size * (shield > 1 ? 0.09 : 0.045)));
  }
  final signs = <(Object, void Function(Canvas))>[
    if (shield > 0) (ZotTrick.shield, (c) => trickSign(c, ZotTrick.shield)),
    if (boost) (ZotTrick.boost, (c) => trickSign(c, ZotTrick.boost)),
    if (burn > 0) (ZotTrick.burn, (c) => trickSign(c, ZotTrick.burn)),
    if (nap) (ZotTrick.nap, (c) => trickSign(c, ZotTrick.nap)),
  ];
  for (final (i, (key, draw)) in signs.indexed) {
    final p = o + Offset(-size * 1.45, size * (-0.7 + i * 0.6) + sin(time * 4 + i) * size * 0.04);
    c.drawCircle(p, size * 0.27, fill(const Color(0xDDFFFFFF)));
    z.sign(c, ('trick', key), p, size * 0.21, draw);
  }
}

/// Little lights: how often it still works.
void _energy(Canvas c, Rect r, int full, int all) {
  for (var i = 0; i < all; i++) {
    final o = Offset(r.center.dx + r.width * (i - (all - 1) / 2) * 0.24, r.bottom - r.width * 0.13);
    if (i < full) glow(c, o, r.width * 0.14, r.width * 0.14, const Color(0xCCFFF3A0));
    ball(c, o.dx, o.dy, r.width * 0.075, r.width * 0.075, i < full ? const Color(0xFFFFE25E) : const Color(0xFF6A7284), edge: r.width * 0.016);
  }
}

void _count(Canvas c, Offset o, double r, int n) {
  c.drawCircle(o, r, fill(Colors.white));
  c.drawCircle(o, r, line(const Color(0xFF4F8A3A), r * 0.14));
  final t = TextPainter(text: TextSpan(text: '$n', style: TextStyle(color: kInk, fontSize: r * 1.3, fontWeight: FontWeight.w900, fontFamily: 'Roboto')), textDirection: TextDirection.ltr)..layout();
  t.paint(c, o - Offset(t.width / 2, t.height / 2));
}

void _healthBar(Canvas c, Offset o, double s, ZotElement e, double health, int level, double wide) {
  final r = Rect.fromCenter(center: o, width: wide * s, height: 34 * s), rad = Radius.circular(17 * s);
  c.drawRRect(RRect.fromRectAndRadius(r.inflate(5 * s), rad * 1.3), fill(const Color(0xDD2B2348)));
  final part = Rect.fromLTWH(r.left, r.top, max(r.height, r.width * health), r.height);
  final col = healthColor(health);
  c.drawRRect(RRect.fromRectAndRadius(part, rad), vertical(part, tint(col, 0.45), col));
  if (part.width > 70 * s) c.drawLine(part.topLeft + Offset(40 * s, 9 * s), part.topRight + Offset(-16 * s, 9 * s), line(const Color(0x88FFFFFF), 5 * s));
  heart(c, r.centerRight - Offset(4 * s, 0), 24 * s, health > 0 ? const Color(0xFFFF4B6B) : const Color(0xFF9AA0AE));
  elementSign(c, e, r.centerLeft - Offset(2 * s, 0), 29 * s);
  levelStar(c, Offset(o.dx, r.top - 9 * s), 27 * s, level);
}

/// The level as a number on a star.
void levelStar(Canvas c, Offset star, double r, int level) {
  final s = r / 27;
  solid(c, starPath(star, 27 * s, inner: 0.62), const Color(0xFFFFD23E), edge: 3 * s);
  final t = TextPainter(
    text: TextSpan(text: '$level', style: TextStyle(color: kInk, fontSize: 21 * s, fontWeight: FontWeight.w900, fontFamily: 'Roboto')),
    textDirection: TextDirection.ltr,
  )..layout();
  t.paint(c, star - Offset(t.width / 2, t.height / 2 - 1 * s));
}
