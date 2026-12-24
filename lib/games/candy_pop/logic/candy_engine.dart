import 'dart:math';
import '../models/candy_types.dart';

class _Run {
  final bool horizontal;
  final GemColor color;
  final List<GridPos> cells;
  _Run(this.horizontal, this.color, this.cells);
}

/// Pure Dart match-3 engine (zero Flutter dependencies).
class CandyEngine {
  final CandyLevel level;
  final Random _rng;

  late List<List<CandyTile?>> board;
  late List<List<int>> ice;

  int _nextId = 1;
  int score = 0;
  int movesLeft = 0;
  int iceRemaining = 0;
  int treasuresCollected = 0;
  int treasuresOnBoard = 0;
  int treasuresPendingSpawn = 0;
  final Map<GemColor, int> collectedColors = {};

  static const int powerChargeMax = 18;
  int powerCharge = 0;
  final Map<CandyBoosterType, int> boosters = {};

  CandyEngine(this.level, {Random? rng}) : _rng = rng ?? Random() {
    reset();
  }

  void reset() {
    _nextId = 1;
    score = 0;
    movesLeft = level.maxMoves;
    treasuresCollected = 0;
    treasuresOnBoard = 0;
    treasuresPendingSpawn = level.initialTreasures;
    collectedColors.clear();
    for (final c in GemColor.values) {
      collectedColors[c] = 0;
    }

    powerCharge = 0;
    boosters
      ..clear()
      ..addAll(level.isEndless
          ? {
              CandyBoosterType.bomb: 3,
              CandyBoosterType.rocket: 2,
              CandyBoosterType.colorZap: 2,
              CandyBoosterType.hammer: 3,
            }
          : {
              CandyBoosterType.bomb: 2,
              CandyBoosterType.rocket: 2,
              CandyBoosterType.colorZap: 1,
              CandyBoosterType.hammer: 2,
            });

    ice = List.generate(
      level.rows,
      (r) => List.generate(
        level.cols,
        (c) => level.initialIce['$r,$c'] ?? 0,
      ),
    );
    _recountIce();

    board = List.generate(
      level.rows,
      (r) => List<CandyTile?>.filled(level.cols, null),
    );

    // Fill guaranteeing no initial matches
    for (var r = 0; r < level.rows; r++) {
      for (var c = 0; c < level.cols; c++) {
        board[r][c] = _spawnNonMatching(r, c);
      }
    }

    // Place initial treasures (up to 2 at once in top rows)
    final initialPlace = min(2, treasuresPendingSpawn);
    final usedCols = <int>{};
    for (var i = 0; i < initialPlace; i++) {
      int col;
      do {
        col = _rng.nextInt(level.cols);
      } while (usedCols.contains(col) && usedCols.length < level.cols);
      usedCols.add(col);
      final row = i % 2;
      board[row][col] = CandyTile(
        id: _nextId++,
        color: _randomColor(),
        isTreasure: true,
        row: row,
        col: col,
      );
      treasuresPendingSpawn--;
      treasuresOnBoard++;
    }

    // Give Josh a fun starting Bomb right on the board (level 2+ or Endless)
    if (level.number >= 2 || level.isEndless) {
      final candidates = <GridPos>[];
      for (var r = 1; r < level.rows - 1; r++) {
        for (var c = 1; c < level.cols - 1; c++) {
          final t = board[r][c];
          if (t != null && !t.isTreasure && t.special == SpecialType.none) {
            candidates.add(GridPos(r, c));
          }
        }
      }
      if (candidates.isNotEmpty) {
        final p = candidates[_rng.nextInt(candidates.length)];
        board[p.r][p.c]!.special = SpecialType.bomb;
      }
    }

    if (!hasValidMoves()) {
      shuffleBoard();
    }
  }

  GemColor _randomColor() => GemColor.values[_rng.nextInt(level.numColors)];

