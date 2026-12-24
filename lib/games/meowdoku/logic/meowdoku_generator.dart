import 'dart:math';
import '../models/meowdoku_types.dart';

/// Pure Dart solver & unique-solution generator for Meowdoku (Queens/Star Battle 1-per-region).
class MeowdokuGenerator {
  static const List<List<int>> _dirs4 = [
    [-1, 0],
    [1, 0],
    [0, -1],
    [0, 1],
  ];

  /// Counts valid solutions up to [maxCount] using row-by-row backtracking.
  static int countSolutions(List<List<int>> regions, {int maxCount = 2}) {
    final n = regions.length;
    final usedCol = List<bool>.filled(n, false);
    final usedReg = List<bool>.filled(n, false);
    var count = 0;

    void dfs(int r, int prevCol) {
      if (count >= maxCount) return;
      if (r == n) {
        count++;
        return;
      }
      for (var c = 0; c < n; c++) {
        if (usedCol[c]) continue;
        if (r > 0 && (prevCol - c).abs() <= 1) continue;
        final reg = regions[r][c];
        if (usedReg[reg]) continue;
        usedCol[c] = true;
        usedReg[reg] = true;
        dfs(r + 1, c);
        usedCol[c] = false;
        usedReg[reg] = false;
        if (count >= maxCount) return;
      }
    }

    dfs(0, -10);
    return count;
  }

  /// Generates a random valid non-touching cat placement (one per row and column).
  static List<int>? _pickSolution(int n, Random rng) {
    final usedCol = List<bool>.filled(n, false);
    final sol = List<int>.filled(n, -1);

    bool dfs(int r, int prevCol) {
      if (r == n) return true;
      final cols = List<int>.generate(n, (i) => i)..shuffle(rng);
      for (final c in cols) {
        if (usedCol[c]) continue;
        if (r > 0 && (prevCol - c).abs() <= 1) continue;
        usedCol[c] = true;
        sol[r] = c;
        if (dfs(r + 1, c)) return true;
        usedCol[c] = false;
      }
      return false;
    }

    return dfs(0, -10) ? sol : null;
  }

  /// Grows [n] contiguous color regions around each solution cat cell.
  static List<List<int>> _growRegions(int n, List<int> sol, Random rng, {bool favorSmallStarter = false}) {
    final reg = List.generate(n, (_) => List<int>.filled(n, -1));
    final sizes = List<int>.filled(n, 1);
    for (var r = 0; r < n; r++) {
      reg[r][sol[r]] = r;
    }

    // Target a small starter region on easier puzzles so kids get an instant logical foothold.
    final tinyRegion = favorSmallStarter ? rng.nextInt(n) : -1;
    final tinyCap = 2 + rng.nextInt(2); // 2 or 3 cells

    var unfilled = n * n - n;
    while (unfilled > 0) {
      // Build list of frontier cells grouped by candidate region
      final candidates = <(int r, int c, int regionId, int weight)>[];
      for (var r = 0; r < n; r++) {
        for (var c = 0; c < n; c++) {
          if (reg[r][c] != -1) continue;
          final neighbors = <int>{};
          for (final d in _dirs4) {
            final nr = r + d[0];
            final nc = c + d[1];
            if (nr >= 0 && nr < n && nc >= 0 && nc < n && reg[nr][nc] != -1) {
              neighbors.add(reg[nr][nc]);
            }
          }
          for (final rid in neighbors) {
            var w = 10;
            if (rid == tinyRegion && sizes[rid] >= tinyCap) {
              w = 1; // strongly prefer other regions unless forced
            } else if (sizes[rid] <= 2) {
              w = 12;
            }
            candidates.add((r, c, rid, w));
          }
        }
      }
      if (candidates.isEmpty) break;
      final totalW = candidates.fold<int>(0, (s, e) => s + e.$4);
      var pick = rng.nextInt(totalW);
      var chosen = candidates.last;
      for (final cand in candidates) {
        pick -= cand.$4;
        if (pick < 0) {
          chosen = cand;
          break;
        }
      }
      reg[chosen.$1][chosen.$2] = chosen.$3;
      sizes[chosen.$3]++;
      unfilled--;
    }
    return reg;
  }

  /// Generates a puzzle guaranteed to have EXACTLY 1 unique valid solution.
  static MeowLevel generateUniqueLevel({
    required int number,
    required int size,
    required int seed,
    required String title,
  }) {
    final rng = Random(seed);
    final favorSmall = size <= 5 || number <= 22;

    for (var attempt = 0; attempt < 2500; attempt++) {
      final sol = _pickSolution(size, rng);
      if (sol == null) continue;
      final reg = _growRegions(size, sol, rng, favorSmallStarter: favorSmall);
      if (countSolutions(reg, maxCount: 2) == 1) {
        return MeowLevel(
          number: number,
          size: size,
          title: title,
          regions: reg,
          solution: sol,
        );
      }
    }

    // Fallback with a deterministic alternate seed for absolute safety
    return _fallbackUnique(number: number, size: size, title: title);
  }

  static MeowLevel _fallbackUnique({required int number, required int size, required String title}) {
    // Simple deterministic single-cell-seed fallback for 4x4 if ever needed
    if (size == 4) {
      return MeowLevel(
        number: number,
        size: 4,
        title: title,
        solution: const [1, 3, 0, 2],
        regions: const [
          [0, 0, 1, 1],
          [2, 0, 1, 1],
          [2, 2, 3, 1],
          [2, 3, 3, 3],
        ],
      );
    }
    final rng = Random(number * 7919 + size * 3571);
    while (true) {
      final sol = _pickSolution(size, rng)!;
      final reg = _growRegions(size, sol, rng, favorSmallStarter: true);
      if (countSolutions(reg, maxCount: 2) == 1) {
        return MeowLevel(
          number: number,
          size: size,
          title: title,
          regions: reg,
          solution: sol,
        );
      }
    }
  }
}

class MeowdokuLevels {
  static List<MeowLevel>? _cache;

  /// 30 deterministic unique-solution levels:
  /// 1-8: 4x4, 9-18: 5x5, 19-26: 6x6, 27-30: 7x7
  static List<MeowLevel> get all => _cache ??= List.unmodifiable(_buildAll());

  static List<MeowLevel> _buildAll() {
    final list = <MeowLevel>[];
    for (var i = 1; i <= 30; i++) {
      final int size;
      final String title;
      if (i <= 8) {
        size = 4;
        title = 'Kätzchen-Start $i';
      } else if (i <= 18) {
        size = 5;
        title = 'Schlaue Pfoten $i';
      } else if (i <= 26) {
        size = 6;
        title = 'Katzen-Detektiv $i';
      } else {
        size = 7;
        title = 'Meister-Miauer $i';
      }
      list.add(MeowdokuGenerator.generateUniqueLevel(
        number: i,
        size: size,
        seed: 202600 + i * 137 + size * 991,
        title: title,
      ));
    }
    return list;
  }

  static MeowLevel randomLevel(int size, {Random? rng}) {
    final seed = (rng ?? Random()).nextInt(1 << 30);
    return MeowdokuGenerator.generateUniqueLevel(
      number: 0,
      size: size.clamp(4, 7),
      seed: seed,
      title: 'Zufall ($size×$size)',
    );
  }
}
