import 'package:flutter/material.dart';
import 'package:joshbox/games/zottel_island/models/zot_species.dart';
import 'package:joshbox/games/zottel_island/rendering/zot_brush.dart';
import 'package:joshbox/games/zottel_island/rendering/zot_ground.dart';
import 'package:joshbox/games/zottel_island/rendering/zot_sprites.dart';
import 'package:joshbox/games/zottel_island/rendering/zot_symbols.dart';

/// One screen of the meadow, 16 x 10 units.
const worldSize = Size(16, 10);

const _ground = MeadowGround(worldSize, [Offset(-1, 7.6), Offset(2.5, 7.8), Offset(5.5, 7.0), Offset(7.6, 5.2), Offset(10.4, 4.7), Offset(12.6, 3.4), Offset(13.6, 1.6), Offset(14, -1)], Offset(11.9, 7.5));

void paintWorldGround(Canvas c) => _ground.paint(c);

void paintWorld(Canvas c, {double time = 0.5, Offset hero = const Offset(6.6, 6.5), double? walk, bool left = false, Offset? goal, ZotSprites? sprites}) {
  final z = sprites ?? ZotSprites.direct();
  ZotProp keep(ZotProp p, Offset o, double r, Object key) => (y: p.y, draw: (c) => z.still(c, key, Rect.fromLTRB(o.dx - r, o.dy - r * 1.9, o.dx + r, o.dy + r * 0.45), p.draw));
  ZotProp tree(double x, double y, double s, int seed) => keep(appleTree(x, y, s, seed: seed), Offset(x, y), s * 1.45, ('tree', seed));
  ZotProp bush(double x, double y, double s) => keep(berryBush(x, y, s), Offset(x, y), s * 1.0, ('bush', x));
  ZotProp rock(double x, double y, double s) => keep(stone(x, y, s), Offset(x, y), s * 0.8, ('rock', x));
  ZotProp grass(double x, double y, double w, int i) {
    final f = (time / 0.12).floor() % 26;
    return (y: y, draw: (c) => z.still(c, ('grass', i, f), Rect.fromLTRB(x - w / 2 - 0.5, y - 1, x + w / 2 + 0.5, y + 0.3), tallGrass(x, y, w, time: f * 3.14159265 / 26, seed: i).draw));
  }

  void wild(ZotKind k, double x, double y, {bool l = false, double s = 0.62}) {
    z.zot(c, k, Offset(x, y), s, time: time + x, faceLeft: l);
    final o = Offset(x, y - s * 2.45 - 0.1);
    c.save();
    c.translate(o.dx, o.dy);
    z.still(c, ('sign', k.element), const Rect.fromLTRB(-0.3, -0.3, 0.3, 0.3), (c) => elementSign(c, k.element, Offset.zero, 0.23));
    c.restore();
  }

  final buddy = hero + Offset(left ? 1.15 : -1.15, 0.12);
  final things = <ZotProp>[
    tree(1.4, 3.1, 1.25, 1),
    tree(3.5, 1.9, 1.05, 2),
    tree(15.1, 6.2, 1.15, 3),
    tree(0.7, 10.3, 1.3, 4),
    tree(9.6, 1.9, 0.95, 5),
    bush(9.3, 9.4, 1.1),
    bush(5.4, 3.1, 1.0),
    rock(10.6, 5.9, 0.8),
    rock(15.3, 7.6, 0.8),
    rock(4.6, 9.4, 0.8),
    campfire(2.7, 5.9, 0.95, time),
    for (final (x, y, w, i) in const [(6.4, 1.5, 2.4, 1), (6.9, 2.1, 3.0, 2), (6.6, 2.75, 2.4, 3), (6.7, 9.0, 2.2, 4), (6.9, 9.55, 2.8, 5)]) grass(x, y, w, i),
    (y: 2.3, draw: (c) => wild(ZotKind.erbsi, 7.0, 2.35)),
    (y: 9.2, draw: (c) => wild(ZotKind.fackli, 6.8, 9.3, l: true)),
    (y: 6.9, draw: (c) => wild(ZotKind.pfuetzel, 11.4, 7.6)),
    (y: 5.0, draw: (c) => wild(ZotKind.moosel, 9.4, 4.0, l: true)),
    (y: 6.4, draw: (c) => z.zot(c, ZotKind.russel, const Offset(1.3, 6.5), 0.6, time: time, mood: ZotMood.tired)),
    (y: 3.9, draw: (c) => z.boss(c, ZotBoss.stump, const Offset(13.2, 3.9), 1.25, time: time)),
    if (goal != null)
      (y: -1, draw: (c) {
        c.drawOval(Rect.fromCenter(center: goal, width: 0.8, height: 0.4), line(Colors.white, 0.08));
      }),
    (y: hero.dy, draw: (c) => z.hero(c, hero, 0.82, time: time, walk: walk, faceLeft: left)),
    (y: buddy.dy, draw: (c) => z.zot(c, ZotKind.loewi, buddy, 0.58, time: time * (walk == null ? 1 : 2), faceLeft: left)),
  ]..sort((a, b) => a.y.compareTo(b.y));
  for (final t in things) {
    t.draw(c);
  }
  // Team and bag at the edge
  for (final (i, k) in const [ZotKind.loewi, ZotKind.russel].indexed) {
    z.face(c, k, Offset(0.85, 0.85 + i * 1.35), 0.55, time: time, mood: i == 1 ? ZotMood.tired : ZotMood.normal);
  }
  c.drawCircle(const Offset(0.85, 3.55), 0.52, fill(const Color(0x66FFFFFF)));
  c.drawCircle(const Offset(0.85, 3.55), 0.52, line(Colors.white, 0.07));
  z.still(c, 'menu', const Rect.fromLTWH(13.3, 8.6, 2.6, 1.35), _menu);
}

void _menu(Canvas c) {
  paintButton(c, const Rect.fromLTWH(14.75, 8.75, 1, 1), const Color(0xFFF2A65A));
  _album(c, const Offset(15.25, 9.25));
  paintButton(c, const Rect.fromLTWH(13.5, 8.75, 1, 1), const Color(0xFFE88AC4));
  berry(c, const Offset(14, 9.27), 0.26);
}

/// Closed book with a paw on it.
void _album(Canvas c, Offset o) => at(c, o.dx, o.dy, () {
      bar(c, const Rect.fromLTRB(-0.26, -0.34, 0.34, 0.34), 0.05, Colors.white, edge: 0.03);
      bar(c, const Rect.fromLTRB(-0.34, -0.36, 0.28, 0.32), 0.06, const Color(0xFF3E9BF0), edge: 0.03);
      c.drawLine(const Offset(-0.24, -0.34), const Offset(-0.24, 0.3), line(const Color(0xFF2A6DB8), 0.04));
      at(c, 0.03, -0.02, () => pawSign(c), sx: 0.23);
    });