  CandyTile _spawnNonMatching(int r, int c) {
    final forbidden = <GemColor>{};
    if (c >= 2 &&
        board[r][c - 1] != null &&
        board[r][c - 2] != null &&
        !board[r][c - 1]!.isTreasure &&
        !board[r][c - 2]!.isTreasure &&
        board[r][c - 1]!.color == board[r][c - 2]!.color) {
      forbidden.add(board[r][c - 1]!.color);
    }
    if (r >= 2 &&
        board[r - 1][c] != null &&
        board[r - 2][c] != null &&
        !board[r - 1][c]!.isTreasure &&
        !board[r - 2][c]!.isTreasure &&
        board[r - 1][c]!.color == board[r - 2][c]!.color) {
      forbidden.add(board[r - 1][c]!.color);
    }
    final allowed = GemColor.values
        .take(level.numColors)
        .where((g) => !forbidden.contains(g))
        .toList();
    final color = allowed.isEmpty ? _randomColor() : allowed[_rng.nextInt(allowed.length)];
    return CandyTile(id: _nextId++, color: color, row: r, col: c);
  }

  void _recountIce() {
    var count = 0;
    for (var r = 0; r < level.rows; r++) {
      for (var c = 0; c < level.cols; c++) {
        count += ice[r][c];
      }
    }
    iceRemaining = count;
  }

  bool inBounds(int r, int c) => r >= 0 && r < level.rows && c >= 0 && c < level.cols;

  bool areAdjacent(GridPos a, GridPos b) => (a.r - b.r).abs() + (a.c - b.c).abs() == 1;

  int currentStars() {
    var s = 0;
    for (final t in level.starThresholds) {
      if (score >= t) s++;
    }
    return s;
  }

  int goalProgress(CandyGoal g) {
    switch (g.type) {
      case GoalType.score:
        return min(score, g.target);
      case GoalType.clearIce:
        final total = level.initialIce.values.fold(0, (a, b) => a + b);
        return (total - iceRemaining).clamp(0, g.target);
      case GoalType.dropTreasure:
        return min(treasuresCollected, g.target);
      case GoalType.collectColor:
        return min(collectedColors[g.color] ?? 0, g.target);
    }
  }

  bool isGoalMet(CandyGoal g) => goalProgress(g) >= g.target;

  bool get isWon => !level.isEndless && level.goals.every(isGoalMet);

  bool get isOutOfMoves => !level.isEndless && movesLeft <= 0 && !isWon;

  /// Attempts swapping [a] and [b]. Mutates engine state if valid.
  SwapResult trySwap(GridPos a, GridPos b) {
    if (!inBounds(a.r, a.c) || !inBounds(b.r, b.c) || !areAdjacent(a, b)) {
      return const SwapResult(valid: false);
    }
    final tA = board[a.r][a.c];
    final tB = board[b.r][b.c];
    if (tA == null || tB == null) {
      return const SwapResult(valid: false);
    }

    // Perform swap
    _rawSwap(a, b);

    final specialCombo = _isSpecialSwap(tA, tB);
    final initialRuns = _findRuns();
    final initialSquares = _findSquares();

    if (!specialCombo && initialRuns.isEmpty && initialSquares.isEmpty) {
      // Revert invalid swap
      _rawSwap(a, b);
      return const SwapResult(valid: false);
    }

    if (!level.isEndless) movesLeft = max(0, movesLeft - 1);

    final steps = <CascadeStep>[];
    var combo = 1;

    if (specialCombo) {
      final step = _executeSpecialSwap(a, b, combo);
      steps.add(step);
      combo++;
    } else {
      final step = _executeMatchStep(
        initialRuns,
        initialSquares,
        combo,
        preferredPositions: [b, a],
      );
      steps.add(step);
      combo++;
    }

    return _finishWithCascades(steps, combo);
  }

