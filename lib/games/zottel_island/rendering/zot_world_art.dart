import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../logic/zot_world.dart';
import '../models/zot_area.dart';
import '../models/zot_save.dart';
import '../models/zot_secrets.dart';
import '../models/zot_species.dart';
import 'zot_brush.dart';
import 'zot_ground.dart';
import 'zot_hand.dart';
import 'zot_sprites.dart';
import 'zot_symbols.dart';

/// Ground of an area, drawn once and kept in pieces.
class ZotGroundTiles {
  static const double _wide = 11;
  final List<(ui.Image, Rect)> _tiles = [];

  ZotGroundTiles(ZotArea a, double pixelsPerUnit) {
    final k = min(pixelsPerUnit, 100.0);
    final recorder = ui.PictureRecorder();
    MeadowGround(
      Size(a.width, a.height),
      [for (final (x, y) in a.path) Offset(x, y)],
      Offset(a.pond.x, a.pond.y),
      pondScale: a.pond.s,
      theme: a.theme,
      tone: a.index,
    ).paint(Canvas(recorder));
    final all = recorder.endRecording();
    for (var x = 0.0; x < a.width; x += _wide) {
      final r = Rect.fromLTWH(x, 0, min(_wide, a.width - x), a.height);
      final part = ui.PictureRecorder();
      Canvas(part)
        ..scale(k)
        ..translate(-x, 0)
        ..drawPicture(all);
      final p = part.endRecording();
      _tiles.add((p.toImageSync((r.width * k).ceil(), (r.height * k).ceil()), r));
      p.dispose();
    }
    all.dispose();
  }

  void paint(Canvas c, Rect view) {
    final paint = Paint()..filterQuality = FilterQuality.medium;
    for (final (image, r) in _tiles) {
      // A hair wider, so that no line shows between the pieces
      if (r.overlaps(view)) c.drawImageRect(image, Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()), Rect.fromLTRB(r.left, r.top, r.right + 0.01, r.bottom), paint);
    }
  }

  void dispose() {
    for (final (image, _) in _tiles) {
      image.dispose();
    }
  }
}

/// A short show on the map, like a berry that flies into the bag.
class WorldFx {
  final Offset at;
  final double start;
  final int berries;
  final bool hearts, apple;
  final ZotElement? need; // a friend of this element is missing
  final ZotKind? helper; // this friend clears the way
  const WorldFx(this.at, this.start, {this.berries = 0, this.hearts = false, this.apple = false, this.need, this.helper});
}

const crystalColors = {ZotBoss.stump: Color(0xFF7BE05A), ZotBoss.kraken: Color(0xFF55C8FF), ZotBoss.volcano: Color(0xFFFF8A3A), ZotBoss.owl: Color(0xFFFFD84A), ZotBoss.rex: Color(0xFFC9A070), ZotBoss.dragon: Color(0xFFE08AFF)};

class ZotWorldArt {
  final ZotWorld world;
  final ZotSave save;
  final List<WorldFx> fx = [];

  /// Where the hand shows a tap, if it has to help.
  Offset? hand;
  double barrierHit = -9;

  /// When a gate was opened, by the id of the secret.
  final Map<String, double> opening = {};
  ZotWorldArt(this.world, this.save);

  /// Wild figures that are much too strong wear a storm cloud.
  bool tooStrong(int level) => save.lead != null && level > save.lead!.level + 3;

