import 'dart:math';
import '../models/monster_types.dart';

/// Pure Dart tap-to-blast engine (zero Flutter dependencies).
///
/// A turn has two halves, so the screen can animate in between:
/// [tap] removes pieces, [settle] lets the rest fall and refills the board.
class MonsterEngine {
  static const int rocketSize = 5;
  static const int bombSize = 7;
  static const int rainbowSize = 9;
  static const int extraMoves = 5;

  final MonsterLevel level;
  final Random _rng;
  int _nextId = 0;

  late final List<List<MonsterPiece?>> grid;
  late final List<MonsterGoal> goals;
  late final List<int> remaining;
  late int moves;
  int score = 0;
  bool usedExtraMoves = false;

  MonsterEngine(this.level, {int? seed}) : _rng = Random(seed) {
    moves = level.moves;
    grid = List.generate(size, (_) => List.filled(size, null));
    _setUp();
    goals = [
      for (final (color, n) in level.collect.indexed)
        if (n > 0) MonsterGoal(GoalKind.color, n, color: color),
      if (_count(PieceKind.crate) > 0) MonsterGoal(GoalKind.crate, _count(PieceKind.crate)),
      if (level.balloons > 0) MonsterGoal(GoalKind.balloon, level.balloons),
      if (level.chicks > 0) MonsterGoal(GoalKind.chick, level.chicks),
    ];
    remaining = [for (final g in goals) g.count];
  }

  int get size => level.size;
  bool get won => remaining.every((n) => n <= 0);
  bool get lost => moves <= 0 && !won;

  int get stars {
    if (usedExtraMoves) return 1;
    final left = moves / level.moves;
    return left >= 0.3 ? 3 : (left >= 0.12 ? 2 : 1);
  }

  bool inside(int r, int c) => r >= 0 && c >= 0 && r < size && c < size;

  int _count(PieceKind kind) => grid.expand((row) => row).where((p) => p?.kind == kind).length;

  MonsterPiece _new(PieceKind kind, {int color = 0, int hp = 1}) => MonsterPiece(_nextId++, kind, color: color, hp: hp);

  MonsterPiece _randomCube() => _new(PieceKind.cube, color: _rng.nextInt(level.colors));

  void _setUp() {
    for (var r = 0; r < size; r++) {
      for (var c = 0; c < size; c++) {
        grid[r][c] = _hasCrate(r, c) ? _new(PieceKind.crate, hp: level.crateHp) : _randomCube();
      }
    }
    // Balloons anywhere, chicks in the top rows; never in the place of a crate.
    void place(PieceKind kind, int count, int rows) {
      var left = count;
      while (left > 0) {
        final r = _rng.nextInt(rows), c = _rng.nextInt(size);
        final chickInColumn = kind == PieceKind.chick && grid.any((row) => row[c]?.kind == PieceKind.chick);
        if (!grid[r][c]!.isCube || chickInColumn) continue;
        grid[r][c] = _new(kind);
        left--;
      }
    }

    place(PieceKind.chick, level.chicks, 2);
    place(PieceKind.balloon, level.balloons, size);
    _shuffleIfStuck();
  }

  bool _hasCrate(int r, int c) {
    final last = size - 1;
    return switch (level.crates) {
      CrateShape.none => false,
      CrateShape.floor => r == last,
      CrateShape.twoFloors => r >= last - 1,
      CrateShape.walls => (c == 0 || c == last) && r >= 2,
      CrateShape.block => (r - size ~/ 2).abs() <= 1 && c >= size ~/ 2 - 1 && c <= (size - 1) ~/ 2 + 1,
      CrateShape.columns => r >= size - 3 && c.isOdd,
      CrateShape.pyramid => r >= last - 2 && c >= last - r && c <= r,
      CrateShape.shelf => r == size ~/ 2 && c % 4 != 3,
    };
  }

  /// All connected cubes of the same color, starting with the tapped one.
  List<Cell> group(int r, int c) {
    final start = grid[r][c];
    if (start == null || !start.isCube) return const [];
    return _connected(r, c, (p) => p.isCube && p.color == start.color);
  }

  List<Cell> _connected(int r, int c, bool Function(MonsterPiece) match) {
    final cells = <Cell>[(r: r, c: c)];
    final seen = {cells.first};
    for (var i = 0; i < cells.length; i++) {
      for (final n in _neighbours(cells[i])) {
        final p = grid[n.r][n.c];
        if (p != null && match(p) && seen.add(n)) cells.add(n);
      }
    }
    return cells;
  }

