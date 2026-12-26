enum CellMark { empty, cross, cat }

class MeowPos {
  final int r;
  final int c;
  const MeowPos(this.r, this.c);

  @override
  bool operator ==(Object other) => other is MeowPos && other.r == r && other.c == c;

  @override
  int get hashCode => r * 31 + c;

  @override
  String toString() => '($r,$c)';
}

class MeowLevel {
  final int number; // 1..30, or 0 for random puzzle
  final int size; // 4..7
  final String title;
  final List<List<int>> regions; // values 0..size-1
  final List<int> solution; // solution[r] = col of the cat in row r

  const MeowLevel({
    required this.number,
    required this.size,
    required this.title,
    required this.regions,
    required this.solution,
  });

  bool get isRandom => number == 0;
}

/// Outcome of the player trying to put a cat on a cell.
enum MeowCatResult { placed, removed, wrong, ignored }

enum ConflictReason { sameRow, sameCol, sameRegion, touching }

class MeowConflict {
  final MeowPos a;
  final MeowPos b;
  final ConflictReason reason;

  const MeowConflict(this.a, this.b, this.reason);
}

class MeowHint {
  final MeowPos target;
  final String message;
  final bool isCorrection;

  const MeowHint({
    required this.target,
    required this.message,
    this.isCorrection = false,
  });
}
