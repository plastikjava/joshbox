import 'dart:math';
import '../models/block_levels.dart';
import '../models/block_types.dart';

/// Pure Dart Block Blast engine (8x8 grid, zero Flutter dependencies).
class BlockEngine {
  static const int gridSize = 8;

  final BlockLevel level;
  final Random _rng;

  late List<List<BlockCell?>> board;
  List<BlockPiece?> tray = [null, null, null];

  int _nextPieceId = 1;
  int score = 0;
  int streak = 0;
  int movesSinceClear = 0;
  int totalLinesCleared = 0;
  int gemsCollected = 0;
  int _nextBombAtLines = 10;

  int bombsLeft = 1;
  int rerollsLeft = 1;
  bool won = false;
  bool gameOver = false;

  BlockEngine(this.level, {Random? rng}) : _rng = rng ?? Random() {
    reset();
  }

  int get totalGemsInLevel {
    if (level.goalType == BlockGoalType.collectGems) return level.target;
    return 0;
  }

  int get goalProgress =>
      level.goalType == BlockGoalType.collectGems ? min(gemsCollected, level.target) : min(score, level.target);

  int currentStars() {
    var s = 0;
    for (final t in level.starThresholds) {
      if (score >= t) s++;
    }
    return s;
  }

  int get linesUntilNextBomb => max(0, _nextBombAtLines - totalLinesCleared);

  bool get hasAnyTrayMove {
    for (final p in tray) {
      if (p != null && canPlaceAnywhere(p)) return true;
    }
    return false;
  }

  void reset() {
    _nextPieceId = 1;
    score = 0;
    streak = 0;
    movesSinceClear = 0;
    totalLinesCleared = 0;
    gemsCollected = 0;
    _nextBombAtLines = 10;
    bombsLeft = level.isClassic ? 1 : 2;
    rerollsLeft = 1;
    won = false;
    gameOver = false;

    board = List.generate(gridSize, (r) {
      final rowStr = r < level.initialBoard.length ? level.initialBoard[r].padRight(gridSize, '.') : '........';
      return List<BlockCell?>.generate(gridSize, (c) {
        final ch = rowStr[c];
        if (ch == '.') return null;
        if (ch == '*') {
          return BlockCell(colorIndex: 3, hasGem: true);
        }
        final col = ((int.tryParse(ch) ?? 1) - 1).clamp(0, 6);
        return BlockCell(colorIndex: col);
      });
    });

    _dealNewTray();
  }

  bool inBounds(int r, int c) => r >= 0 && r < gridSize && c >= 0 && c < gridSize;

  bool canPlace(BlockPiece piece, int topR, int leftC) {
    for (final off in piece.cells) {
      final r = topR + off.dr;
      final c = leftC + off.dc;
      if (!inBounds(r, c) || board[r][c] != null) return false;
    }
    return true;
  }

  bool canPlaceAnywhere(BlockPiece piece) {
    for (var r = 0; r <= gridSize - piece.rows; r++) {
      for (var c = 0; c <= gridSize - piece.cols; c++) {
        if (canPlace(piece, r, c)) return true;
      }
    }
    return false;
  }

  /// Returns rows and columns that will become completely full if [piece] is placed at `(topR, leftC)`.
  ClearPreview previewClear(BlockPiece piece, int topR, int leftC) {
    if (!canPlace(piece, topR, leftC)) {
      return const ClearPreview(rows: {}, cols: {});
    }
    final placed = <(int, int)>{
      for (final off in piece.cells) (topR + off.dr, leftC + off.dc),
    };
    final fullRows = <int>{};
    final fullCols = <int>{};

    for (var r = 0; r < gridSize; r++) {
      var full = true;
      for (var c = 0; c < gridSize; c++) {
        if (board[r][c] == null && !placed.contains((r, c))) {
          full = false;
          break;
        }
      }
      if (full) fullRows.add(r);
    }

    for (var c = 0; c < gridSize; c++) {
      var full = true;
      for (var r = 0; r < gridSize; r++) {
        if (board[r][c] == null && !placed.contains((r, c))) {
          full = false;
          break;
        }
      }
      if (full) fullCols.add(c);
    }

    return ClearPreview(rows: fullRows, cols: fullCols);
  }