  /// Uses an active booster on [target] WITHOUT spending a move.
  SwapResult useBooster(CandyBoosterType booster, GridPos target) {
    if ((boosters[booster] ?? 0) <= 0 || !inBounds(target.r, target.c)) {
      return const SwapResult(valid: false);
    }
    final targetTile = board[target.r][target.c];
    if (targetTile == null) return const SwapResult(valid: false);
    if (targetTile.isTreasure && booster != CandyBoosterType.hammer) {
      return const SwapResult(valid: false);
    }
    if (targetTile.isTreasure && booster == CandyBoosterType.hammer && ice[target.r][target.c] <= 0) {
      return const SwapResult(valid: false);
    }

    boosters[booster] = (boosters[booster] ?? 1) - 1;

    final toClear = <GridPos>{};
    final beams = <BeamEffect>[];
    final bombBursts = <GridPos>[];
    final rainbowTargets = <GridPos>[];
    GridPos? rainbowOrigin;
    final visited = <GridPos>{};

    switch (booster) {
      case CandyBoosterType.bomb:
        bombBursts.add(target);
        for (var dr = -1; dr <= 1; dr++) {
          for (var dc = -1; dc <= 1; dc++) {
            final nr = target.r + dr;
            final nc = target.c + dc;
            if (inBounds(nr, nc)) toClear.add(GridPos(nr, nc));
          }
        }
        break;
      case CandyBoosterType.rocket:
        beams.add(BeamEffect(horizontal: true, index: target.r, color: targetTile.color));
        beams.add(BeamEffect(horizontal: false, index: target.c, color: targetTile.color));
        for (var c = 0; c < level.cols; c++) {
          toClear.add(GridPos(target.r, c));
        }
        for (var r = 0; r < level.rows; r++) {
          toClear.add(GridPos(r, target.c));
        }
        break;
      case CandyBoosterType.colorZap:
        rainbowOrigin = target;
        final col = targetTile.color;
        for (var r = 0; r < level.rows; r++) {
          for (var c = 0; c < level.cols; c++) {
            final t = board[r][c];
            if (t != null && !t.isTreasure && t.color == col) {
              final p = GridPos(r, c);
              toClear.add(p);
              rainbowTargets.add(p);
            }
          }
        }
        break;
      case CandyBoosterType.hammer:
        if (targetTile.isTreasure) {
          // Break 1 ice layer underneath without removing the golden crown
          if (ice[target.r][target.c] > 0) {
            ice[target.r][target.c]--;
            _recountIce();
          }
          score += 90;
          return SwapResult(
            valid: true,
            steps: [
              CascadeStep(
                comboIndex: 1,
                clearedCells: const [],
                clearedColors: const {},
                createdSpecials: const [],
                beams: const [],
                bombBursts: const [],
                rainbowTargets: const [],
                collectedTreasures: const [],
                drops: const [],
                iceCleared: 1,
                points: 90,
              ),
            ],
          );
        }
        toClear.add(target);
        break;
    }

    _expandSpecialChain(toClear, visited, beams, bombBursts, rainbowTargets);
    final firstStep = _applyClearAndDrop(
      toClear: toClear,
      createdSpecials: const [],
      beams: beams,
      bombBursts: bombBursts,
      rainbowTargets: rainbowTargets,
      rainbowOrigin: rainbowOrigin,
      combo: 1,
      bonusPoints: 180,
    );

    return _finishWithCascades([firstStep], 2);
  }

  SwapResult _finishWithCascades(List<CascadeStep> steps, int combo) {
    // Resolve cascading matches & treasure drops
    while (true) {
      final runs = _findRuns();
      final squares = _findSquares();
      if (runs.isEmpty && squares.isEmpty) {
        final extraTreasures = _collectBottomTreasures();
        if (extraTreasures.isNotEmpty) {
          final drops = _applyGravityAndRefill();
          steps.add(CascadeStep(
            comboIndex: combo,
            clearedCells: const [],
            clearedColors: const {},
            createdSpecials: const [],
            beams: const [],
            bombBursts: const [],
            rainbowTargets: const [],
            collectedTreasures: extraTreasures,
            drops: drops,
            iceCleared: 0,
            points: extraTreasures.length * 250,
          ));
          score += extraTreasures.length * 250;
          combo++;
          continue;
        }
        break;
      }
      final step = _executeMatchStep(runs, squares, combo);
      steps.add(step);
      combo++;
      if (combo > 25) break; // safety guard
    }

    // Charge free bonus power-up meter from cleared tiles
    final totalCleared = steps.fold<int>(0, (sum, s) => sum + s.clearedCells.length);
    CandyBoosterType? rewarded;
    if (totalCleared > 0) {
      powerCharge += totalCleared;
      while (powerCharge >= powerChargeMax) {
        powerCharge -= powerChargeMax;
        final b = _pickWeightedFreeBooster();
        boosters[b] = (boosters[b] ?? 0) + 1;
        rewarded = b;
      }
    }

    var shuffled = false;
    if (!isWon && !hasValidMoves()) {
      shuffleBoard();
      shuffled = true;
    }

    return SwapResult(
      valid: true,
      steps: steps,
      shuffledAfter: shuffled,
      rewardedBooster: rewarded,
    );
  }

