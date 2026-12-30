import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../models/zot_species.dart';
import 'zot_bosses.dart';
import 'zot_brush.dart';
import 'zot_sprites.dart';
import 'zot_symbols.dart';

/// Everything the battle picture shows at one moment.
class BattleLook {
  final ZotKind mine, wild;
  final bool boss;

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

  /// Which buttons work right now.
  final bool choosing, swapOnly;
  const BattleLook({
    required this.mine,
    required this.wild,
    this.boss = false,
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
    this.choosing = true,
    this.swapOnly = false,
  });
}

/// When the bubble lands, and how long it wobbles.
const double bubbleFly = 0.5, bubbleWobble = 0.45;
double bubbleTime(bool caught) => bubbleFly + bubbleWobble * (caught ? 3 : 2) + (caught ? 0.5 : 0.35);

enum BattleButton { paw, element, special, bubble, teamA, teamB, away }

/// Places of all buttons. Works for wide phones and for tablets.
Map<BattleButton, Rect> battleButtons(Size size) {
  final s = size.height / 800, b = 158 * s, gap = 24 * s, y = size.height - b - 34 * s;
  final small = 124 * s;
  final total = b * 4 + small * 2 + gap * 6;
  var x = (size.width - total) / 2;
  final out = <BattleButton, Rect>{};
  for (final k in const [BattleButton.paw, BattleButton.element, BattleButton.special, BattleButton.bubble]) {
    if (k == BattleButton.bubble) x += gap / 2;
    out[k] = Rect.fromLTWH(x, y, b, b);
    x += b + gap;
  }
  x += gap / 2;
  for (final k in const [BattleButton.teamA, BattleButton.teamB]) {
    out[k] = Rect.fromLTWH(x, y + (b - small) / 2, small, small);
    x += small + gap;
  }
  out[BattleButton.away] = Rect.fromLTWH(28 * s, 24 * s, 88 * s, 88 * s);
  return out;
}

