class BlockCell {
  final int colorIndex; // 0..6
  final bool hasGem;

  const BlockCell({required this.colorIndex, this.hasGem = false});
}

class BlockOffset {
  final int dr;
  final int dc;
  const BlockOffset(this.dr, this.dc);

  @override
  bool operator ==(Object other) => other is BlockOffset && other.dr == dr && other.dc == dc;

  @override
  int get hashCode => dr * 31 + dc;
}

class BlockPiece {
  final int id;
  final List<BlockOffset> cells;
  final int colorIndex; // 0..6

  const BlockPiece({
    required this.id,
    required this.cells,
    required this.colorIndex,
  });

  int get rows {
    var maxR = 0;
    for (final c in cells) {
      if (c.dr > maxR) maxR = c.dr;
    }
    return maxR + 1;
  }

  int get cols {
    var maxC = 0;
    for (final c in cells) {
      if (c.dc > maxC) maxC = c.dc;
    }
    return maxC + 1;
  }
}

enum BlockGoalType { score, collectGems }

class BlockLevel {
  final int number; // 0 = Classic endless, 1..25 = Adventure
  final String title;
  final BlockGoalType goalType;
  final int target;
  final List<int> starThresholds;
  /// 8 strings of length 8: '.' empty, '1'..'7' pre-placed block color, '*' gem block
  final List<String> initialBoard;

  const BlockLevel({
    required this.number,
    required this.title,
    required this.goalType,
    required this.target,
    required this.starThresholds,
    required this.initialBoard,
  });

  bool get isClassic => number == 0;
}

class ClearPreview {
  final Set<int> rows;
  final Set<int> cols;

  const ClearPreview({required this.rows, required this.cols});

  bool get isEmpty => rows.isEmpty && cols.isEmpty;
  int get totalLines => rows.length + cols.length;
}

class PlacementResult {
  final bool valid;
  final List<int> clearedRows;
  final List<int> clearedCols;
  final int gemsCollected;
  final int pointsEarned;
  final int streak;
  final bool perfectClear;
  final bool rewardedBomb;
  final bool gameOver;
  final bool hasAnyTrayMove;
  final bool won;

  const PlacementResult({
    required this.valid,
    this.clearedRows = const [],
    this.clearedCols = const [],
    this.gemsCollected = 0,
    this.pointsEarned = 0,
    this.streak = 0,
    this.perfectClear = false,
    this.rewardedBomb = false,
    this.gameOver = false,
    this.hasAnyTrayMove = true,
    this.won = false,
  });
}