  CandyBoosterType _pickWeightedFreeBooster() {
    final roll = _rng.nextInt(100);
    if (roll < 45) return CandyBoosterType.bomb;
    if (roll < 70) return CandyBoosterType.rocket;
    if (roll < 85) return CandyBoosterType.colorZap;
    return CandyBoosterType.hammer;
  }

  void _rawSwap(GridPos a, GridPos b) {
    final temp = board[a.r][a.c];
    board[a.r][a.c] = board[b.r][b.c];
    board[b.r][b.c] = temp;
    if (board[a.r][a.c] != null) {
      board[a.r][a.c]!.row = a.r;
      board[a.r][a.c]!.col = a.c;
    }
    if (board[b.r][b.c] != null) {
      board[b.r][b.c]!.row = b.r;
      board[b.r][b.c]!.col = b.c;
    }
  }

  bool _isSpecialSwap(CandyTile a, CandyTile b) {
    if (a.isTreasure || b.isTreasure) return false;
    if (a.special == SpecialType.rainbow || b.special == SpecialType.rainbow) return true;
    return a.special != SpecialType.none && b.special != SpecialType.none;
  }

  CascadeStep _executeSpecialSwap(GridPos a, GridPos b, int combo) {
    // After _rawSwap, original tA is now at b, original tB is at a
    final t1 = board[a.r][a.c]!;
    final t2 = board[b.r][b.c]!;
    final toClear = <GridPos>{a, b};
    final beams = <BeamEffect>[];
    final bombBursts = <GridPos>[];
    final rainbowTargets = <GridPos>[];
    GridPos? rainbowOrigin;

    final s1 = t1.special;
    final s2 = t2.special;

    bool isStriped(SpecialType s) => s == SpecialType.stripedH || s == SpecialType.stripedV;

    if (s1 == SpecialType.rainbow && s2 == SpecialType.rainbow) {
      // Clear entire board!
      rainbowOrigin = a;
      for (var r = 0; r < level.rows; r++) {
        for (var c = 0; c < level.cols; c++) {
          final tile = board[r][c];
          if (tile != null && !tile.isTreasure) {
            toClear.add(GridPos(r, c));
            rainbowTargets.add(GridPos(r, c));
          }
        }
      }
      bombBursts.add(a);
      bombBursts.add(b);
    } else if (s1 == SpecialType.rainbow || s2 == SpecialType.rainbow) {
      final rPos = s1 == SpecialType.rainbow ? a : b;
      final other = s1 == SpecialType.rainbow ? t2 : t1;
      rainbowOrigin = rPos;
      final targetColor = other.color;
      final transformTo = other.special;

      for (var r = 0; r < level.rows; r++) {
        for (var c = 0; c < level.cols; c++) {
          final tile = board[r][c];
          if (tile != null && !tile.isTreasure && tile.color == targetColor) {
            final p = GridPos(r, c);
            rainbowTargets.add(p);
            if (isStriped(transformTo)) {
              tile.special = _rng.nextBool() ? SpecialType.stripedH : SpecialType.stripedV;
            } else if (transformTo == SpecialType.bomb) {
              tile.special = SpecialType.bomb;
            }
            toClear.add(p);
          }
        }
      }
    } else if (isStriped(s1) && isStriped(s2)) {
      // Cross blast: full row + full column at b
      beams.add(BeamEffect(horizontal: true, index: b.r, color: t1.color));
      beams.add(BeamEffect(horizontal: false, index: b.c, color: t2.color));
      for (var c = 0; c < level.cols; c++) {
        toClear.add(GridPos(b.r, c));
      }
      for (var r = 0; r < level.rows; r++) {
        toClear.add(GridPos(r, b.c));
      }
    } else if ((isStriped(s1) && s2 == SpecialType.bomb) ||
        (s1 == SpecialType.bomb && isStriped(s2))) {
      // Mega 3-row x 3-col cross blast centered at b
      for (var d = -1; d <= 1; d++) {
        if (b.r + d >= 0 && b.r + d < level.rows) {
          beams.add(BeamEffect(horizontal: true, index: b.r + d, color: t1.color));
          for (var c = 0; c < level.cols; c++) {
            toClear.add(GridPos(b.r + d, c));
          }
        }
        if (b.c + d >= 0 && b.c + d < level.cols) {
          beams.add(BeamEffect(horizontal: false, index: b.c + d, color: t2.color));
          for (var r = 0; r < level.rows; r++) {
            toClear.add(GridPos(r, b.c + d));
          }
        }
      }
      bombBursts.add(b);
    } else if (s1 == SpecialType.bomb && s2 == SpecialType.bomb) {
      // Massive 5x5 blast centered at b
      bombBursts.add(b);
      for (var dr = -2; dr <= 2; dr++) {
        for (var dc = -2; dc <= 2; dc++) {
          if (inBounds(b.r + dr, b.c + dc)) {
            toClear.add(GridPos(b.r + dr, b.c + dc));
          }
        }
      }
    }

    // Prevent re-triggering the two source specials in duplicate way; chain-trigger any OTHER specials hit
    final visited = <GridPos>{a, b};
    _expandSpecialChain(toClear, visited, beams, bombBursts, rainbowTargets);

    return _applyClearAndDrop(
      toClear: toClear,
      createdSpecials: const [],
      beams: beams,
      bombBursts: bombBursts,
      rainbowTargets: rainbowTargets,
      rainbowOrigin: rainbowOrigin,
      combo: combo,
      bonusPoints: 320,
    );
  }

