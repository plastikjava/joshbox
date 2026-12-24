enum GemColor {
  red,
  blue,
  green,
  yellow,
  purple,
  orange,
}

enum SpecialType {
  none,
  stripedH,
  stripedV,
  bomb,
  rainbow,
}

enum CandyBoosterType {
  bomb('Bombe', '3×3'),
  rocket('Rakete', '✚'),
  colorZap('Farb-Blitz', '★'),
  hammer('Hammer', '1×1');

  final String label;
  final String badge;
  const CandyBoosterType(this.label, this.badge);
}

enum GoalType {
  score,
  clearIce,
  dropTreasure,
  collectColor,
}

class CandyGoal {
  final GoalType type;
  final int target;
  final GemColor? color;

  const CandyGoal.score(this.target)
      : type = GoalType.score,
        color = null;

  const CandyGoal.ice(this.target)
      : type = GoalType.clearIce,
        color = null;

  const CandyGoal.treasure(this.target)
      : type = GoalType.dropTreasure,
        color = null;

  const CandyGoal.collect(this.color, this.target)
      : type = GoalType.collectColor;
}

class CandyTile {
  final int id;
  GemColor color;
  SpecialType special;
  final bool isTreasure;
  int row;
  int col;

  CandyTile({
    required this.id,
    required this.color,
    this.special = SpecialType.none,
    this.isTreasure = false,
    required this.row,
    required this.col,
  });

  CandyTile copy() => CandyTile(
        id: id,
        color: color,
        special: special,
        isTreasure: isTreasure,
        row: row,
        col: col,
      );
}

class CandyLevel {
  final int number; // 0 = Endless mode
  final int rows;
  final int cols;
  final int numColors;
  final int maxMoves; // 0 = unlimited (Endless)
  final List<CandyGoal> goals;
  final List<int> starThresholds;
  final Map<String, int> initialIce; // "r,c" -> layers (1 or 2)
  final int initialTreasures;
  final String title;

  const CandyLevel({
    required this.number,
    required this.rows,
    required this.cols,
    required this.numColors,
    required this.maxMoves,
    required this.goals,
    required this.starThresholds,
    this.initialIce = const {},
    this.initialTreasures = 0,
    required this.title,
  });

  bool get isEndless => number == 0;

  static CandyLevel endless() => const CandyLevel(
        number: 0,
        rows: 8,
        cols: 8,
        numColors: 6,
        maxMoves: 0,
        goals: [],
        starThresholds: [2500, 6000, 12000],
        title: 'Endlos',
      );
}

class GridPos {
  final int r;
  final int c;
  const GridPos(this.r, this.c);

  @override
  bool operator ==(Object other) => other is GridPos && other.r == r && other.c == c;

  @override
  int get hashCode => r * 31 + c;

  @override
  String toString() => '($r,$c)';
}

class BeamEffect {
  final bool horizontal;
  final int index; // row or col
  final GemColor color;
  const BeamEffect({required this.horizontal, required this.index, required this.color});
}

class TileMove {
  final int tileId;
  final int fromR;
  final int fromC;
  final int toR;
  final int toC;
  final bool spawned;
  const TileMove({
    required this.tileId,
    required this.fromR,
    required this.fromC,
    required this.toR,
    required this.toC,
    this.spawned = false,
  });
}

class CreatedSpecial {
  final GridPos pos;
  final GemColor color;
  final SpecialType special;
  const CreatedSpecial(this.pos, this.color, this.special);
}

class CascadeStep {
  final int comboIndex;
  final List<GridPos> clearedCells;
  final Map<GridPos, GemColor> clearedColors;
  final List<CreatedSpecial> createdSpecials;
  final List<BeamEffect> beams;
  final List<GridPos> bombBursts;
  final List<GridPos> rainbowTargets;
  final GridPos? rainbowOrigin;
  final List<GridPos> collectedTreasures;
  final List<TileMove> drops;
  final int iceCleared;
  final int points;

  const CascadeStep({
    required this.comboIndex,
    required this.clearedCells,
    required this.clearedColors,
    required this.createdSpecials,
    required this.beams,
    required this.bombBursts,
    required this.rainbowTargets,
    this.rainbowOrigin,
    required this.collectedTreasures,
    required this.drops,
    required this.iceCleared,
    required this.points,
  });
}

class SwapResult {
  final bool valid;
  final List<CascadeStep> steps;
  final bool shuffledAfter;
  final CandyBoosterType? rewardedBooster;

  const SwapResult({
    required this.valid,
    this.steps = const [],
    this.shuffledAfter = false,
    this.rewardedBooster,
  });
}

class HintMove {
  final GridPos a;
  final GridPos b;
  final int priority;
  const HintMove(this.a, this.b, this.priority);
}
