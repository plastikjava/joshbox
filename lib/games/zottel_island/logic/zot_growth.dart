import 'dart:math';
import '../models/zot_species.dart';

/// How strong a figure is. Nothing here ever gets smaller with a higher
/// level, a star or by growing up.
abstract final class ZotGrowth {
  static const int maxLevel = 70, maxStars = 5;

  /// Level for the next step of growing up, by the step it has now.
  static const List<int> evolveLevels = [10, 24, 42];

  static int berryXp(int level) => 9 + level ~/ 3;
  static const double apple = 0.6; // share of the health
  static const int maxApples = 9, bagApples = 15; // with the bag from the treasures

  static double _boost(int stars, ZotKind k) => (1 + 0.05 * stars) * const [1.0, 1.18, 1.36, 1.55][k.stage];

  static int hp(ZotKind k, int level, [int stars = 0]) => ((22 + 4.2 * level) * _boost(stars, k)).round();
  static double attack(ZotKind k, int level, [int stars = 0]) => (6.2 + 1.15 * level) * _boost(stars, k);

  /// Experience from this level to the next.
  static int xpFor(int level) => 10 + 6 * level + (level > 10 ? (level - 10) * (min(level, 26) - 10) ~/ 2 : 0) + max(0, level - 36) * 16;

  /// Who is far behind learns faster. So new small friends soon can join in.
  static double catchUp(int level, int wildLevel) => 1 + ((wildLevel - level - 2) * 0.12).clamp(0, 1.2);

  static int xpForWin(int wildLevel) => 9 + 4 * wildLevel;
}
