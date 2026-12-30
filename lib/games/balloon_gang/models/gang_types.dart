import 'dart:math';
import '../../../core/app_theme.dart';

/// The animal heroes. [unlockAfter] is the level that has to be won first.
enum GuardKind {
  hedgehog('hedgehog', 'Piks', 'Wirft spitze Stacheln', 100, 0, ['Flinke Pfoten', 'Stacheln fliegen durch', 'Drei auf einmal']),
  octopus('octopus', 'Otto', 'Spritzt Tinte in alle Richtungen', 160, 1, ['Tinte fliegt durch', 'Starke Tinte', 'Noch mehr Tinte']),
  penguin('penguin', 'Pingo', 'Macht Ballons langsam', 150, 3, ['Größerer Eiswind', 'Eis piekst', 'Alles gefriert']),
  chicken('chicken', 'Berta', 'Legt goldene Eier', 200, 5, ['Größere Eier', 'Riesige Eier', 'Diamant-Eier']),
  squirrel('squirrel', 'Egon', 'Rollt Nüsse über den Weg', 200, 6, ['Flinke Pfoten', 'Dicke Nüsse', 'Nuss-Lawine']),
  raccoon('raccoon', 'Rocco', 'Wirft große Farbbomben', 250, 8, ['Schneller werfen', 'Größerer Klecks', 'Mega-Bombe']),
  elephant('elephant', 'Elli', 'Spritzt Ballons mit Wasser zurück', 220, 10, ['Größerer Platscher', 'Starker Strahl', 'Riesenwelle']),
  owl('owl', 'Eulilia', 'Trifft ganz weit weg', 300, 12, ['Schneller Flug', 'Starke Federn', 'Super-Federn']),
  rat('rat', 'Pinky', 'Nagt Steinballons auf', 220, 14, ['Flinke Zähne', 'Stahlzähne', 'Drei Bisse auf einmal']),
  sheep('sheep', 'Wolli', 'Blitze springen von Ballon zu Ballon', 280, 16, ['Springt weiter', 'Starker Blitz', 'Mega-Gewitter']);

  final String id;
  final String label;
  final String description;
  final int cost;
  final int unlockAfter;
  final List<String> tierNames;
  const GuardKind(this.id, this.label, this.description, this.cost, this.unlockAfter, this.tierNames);

  static const int maxTier = 3;

  /// Coins for the next upgrade during a level.
  int tierCost(int tier) => ((cost * const [0.8, 1.3, 2.2][tier]) / 5).round() * 5;
}

/// What a hero can do with its upgrades from the level ([tier] 0-3) and its
/// permanent level (1-20). The levels above 10 are made for the harder modes.
class GuardStats {
  static const int maxLevel = 20;
  static const List<int> _gemCosts = [
    10, 20, 30, 45, 60, 80, 100, 130, 160, //
    180, 200, 220, 240, 260, 290, 320, 350, 380, 420,
  ];

  final double range;
  final double cooldown;
  final int damage;
  final int pierce;
  final int shots;
  final double splash;
  final double slowTime;
  final double freezeTime;
  final int income;

  /// How far balloons are washed back along the path.
  final double push;

  /// Balloons hit by one flash of lightning.
  final int chain;

  /// Bite into stone balloons and blimps: a third at once, the rest crumbles away.
  final int gnaw;

  const GuardStats._({
    required this.range,
    required this.cooldown,
    this.damage = 0,
    this.pierce = 1,
    this.shots = 1,
    this.splash = 0,
    this.slowTime = 0,
    this.freezeTime = 0,
    this.income = 0,
    this.push = 0,
    this.chain = 0,
    this.gnaw = 0,
  });

  static int gemCost(int level) => _gemCosts[level - 1];

