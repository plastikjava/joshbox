import 'gang_types.dart';

/// Balloons that need about the same heroes.
enum BalloonGroup {
  colorful('Bunte Ballons', [BalloonKind.red, BalloonKind.blue, BalloonKind.green]),
  fast('Schnelle Ballons', [BalloonKind.yellow, BalloonKind.pink]),
  stone('Steinballons', [BalloonKind.stone]),
  blimp('Zeppelin', [BalloonKind.blimp]);

  final String label;
  final List<BalloonKind> kinds;
  const BalloonGroup(this.label, this.kinds);
}

enum Match {
  bad('nicht gut'),
  okay('geht so'),
  great('super');

  final String label;
  const Match(this.label);
}

/// How well [kind] does against [group], null for heroes that do not fight.
///
/// Measured in the engine: damage for the same coins against far too many
/// balloons, on average over several upgrades. A test keeps this honest.
/// Two heroes are judged by what they are there for: Pingo slows everything
/// down but blimps, Eulilia always picks the strongest balloon.
Match? matchOf(GuardKind kind, BalloonGroup group) {
  const bad = Match.bad, okay = Match.okay, great = Match.great;
  final row = switch (kind) {
    GuardKind.hedgehog => const [great, great, okay, okay],
    GuardKind.octopus => const [great, great, okay, okay],
    GuardKind.penguin => const [okay, great, okay, bad],
    GuardKind.chicken => null,
    GuardKind.squirrel => const [great, great, bad, bad],
    GuardKind.raccoon => const [great, great, bad, bad],
    GuardKind.elephant => const [great, great, bad, bad],
    GuardKind.owl => const [bad, bad, okay, great],
    GuardKind.rat => const [bad, bad, great, great],
    GuardKind.sheep => const [okay, okay, great, bad],
  };
  return row?[group.index];
}