  CascadeStep _executeMatchStep(
    List<_Run> runs,
    List<List<GridPos>> squares,
    int combo, {
    List<GridPos> preferredPositions = const [],
  }) {
    final toClear = <GridPos>{};
    final createdSpecials = <CreatedSpecial>[];
    final createdAt = <GridPos>{};

    // Group intersecting runs of the same color to detect L/T bomb shapes
    final groups = <List<_Run>>[];
    final used = List<bool>.filled(runs.length, false);
    for (var i = 0; i < runs.length; i++) {
      if (used[i]) continue;
      final group = <_Run>[runs[i]];
      used[i] = true;
      var changed = true;
      while (changed) {
        changed = false;
        for (var j = 0; j < runs.length; j++) {
          if (used[j] || runs[j].color != runs[i].color) continue;
          final intersects = group.any((g) => g.cells.any((p) => runs[j].cells.contains(p)));
          if (intersects) {
            group.add(runs[j]);
            used[j] = true;
            changed = true;
          }
        }
      }
      groups.add(group);
    }

    for (final group in groups) {
      final allCells = <GridPos>{};
      var maxLine = 0;
      var hasH = false;
      var hasV = false;
      for (final run in group) {
        allCells.addAll(run.cells);
        if (run.cells.length > maxLine) maxLine = run.cells.length;
        if (run.horizontal) hasH = true;
        if (!run.horizontal) hasV = true;
      }
      toClear.addAll(allCells);

      SpecialType create = SpecialType.none;
      if (maxLine >= 5) {
        create = SpecialType.rainbow;
      } else if (hasH && hasV && allCells.length >= 5) {
        create = SpecialType.bomb;
      } else if (maxLine == 4) {
        // Horizontal match makes vertical stripe or vice versa? Both are classic; let's match orientation cleanly.
        create = hasH ? SpecialType.stripedH : SpecialType.stripedV;
      }

      if (create != SpecialType.none) {
        GridPos spawnPos = allCells.first;
        for (final pref in preferredPositions) {
          if (allCells.contains(pref)) {
            spawnPos = pref;
            break;
          }
        }
        // Prefer intersection cell for L/T bombs
        if (create == SpecialType.bomb) {
          for (final p in allCells) {
            final count = group.where((r) => r.cells.contains(p)).length;
            if (count >= 2) {
              spawnPos = p;
              break;
            }
          }
        }
        if (!createdAt.contains(spawnPos)) {
          createdAt.add(spawnPos);
          createdSpecials.add(CreatedSpecial(spawnPos, group.first.color, create));
        }
      }
    }

    // 2x2 square matches create a Bomb!
    for (final sq in squares) {
      final sqColor = board[sq.first.r][sq.first.c]?.color ?? GemColor.red;
      toClear.addAll(sq);
      final alreadyHasSpecial = sq.any((p) => createdAt.contains(p));
      if (!alreadyHasSpecial) {
        var spawnPos = sq.first;
        for (final pref in preferredPositions) {
          if (sq.contains(pref)) {
            spawnPos = pref;
            break;
          }
        }
        createdAt.add(spawnPos);
        createdSpecials.add(CreatedSpecial(spawnPos, sqColor, SpecialType.bomb));
      }
    }

    final beams = <BeamEffect>[];
    final bombBursts = <GridPos>[];
    final rainbowTargets = <GridPos>[];
    final visited = <GridPos>{};

    _expandSpecialChain(toClear, visited, beams, bombBursts, rainbowTargets);

    return _applyClearAndDrop(
      toClear: toClear,
      createdSpecials: createdSpecials,
      beams: beams,
      bombBursts: bombBursts,
      rainbowTargets: rainbowTargets,
      rainbowOrigin: null,
      combo: combo,
    );
  }

