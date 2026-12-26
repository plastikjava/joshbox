import 'dart:math';
import '../models/dash_types.dart';

class DashLevels {
  static const int count = 20;
  static const int perWorld = 5;

  static final List<DashLevel> all = List.generate(count, (i) => _level(i + 1), growable: false);

  static DashLevel endless(DashWorld world) => DashLevel(
        number: 0,
        world: world,
        speed: 9,
        gapSeconds: 1.8,
        seconds: double.infinity,
        patterns: DashPattern.values,
      );

  static DashLevel _level(int n) => DashLevel(
        number: n,
        world: DashWorld.values[(n - 1) ~/ perWorld],
        speed: 8.5 + (n - 1) * 0.27,
        gapSeconds: 2.0 - (n - 1) * 0.035,
        seconds: 34 + (n - 1) * 1.2,
        patterns: switch (n) {
          1 => const [DashPattern.dodge],
          2 => const [DashPattern.jumpAll, DashPattern.dodge],
          3 => const [DashPattern.slideAll, DashPattern.jumpAll, DashPattern.dodge],
          4 => const [DashPattern.roof, DashPattern.dodge, DashPattern.jump],
          5 => const [DashPattern.jump, DashPattern.slide, DashPattern.dodge, DashPattern.roof],
          < 9 => const [
              DashPattern.narrow,
              DashPattern.dodge,
              DashPattern.jump,
              DashPattern.slide,
              DashPattern.jumpAll,
              DashPattern.slideAll,
              DashPattern.roof,
            ],
          _ => DashPattern.values,
        },
      );
}

/// Builds a track piece by piece. There is always one safe way through, and
/// the coins show it.
class DashTrackBuilder {
  static const double gravity = 24;
  static const double jumpSpeed = 9.6;
  static const double coinHeight = 0.7;
  static const double _coinStep = 1.8;

  final Random _rng;
  final List<DashObstacle> obstacles = [];
  final List<DashCoin> coins = [];
  final List<DashPowerUp> powerUps = [];

  /// End of the finished part of the track.
  double z = 14;
  int _lane = 1;
  int _pieces = 0;
  DashPattern? _previous;

  DashTrackBuilder(int seed) : _rng = Random(seed);

  static double laneX(int lane) => (lane - 1) * 2.2;

  void addPiece(List<DashPattern> patterns, double speed, double gapSeconds) {
    // New moves come in the listed order first, later in random order.
    DashPattern pattern;
    if (_pieces < patterns.length && patterns.length <= 5) {
      pattern = patterns[_pieces];
    } else {
      do {
        pattern = patterns[_rng.nextInt(patterns.length)];
      } while (patterns.length > 1 && pattern == _previous);
    }
    _previous = pattern;
    _pieces++;

    final from = _lane;
    final start = z + speed * gapSeconds;
    final to = switch (pattern) {
      DashPattern.dodge => from == 1 ? (_rng.nextBool() ? 0 : 2) : 1,
      DashPattern.jumpAll || DashPattern.slideAll => from,
      _ => (from + _rng.nextInt(3) - 1).clamp(0, 2),
    };
    _lane = to;
    final others = [0, 1, 2]..remove(to);

    // The coin trail changes lanes early, so there is time to follow it.
    final turn = z + (start - z) * 0.3;
    _line(from, z + 2, turn - 1.5);
    final powerUp = _pieces % 4 == 3;
    if (powerUp) powerUps.add(DashPowerUp(_randomPower(), to, turn + 2.5));
    _line(to, turn + (powerUp ? 5 : 0.5), start - speed * 0.45);

    switch (pattern) {
      case DashPattern.dodge:
        _wagon(from, start, 7);
        _line(to, start - speed * 0.3, start + 7);
        z = start + 7;
      case DashPattern.narrow:
        for (final lane in others) {
          _wagon(lane, start, 8);
        }
        _line(to, start - speed * 0.3, start + 8);
        z = start + 8;
      case DashPattern.jump:
      case DashPattern.jumpAll:
        _add(DashObstacleKind.hurdle, to, start);
        _sides(others, start, speed, pattern == DashPattern.jumpAll ? DashObstacleKind.hurdle : null);
        _arc(to, start, speed);
        z = start + 6;
      case DashPattern.slide:
      case DashPattern.slideAll:
        _add(DashObstacleKind.gate, to, start);
        _sides(others, start, speed, pattern == DashPattern.slideAll ? DashObstacleKind.gate : null);
        _line(to, start - 2.4, start + 3, height: 0.4);
        z = start + 6;
      case DashPattern.roof:
        const length = 19.0;
        final wagon = DashObstacle(DashObstacleKind.wagon, to, start, length: length, ramp: true);
        obstacles.add(wagon);
        for (final lane in others) {
          _wagon(lane, start + 5, 9);
        }
        for (var cz = start + 1; cz < start + length - 0.5; cz += _coinStep) {
          coins.add(DashCoin(to, wagon.surfaceAt(cz) + coinHeight, cz));
        }
        z = start + length + speed * 0.3;
      case DashPattern.jumpThenSlide:
        final second = start + speed * 1.15;
        _add(DashObstacleKind.hurdle, to, start);
        _add(DashObstacleKind.gate, to, second);
        for (final lane in others) {
          _wagon(lane, start, second - start + 3);
        }
        _arc(to, start, speed);
        _line(to, second - 1.8, second + 3, height: 0.4);
        z = second + 6;
    }
    // Wagons are longer than wide gaps in the list order, so keep everything sorted.
    obstacles.sort((a, b) => a.z.compareTo(b.z));
  }

  void _sides(List<int> lanes, double start, double speed, DashObstacleKind? kind) {
    for (final lane in lanes) {
      if (kind != null) {
        _add(kind, lane, start);
      } else {
        _wagon(lane, start, 6);
      }
    }
  }

  void _add(DashObstacleKind kind, int lane, double at) => obstacles.add(DashObstacle(kind, lane, at));

  void _wagon(int lane, double at, double length) =>
      obstacles.add(DashObstacle(DashObstacleKind.wagon, lane, at, length: length));

  void _line(int lane, double from, double to, {double height = coinHeight}) {
    for (var cz = from; cz <= to; cz += _coinStep) {
      coins.add(DashCoin(lane, height, cz));
    }
  }

  /// Coins along the jump that clears a hurdle at [at].
  void _arc(int lane, double at, double speed) {
    const air = 2 * jumpSpeed / gravity;
    for (var i = 0; i < 5; i++) {
      final t = air * (0.12 + 0.19 * i);
      coins.add(DashCoin(
        lane,
        jumpSpeed * t - gravity * t * t / 2 + coinHeight,
        at + speed * (t - air / 2),
      ));
    }
  }

  DashPowerKind _randomPower() => switch (_rng.nextInt(10)) {
        < 3 => DashPowerKind.magnet,
        < 6 => DashPowerKind.shield,
        < 8 => DashPowerKind.turbo,
        _ => DashPowerKind.heart,
      };
}