  void paint(Canvas c, Rect view, double time, ZotSprites z, ZotGroundTiles ground) {
    ground.paint(c, view);
    final a = world.area, wide = view.inflate(2.6);
    bool seen(double x, double y) => x > wide.left && x < wide.right && y > view.top - 0.5 && y < view.bottom + 4.6;
    ZotProp keep(ZotProp p, double x, double r, Object key) => (y: p.y, draw: (c) => z.still(c, key, Rect.fromLTRB(x - r, p.y - r * 1.9, x + r, p.y + r * 0.45), p.draw));

    final goal = world.goal;
    if (goal != null && world.chased == null && !world.toBoss) {
      final k = 0.8 + sin(time * 8) * 0.12;
      c.drawOval(Rect.fromCenter(center: Offset(goal.x, goal.y), width: 0.95 * k, height: 0.5 * k), line(Colors.white, 0.09));
      c.drawOval(Rect.fromCenter(center: Offset(goal.x, goal.y), width: 0.4 * k, height: 0.2 * k), fill(Colors.white));
    }
    for (final (i, (x, y)) in a.berries.indexed) {
      if (world.berryIn[i] > 0 || !seen(x, y)) continue;
      final hop = sin(time * 3 + i).abs() * 0.07;
      glow(c, Offset(x, y), 0.55, 0.34, const Color(0x99FFF0A0));
      c.save();
      c.translate(x, y - 0.22 - hop);
      z.still(c, 'berry', const Rect.fromLTRB(-0.4, -0.5, 0.4, 0.4), (c) => berry(c, Offset.zero, 0.2));
      c.restore();
    }

    final things = <ZotProp>[];
    for (final (i, t) in a.trees.indexed) {
      if (seen(t.x, t.y)) things.add(keep(treeOf(a.theme, t.x, t.y, t.s, seed: i, full: world.treeIn[i] == 0, tone: a.index), t.x, 1.6 * t.s, ('tree', i, world.treeIn[i] == 0)));
    }
    for (final (i, t) in a.bushes.indexed) {
      final full = world.bushIn[i] == 0;
      if (seen(t.x, t.y)) things.add(keep(berryBush(t.x, t.y, t.s, full: full, theme: a.theme), t.x, t.s, ('bush', i, full)));
    }
    for (final (i, t) in a.stones.indexed) {
      if (seen(t.x, t.y)) things.add(keep(stone(t.x, t.y, t.s, theme: a.theme), t.x, 0.8 * t.s, ('stone', i)));
    }
    for (final (i, g) in a.zones.indexed) {
      if (g.water) continue;
      for (var row = 0; row < 3; row++) {
        final y = g.y - 0.75 + row * 0.8, w = g.w * (row == 1 ? 1.1 : 0.85), x = g.x + (row - 1) * 0.25;
        if (!seen(x, y)) continue;
        things.add((y: y, draw: (c) {
          c.save();
          c.translate(x, y);
          c.skew(sin(time * 2 + i + row) * 0.07, 0);
          z.still(c, ('grass', i, row), Rect.fromLTRB(-w / 2 - 0.4, -0.95, w / 2 + 0.4, 0.2), tallGrass(0, 0, w, seed: i * 3 + row, theme: a.theme).draw);
          c.restore();
        }));
      }
    }
    if (seen(a.camp.x, a.camp.y)) things.add((y: a.camp.y, draw: (c) => _camp(c, a.camp, time, z)));
    for (final (x, y, charm) in a.chests) {
      if (seen(x, y)) things.add(chest(x, y, open: world.opened.contains(charm), time: time));
    }
    for (final o in world.secrets) {
      if (!seen(o.x, o.y)) continue;
      final done = world.found.contains(o.id);
      things.add(switch (o.kind) {
        SecretKind.dig => digSpot(o.x, o.y, found: done, time: time),
        SecretKind.puzzle => puzzleStone(o.x, o.y, solved: done, time: time),
        _ => gateOf(o.x, o.y, o.need!, cave: o.kind == SecretKind.cave, gone: done ? ((time - (opening[o.id] ?? -9) - 0.5) / 1.1).clamp(0, 1) : 0, time: time),
      });
    }
    if (world.glitter case final g? when seen(g.x, g.y)) {
      for (var i = 0; i < 6; i++) {
        final k = max(0.0, sin(time * 3.4 + i * 1.05));
        if (k > 0.05) c.drawPath(starPath(Offset(g.x + sin(i * 2.4) * 0.5, g.y - 0.3 + cos(i * 1.8) * 0.32), 0.26 * k, points: 4, inner: 0.3), fill(i.isEven ? Colors.white : const Color(0xFFFFE25E)));
      }
    }
    if (seen(a.flower.x, a.flower.y)) things.add(healFlower(a.flower.x, a.flower.y, open: world.flowerIn == 0, time: time));
    final endY = a.path.last.$2;
    if (a.cave) {
      // The way out is where he came in
    } else if (a.last) {
      if (seen(a.width - 2.2, endY)) things.add(barrier(a.width - 1.7, endY + 0.6, 1.05, shake: ((time - barrierHit) / 0.8).clamp(0, 1)));
    } else if (seen(a.width - 1.4, endY)) {
      things.add(waySign(a.width - 1.6, endY - 0.85, ZotArea.all[a.index + 1]));
    }
    if ((a.cave || a.index > 0) && seen(1.2, a.path.first.$2)) things.add(waySign(1.5, a.path.first.$2 - 0.9, ZotArea.all[a.cave ? a.index : a.index - 1], left: true));

    for (final w in world.wilds) {
      if (!seen(w.pos.x, w.pos.y)) continue;
      final strong = tooStrong(w.level), s = (0.6 + min(w.level, 20) * 0.008) * (strong ? 1.15 : 1) * Curves.easeOutBack.transform(min(1, w.born * 2)).clamp(0.05, 1.2);
      things.add((y: w.pos.y, draw: (c) {
        final foot = Offset(w.pos.x, w.pos.y);
        z.zot(c, w.kind, foot, (s * 50).round() / 50, time: time + w.zone.x, faceLeft: w.left);
        final o = foot - Offset(0, s * 2.35 + 0.18 + sin(time * 3 + w.zone.x) * 0.05);
        if (strong) _storm(c, o, time);
        c.save();
        c.translate(o.dx, o.dy);
        z.still(c, ('sign', w.kind.element), const Rect.fromLTRB(-0.3, -0.3, 0.3, 0.3), (c) => elementSign(c, w.kind.element, Offset.zero, 0.24));
        c.restore();
      }));
    }
    final boss = world.bossSpot;
    if (seen(boss.x, boss.y)) {
      things.add((y: boss.y, draw: (c) => z.boss(c, a.guard, Offset(boss.x, boss.y), boss.s, time: time, mood: world.bossWins > 0 ? ZotMood.joy : ZotMood.normal)));
    }

    final hero = Offset(world.hero.x, world.hero.y), buddy = Offset(world.buddy.x, world.buddy.y);
    final lead = save.lead;
    if (lead != null) {
      final afraid = world.wilds.any((w) => tooStrong(w.level) && w.pos.distanceTo(world.hero) < 3.6);
      things.add((y: buddy.dy, draw: (c) => z.zot(c, lead.kind, buddy, const [0.58, 0.68, 0.74, 0.76][lead.kind.stage], time: time * (world.walking ? 2 : 1), faceLeft: world.buddyLeft, mood: lead.tired ? ZotMood.tired : (afraid ? ZotMood.scared : ZotMood.normal))));
    }
    things.add((y: hero.dy, draw: (c) => z.hero(c, hero, 0.82, time: time, walk: world.walking ? time * 2.1 : null, faceLeft: world.left)));
    things.sort((p, q) => p.y.compareTo(q.y));
    for (final t in things) {
      t.draw(c);
    }

    fx.removeWhere((f) => time - f.start > 1.6);
    for (final f in fx) {
      final t = (time - f.start) / 1.6;
      if (f.hearts) {
        for (var i = 0; i < 7; i++) {
          final k = (t * 1.5 - i * 0.07).clamp(0.0, 1.0);
          if (k > 0 && k < 1) _heart(c, f.at + Offset((i - 3) * 0.42 + sin(k * 8 + i) * 0.12, -0.6 - k * 2.2), 0.2 * sin(k * pi));
        }
      } else if (f.need case final need?) {
        // He thinks of the element that would help
        final k = Curves.easeOutBack.transform((t * 5).clamp(0, 1)), o = hero - const Offset(-0.7, 2.7);
        for (final (dx, dy, r) in const [(-0.55, 0.95, 0.1), (-0.4, 0.72, 0.15)]) {
          c.drawCircle(o + Offset(dx, dy), r * k, fill(Colors.white));
        }
        solid(c, fluff(0.85 * k, 0.66 * k, 9, bump: 0.16).shift(o), Colors.white, edge: 0.05);
        elementSign(c, need, o, 0.42 * k * (1 + sin(time * 9) * 0.06));
      } else if (f.helper case final friend?) {
        z.zot(c, friend, f.at + const Offset(-1.5, 0.35), 0.62, time: time, attack: (t * 1.6).clamp(0, 1), mood: ZotMood.joy);
      } else if (f.apple) {
        final to = view.topLeft + const Offset(0.9, 4.6), k = Curves.easeInOut.transform((t * 2).clamp(0, 1)), o = Offset.lerp(f.at, to, k)! - Offset(0, sin(k * pi) * 1.2);
        if (k < 1) at(c, o.dx, o.dy, () => appleSign(c), sx: 0.3);
      } else {
        final to = view.bottomRight - const Offset(1.4, 0.8), k = Curves.easeInOut.transform((t * 2).clamp(0, 1));
        for (var i = 0; i < f.berries && k < 1; i++) {
          final o = Offset.lerp(f.at, to, k)! + Offset((i - (f.berries - 1) / 2) * 0.35, -sin(k * pi) * 1.6);
          berry(c, o, 0.2);
        }
      }
    }
    if (save.has(ZotTreasure.lens) && fx.isEmpty) {
      if (world.nextSecret case final p?) {
        final d = Offset(p.x - hero.dx, p.y - hero.dy), far = d.distance;
        if (far > 1.6) {
          final o = hero - const Offset(0, 0.7) + d / far * (1.5 + sin(time * 4) * 0.08);
          glow(c, o, 0.6, 0.6, const Color(0xBBFFF3A0));
          at(c, o.dx, o.dy, () => solid(c, polygon(const [Offset(-0.7, -0.6), Offset(0.9, 0), Offset(-0.7, 0.6), Offset(-0.35, 0)]), const Color(0xFFFFCB24), edge: 0.14), sx: 0.32, turn: d.direction);
        }
      }
    }
    if (hand case final h?) drawHand(c, h, 0.85, handPress(time));
  }