  Iterable<Cell> _neighbours(Cell a) => [
        (r: a.r - 1, c: a.c),
        (r: a.r + 1, c: a.c),
        (r: a.r, c: a.c - 1),
        (r: a.r, c: a.c + 1),
      ].where((n) => inside(n.r, n.c));

  /// What a group of [n] cubes turns into.
  static PieceKind? boosterFor(int n) => n >= rainbowSize
      ? PieceKind.rainbow
      : n >= bombSize
          ? PieceKind.bomb
          : n >= rocketSize
              ? PieceKind.rocketH
              : null;

  /// Plays one move. Returns null when there is nothing to blast at that cell.
  BlastResult? tap(int r, int c) {
    if (!inside(r, c) || won || moves <= 0) return null;
    final piece = grid[r][c];
    if (piece == null) return null;
    final result = BlastResult();
    if (piece.isBooster) {
      moves--;
      _fireBoosters((r: r, c: c), result);
    } else {
      final cells = group(r, c);
      if (cells.length < 2) return null;
      moves--;
      _blastGroup(cells, piece.color, result);
    }
    for (final x in result.removed) {
      result.duration = max(result.duration, x.delay + 0.16);
    }
    return result;
  }

  void _blastGroup(List<Cell> cells, int color, BlastResult result) {
    final booster = boosterFor(cells.length);
    final first = cells.first;
    final touched = <Cell>{};
    for (final cell in cells) {
      // Small groups pop outwards from the finger; big ones melt together at once.
      final delay = booster != null ? 0.0 : ((cell.r - first.r).abs() + (cell.c - first.c).abs()) * 0.03;
      _remove(cell, delay, result);
      if (booster == null) result.fx.add(BlastFx(BlastFxKind.pop, cell, delay, color: color));
      for (final n in _neighbours(cell)) {
        final p = grid[n.r][n.c];
        if (p != null && (p.kind == PieceKind.crate || p.kind == PieceKind.balloon) && touched.add(n)) {
          _damage(n, delay + 0.05, result);
        }
      }
    }
    score += cells.length * cells.length * 5;
    if (booster != null) {
      final kind = booster == PieceKind.rocketH && _rng.nextBool() ? PieceKind.rocketV : booster;
      final made = _new(kind, color: color);
      grid[first.r][first.c] = made;
      result
        ..created = made
        ..createdAt = first
        ..duration = 0.22;
    }
  }

  void _remove(Cell at, double delay, BlastResult result) {
    final piece = grid[at.r][at.c];
    if (piece == null) return;
    grid[at.r][at.c] = null;
    result.removed.add(RemovedPiece(piece, at, delay));
    _collect(piece);
  }

  void _collect(MonsterPiece piece) {
    final kind = switch (piece.kind) {
      PieceKind.cube => GoalKind.color,
      PieceKind.crate => GoalKind.crate,
      PieceKind.balloon => GoalKind.balloon,
      PieceKind.chick => GoalKind.chick,
      _ => null,
    };
    for (final (i, g) in goals.indexed) {
      if (g.kind == kind && (kind != GoalKind.color || g.color == piece.color) && remaining[i] > 0) remaining[i]--;
    }
  }

  void _damage(Cell at, double delay, BlastResult result) {
    final p = grid[at.r][at.c];
    if (p == null) return;
    if (p.kind == PieceKind.crate) {
      result.fx.add(BlastFx(BlastFxKind.crateHit, at, delay));
      if (--p.hp > 0) return;
    } else if (p.kind == PieceKind.balloon) {
      result.fx.add(BlastFx(BlastFxKind.balloonPop, at, delay));
    }
    score += 20;
    _remove(at, delay, result);
  }

  // --- Boosters -----------------------------------------------------------

