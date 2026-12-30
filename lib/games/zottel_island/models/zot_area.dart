import 'dart:math';
import 'zot_species.dart';

/// A patch of high grass (or the pond) where wild figures live.
class ZotZone {
  final double x, y, w;
  final List<ZotKind> kinds;
  final int from, to; // levels
  final bool water;
  const ZotZone(this.x, this.y, this.w, this.kinds, this.from, this.to, {this.water = false});

  /// After every victory over the boss the wild ones are stronger.
  int level(Random r, int bossWins) => from + r.nextInt(to - from + 1) + min(bossWins, 4) * 4;
}

typedef Spot = ({double x, double y, double s});

/// The map of an area. 1 unit is about the width of the hero.
class ZotArea {
  final double width, height;
  final List<(double, double)> path;
  final List<ZotZone> zones; // from easy to hard
  final Spot pond, camp, boss, bossAside;
  final List<Spot> trees, bushes, stones;
  final List<(double, double)> berries;
  const ZotArea({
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

  /// The stump gets stronger with every visit.
  static int bossLevel(int wins) => 10 + min(wins, 4) * 4;

  static const meadow = ZotArea(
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
}
