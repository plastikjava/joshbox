import 'gang_types.dart';

/// One thing that can get better, shown as a picture instead of words.
enum Perk {
  faster('schneller'),
  farther('weiter'),
  stronger('stärker'),
  pierce('fliegt durch mehr Ballons'),
  shots('mehr Schüsse'),
  splash('größerer Klecks'),
  slow('länger langsam'),
  freeze('friert ein'),
  coins('mehr Münzen'),
  push('schiebt weiter zurück'),
  chain('springt auf mehr Ballons'),
  gnaw('nagt Steinballons an'),
  hearts('mehr Herzen');

  final String label;
  const Perk(this.label);

  double of(GuardStats s) => switch (this) {
        faster => 1 / s.cooldown,
        farther => s.range,
        stronger => s.damage.toDouble(),
        pierce => s.pierce.toDouble(),
        shots => s.shots.toDouble(),
        splash => s.splash,
        slow => s.slowTime,
        freeze => s.freezeTime,
        coins => s.income.toDouble(),
        push => s.push,
        chain => s.chain.toDouble(),
        gnaw => s.gnaw.toDouble(),
        hearts => 0,
      };

  /// What the hero is best at.
  static Perk signature(GuardKind kind) => switch (kind) {
        GuardKind.hedgehog => faster,
        GuardKind.octopus => shots,
        GuardKind.penguin => slow,
        GuardKind.chicken => coins,
        GuardKind.squirrel => pierce,
        GuardKind.raccoon => splash,
        GuardKind.elephant => push,
        GuardKind.owl => farther,
        GuardKind.rat => gnaw,
        GuardKind.sheep => chain,
      };
}

/// A [perk] as a bar: filled up to [now], and up to [next] after the upgrade.
class PerkStep {
  final Perk perk;
  final double now;
  final double next;
  const PerkStep(this.perk, this.now, this.next);

  bool get grows => next > now + 0.001;

  /// What the next upgrade during a level improves.
  static List<PerkStep> ofTier(GuardKind kind, int tier, int level) {
    if (tier >= GuardKind.maxTier) return const [];
    return _steps(
      GuardStats.of(kind, 0, level),
      GuardStats.of(kind, tier, level),
      GuardStats.of(kind, tier + 1, level),
      GuardStats.of(kind, GuardKind.maxTier, level),
    ).where((s) => s.grows).toList();
  }

  /// Everything that permanent levels improve, also what stays the same next time.
  static List<PerkStep> ofLevel(GuardKind kind, int level) => _steps(
        GuardStats.of(kind, 0, 1),
        GuardStats.of(kind, 0, level),
        GuardStats.of(kind, 0, level < GuardStats.maxLevel ? level + 1 : level),
        GuardStats.of(kind, 0, GuardStats.maxLevel),
      );

  static List<PerkStep> _steps(GuardStats first, GuardStats now, GuardStats next, GuardStats last) => [
        for (final p in Perk.values)
          if (p.of(last) > p.of(first) + 0.001)
            PerkStep(p, _share(p, now, first, last), _share(p, next, first, last)),
      ];

  // The bar never starts empty, because every hero can do something from the start.
  static double _share(Perk p, GuardStats s, GuardStats first, GuardStats last) =>
      0.2 + 0.8 * (p.of(s) - p.of(first)) / (p.of(last) - p.of(first));
}
