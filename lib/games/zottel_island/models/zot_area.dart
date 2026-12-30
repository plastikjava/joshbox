import 'dart:math';
import 'zot_species.dart';

/// A patch of high grass (or the pond) where wild figures live.
class ZotZone {
  final double x, y, w;
  final List<ZotKind> kinds;
  final int from, to; // levels
  final bool water;
  const ZotZone(this.x, this.y, this.w, this.kinds, this.from, this.to, {this.water = false});

  /// After every victory over the boss of the area the wild ones are stronger.
  int level(Random r, int bossWins) => from + r.nextInt(to - from + 1) + min(bossWins, 4) * 4;
}

typedef Spot = ({double x, double y, double s});

enum ZotTheme { meadow, beach, volcano }

/// The map of an area. 1 unit is about the width of the hero.
class ZotArea {
  final ZotTheme theme;
  final String label, text;
  final double width, height;
  final List<(double, double)> path;
  final List<ZotZone> zones; // from easy to hard
  final Spot pond, camp, boss, bossAside;
  final List<Spot> trees, bushes, stones;
  final List<(double, double)> berries;

  /// A flower that makes everybody fit again, then closes for a while.
  final Spot flower;
  final List<(double, double, ZotCharm)> chests;
  const ZotArea({
    required this.theme,
    required this.label,
    required this.text,
    required this.flower,
    required this.chests,
    required this.width,
    required this.height,
    required this.path,
    required this.zones,
    required this.pond,
    required this.camp,
    required this.boss,
    required this.bossAside,
    required this.trees,
    required this.bushes,
    required this.stones,
    required this.berries,
  });

  static const all = [meadow, beach, volcano];
  int get index => all.indexOf(this);
  bool get last => index == all.length - 1;
  ZotBoss get guard => ZotBoss.values[index];

  /// Where a figure lives, small or grown.
  static Iterable<ZotArea> homesOf(ZotKind k) => all.where((a) => a.zones.any((z) => z.kinds.contains(k)));

  static const meadow = ZotArea(
    theme: ZotTheme.meadow,
    label: 'Blumenwiese',
    text: 'Hier fängt alles an. Im hohen Gras wohnen viele Blatt-Zottel.',
    flower: (x: 24.2, y: 13.6, s: 1),
    chests: [(11.0, 14.6, ZotCharm.heart), (33.4, 2.9, ZotCharm.claw)],
    width: 44,
    height: 16,
    path: [(-1, 8.6), (3, 8.8), (7, 8.2), (11, 9.6), (15, 10.2), (19, 8.4), (23, 6.4), (27, 6.8), (31, 8.8), (35, 9.0), (39, 7.6), (45, 7.4)],
    zones: [
      ZotZone(9.4, 5.2, 3.6, [ZotKind.erbsi, ZotKind.loewi], 1, 1),
      ZotZone(8.6, 13.2, 3.8, [ZotKind.moosel, ZotKind.erbsi], 1, 2),
      ZotZone(16.4, 5.0, 3.6, [ZotKind.fackli, ZotKind.erbsi], 2, 3),
      ZotZone(21.4, 11.9, 3.0, [ZotKind.pfuetzel], 3, 4, water: true),
      ZotZone(27.0, 11.6, 3.8, [ZotKind.moosel, ZotKind.loewi, ZotKind.fackli], 4, 5),
      ZotZone(28.6, 3.6, 3.8, [ZotKind.fackli, ZotKind.erbsi, ZotKind.pfuetzel], 5, 6),
      ZotZone(35.2, 12.8, 4.0, [ZotKind.moosel, ZotKind.fackli, ZotKind.loewi], 6, 7),
      ZotZone(35.0, 4.4, 3.8, [ZotKind.loewi, ZotKind.moosel, ZotKind.fackli], 7, 8),
    ],
    pond: (x: 21.4, y: 11.9, s: 1.25),
    camp: (x: 4.4, y: 6.0, s: 1),
    boss: (x: 40.0, y: 8.3, s: 1.45),
    bossAside: (x: 40.0, y: 4.6, s: 1.45),
    trees: [
      (x: 1.2, y: 3.4, s: 1.3), (x: 6.6, y: 2.4, s: 1.15), (x: 12.8, y: 2.8, s: 1.2), (x: 13.6, y: 7.0, s: 1.05), (x: 1.4, y: 13.2, s: 1.3),
      (x: 5.4, y: 15.2, s: 1.2), (x: 13.4, y: 14.6, s: 1.25), (x: 17.2, y: 13.4, s: 1.1), (x: 20.4, y: 3.0, s: 1.25), (x: 24.6, y: 3.6, s: 1.05),
      (x: 24.9, y: 15.2, s: 1.25), (x: 31.2, y: 13.8, s: 1.2), (x: 32.0, y: 5.6, s: 1.15), (x: 31.8, y: 2.4, s: 1.1), (x: 38.2, y: 3.0, s: 1.25), (x: 38.6, y: 14.6, s: 1.3),
      (x: 42.6, y: 4.0, s: 1.2), (x: 41.8, y: 11.4, s: 1.25), (x: 43.2, y: 14.8, s: 1.2),
    ],
    bushes: [(x: 7.0, y: 11.2, s: 1.1), (x: 18.6, y: 6.4, s: 1.1), (x: 26.6, y: 8.9, s: 1.1), (x: 33.4, y: 10.8, s: 1.15), (x: 11.6, y: 7.6, s: 1.0)],
    stones: [(x: 3.0, y: 11.0, s: 0.9), (x: 15.6, y: 8.2, s: 0.8), (x: 25.2, y: 9.6, s: 1.0), (x: 29.6, y: 6.0, s: 0.9), (x: 37.4, y: 9.8, s: 0.9), (x: 17.6, y: 15.4, s: 1)],
    berries: [(2.6, 9.9), (9.8, 10.8), (11.2, 12.0), (14.4, 11.6), (15.0, 4.4), (18.4, 10.2), (22.6, 7.8), (23.4, 5.2), (28.8, 9.4), (30.4, 11.4), (33.8, 7.4), (36.8, 7.0), (32.8, 15.0), (19.0, 14.8)],
  );

