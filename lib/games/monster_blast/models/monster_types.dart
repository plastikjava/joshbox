enum PieceKind { cube, rocketH, rocketV, bomb, rainbow, crate, balloon, chick }

/// One thing on the board. The id stays the same while it falls, so the
/// screen can animate it.
class MonsterPiece {
  final int id;
  final PieceKind kind;
  final int color; // cubes and the rainbow ball
  int hp; // crates
  MonsterPiece(this.id, this.kind, {this.color = 0, this.hp = 1});

  bool get isCube => kind == PieceKind.cube;
  bool get isBooster => kind.index >= PieceKind.rocketH.index && kind.index <= PieceKind.rainbow.index;
  bool get isFixed => kind == PieceKind.crate;
}

typedef Cell = ({int r, int c});

enum GoalKind { color, crate, balloon, chick }

class MonsterGoal {
  final GoalKind kind;
  final int color;
  final int count;
  const MonsterGoal(this.kind, this.count, {this.color = 0});
}

/// Where the crates stand at the start.
enum CrateShape { none, floor, twoFloors, walls, block, columns, pyramid, shelf }

class MonsterLevel {
  final int number;
  final int size; // the board is square
  final int colors;
  final int moves;
  final CrateShape crates;
  final int crateHp;
  final int balloons;
  final int chicks;

  /// Color goals: how many cubes of color 0, 1, 2 ... have to be collected.
  final List<int> collect;

  const MonsterLevel({
    required this.number,
    required this.size,
    required this.colors,
    required this.moves,
    this.crates = CrateShape.none,
    this.crateHp = 1,
    this.balloons = 0,
    this.chicks = 0,
    this.collect = const [],
  });
}

enum BlastFxKind { pop, rocketH, rocketV, bomb, bigBomb, rainbow, crateHit, balloonPop }

/// Something to show, [delay] seconds after the tap.
class BlastFx {
  final BlastFxKind kind;
  final Cell at;
  final Cell? to;
  final double delay;
  final int color;
  const BlastFx(this.kind, this.at, this.delay, {this.color = 0, this.to});
}

class RemovedPiece {
  final MonsterPiece piece;
  final Cell at;
  final double delay;
  const RemovedPiece(this.piece, this.at, this.delay);
}

/// Everything that happens because of one tap, before the board falls down.
class BlastResult {
  final List<RemovedPiece> removed = [];
  final List<BlastFx> fx = [];

  /// Booster made from a big group, and where it appears.
  MonsterPiece? created;
  Cell? createdAt;

  double duration = 0;
}

/// A piece that entered from the top, [above] cells over the board.
class SpawnedPiece {
  final MonsterPiece piece;
  final Cell at;
  final int above;
  const SpawnedPiece(this.piece, this.at, this.above);
}