  void _camp(Canvas c, Spot camp, double time, ZotSprites z) {
    final f = (time / 0.09).floor() % 24;
    c.save();
    c.translate(camp.x, camp.y);
    z.still(c, ('camp', f), const Rect.fromLTRB(-2, -1.7, 2, 1.2), (c) => campfire(0, 0, 1, f * pi / 24 * 2).draw(c));
    // Crystals of the boss shine here
    var i = 0;
    for (final b in ZotBoss.values) {
      for (var n = 0; n < min(save.winsOver(b), 3); n++, i++) {
        final o = Offset(-1.15 - (i % 6) * 0.4 - (i ~/ 6) * 0.14, 0.2 + (i ~/ 6) * 0.44), col = crystalColors[b]!;
        glow(c, o - const Offset(0, 0.4), 0.5, 0.6, tint(col, 0.3).withValues(alpha: 0.53));
        solid(c, polygon([o, o + const Offset(-0.2, -0.3), o + const Offset(-0.1, -0.85), o + const Offset(0.1, -0.85), o + const Offset(0.2, -0.3)]), col, edge: 0.04);
        c.drawLine(o + const Offset(-0.06, -0.72), o + const Offset(-0.1, -0.32), line(const Color(0xCCFFFFFF), 0.05));
      }
    }
    c.restore();
  }