  static const beach = ZotArea(
    theme: ZotTheme.beach,
    label: 'Muschelstrand',
    text: 'Sonne, Sand und viele Wasser-Zottel. Blatt-Zottel haben es hier leicht.',
    flower: (x: 23.6, y: 4.0, s: 1),
    chests: [(15.6, 14.4, ZotCharm.spark), (38.0, 13.4, ZotCharm.shell)],
    width: 46,
    height: 16,
    path: [(-1, 8.4), (3, 8.2), (7, 9.4), (11, 9.8), (15, 8.0), (19, 6.6), (23, 7.4), (27, 9.6), (31, 9.8), (35, 8.2), (40, 7.6), (47, 7.6)],
    zones: [
      ZotZone(10.0, 5.4, 3.6, [ZotKind.eimerich, ZotKind.quietschi], 9, 10),
      ZotZone(9.6, 13.0, 3.8, [ZotKind.ananasel, ZotKind.poppel], 10, 11),
      ZotZone(18.0, 3.6, 3.4, [ZotKind.quietschi, ZotKind.eimerich], 11, 12),
      ZotZone(21.4, 12.0, 3.0, [ZotKind.blubbi, ZotKind.pfuetzel], 12, 13, water: true),
      ZotZone(28.4, 5.2, 3.8, [ZotKind.poppel, ZotKind.ananasel, ZotKind.eimerich], 13, 14),
      ZotZone(29.4, 13.2, 3.8, [ZotKind.quietschi, ZotKind.poppel, ZotKind.ananasel], 14, 15),
      ZotZone(36.0, 4.6, 3.8, [ZotKind.eimerich, ZotKind.erbsenbande, ZotKind.poppel], 15, 16),
      ZotZone(35.0, 12.0, 3.4, [ZotKind.ananasel, ZotKind.regenriese, ZotKind.quietschi], 16, 17),
    ],
    pond: (x: 21.4, y: 12.0, s: 1.35),
    camp: (x: 4.4, y: 5.6, s: 1),
    boss: (x: 42.0, y: 8.3, s: 1.45),
    bossAside: (x: 42.0, y: 4.5, s: 1.45),
    trees: [
      (x: 1.4, y: 4.0, s: 1.25), (x: 7.0, y: 3.6, s: 1.1), (x: 13.6, y: 3.4, s: 1.2), (x: 14.2, y: 6.4, s: 1.0), (x: 1.4, y: 13.4, s: 1.25),
      (x: 6.0, y: 15.0, s: 1.15), (x: 13.4, y: 12.4, s: 1.15), (x: 17.6, y: 14.8, s: 1.1), (x: 25.6, y: 14.6, s: 1.2), (x: 32.4, y: 3.2, s: 1.15),
      (x: 32.6, y: 15.2, s: 1.15), (x: 39.0, y: 3.4, s: 1.2), (x: 40.2, y: 12.0, s: 1.2), (x: 44.4, y: 12.4, s: 1.2), (x: 44.8, y: 4.4, s: 1.15),
    ],
    bushes: [(x: 6.6, y: 11.6, s: 1.1), (x: 16.4, y: 9.9, s: 1.05), (x: 25.4, y: 6.2, s: 1.05), (x: 32.6, y: 7.6, s: 1.1), (x: 38.6, y: 9.8, s: 1.05)],
    stones: [(x: 2.8, y: 10.6, s: 1), (x: 12.6, y: 7.6, s: 0.9), (x: 21.0, y: 8.8, s: 0.9), (x: 26.4, y: 11.6, s: 1), (x: 33.0, y: 11.0, s: 0.9), (x: 30.6, y: 8.0, s: 0.8)],
    berries: [(2.4, 7.0), (8.0, 7.6), (12.2, 11.2), (6.8, 13.4), (16.2, 5.8), (20.6, 5.0), (24.6, 9.0), (27.4, 8.0), (28.2, 11.2), (31.8, 12.0), (34.4, 9.8), (37.6, 6.6), (22.0, 15.2), (37.0, 14.8)],
  );