  void _expandSpecialChain(
    Set<GridPos> toClear,
    Set<GridPos> visited,
    List<BeamEffect> beams,
    List<GridPos> bombBursts,
    List<GridPos> rainbowTargets,
  ) {
    var queue = toClear.toList();
    while (queue.isNotEmpty) {
      final pos = queue.removeLast();
      if (visited.contains(pos)) continue;
      visited.add(pos);

      final tile = board[pos.r][pos.c];
      if (tile == null || tile.isTreasure || tile.special == SpecialType.none) continue;

      switch (tile.special) {
        case SpecialType.stripedH:
          beams.add(BeamEffect(horizontal: true, index: pos.r, color: tile.color));
          for (var c = 0; c < level.cols; c++) {
            final np = GridPos(pos.r, c);
            if (toClear.add(np)) queue.add(np);
          }
          break;
        case SpecialType.stripedV:
          beams.add(BeamEffect(horizontal: false, index: pos.c, color: tile.color));
          for (var r = 0; r < level.rows; r++) {
            final np = GridPos(r, pos.c);
            if (toClear.add(np)) queue.add(np);
          }
          break;
        case SpecialType.bomb:
          bombBursts.add(pos);
          for (var dr = -1; dr <= 1; dr++) {
            for (var dc = -1; dc <= 1; dc++) {
              final nr = pos.r + dr;
              final nc = pos.c + dc;
              if (inBounds(nr, nc)) {
                final np = GridPos(nr, nc);
                if (toClear.add(np)) queue.add(np);
              }
            }
          }
          break;
        case SpecialType.rainbow:
          // Triggered by a blast: clear a random color on board
          final targetColor = _randomColor();
          for (var r = 0; r < level.rows; r++) {
            for (var c = 0; c < level.cols; c++) {
              final t = board[r][c];
              if (t != null && !t.isTreasure && t.color == targetColor) {
                final np = GridPos(r, c);
                rainbowTargets.add(np);
                if (toClear.add(np)) queue.add(np);
              }
            }
          }
          break;
        case SpecialType.none:
          break;
      }
    }
  }