  void _heart(Canvas c, Offset o, double r) => at(c, o.dx, o.dy, () {
        solid(c, Path()..moveTo(0, 0.85)..cubicTo(-1.5, -0.1, -0.8, -1.15, 0, -0.4)..cubicTo(0.8, -1.15, 1.5, -0.1, 0, 0.85)..close(), const Color(0xFFFF4B6B), edge: 0.13);
      }, sx: max(r, 0.01));

  void _storm(Canvas c, Offset o, double time) {
    final at_ = o - const Offset(0, 0.42);
    if (time % 1.4 < 0.22) {
      c.drawPath(polygon([at_ + const Offset(0.5, 0.1), at_ + const Offset(0.3, 0.55), at_ + const Offset(0.48, 0.52), at_ + const Offset(0.36, 0.95), at_ + const Offset(0.75, 0.4), at_ + const Offset(0.56, 0.42), at_ + const Offset(0.72, 0.1)]), fill(const Color(0xFFFFE25E)));
    }
    c.drawPath(fluff(0.72, 0.26, 8, bump: 0.3).shift(at_), fill(const Color(0xFF5A5478)));
    c.drawPath(fluff(0.42, 0.26, 7, bump: 0.3).shift(at_ - const Offset(0.05, 0.2)), fill(const Color(0xFF746D96)));
  }
}