  static const volcano = ZotArea(
    theme: ZotTheme.volcano,
    label: 'Feuerberg',
    text: 'Es zischt und raucht. Hier wohnen die Feuer-Zottel, und Wasser hilft sehr.',
    flower: (x: 24.4, y: 12.8, s: 1),
    chests: [(18.6, 14.5, ZotCharm.feather), (39.4, 13.6, ZotCharm.clover)],
    width: 46,
    height: 16,
    path: [(-1, 9.0), (3, 9.2), (7, 8.0), (11, 6.8), (15, 7.4), (19, 9.4), (23, 9.8), (27, 8.4), (31, 7.0), (35, 7.6), (40, 8.0), (47, 7.8)],
    zones: [
      ZotZone(9.4, 11.6, 3.6, [ZotKind.zuendli, ZotKind.glimmi], 18, 19),
      ZotZone(9.0, 3.8, 3.6, [ZotKind.russel, ZotKind.radi], 19, 20),
      ZotZone(16.4, 12.6, 3.4, [ZotKind.glimmi, ZotKind.russel], 20, 21),
      ZotZone(20.4, 4.8, 3.0, [ZotKind.qualli], 21, 22, water: true),
      ZotZone(28.4, 12.0, 3.8, [ZotKind.radi, ZotKind.zuendli, ZotKind.fackelfalter], 22, 23),
      ZotZone(28.8, 3.8, 3.8, [ZotKind.russel, ZotKind.glimmi, ZotKind.popcorno], 23, 24),
      ZotZone(35.6, 11.8, 3.8, [ZotKind.zuendli, ZotKind.radi, ZotKind.burgkrabbe], 24, 25),
      ZotZone(35.8, 4.2, 3.8, [ZotKind.glimmi, ZotKind.moosbart, ZotKind.flammeise], 25, 26),
    ],
    pond: (x: 20.4, y: 4.8, s: 1.25),
    camp: (x: 4.4, y: 6.0, s: 1),
    boss: (x: 41.6, y: 8.6, s: 1.5),
    bossAside: (x: 41.6, y: 4.8, s: 1.5),
    trees: [
      (x: 1.4, y: 3.8, s: 1.2), (x: 6.4, y: 3.2, s: 1.05), (x: 13.2, y: 3.6, s: 1.15), (x: 1.6, y: 13.4, s: 1.2), (x: 5.6, y: 14.8, s: 1.15), (x: 12.8, y: 14.6, s: 1.15),
      (x: 13.6, y: 10.2, s: 1.0), (x: 24.6, y: 3.4, s: 1.15), (x: 22.4, y: 14.8, s: 1.15), (x: 32.4, y: 14.4, s: 1.2), (x: 32.4, y: 4.6, s: 1.1), (x: 39.0, y: 3.2, s: 1.15), (x: 37.8, y: 15.2, s: 1.1), (x: 44.4, y: 13.0, s: 1.2), (x: 45.0, y: 4.6, s: 1.1),
    ],
    bushes: [(x: 6.4, y: 11.0, s: 1.05), (x: 16.0, y: 4.6, s: 1.05), (x: 21.0, y: 12.4, s: 1.05), (x: 26.0, y: 6.2, s: 1.05), (x: 32.6, y: 9.4, s: 1.1)],
    stones: [(x: 2.8, y: 11.2, s: 1), (x: 12.4, y: 9.0, s: 0.9), (x: 17.4, y: 6.6, s: 0.9), (x: 25.0, y: 11.0, s: 0.9), (x: 30.4, y: 9.2, s: 0.9), (x: 38.0, y: 10.4, s: 1)],
    berries: [(2.4, 7.4), (7.4, 6.2), (11.6, 13.6), (14.8, 9.2), (17.8, 8.0), (19.8, 11.0), (22.6, 8.0), (25.8, 14.4), (28.4, 6.6), (31.0, 11.4), (34.2, 9.6), (38.2, 6.2), (33.2, 2.8), (3.6, 13.0)],
  );
}