  factory GuardStats.of(GuardKind kind, int tier, int level) {
    final fast = 1 + 0.07 * (level - 1);
    final far = 0.04 * (level - 1);
    final strong = level ~/ 5; // steps at 5, 10, 15 and 20
    T up<T>(int from, T before, T after) => tier >= from ? after : before;
    return switch (kind) {
      GuardKind.hedgehog => GuardStats._(
          range: up(1, 2.7, 3.0) + far,
          cooldown: up(1, 0.8, 0.58) / fast,
          damage: 1 + strong,
          pierce: up(2, 1, 3),
          shots: up(3, 1, 3),
        ),
      GuardKind.octopus => GuardStats._(
          range: 2.1 + far,
          cooldown: 1.3 / fast,
          damage: up(2, 1, 2) + strong,
          pierce: up(1, 1, 2),
          shots: up(3, 8, 14),
        ),
      GuardKind.penguin => GuardStats._(
          range: up(1, 2.2, 2.6) + far,
          cooldown: 1.7 / fast,
          damage: up(2, 0, 1) + strong,
          slowTime: 1.3 + 0.08 * (level - 1),
          freezeTime: up(3, 0.0, 0.7),
        ),
      GuardKind.chicken => GuardStats._(
          range: 0.9,
          cooldown: 6,
          income: (up(3, up(2, up(1, 10, 15), 22), 35) * (1 + 0.1 * (level - 1))).round(),
        ),
      GuardKind.squirrel => GuardStats._(
          range: 2.8 + far,
          cooldown: up(1, 1.6, 1.15) / fast,
          damage: 1 + (strong + 1) ~/ 2,
          pierce: up(2, 3, 7),
          shots: up(3, 1, 3),
        ),
      GuardKind.raccoon => GuardStats._(
          range: 3.2 + far,
          cooldown: up(1, 1.7, 1.25) / fast,
          damage: up(3, 1, 3) + strong,
          splash: up(2, 1.15, 1.55),
        ),
      GuardKind.elephant => GuardStats._(
          range: 2.7 + far,
          cooldown: 1.6 / fast,
          damage: up(3, 1, 4) + strong,
          splash: up(1, 0.9, 1.35),
          push: up(2, 1.2, 2.1),
        ),
      GuardKind.rat => GuardStats._(
          range: 3.0 + far,
          cooldown: up(1, 1.45, 1.05) / fast,
          damage: up(2, 2, 4) + strong,
          shots: up(3, 1, 3),
          gnaw: up(2, 16, 32) + 3 * (level - 1),
        ),
      GuardKind.sheep => GuardStats._(
          range: 2.9 + far,
          cooldown: 1.25 / fast,
          damage: up(2, 2, 5) + strong * 2,
          chain: up(3, up(1, 4, 6), 12),
        ),
      GuardKind.owl => GuardStats._(
          range: 6.5 + far,
          cooldown: up(1, 1.6, 1.15) / fast,
          damage: up(3, up(2, 4, 8), 18) + strong * 2,
        ),
    };
  }
}

/// Permanent upgrades for the whole team.
enum TeamUpgrade {
  coins('team_coins', 'Sparschwein', 'Mehr Münzen am Anfang'),
  hearts('team_hearts', 'Große Torte', 'Mehr Herzen'),
  confetti('team_confetti', 'Konfetti', 'Stärker und schneller bereit');

  final String id;
  final String label;
  final String description;
  const TeamUpgrade(this.id, this.label, this.description);

  static const int maxLevel = 5;
  static int gemCost(int level) => const [20, 40, 70, 110, 160][level];
}

/// Everything the player brings into a level.
class Loadout {
  final Map<GuardKind, int> guards; // permanent level of every unlocked hero
  final int coins;
  final int hearts;
  final int confetti;
  const Loadout({this.guards = const {GuardKind.hedgehog: 1}, this.coins = 0, this.hearts = 0, this.confetti = 0});

  int get startCoins => 250 + 30 * coins;
  int get startHearts => 20 + 3 * hearts;
  int get confettiPops => 60 - 6 * confetti;
  int get confettiDamage => 3 + confetti;
}

/// Popping a balloon turns it into the next smaller one.
enum BalloonKind {
  red(1.1, 1),
  blue(1.3, 1),
  green(1.5, 1),
  yellow(2.1, 1),
  pink(2.4, 1),
  stone(1.5, 8),
  blimp(0.7, 60);

  final double speed;
  final int hp;
  const BalloonKind(this.speed, this.hp);

  double get radius => this == blimp ? 0.95 : (this == stone ? 0.46 : 0.34 + index * 0.02);

  /// Hearts lost when it reaches the cake.
  int get bite => switch (this) { blimp => 10, stone => 3, _ => 1 };

  /// Pops needed for the balloon and everything inside it.
  int get strength => switch (this) { stone => 18, blimp => 60 + 72, _ => index + 1 };
}

class WaveGroup {
  final BalloonKind kind;
  final int count;
  final double gap;
  final double start;
  const WaveGroup(this.kind, this.count, this.gap, this.start);
}

enum GangWorld {
  meadow('Wiese'),
  beach('Strand'),
  snow('Schneeland'),
  moon('Mond');

  final String label;
  const GangWorld(this.label);
}

/// Later levels need stronger heroes and therefore pay better.
int _gems(int level) => 20 + 3 * level + 8 * max(0, level - 9);

double _bonus(BalloonDifficulty mode) => const [1.0, 1.6, 2.4][mode.index];

int gemsForWin(int level, int newStars, [BalloonDifficulty mode = BalloonDifficulty.easy]) =>
    ((_gems(level) + 15 * newStars) * _bonus(mode)).round();

int gemsForLoss(int level, int wavesDone, int waves, [BalloonDifficulty mode = BalloonDifficulty.easy]) =>
    max(3, (_gems(level) * _bonus(mode) * 0.5 * wavesDone / waves).round());