  void _fireBoosters(Cell at, BlastResult result) {
    final together = _connected(at.r, at.c, (p) => p.isBooster);
    final kinds = [for (final x in together) grid[x.r][x.c]!.kind]..sort((a, b) => b.index - a.index);
    final color = grid[at.r][at.c]!.color;
    if (together.length == 1) {
      final kind = kinds.single;
      _remove(at, 0, result);
      _fire(kind, color, at, 0, result);
      return;
    }
    // Neighbouring boosters join into one stronger effect.
    for (final x in together) {
      _remove(x, 0, result);
    }
    const t = 0.12;
    switch ((kinds[0], kinds[1])) {
      case (PieceKind.rainbow, PieceKind.rainbow):
        result.fx.add(BlastFx(BlastFxKind.bigBomb, at, t));
        for (var r = 0; r < size; r++) {
          for (var c = 0; c < size; c++) {
            _hit((r: r, c: c), t + _distance(at, (r: r, c: c)) * 0.05, result);
          }
        }
      case (PieceKind.rainbow, final other):
        // Every cube of the most common color turns into the other booster.
        var delay = 0.3;
        for (final x in _cellsOfColor(_commonColor())) {
          final piece = grid[x.r][x.c];
          if (piece == null || !piece.isCube) continue;
          result.fx.add(BlastFx(BlastFxKind.rainbow, at, t, to: x, color: piece.color));
          _remove(x, delay, result);
          _fire(other == PieceKind.bomb ? other : (_rng.nextBool() ? PieceKind.rocketH : PieceKind.rocketV), 0, x, delay, result);
          delay += 0.06;
        }
      case (PieceKind.bomb, PieceKind.bomb):
        result.fx.add(BlastFx(BlastFxKind.bigBomb, at, t));
        _square(at, 3, t, result);
      case (PieceKind.bomb, _):
        for (var d = -1; d <= 1; d++) {
          if (inside(at.r + d, at.c)) _fire(PieceKind.rocketH, 0, (r: at.r + d, c: at.c), t, result);
          if (inside(at.r, at.c + d)) _fire(PieceKind.rocketV, 0, (r: at.r, c: at.c + d), t, result);
        }
      default:
        _fire(PieceKind.rocketH, 0, at, t, result);
        _fire(PieceKind.rocketV, 0, at, t, result);
    }
  }

  /// After a win, the left-over moves turn into a few rockets and bombs.
  BlastResult? bonus() {
    final cubes = [
      for (var r = 0; r < size; r++)
        for (var c = 0; c < size; c++)
          if (grid[r][c]?.isCube ?? false) (r: r, c: c),
    ]..shuffle(_rng);
    final count = min(min(moves, 6), cubes.length);
    if (count == 0) return null;
    final result = BlastResult();
    for (final (i, at) in cubes.take(count).indexed) {
      if (grid[at.r][at.c] == null) continue;
      _remove(at, i * 0.18, result);
      _fire(const [PieceKind.rocketH, PieceKind.bomb, PieceKind.rocketV][i % 3], 0, at, i * 0.18, result);
    }
    for (final x in result.removed) {
      result.duration = max(result.duration, x.delay + 0.16);
    }
    return result;
  }

  double _distance(Cell a, Cell b) => sqrt(pow(a.r - b.r, 2) + pow(a.c - b.c, 2));

  void _fire(PieceKind kind, int color, Cell at, double delay, BlastResult result) {
    score += 50;
    switch (kind) {
      case PieceKind.rocketH:
        result.fx.add(BlastFx(BlastFxKind.rocketH, at, delay));
        for (var c = 0; c < size; c++) {
          _hit((r: at.r, c: c), delay + (c - at.c).abs() * 0.035, result);
        }
      case PieceKind.rocketV:
        result.fx.add(BlastFx(BlastFxKind.rocketV, at, delay));
        for (var r = 0; r < size; r++) {
          _hit((r: r, c: at.c), delay + (r - at.r).abs() * 0.035, result);
        }
      case PieceKind.bomb:
        result.fx.add(BlastFx(BlastFxKind.bomb, at, delay));
        _square(at, 1, delay, result);
      case PieceKind.rainbow:
        for (final (i, x) in _cellsOfColor(color).indexed) {
          final d = delay + 0.25 + i * 0.03;
          result.fx.add(BlastFx(BlastFxKind.rainbow, at, delay, to: x, color: color));
          _hit(x, d, result);
          for (final n in _neighbours(x)) {
            final p = grid[n.r][n.c];
            if (p?.kind == PieceKind.crate || p?.kind == PieceKind.balloon) _damage(n, d + 0.05, result);
          }
        }
      default:
        break;
    }
  }

  void _square(Cell at, int radius, double delay, BlastResult result) {
    for (var r = at.r - radius; r <= at.r + radius; r++) {
      for (var c = at.c - radius; c <= at.c + radius; c++) {
        if (inside(r, c)) _hit((r: r, c: c), delay + 0.05 + _distance(at, (r: r, c: c)) * 0.04, result);
      }
    }
  }

  /// A booster effect reaches a cell; other boosters go off as well.
  void _hit(Cell at, double delay, BlastResult result) {
    final p = grid[at.r][at.c];
    if (p == null || p.kind == PieceKind.chick) return;
    if (p.isBooster) {
      _remove(at, delay, result);
      _fire(p.kind, p.color, at, delay, result);
    } else if (p.isCube) {
      score += 10;
      result.fx.add(BlastFx(BlastFxKind.pop, at, delay, color: p.color));
      _remove(at, delay, result);
    } else {
      _damage(at, delay, result);
    }
  }