  CascadeStep _applyClearAndDrop({
    required Set<GridPos> toClear,
    required List<CreatedSpecial> createdSpecials,
    required List<BeamEffect> beams,
    required List<GridPos> bombBursts,
    required List<GridPos> rainbowTargets,
    required GridPos? rainbowOrigin,
    required int combo,
    int bonusPoints = 0,
  }) {
    final createdMap = {for (final cs in createdSpecials) cs.pos: cs};
    final clearedList = <GridPos>[];
    final clearedColors = <GridPos, GemColor>{};
    var iceCleared = 0;

    for (final p in toClear) {
      final tile = board[p.r][p.c];
      if (tile == null || tile.isTreasure) continue;

      if (ice[p.r][p.c] > 0) {
        ice[p.r][p.c]--;
        iceCleared++;
      }

      if (createdMap.containsKey(p)) {
        final cs = createdMap[p]!;
        board[p.r][p.c] = CandyTile(
          id: _nextId++,
          color: cs.color,
          special: cs.special,
          row: p.r,
          col: p.c,
        );
      } else {
        clearedList.add(p);
        clearedColors[p] = tile.color;
        collectedColors[tile.color] = (collectedColors[tile.color] ?? 0) + 1;
        board[p.r][p.c] = null;
      }
    }

    _recountIce();

    final collectedTreasures = _collectBottomTreasures();
    final drops = _applyGravityAndRefill();

    final basePoints = clearedList.length * 50 + iceCleared * 90 + collectedTreasures.length * 250 + bonusPoints;
    final pts = (basePoints * (1.0 + (combo - 1) * 0.4)).round();
    score += pts;

    return CascadeStep(
      comboIndex: combo,
      clearedCells: clearedList,
      clearedColors: clearedColors,
      createdSpecials: createdSpecials,
      beams: beams,
      bombBursts: bombBursts,
      rainbowTargets: rainbowTargets,
      rainbowOrigin: rainbowOrigin,
      collectedTreasures: collectedTreasures,
      drops: drops,
      iceCleared: iceCleared,
      points: pts,
    );
  }

  List<GridPos> _collectBottomTreasures() {
    final found = <GridPos>[];
    final r = level.rows - 1;
    for (var c = 0; c < level.cols; c++) {
      final t = board[r][c];
      if (t != null && t.isTreasure) {
        found.add(GridPos(r, c));
        board[r][c] = null;
        treasuresOnBoard = max(0, treasuresOnBoard - 1);
        treasuresCollected++;
      }
    }
    return found;
  }

  List<TileMove> _applyGravityAndRefill() {
    final drops = <TileMove>[];
    for (var c = 0; c < level.cols; c++) {
      var writeR = level.rows - 1;
      for (var r = level.rows - 1; r >= 0; r--) {
        final t = board[r][c];
        if (t != null) {
          if (r != writeR) {
            board[writeR][c] = t;
            board[r][c] = null;
            t.row = writeR;
            t.col = c;
            drops.add(TileMove(tileId: t.id, fromR: r, fromC: c, toR: writeR, toC: c));
          }
          writeR--;
        }
      }
      var spawnOffset = 1;
      for (var r = writeR; r >= 0; r--) {
        final spawnTreasure = treasuresPendingSpawn > 0 && treasuresOnBoard < 2 && _rng.nextDouble() < 0.35;
        final tile = CandyTile(
          id: _nextId++,
          color: _randomColor(),
          isTreasure: spawnTreasure,
          row: r,
          col: c,
        );
        if (spawnTreasure) {
          treasuresPendingSpawn--;
          treasuresOnBoard++;
        }
        board[r][c] = tile;
        drops.add(TileMove(
          tileId: tile.id,
          fromR: -spawnOffset,
          fromC: c,
          toR: r,
          toC: c,
          spawned: true,
        ));
        spawnOffset++;
      }
    }
    return drops;
  }

  List<_Run> _findRuns() {
    final runs = <_Run>[];

    // Horizontal runs
    for (var r = 0; r < level.rows; r++) {
      var c = 0;
      while (c < level.cols) {
        final t = board[r][c];
        if (t == null || t.isTreasure || t.special == SpecialType.rainbow) {
          c++;
          continue;
        }
        final cells = <GridPos>[GridPos(r, c)];
        var k = c + 1;
        while (k < level.cols) {
          final tk = board[r][k];
          if (tk != null && !tk.isTreasure && tk.special != SpecialType.rainbow && tk.color == t.color) {
            cells.add(GridPos(r, k));
            k++;
          } else {
            break;
          }
        }
        if (cells.length >= 3) {
          runs.add(_Run(true, t.color, cells));
        }
        c = k;
      }
    }

    // Vertical runs
    for (var c = 0; c < level.cols; c++) {
      var r = 0;
      while (r < level.rows) {
        final t = board[r][c];
        if (t == null || t.isTreasure || t.special == SpecialType.rainbow) {
          r++;
          continue;
        }
        final cells = <GridPos>[GridPos(r, c)];
        var k = r + 1;
        while (k < level.rows) {
          final tk = board[k][c];
          if (tk != null && !tk.isTreasure && tk.special != SpecialType.rainbow && tk.color == t.color) {
            cells.add(GridPos(k, c));
            k++;
          } else {
            break;
          }
        }
        if (cells.length >= 3) {
          runs.add(_Run(false, t.color, cells));
        }
        r = k;
      }
    }
    return runs;
  }