  PlacementResult placePiece(int trayIndex, int topR, int leftC) {
    if (won || gameOver || trayIndex < 0 || trayIndex >= 3) {
      return const PlacementResult(valid: false);
    }
    final piece = tray[trayIndex];
    if (piece == null || !canPlace(piece, topR, leftC)) {
      return const PlacementResult(valid: false);
    }

    // Place cells onto board
    for (final off in piece.cells) {
      board[topR + off.dr][leftC + off.dc] = BlockCell(colorIndex: piece.colorIndex);
    }
    tray[trayIndex] = null;

    // Detect full rows & columns simultaneously
    final fullRows = <int>[];
    final fullCols = <int>[];
    for (var r = 0; r < gridSize; r++) {
      if (board[r].every((cell) => cell != null)) fullRows.add(r);
    }
    for (var c = 0; c < gridSize; c++) {
      var full = true;
      for (var r = 0; r < gridSize; r++) {
        if (board[r][c] == null) {
          full = false;
          break;
        }
      }
      if (full) fullCols.add(c);
    }

    // Clear lines & count collected gems
    final toClear = <(int, int)>{};
    for (final r in fullRows) {
      for (var c = 0; c < gridSize; c++) {
        toClear.add((r, c));
      }
    }
    for (final c in fullCols) {
      for (var r = 0; r < gridSize; r++) {
        toClear.add((r, c));
      }
    }
    var clearedGems = 0;
    for (final (r, c) in toClear) {
      final cell = board[r][c];
      if (cell != null && cell.hasGem) clearedGems++;
      board[r][c] = null;
    }
    gemsCollected += clearedGems;

    // Update streak & scoring
    final lineCount = fullRows.length + fullCols.length;
    totalLinesCleared += lineCount;
    var pts = piece.cells.length * 10;

    if (lineCount > 0) {
      streak++;
      movesSinceClear = 0;
      pts += lineCount * lineCount * 100 * streak;
    } else {
      movesSinceClear++;
      if (movesSinceClear >= 3) streak = 0;
    }

    // Perfect clear bonus
    final isEmpty = _isBoardEmpty();
    var perfectClear = false;
    if (lineCount > 0 && isEmpty) {
      pts += 500;
      perfectClear = true;
    }

    score += pts;

    // Free bomb recharge every 10 cleared lines
    var rewardedBomb = false;
    while (totalLinesCleared >= _nextBombAtLines) {
      _nextBombAtLines += 10;
      bombsLeft++;
      rewardedBomb = true;
    }

    // Deal fresh 3 pieces if tray is empty
    if (tray.every((p) => p == null)) {
      _dealNewTray();
    }

    _checkWinAndGameOver();

    return PlacementResult(
      valid: true,
      clearedRows: fullRows,
      clearedCols: fullCols,
      gemsCollected: clearedGems,
      pointsEarned: pts,
      streak: streak,
      perfectClear: perfectClear,
      rewardedBomb: rewardedBomb,
      gameOver: gameOver,
      hasAnyTrayMove: hasAnyTrayMove,
      won: won,
    );
  }

