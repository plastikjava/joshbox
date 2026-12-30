import 'dart:math';
import '../../../core/app_theme.dart';
import 'gang_types.dart';

typedef _P = (double, double);

class GangLevel {
  final int number;
  final List<Point<double>> path;
  final List<List<WaveGroup>> waves;
  final int blimpHp;
  final BalloonDifficulty mode;
  const GangLevel(this.number, this.path, this.waves, this.blimpHp, this.mode);

  /// The easy level that has about the same balloons.
  double get grade => GangLevels.gradeOf(mode, number);

  /// How much more the harder modes take on top of that.
  double get power => GangLevels.powerOf(mode, number);

  double get tough => GangLevels.toughness(grade);

  double get speed => (1 + 0.2 * tough * GangLevels.roomOf(grade, path)) * (1 + 0.04 * mode.index);
  int get stoneHp => (BalloonKind.stone.hp * (1 + 1.1 * tough) * power).round();

  /// From level 14 to 20 the last rounds of a level get harder and harder.
  double get _squeeze => ((grade - 13) / 7).clamp(0.0, 1.0);

  /// Coins for one popped balloon. Late rounds bring so many balloons that the
  /// whole field would be full of finished heroes otherwise.
  double coinsPerPop(int wave) {
    final late = max(0, wave / (waves.length - 1) - 0.4);
    return (1 - 0.65 * tough) / GangLevels.roomOf(grade, path) / (1 + 0.5 * late * _squeeze);
  }

  /// More balloons would otherwise fill the confetti cannon all the time.
  double get confettiFactor => 1 + 2 * tough;

  int hpOf(BalloonKind kind, int wave) => switch (kind) {
        BalloonKind.stone => (stoneHp * (1 + _squeeze * max(0, wave / (waves.length - 1) - 0.6))).round(),
        BalloonKind.blimp => hasBoss && wave == waves.length - 1 ? blimpHp : (27 * (grade - 6) * power * wave / waves.length).round(),
        _ => kind.hp,
      };

  GangWorld get world => GangWorld.values[(number - 1) ~/ GangLevels.perWorld];
  bool get hasBoss => number % GangLevels.perWorld == 0;
}

/// 24 levels on a field of 16 x 10. The second half uses mirrored paths.
class GangLevels {
  /// 0 up to level 9, then rising quickly to 1 in the last level: by then heroes
  /// have permanent upgrades, so the balloons get more, faster and harder as well.
  static double toughness(num n) => pow(max(0, n - 9) / 15, 0.35).toDouble();

  static double gradeOf(BalloonDifficulty mode, int n) => switch (mode) {
        BalloonDifficulty.easy => n.toDouble(),
        BalloonDifficulty.medium => 12 + n / 2,
        BalloonDifficulty.hard => 16 + n / 3,
      };

  static double powerOf(BalloonDifficulty mode, int n) => switch (mode) {
        BalloonDifficulty.easy => 1,
        BalloonDifficulty.medium => 1.1 + 0.5 * n / 24,
        BalloonDifficulty.hard => 1.6 + 1.2 * n / 24,
      };

  static const int perWorld = 6;
  static const int count = 24;

  static const List<List<_P>> _paths = [
    [(-1, 5), (4, 5), (4, 2), (9, 2), (9, 8), (13.5, 8), (13.5, 4.5)],
    [(-1, 2), (13, 2), (13, 5), (3, 5), (3, 8), (14, 8)],
    [(-1, 5), (11, 5), (11, 2), (6, 2), (6, 8), (14, 8), (14, 4)],
    [(-1, 8), (3.5, 8), (3.5, 2), (7.5, 2), (7.5, 8), (11.5, 8), (11.5, 2), (14.4, 2)],
    [(8, -1), (8, 3), (2.5, 3), (2.5, 8), (13.5, 8), (13.5, 3), (10.8, 3), (10.8, 5.4)],
    [(-1, 1.5), (14, 1.5), (14, 8.5), (2.5, 8.5), (2.5, 4.9), (10, 4.9)],
    [(-1, 2), (3, 2), (6, 8), (9, 2), (12, 8), (14.2, 3.5)],
    [(17, 5), (12, 5), (12, 8.3), (8, 8.3), (8, 1.7), (4, 1.7), (4, 5.5), (1.8, 5.5), (1.8, 8.2)],
    [(3, -1), (3, 8), (6.5, 8), (6.5, 2), (14, 2), (14, 5), (9.5, 5), (9.5, 8.2), (14, 8.2)],
    [(-1, 3.2), (9, 3.2), (9, 7.5), (4.5, 7.5), (4.5, 1.3), (13.5, 1.3), (13.5, 8)],
    [(-1, 8.5), (13.5, 8.5), (13.5, 1.8), (2.5, 1.8), (2.5, 5.3), (10, 5.3)],
    [(8, 11), (8, 7.6), (3, 7.6), (3, 2), (13, 2), (13, 7.6), (10.6, 7.6), (10.6, 4.8), (6, 4.8)],
  ];