/// Hills and sky. Does not move, so it can be kept as a picture.
void paintBattleMeadow(Canvas c, Size size) {
  final s = size.height / 800, w = size.width;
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

(Offset mine, Offset wild) battleSpots(Size size) {
  final s = size.height / 800, half = min(size.width * 0.27, 360 * s);
  return (Offset(size.width / 2 - half, 566 * s), Offset(size.width / 2 + half, 496 * s));
}

void paintBattle(Canvas c, Size size, BattleLook b, {bool background = true, ZotSprites? sprites}) {
  final z = sprites ?? ZotSprites.direct();
  final s = size.height / 800;
  if (background) paintBattleMeadow(c, size);
  final (mine, wild) = battleSpots(size);
  // Round clearings below the figures
  for (final (o, r) in [(mine, 200.0), (wild, 175.0)]) {
    final rect = Rect.fromCenter(center: o - Offset(0, 6 * s), width: r * 2 * s, height: r * 0.56 * s);
    z.still(c, ('clearing', rect), rect.inflate(16 * s), (c) {
      c.drawOval(rect.shift(Offset(0, 12 * s)), fill(const Color(0xFF9A7443)));
      c.drawOval(rect, vertical(rect, const Color(0xFFFBE8BC), const Color(0xFFE6C487)));
      c.drawOval(rect.deflate(10 * s), line(const Color(0x66B98B52), 3 * s));
    });
  }
  final mineSize = (b.mine.grown ? 142 : 124) * s, wildSize = (b.boss ? 150 : (b.wild.grown ? 128 : 110)) * s;
  final lunge = sin(b.mineAttack.clamp(0, 1) * pi), lunge2 = sin(b.wildAttack.clamp(0, 1) * pi);
  if (b.choosing && b.bubble == null && !b.boss) _catchRing(c, wild - Offset(0, wildSize * 0.95), wildSize * 1.42, b.catchEase, b.time);
  final middle = wild - Offset(0, wildSize * 0.95);

  // The wild one, maybe inside of a bubble
  final flown = b.bubble, inside = flown != null && flown >= bubbleFly;
  final stay = bubbleFly + bubbleWobble * (b.caught ? 3 : 2);
  final free = inside && !b.caught && flown > stay;
  if (b.boss) {
    z.brummstumpf(c, wild - Offset(lunge2 * 60 * s, 0), wildSize, time: b.time, attack: b.wildAttack, yawn: b.yawn, mood: b.wildMood);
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
  if (b.shot > 0 && b.shot < 1) {
    final from = b.shotFromWild ? middle : mineBody + Offset(90 * s, -20 * s), to = b.shotFromWild ? mineBody : middle;
    final o = Offset.lerp(from, to, b.shot)! - Offset(0, sin(b.shot * pi) * 70 * s);
    at(c, o.dx, o.dy, () => _shot(c, b.shotFromWild ? b.wild.element : b.mine.element, Offset.zero, (b.shotBig ? 78 : 44) * s, b.time), sx: b.shotFromWild ? -1 : 1, sy: 1);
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
    (wild - Offset(0, b.boss ? wildSize * 2.42 + 14 * s : wildSize * 2.42 + 40 * s), b.wild.element, b.wildHealth, b.wildLevel, b.boss),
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
  final effect = b.mine.element.beats == b.wild.element ? ZotMood.scared : (b.wild.element.beats == b.mine.element ? ZotMood.joy : ZotMood.normal);
  face(BattleButton.element, b.mine.element.color, enabled: b.energy > 0, glowing: b.energy > 0 && effect == ZotMood.scared ? pulse : 0, (r) {
    z.still(c, ('sign', b.mine.element), r, (c) => elementSign(c, b.mine.element, r.center - Offset(r.width * 0.12, r.width * 0.13), r.width * 0.28));
    // What the other one thinks about it
    if (b.boss) {
      _stumpFace(c, z, r.topRight + Offset(-r.width * 0.16, r.width * 0.16), r.width * 0.25, effect);
    } else {
      z.face(c, b.wild, r.topRight + Offset(-r.width * 0.16, r.width * 0.16), r.width * 0.25, time: b.time, mood: effect);
    }
    for (var i = 0; i < 3; i++) {
      final o = Offset(r.left + r.width * (0.26 + i * 0.24), r.bottom - r.width * 0.15), full = i < b.energy;
      if (full) glow(c, o, r.width * 0.14, r.width * 0.14, const Color(0xCCFFF3A0));
      ball(c, o.dx, o.dy, r.width * 0.075, r.width * 0.075, full ? const Color(0xFFFFE25E) : const Color(0xFF6A7284), edge: r.width * 0.016);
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
      z.shadowOf(c, b.mine.big, r.center + Offset(0, r.width * 0.2), r.width * 0.18);
    }
  });
  face(BattleButton.bubble, const Color(0xFF3FC6D8), enabled: !b.boss, glowing: b.catchEase > 0.6 ? pulse : 0, (r) {
    z.still(c, 'bubble', r, (c) => soapBubble(c, r.center, r.width * 0.36, 0));
    if (!b.boss) at(c, r.center.dx, r.center.dy + r.width * 0.18, () => z.zot(c, b.wild, Offset.zero, r.width * 0.19, time: b.time, mood: ZotMood.joy, shadow: false));
  });
  for (final (i, (k, health)) in b.team.take(2).indexed) {
    final asleep = health <= 0, good = !asleep && (k.element.beats == b.wild.element || b.swapOnly) && b.choosing;
    final r = at_[i == 0 ? BattleButton.teamA : BattleButton.teamB]!;
    final o = r.center - Offset(0, good ? sin(b.time * 4).abs() * 10 * s : 0);
    if (good) glow(c, o, r.width * 0.72, r.width * 0.72, const Color(0xCCFFF3A0));
    z.face(c, k, o, r.width * 0.46, time: b.time + i, mood: asleep ? ZotMood.tired : (good ? ZotMood.joy : ZotMood.normal));
    healthRing(c, o, r.width * 0.53, health);
    at(c, o.dx + r.width * 0.34, o.dy + r.width * 0.34, () {
      z.still(c, ('small', k.element), Rect.fromCircle(center: Offset.zero, radius: r.width * 0.2), (c) => elementSign(c, k.element, Offset.zero, r.width * 0.17));
    });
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

void _stumpFace(Canvas c, ZotSprites z, Offset o, double r, ZotMood mood) {
  c.save();
  c.translate(o.dx, o.dy);
  z.still(c, ('stumpface', r, mood), Rect.fromCircle(center: Offset.zero, radius: r * 1.1), (c) {
    c.drawCircle(Offset.zero, r, fill(const Color(0xFFCDEBA0)));
    c.save();
    c.clipPath(Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: r)));
    drawBrummstumpf(c, Offset(0, r * 1.15), r * 1.05, mood: mood);
    c.restore();
    c.drawCircle(Offset.zero, r, line(Colors.white, r * 0.13));
  });
  c.restore();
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
