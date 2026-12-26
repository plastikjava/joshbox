enum DashWorld {
  jungle('Dschungel'),
  volcano('Vulkan-Insel'),
  winter('Winterwald'),
  space('Sternenbahn');

  final String label;
  const DashWorld(this.label);
}

/// hurdle = jump over it, gate = duck under it, wagon = run around it (or up its ramp).
enum DashObstacleKind { hurdle, gate, wagon }

enum DashPowerKind { magnet, shield, turbo, heart }

/// Building blocks of a track, roughly ordered by difficulty.
enum DashPattern { dodge, narrow, jump, jumpAll, slide, slideAll, roof, jumpThenSlide }

/// All positions are in metres: z along the track, y upwards, lanes 0..2 from left to right.
class DashObstacle {
  static const double wagonHeight = 1.6;
  static const double rampLength = 3.2;

  final DashObstacleKind kind;
  final int lane;
  final double z;
  final double length;
  final bool ramp;

  /// Smashed or already bumped into, so it is not solid (and not drawn) any more.
  bool gone = false;

  DashObstacle(this.kind, this.lane, this.z, {this.length = 0, this.ramp = false});

  double get end => z + length;

  /// Height of the surface at [atZ], 0 where this obstacle does not carry the runner.
  double surfaceAt(double atZ) {
    if (gone || kind != DashObstacleKind.wagon || atZ < z || atZ > end) return 0;
    if (ramp && atZ < z + rampLength) return wagonHeight * (atZ - z) / rampLength;
    return wagonHeight;
  }
}

class DashCoin {
  final int lane;

  // The magnet moves coins around, so the position is not fixed.
  double x;
  double y;
  double z;
  bool taken = false;
  DashCoin(this.lane, this.y, this.z) : x = (lane - 1) * 2.2;
}

class DashPowerUp {
  final DashPowerKind kind;
  final int lane;
  final double z;
  bool taken = false;
  DashPowerUp(this.kind, this.lane, this.z);
}

class DashLevel {
  final int number; // 1..20, or 0 for the endless run
  final DashWorld world;
  final double speed; // metres per second
  final double gapSeconds; // time between two obstacles
  final double seconds; // rough duration
  final List<DashPattern> patterns;

  const DashLevel({
    required this.number,
    required this.world,
    required this.speed,
    required this.gapSeconds,
    required this.seconds,
    required this.patterns,
  });

  bool get isEndless => number == 0;
}

enum DashHint { left, right, jump, slide }

enum DashEventType { coin, jump, slide, move, bump, hit, smash, shieldBreak, powerUp, land, won, lost }

class DashEvent {
  final DashEventType type;
  final double x;
  final double y;
  final double z;
  const DashEvent(this.type, this.x, this.y, this.z);
}