  static final Map<BalloonDifficulty, List<GangLevel>> _all = {
    for (final mode in BalloonDifficulty.values) mode: [for (var n = 1; n <= count; n++) _build(mode, n)],
  };

  static List<GangLevel> get all => of(BalloonDifficulty.easy);
  static List<GangLevel> of(BalloonDifficulty mode) => _all[mode]!;

  static GangLevel _build(BalloonDifficulty mode, int n) {
    final world = (n - 1) ~/ perWorld;
    final mirrored = n > _paths.length;
    final path = [for (final (x, y) in _paths[(n - 1) % _paths.length]) Point<double>(mirrored ? 16 - x : x, y)];
    return GangLevel(
      n,
      path,
      _waves(mode, n, path),
      switch (mode) {
        BalloonDifficulty.easy => const [60, 180, 420, 800],
        BalloonDifficulty.medium => const [350, 600, 900, 1300],
        BalloonDifficulty.hard => const [900, 1300, 1800, 2400],
      }[world],
      mode,
    );
  }

  /// On a short path the heroes have less time, so fewer balloons come.
  static double roomOf(num n, List<Point<double>> path) {
    if (n <= 9) return 1;
    var length = 0.0;
    for (var i = 1; i < path.length; i++) {
      length += path[i].distanceTo(path[i - 1]);
    }
    return min(1, pow(length / 36, 3).toDouble());
  }

  static List<List<WaveGroup>> _waves(BalloonDifficulty mode, int n, List<Point<double>> path) {
    final grade = gradeOf(mode, n), power = powerOf(mode, n);
    final room = roomOf(grade, path) * power;
    final total = 10 + n ~/ 4;
    // Later levels end with much stronger waves; the way there is spread over all rounds.
    final peak = 4.6 + grade / 3;
    return [for (var w = 0; w < total; w++) _wave(grade, w, w / (total - 1), peak, room, last: w == total - 1, boss: n % perWorld == 0)];
  }

  static List<WaveGroup> _wave(double n, int w, double progress, double peak, double room,
      {required bool last, required bool boss}) {
    final strength = peak * progress;
    // Total pops of the wave and the strongest balloon in it
    final budget = (7 + 2.4 * n) * (0.65 + 0.5 * strength) * (1 + 0.022 * n * strength) *
        (1 + toughness(n) * (progress + (n > 20 ? 2 : 4) * max(0, progress - 0.55))) *
        room;
    // Stone balloons wait until there was time to build up a team
    final hardest = n > 9 && progress < 0.5 ? BalloonKind.stone.index - 1 : BalloonKind.stone.index;
    final top = (n * 0.15 + strength * 0.5).floor().clamp(0, hardest);
    final strong = BalloonKind.values[top];
    final weak = BalloonKind.values[max(0, top - 1 - w % 2)];

    // More would make a round endless
    final most = n > 20 ? 170 : 110;
    final groups = <WaveGroup>[];
    var start = 0.0;
    void add(BalloonKind kind, double share) {
      final count = (budget * share / kind.strength).round().clamp(1, most);
      final gap = (9 / count).clamp(n > 9 ? (n > 20 ? 0.1 : 0.13) : 0.26, 0.9);
      groups.add(WaveGroup(kind, count, gap, start));
      start += count * gap * 0.75 + 1.2;
    }

    switch (w % 3) {
      case 0:
        add(weak, 0.55);
        add(strong, 0.45);
      case 1:
        add(strong, 0.35);
        add(weak, 0.3);
        add(strong, 0.35);
      default:
        // A round of nothing but stone would be a wall
        final mixed = n > 9;
        add(strong, mixed ? 0.45 : 1);
        if (mixed) add(weak, 0.4);
    }
    // Smaller blimps on the way
    if (!last && n > 14 && progress > 0.6 && w % 3 != 0) {
      groups.add(WaveGroup(BalloonKind.blimp, n > 20 && progress > 0.8 ? 2 : 1, 3, start * 0.4));
    }
    if (last && boss) groups.add(WaveGroup(BalloonKind.blimp, 1, 1, start));
    return groups;
  }
}
