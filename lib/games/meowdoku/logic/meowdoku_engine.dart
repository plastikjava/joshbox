import '../models/meowdoku_types.dart';

class _MoveRecord {
  final int r;
  final int c;
  final CellMark prev;
  const _MoveRecord(this.r, this.c, this.prev);
}

/// Pure Dart Meowdoku gameplay engine (zero Flutter dependencies).
class MeowdokuEngine {
  static const int maxHearts = 3;

  final MeowLevel level;
  late List<List<CellMark>> grid;
  final List<_MoveRecord> _history = [];

  bool autoX;
  int mistakes = 0;
  int hintsUsed = 0;
  bool won = false;
  int hearts = maxHearts;

  /// A cat the player just put on a wrong cell. It stays visible until
  /// [clearWrongCat] turns it into a cross.
  MeowPos? wrongCat;
  CellMark _beforeWrongCat = CellMark.empty;

  /// Wrong cells that already cost a heart; each one is only charged once.
  final Set<MeowPos> _chargedCells = {};

  MeowdokuEngine(this.level, {this.autoX = true}) {
    reset();
  }

  int get size => level.size;

  bool get lost => hearts <= 0;

  void reset() {
    grid = List.generate(size, (_) => List<CellMark>.filled(size, CellMark.empty));
    _history.clear();
    mistakes = 0;
    hintsUsed = 0;
    won = false;
    hearts = maxHearts;
    wrongCat = null;
    _chargedCells.clear();
  }

  int get catsPlaced {
    var count = 0;
    for (var r = 0; r < size; r++) {
      for (var c = 0; c < size; c++) {
        if (grid[r][c] == CellMark.cat) count++;
      }
    }
    return count;
  }

  bool get canUndo => _history.isNotEmpty && !won;

  bool inBounds(int r, int c) => r >= 0 && r < size && c >= 0 && c < size;

  /// Returns true if an empty cell is auto-blocked by an already placed cat
  /// (same row, same col, same color region, or any of the 8 neighbors).
  bool isAutoBlocked(int r, int c) {
    if (!autoX || grid[r][c] != CellMark.empty) return false;
    final reg = level.regions[r][c];
    for (var cr = 0; cr < size; cr++) {
      for (var cc = 0; cc < size; cc++) {
        if (grid[cr][cc] != CellMark.cat) continue;
        if (cr == r || cc == c) return true;
        if (level.regions[cr][cc] == reg) return true;
        if ((cr - r).abs() <= 1 && (cc - c).abs() <= 1) return true;
      }
    }
    return false;
  }

  /// Returns all rule violations between currently placed cats.
  List<MeowConflict> getConflicts() {
    final cats = <MeowPos>[];
    for (var r = 0; r < size; r++) {
      for (var c = 0; c < size; c++) {
        if (grid[r][c] == CellMark.cat) cats.add(MeowPos(r, c));
      }
    }
    final conflicts = <MeowConflict>[];
    for (var i = 0; i < cats.length; i++) {
      for (var j = i + 1; j < cats.length; j++) {
        final a = cats[i];
        final b = cats[j];
        if (a.r == b.r) {
          conflicts.add(MeowConflict(a, b, ConflictReason.sameRow));
        } else if (a.c == b.c) {
          conflicts.add(MeowConflict(a, b, ConflictReason.sameCol));
        } else if (level.regions[a.r][a.c] == level.regions[b.r][b.c]) {
          conflicts.add(MeowConflict(a, b, ConflictReason.sameRegion));
        } else if ((a.r - b.r).abs() <= 1 && (a.c - b.c).abs() <= 1) {
          conflicts.add(MeowConflict(a, b, ConflictReason.touching));
        }
      }
    }
    return conflicts;
  }

  /// Sets [mark] on `(r, c)`. Returns true if placing a cat introduced a conflict.
  bool setMark(int r, int c, CellMark mark) {
    if (!inBounds(r, c) || won) return false;
    final prev = grid[r][c];
    if (prev == mark) return false;

    final prevConflicts = getConflicts().length;
    _history.add(_MoveRecord(r, c, prev));
    grid[r][c] = mark;

    final newConflicts = getConflicts();
    final createdConflict = mark == CellMark.cat && newConflicts.length > prevConflicts;
    if (createdConflict) {
      mistakes++;
    }

    if (catsPlaced == size && newConflicts.isEmpty) {
      won = true;
    }
    return createdConflict;
  }