  /// Finds 2x2 blocks of matching non-treasure, non-rainbow gems (creates a Bomb).
  List<List<GridPos>> _findSquares() {
    final squares = <List<GridPos>>[];
    for (var r = 0; r < level.rows - 1; r++) {
      for (var c = 0; c < level.cols - 1; c++) {
        final a = board[r][c];
        final b = board[r][c + 1];
        final d = board[r + 1][c];
        final e = board[r + 1][c + 1];
        if (a == null || b == null || d == null || e == null) continue;
        if (a.isTreasure || b.isTreasure || d.isTreasure || e.isTreasure) continue;
        if (a.special == SpecialType.rainbow ||
            b.special == SpecialType.rainbow ||
            d.special == SpecialType.rainbow ||
            e.special == SpecialType.rainbow) {
          continue;
        }
        if (a.color == b.color && a.color == d.color && a.color == e.color) {
          squares.add([GridPos(r, c), GridPos(r, c + 1), GridPos(r + 1, c), GridPos(r + 1, c + 1)]);
        }
      }
    }
    return squares;
  }

  /// Finds the best valid move hint, prioritizing special swaps and longer matches.
  HintMove? findHint() {
    HintMove? best;
    for (var r = 0; r < level.rows; r++) {
      for (var c = 0; c < level.cols; c++) {
        final a = GridPos(r, c);
        final tA = board[r][c];
        if (tA == null) continue;
        for (final dir in const [GridPos(0, 1), GridPos(1, 0)]) {
          final nr = r + dir.r;
          final nc = c + dir.c;
          if (!inBounds(nr, nc)) continue;
          final b = GridPos(nr, nc);
          final tB = board[nr][nc];
          if (tB == null) continue;

          if (_isSpecialSwap(tA, tB)) {
            final cand = HintMove(a, b, 100);
            if (best == null || cand.priority > best.priority) best = cand;
            continue;
          }

          _rawSwap(a, b);
          final runs = _findRuns();
          final squares = _findSquares();
          _rawSwap(a, b);
          if (runs.isNotEmpty || squares.isNotEmpty) {
            final prio = runs.fold<int>(0, (sum, run) => sum + run.cells.length) +
                squares.length * 5;
            if (best == null || prio > best.priority) {
              best = HintMove(a, b, prio);
            }
          }
        }
      }
    }
    return best;
  }

  bool hasValidMoves() => findHint() != null;

  /// Shuffles normal gems in-place while preserving ice, treasures, and specials.
  void shuffleBoard() {
    final normalSlots = <GridPos>[];
    final colors = <GemColor>[];
    for (var r = 0; r < level.rows; r++) {
      for (var c = 0; c < level.cols; c++) {
        final t = board[r][c];
        if (t != null && !t.isTreasure && t.special == SpecialType.none) {
          normalSlots.add(GridPos(r, c));
          colors.add(t.color);
        }
      }
    }
    if (normalSlots.length < 3) return;

    for (var attempt = 0; attempt < 25; attempt++) {
      colors.shuffle(_rng);
      for (var i = 0; i < normalSlots.length; i++) {
        final p = normalSlots[i];
        board[p.r][p.c]!.color = colors[i];
      }
      if (_findRuns().isEmpty && _findSquares().isEmpty && hasValidMoves()) return;
    }

    // Fallback: force at least one guaranteed valid move by setting 3 same-colored tiles near a 4th
    for (var r = 0; r < level.rows - 1; r++) {
      for (var c = 0; c < level.cols - 2; c++) {
        final a = board[r][c];
        final b = board[r][c + 1];
        final d = board[r + 1][c + 2];
        if (a != null && b != null && d != null && !a.isTreasure && !b.isTreasure && !d.isTreasure) {
          final col = a.color;
          b.color = col;
          d.color = col;
          return;
        }
      }
    }
  }
}
