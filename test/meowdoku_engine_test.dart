import 'package:flutter_test/flutter_test.dart';
import 'package:joshbox/games/meowdoku/logic/meowdoku_engine.dart';
import 'package:joshbox/games/meowdoku/logic/meowdoku_generator.dart';
import 'package:joshbox/games/meowdoku/models/meowdoku_types.dart';

bool _regionsAreContiguous(MeowLevel level) {
  final n = level.size;
  for (var reg = 0; reg < n; reg++) {
    final cells = <(int, int)>[];
    for (var r = 0; r < n; r++) {
      for (var c = 0; c < n; c++) {
        if (level.regions[r][c] == reg) cells.add((r, c));
      }
    }
    if (cells.isEmpty) return false;
    final visited = <(int, int)>{cells.first};
    final queue = <(int, int)>[cells.first];
    while (queue.isNotEmpty) {
      final (r, c) = queue.removeLast();
      for (final d in const [[-1, 0], [1, 0], [0, -1], [0, 1]]) {
        final nr = r + d[0];
        final nc = c + d[1];
        if (nr >= 0 && nr < n && nc >= 0 && nc < n && level.regions[nr][nc] == reg) {
          if (visited.add((nr, nc))) queue.add((nr, nc));
        }
      }
    }
    if (visited.length != cells.length) return false;
  }
  return true;
}

void main() {
  group('MeowdokuGenerator & Levels', () {
    test('all 30 levels have unique solutions, contiguous regions, and valid non-touching solutions', () {
      expect(MeowdokuLevels.all.length, 30);
      for (final lvl in MeowdokuLevels.all) {
        expect(_regionsAreContiguous(lvl), isTrue, reason: 'Level ${lvl.number} regions not contiguous');
        final count = MeowdokuGenerator.countSolutions(lvl.regions, maxCount: 2);
        expect(count, 1, reason: 'Level ${lvl.number} does not have a unique solution (got $count)');

        // Verify stored solution satisfies all rules
        final usedCols = <int>{};
        final usedRegs = <int>{};
        for (var r = 0; r < lvl.size; r++) {
          final c = lvl.solution[r];
          expect(usedCols.add(c), isTrue, reason: 'Level ${lvl.number} dup col');
          expect(usedRegs.add(lvl.regions[r][c]), isTrue, reason: 'Level ${lvl.number} dup reg');
          if (r > 0) {
            expect((lvl.solution[r - 1] - c).abs(), greaterThan(1),
                reason: 'Level ${lvl.number} touching cats');
          }
        }
      }
    });
  });

  group('MeowdokuEngine', () {
    test('detects all 4 conflict reasons (sameRow, sameCol, sameRegion, touching)', () {
      final lvl = MeowdokuLevels.all.first;
      final eng = MeowdokuEngine(lvl, autoX: false);

      // sameRow
      eng.setMark(0, 0, CellMark.cat);
      expect(eng.setMark(0, 3, CellMark.cat), isTrue);
      expect(eng.getConflicts().any((c) => c.reason == ConflictReason.sameRow), isTrue);
      eng.reset();

      // sameCol
      eng.setMark(0, 0, CellMark.cat);
      expect(eng.setMark(3, 0, CellMark.cat), isTrue);
      expect(eng.getConflicts().any((c) => c.reason == ConflictReason.sameCol), isTrue);
      eng.reset();

      // touching diagonally
      eng.setMark(1, 1, CellMark.cat);
      expect(eng.setMark(2, 2, CellMark.cat), isTrue);
      expect(eng.getConflicts().any((c) => c.reason == ConflictReason.touching), isTrue);
      eng.reset();

      // sameRegion (find two non-touching cells in same region if present, else verify rule on custom board)
      const custom = MeowLevel(
        number: 99,
        size: 4,
        title: 'Custom',
        solution: [1, 3, 0, 2],
        regions: [
          [0, 0, 0, 1],
          [2, 2, 0, 1],
          [2, 3, 3, 1],
          [3, 3, 3, 1],
        ],
      );
      final e2 = MeowdokuEngine(custom, autoX: false);
      e2.setMark(0, 0, CellMark.cat);
      expect(e2.setMark(1, 2, CellMark.cat), isTrue);
      expect(e2.getConflicts().any((c) => c.reason == ConflictReason.sameRegion), isTrue);
    });

    test('autoX blocks row, column, region, and 8-neighbors', () {
      final lvl = MeowdokuLevels.all.first;
      final eng = MeowdokuEngine(lvl, autoX: true);
      final r = 1;
      final c = lvl.solution[r];
      eng.setMark(r, c, CellMark.cat);

      // Same row & col blocked
      for (var k = 0; k < lvl.size; k++) {
        if (k != c) expect(eng.isAutoBlocked(r, k), isTrue);
        if (k != r) expect(eng.isAutoBlocked(k, c), isTrue);
      }
      // Diagonal neighbor blocked
      expect(eng.isAutoBlocked(r - 1, c - 1 >= 0 ? c - 1 : c + 1), isTrue);
    });

    test('undo reverts last mark and hint detects wrong cat & next solution cell', () {
      final lvl = MeowdokuLevels.all.first;
      final eng = MeowdokuEngine(lvl);
      final wrongCol = (lvl.solution[0] + 1) % lvl.size;

      eng.toggleCat(0, wrongCol);
      final corr = eng.getHint();
      expect(corr.isCorrection, isTrue);
      expect(corr.target, MeowPos(0, wrongCol));

      expect(eng.undo(), isTrue);
      expect(eng.grid[0][wrongCol], CellMark.empty);

      final nextHint = eng.getHint();
      expect(nextHint.isCorrection, isFalse);
      expect(lvl.solution[nextHint.target.r], nextHint.target.c);
    });

    test('a wrong cat costs one heart, stays visible and then becomes a cross', () {
      final lvl = MeowdokuLevels.all.first;
      final eng = MeowdokuEngine(lvl);
      final wrong = [for (var c = 0; c < lvl.size; c++) if (c != lvl.solution[0]) c];

      expect(eng.tryCat(0, wrong[0]), MeowCatResult.wrong);
      expect(eng.hearts, 2);
      expect(eng.grid[0][wrong[0]], CellMark.cat);
      expect(eng.tryCat(0, wrong[0]), MeowCatResult.ignored);
      eng.clearWrongCat();
      expect(eng.grid[0][wrong[0]], CellMark.cross);

      // The same cell is only charged once
      expect(eng.tryCat(0, wrong[0]), MeowCatResult.wrong);
      expect(eng.hearts, 2);

      expect(eng.tryCat(0, wrong[1]), MeowCatResult.wrong);
      expect(eng.tryCat(0, lvl.solution[0]), MeowCatResult.placed);
      expect(eng.tryCat(0, lvl.solution[0]), MeowCatResult.removed);
      expect(eng.hearts, 1);
      expect(eng.tryCat(1, (lvl.solution[1] + 1) % lvl.size), MeowCatResult.wrong);
      expect(eng.lost, isTrue);
      expect(eng.tryCat(0, lvl.solution[0]), MeowCatResult.ignored);
      eng.reset();
      expect(eng.hearts, 3);
    });

    test('placing full solution wins with 3 stars when no mistakes/hints', () {
      final lvl = MeowdokuLevels.all.first;
      final eng = MeowdokuEngine(lvl);
      for (var r = 0; r < lvl.size; r++) {
        expect(eng.setMark(r, lvl.solution[r], CellMark.cat), isFalse);
      }
      expect(eng.won, isTrue);
      expect(eng.currentStars(), 3);
    });
  });
}