  /// The player's cat move: takes a cat away, or puts one down and checks it
  /// against the unique solution. A wrong cell costs a heart.
  MeowCatResult tryCat(int r, int c) {
    if (!inBounds(r, c) || won || lost) return MeowCatResult.ignored;
    final pos = MeowPos(r, c);
    if (wrongCat == pos) return MeowCatResult.ignored;
    clearWrongCat();
    if (grid[r][c] == CellMark.cat) {
      setMark(r, c, CellMark.empty);
      return MeowCatResult.removed;
    }
    if (level.solution[r] == c) {
      setMark(r, c, CellMark.cat);
      return MeowCatResult.placed;
    }
    if (_chargedCells.add(pos)) {
      mistakes++;
      hearts--;
    }
    _beforeWrongCat = grid[r][c];
    grid[r][c] = CellMark.cat;
    wrongCat = pos;
    return MeowCatResult.wrong;
  }

  /// Sends the wrong cat away and leaves a cross, so the player keeps the information.
  void clearWrongCat() {
    final pos = wrongCat;
    if (pos == null) return;
    wrongCat = null;
    grid[pos.r][pos.c] = _beforeWrongCat;
    setMark(pos.r, pos.c, CellMark.cross);
  }

  /// Toggles a cat on `(r, c)` directly (kid-friendly Cat tool).
  bool toggleCat(int r, int c) {
    if (!inBounds(r, c) || won) return false;
    return setMark(r, c, grid[r][c] == CellMark.cat ? CellMark.empty : CellMark.cat);
  }

  /// Toggles a cross mark on `(r, c)` (for X tool or swiping).
  void toggleCross(int r, int c) {
    if (!inBounds(r, c) || won) return;
    if (grid[r][c] == CellMark.cat) return; // don't accidentally erase a cat while swiping X
    setMark(r, c, grid[r][c] == CellMark.cross ? CellMark.empty : CellMark.cross);
  }

  /// Sets a cross mark if empty (used for drag-swiping crosses).
  void paintCross(int r, int c) {
    if (!inBounds(r, c) || won) return;
    if (grid[r][c] == CellMark.empty) {
      setMark(r, c, CellMark.cross);
    }
  }

  bool undo() {
    if (!canUndo) return false;
    final rec = _history.removeLast();
    grid[rec.r][rec.c] = rec.prev;
    return true;
  }

  int currentStars() {
    if (mistakes <= 1 && hintsUsed == 0) return 3;
    if (mistakes <= 3 && hintsUsed <= 1) return 2;
    return 1;
  }

  /// Returns a friendly German hint guiding the next logical move.
  MeowHint getHint() {
    hintsUsed++;

    // 1. Check if any placed cat is NOT on the unique solution
    for (var r = 0; r < size; r++) {
      for (var c = 0; c < size; c++) {
        if (grid[r][c] == CellMark.cat && level.solution[r] != c) {
          return MeowHint(
            target: MeowPos(r, c),
            message: 'Diese Katze passt hier nicht!',
            isCorrection: true,
          );
        }
      }
    }

    // 2. Find an unplaced solution cat in the tightest region
    var bestRow = -1;
    var bestCount = 999;
    for (var r = 0; r < size; r++) {
      final sc = level.solution[r];
      if (grid[r][sc] == CellMark.cat) continue;
      final reg = level.regions[r][sc];
      var openInReg = 0;
      for (var rr = 0; rr < size; rr++) {
        for (var cc = 0; cc < size; cc++) {
          if (level.regions[rr][cc] == reg &&
              grid[rr][cc] != CellMark.cross &&
              !isAutoBlocked(rr, cc)) {
            openInReg++;
          }
        }
      }
      if (openInReg < bestCount) {
        bestCount = openInReg;
        bestRow = r;
      }
    }

    if (bestRow >= 0) {
      final target = MeowPos(bestRow, level.solution[bestRow]);
      final msg = bestCount <= 1
          ? 'Hier ist der einzige freie Platz in dieser Farbe!'
          : 'Schau dir diese Farbe genau an – hier wohnt eine Katze!';
      return MeowHint(target: target, message: msg, isCorrection: false);
    }

    return const MeowHint(
      target: MeowPos(0, 0),
      message: 'Fast geschafft!',
    );
  }
}