  List<Cell> _cellsOfColor(int color) => [
        for (var r = 0; r < size; r++)
          for (var c = 0; c < size; c++)
            if (grid[r][c] case final p? when p.isCube && p.color == color) (r: r, c: c),
      ];

  int _commonColor() {
    var best = 0;
    for (var i = 1; i < level.colors; i++) {
      if (_cellsOfColor(i).length > _cellsOfColor(best).length) best = i;
    }
    return best;
  }

  // --- Falling ------------------------------------------------------------

  /// Chicks that reached the ground during the last [settle].
  final List<RemovedPiece> rescued = [];
  bool shuffled = false;

  List<SpawnedPiece> settle() {
    rescued.clear();
    final above = List.filled(size, 0);
    final spawned = <SpawnedPiece>[];
    var again = true;
    while (again) {
      again = false;
      for (var c = 0; c < size; c++) {
        _dropColumn(c);
        // New cubes only fall down to the topmost crate.
        var r = 0;
        while (r < size && grid[r][c] == null) {
          r++;
        }
        for (r = r - 1; r >= 0; r--) {
          final cube = _randomCube();
          grid[r][c] = cube;
          spawned.add(SpawnedPiece(cube, (r: r, c: c), ++above[c]));
        }
      }
      for (var c = 0; c < size; c++) {
        final p = grid[size - 1][c];
        if (p?.kind != PieceKind.chick) continue;
        rescued.add(RemovedPiece(p!, (r: size - 1, c: c), 0));
        grid[size - 1][c] = null;
        _collect(p);
        score += 100;
        again = true;
      }
    }
    shuffled = _shuffleIfStuck();
    // A cube can already have moved on after it was spawned.
    return [
      for (final s in spawned)
        for (var r = 0; r < size; r++)
          if (identical(grid[r][s.at.c], s.piece)) SpawnedPiece(s.piece, (r: r, c: s.at.c), s.above),
    ];
  }

  void _dropColumn(int c) {
    var free = size - 1;
    for (var r = size - 1; r >= 0; r--) {
      final p = grid[r][c];
      if (p == null) continue;
      if (p.isFixed) {
        free = r - 1;
        continue;
      }
      if (free != r) {
        grid[free][c] = p;
        grid[r][c] = null;
      }
      free--;
    }
  }

  bool get hasMove {
    for (var r = 0; r < size; r++) {
      for (var c = 0; c < size; c++) {
        final p = grid[r][c];
        if (p == null) continue;
        if (p.isBooster || (p.isCube && group(r, c).length > 1)) return true;
      }
    }
    return false;
  }

  /// Gives the cubes new colors until something can be tapped again.
  bool _shuffleIfStuck() {
    if (hasMove) return false;
    do {
      for (final row in grid) {
        for (var c = 0; c < size; c++) {
          if (row[c]?.isCube ?? false) row[c] = _randomCube();
        }
      }
    } while (!hasMove);
    return true;
  }

  void addExtraMoves() {
    moves += extraMoves;
    usedExtraMoves = true;
  }

  // --- Help ---------------------------------------------------------------

  /// A sensible move for the "look here" wiggle, also used to balance the levels.
  Cell suggest() {
    Cell best = (r: 0, c: 0);
    var bestValue = -1.0;
    final seen = <Cell>{};
    for (var r = 0; r < size; r++) {
      for (var c = 0; c < size; c++) {
        final p = grid[r][c];
        if (p == null || seen.contains((r: r, c: c))) continue;
        var value = 0.0;
        if (p.isBooster) {
          value = 7 + _connected(r, c, (x) => x.isBooster).length * 4;
        } else if (p.isCube) {
          final cells = group(r, c);
          seen.addAll(cells);
          if (cells.length < 2) continue;
          value = cells.length * 0.6 + (boosterFor(cells.length)?.index ?? 0) * 2;
          for (final (i, g) in goals.indexed) {
            if (remaining[i] <= 0) continue;
            switch (g.kind) {
              case GoalKind.color:
                if (g.color == p.color) value += cells.length * 1.5;
              case GoalKind.crate || GoalKind.balloon:
                final kind = g.kind == GoalKind.crate ? PieceKind.crate : PieceKind.balloon;
                final near = {for (final x in cells) ..._neighbours(x)}.where((n) => grid[n.r][n.c]?.kind == kind);
                value += near.length * 3;
              case GoalKind.chick:
                for (final x in cells) {
                  for (var up = 0; up < x.r; up++) {
                    if (grid[up][x.c]?.kind == PieceKind.chick) value += 2.5;
                  }
                }
            }
          }
        } else {
          continue;
        }
        if (value > bestValue) {
          bestValue = value;
          best = (r: r, c: c);
        }
      }
    }
    return best;
  }
}