  /// Blasts a 3x3 area anywhere on the board using 1 free Bomb.
  PlacementResult useBomb(int centerR, int centerC) {
    if (won || gameOver || bombsLeft <= 0 || !inBounds(centerR, centerC)) {
      return const PlacementResult(valid: false);
    }
    bombsLeft--;
    var clearedCount = 0;
    var clearedGems = 0;
    for (var dr = -1; dr <= 1; dr++) {
      for (var dc = -1; dc <= 1; dc++) {
        final r = centerR + dr;
        final c = centerC + dc;
        if (!inBounds(r, c)) continue;
        final cell = board[r][c];
        if (cell != null) {
          if (cell.hasGem) clearedGems++;
          board[r][c] = null;
          clearedCount++;
        }
      }
    }
    gemsCollected += clearedGems;
    final pts = 100 + clearedCount * 20;
    score += pts;

    _checkWinAndGameOver();
    return PlacementResult(
      valid: true,
      gemsCollected: clearedGems,
      pointsEarned: pts,
      streak: streak,
      gameOver: gameOver,
      hasAnyTrayMove: hasAnyTrayMove,
      won: won,
    );
  }

  /// Replaces remaining tray pieces with fresh pieces that fit the current board.
  bool useReroll() {
    if (won || gameOver || rerollsLeft <= 0) return false;
    rerollsLeft--;
    final keptEmpty = [for (var i = 0; i < 3; i++) tray[i] == null];
    _dealNewTray(onlyEmptyMask: keptEmpty);
    _checkWinAndGameOver();
    return true;
  }

  void _checkWinAndGameOver() {
    if (!level.isClassic) {
      if (level.goalType == BlockGoalType.collectGems && gemsCollected >= level.target) {
        won = true;
        return;
      }
      if (level.goalType == BlockGoalType.score && score >= level.target) {
        won = true;
        return;
      }
    }

    // Only true Game Over if NO tray piece fits AND no helper (bomb/reroll) left
    if (!hasAnyTrayMove && bombsLeft <= 0 && rerollsLeft <= 0) {
      gameOver = true;
    }
  }

  bool _isBoardEmpty() {
    for (var r = 0; r < gridSize; r++) {
      for (var c = 0; c < gridSize; c++) {
        if (board[r][c] != null) return false;
      }
    }
    return true;
  }

  BlockPiece _randomPiece() {
    final totalW = BlockShapes.catalog.fold<int>(0, (s, d) => s + d.weight);
    var pick = _rng.nextInt(totalW);
    var def = BlockShapes.catalog.first;
    for (final d in BlockShapes.catalog) {
      pick -= d.weight;
      if (pick < 0) {
        def = d;
        break;
      }
    }
    return BlockPiece(
      id: _nextPieceId++,
      cells: def.cells,
      colorIndex: _rng.nextInt(7),
    );
  }

  BlockPiece _smallFittingPiece() {
    // Prefer 1x1, 1x2, 2x1, 2x2 that fit right now
    final smallDefs = BlockShapes.catalog.where((d) => d.cells.length <= 4).toList()..shuffle(_rng);
    for (final d in smallDefs) {
      final p = BlockPiece(id: _nextPieceId++, cells: d.cells, colorIndex: _rng.nextInt(7));
      if (canPlaceAnywhere(p)) return p;
    }
    // Ultimate fallback: 1x1
    return BlockPiece(id: _nextPieceId++, cells: const [BlockOffset(0, 0)], colorIndex: _rng.nextInt(7));
  }

  /// Smart tray dealing: tries to guarantee at least 1 fitting piece and balanced sizes.
  void _dealNewTray({List<bool>? onlyEmptyMask}) {
    final slots = [
      for (var i = 0; i < 3; i++)
        if (onlyEmptyMask == null || !onlyEmptyMask[i]) i,
    ];
    if (slots.isEmpty) return;

    for (var attempt = 0; attempt < 20; attempt++) {
      final candidate = [for (var i = 0; i < slots.length; i++) _randomPiece()];
      final anyFits = candidate.any(canPlaceAnywhere);
      if (anyFits) {
        for (var i = 0; i < slots.length; i++) {
          tray[slots[i]] = candidate[i];
        }
        return;
      }
    }

    // Fallback: guarantee first slot fits on the current board
    for (var i = 0; i < slots.length; i++) {
      tray[slots[i]] = (i == 0) ? _smallFittingPiece() : _randomPiece();
    }
  }
}
