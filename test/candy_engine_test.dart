import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:joshbox/games/candy_pop/logic/candy_engine.dart';
import 'package:joshbox/games/candy_pop/models/candy_levels.dart';
import 'package:joshbox/games/candy_pop/models/candy_types.dart';

void _setBoard(CandyEngine engine, List<List<GemColor>> grid) {
  var id = 1000;
  for (var r = 0; r < grid.length; r++) {
    for (var c = 0; c < grid[r].length; c++) {
      engine.board[r][c] = CandyTile(id: id++, color: grid[r][c], row: r, col: c);
    }
  }
}

void main() {
  group('CandyEngine', () {
    test('board initializes with valid move and no pre-existing 3-matches', () {
      final eng = CandyEngine(CandyLevels.all.first, rng: Random(123));
      expect(eng.hasValidMoves(), isTrue);

      for (var r = 0; r < eng.level.rows; r++) {
        for (var c = 0; c < eng.level.cols - 2; c++) {
          final a = eng.board[r][c]!.color;
          final b = eng.board[r][c + 1]!.color;
          final d = eng.board[r][c + 2]!.color;
          expect(a == b && b == d, isFalse, reason: 'Initial horizontal match at ($r,$c)');
        }
      }
      for (var c = 0; c < eng.level.cols; c++) {
        for (var r = 0; r < eng.level.rows - 2; r++) {
          final a = eng.board[r][c]!.color;
          final b = eng.board[r + 1][c]!.color;
          final d = eng.board[r + 2][c]!.color;
          expect(a == b && b == d, isFalse, reason: 'Initial vertical match at ($r,$c)');
        }
      }
    });

    test('4-in-a-row creates a striped special gem', () {
      final lvl = CandyLevels.all.first; // 6x6
      final eng = CandyEngine(lvl, rng: Random(1));
      const r = GemColor.red;
      const b = GemColor.blue;
      const g = GemColor.green;
      const y = GemColor.yellow;
      const p = GemColor.purple;
      _setBoard(eng, [
        [b, g, y, p, b, g],
        [g, r, r, b, r, y],
        [y, p, b, r, g, b],
        [p, g, y, p, b, g],
        [b, y, g, b, p, y],
        [g, b, p, y, g, b],
      ]);

      final res = eng.trySwap(const GridPos(1, 3), const GridPos(2, 3));
      expect(res.valid, isTrue);
      expect(res.steps.first.createdSpecials.length, 1);
      expect(res.steps.first.createdSpecials.first.special, SpecialType.stripedH);
    });

    test('5-in-a-row creates a rainbow special gem', () {
      final lvl = CandyLevels.all.first; // 6x6
      final eng = CandyEngine(lvl, rng: Random(2));
      const r = GemColor.red;
      const b = GemColor.blue;
      const g = GemColor.green;
      const y = GemColor.yellow;
      const p = GemColor.purple;
      _setBoard(eng, [
        [b, g, y, p, b, g],
        [r, r, b, r, r, y],
        [y, p, r, g, b, p],
        [p, g, y, p, b, g],
        [b, y, g, b, p, y],
        [g, b, p, y, g, b],
      ]);

      final res = eng.trySwap(const GridPos(1, 2), const GridPos(2, 2));
      expect(res.valid, isTrue);
      expect(
        res.steps.first.createdSpecials.any((cs) => cs.special == SpecialType.rainbow),
        isTrue,
      );
    });

    test('L-shape match creates a bomb special gem', () {
      final lvl = CandyLevels.all.first; // 6x6
      final eng = CandyEngine(lvl, rng: Random(3));
      const r = GemColor.red;
      const b = GemColor.blue;
      const g = GemColor.green;
      const y = GemColor.yellow;
      const p = GemColor.purple;
      _setBoard(eng, [
        [b, g, r, p, b, g],
        [g, p, r, y, b, y],
        [r, r, b, p, g, b],
        [p, g, r, p, b, g],
        [b, y, g, b, p, y],
        [g, b, p, y, g, b],
      ]);

      final res = eng.trySwap(const GridPos(2, 2), const GridPos(3, 2));
      expect(res.valid, isTrue);
      expect(
        res.steps.first.createdSpecials.any((cs) => cs.special == SpecialType.bomb),
        isTrue,
      );
    });

    test('special + special swaps trigger mega clears (rainbow+rainbow, striped+bomb, bomb+bomb)', () {
      final lvl = CandyLevels.all.first;

      // rainbow + rainbow clears entire board (36 tiles)
      final e1 = CandyEngine(lvl, rng: Random(4));
      e1.board[2][2]!.special = SpecialType.rainbow;
      e1.board[2][3]!.special = SpecialType.rainbow;
      final r1 = e1.trySwap(const GridPos(2, 2), const GridPos(2, 3));
      expect(r1.valid, isTrue);
      expect(r1.steps.first.clearedCells.length, 36);

      // striped + bomb clears 3 rows + 3 cols
      final e2 = CandyEngine(lvl, rng: Random(5));
      e2.board[2][2]!.special = SpecialType.stripedH;
      e2.board[2][3]!.special = SpecialType.bomb;
      final r2 = e2.trySwap(const GridPos(2, 2), const GridPos(2, 3));
      expect(r2.valid, isTrue);
      expect(r2.steps.first.beams.length, 6);
      expect(r2.steps.first.bombBursts.length, 1);

      // bomb + bomb clears 5x5 area (25 cells)
      final e3 = CandyEngine(lvl, rng: Random(6));
      e3.board[2][2]!.special = SpecialType.bomb;
      e3.board[2][3]!.special = SpecialType.bomb;
      final r3 = e3.trySwap(const GridPos(2, 2), const GridPos(2, 3));
      expect(r3.valid, isTrue);
      expect(r3.steps.first.clearedCells.length, greaterThanOrEqualTo(25));
    });

    test('treasure reaching bottom row is collected', () {
      final lvl = CandyLevels.all[3]; // Level 4 has treasures
      final eng = CandyEngine(lvl, rng: Random(7));
      // Put a treasure near bottom right above a match
      final rBot = eng.level.rows - 1;
      for (var r = 0; r < eng.level.rows; r++) {
        for (var c = 0; c < eng.level.cols; c++) {
          eng.board[r][c] = CandyTile(
            id: 5000 + r * 10 + c,
            color: GemColor.values[(r * 2 + c) % 4],
            row: r,
            col: c,
          );
        }
      }
      eng.board[rBot - 1][1] = CandyTile(id: 9001, color: GemColor.red, isTreasure: true, row: rBot - 1, col: 1);
      eng.board[rBot][0]!.color = GemColor.purple;
      eng.board[rBot][1]!.color = GemColor.purple;
      eng.board[rBot][2]!.color = GemColor.green;
      eng.board[rBot - 1][2]!.color = GemColor.purple;

      final res = eng.trySwap(GridPos(rBot, 2), GridPos(rBot - 1, 2));
      expect(res.valid, isTrue);
      expect(eng.treasuresCollected, greaterThanOrEqualTo(1));
    });

    test('invalid swap reverts board and keeps movesLeft unchanged', () {
      final eng = CandyEngine(CandyLevels.all.first, rng: Random(8));
      const r = GemColor.red;
      const b = GemColor.blue;
      const g = GemColor.green;
      const y = GemColor.yellow;
      const p = GemColor.purple;
      _setBoard(eng, [
        [r, b, g, y, p, r],
        [g, y, p, r, b, g],
        [p, r, b, g, y, p],
        [b, g, y, p, r, b],
        [y, p, r, b, g, y],
        [r, b, g, y, p, r],
      ]);
      final movesBefore = eng.movesLeft;
      final res = eng.trySwap(const GridPos(0, 0), const GridPos(0, 1));
      expect(res.valid, isFalse);
      expect(eng.movesLeft, movesBefore);
      expect(eng.board[0][0]!.color, r);
      expect(eng.board[0][1]!.color, b);
    });

    test('shuffleBoard restores valid moves', () {
      final eng = CandyEngine(CandyLevels.all.first, rng: Random(9));
      eng.shuffleBoard();
      expect(eng.hasValidMoves(), isTrue);
    });

    test('2x2 square match creates a bomb special gem', () {
      final eng = CandyEngine(CandyLevels.all.first, rng: Random(10));
      const r = GemColor.red;
      const b = GemColor.blue;
      const g = GemColor.green;
      const y = GemColor.yellow;
      const p = GemColor.purple;
      _setBoard(eng, [
        [b, g, y, p, b, g],
        [g, r, r, y, p, y],
        [y, r, b, r, g, b],
        [p, g, y, p, b, g],
        [b, y, g, b, p, y],
        [g, b, p, y, g, b],
      ]);

      final res = eng.trySwap(const GridPos(2, 2), const GridPos(2, 3));
      expect(res.valid, isTrue);
      expect(
        res.steps.first.createdSpecials.any((cs) => cs.special == SpecialType.bomb),
        isTrue,
      );
    });

    test('active boosters clear targets without spending moves', () {
      final eng = CandyEngine(CandyLevels.all.first, rng: Random(11));
      final movesBefore = eng.movesLeft;

      // Bomb (3x3)
      final bCount = eng.boosters[CandyBoosterType.bomb]!;
      final rb = eng.useBooster(CandyBoosterType.bomb, const GridPos(2, 2));
      expect(rb.valid, isTrue);
      expect(eng.movesLeft, movesBefore);
      expect(eng.boosters[CandyBoosterType.bomb], bCount - 1);
      expect(rb.steps.first.bombBursts.isNotEmpty, isTrue);

      // Rocket (cross)
      final rr = eng.useBooster(CandyBoosterType.rocket, const GridPos(3, 3));
      expect(rr.valid, isTrue);
      expect(eng.movesLeft, movesBefore);
      expect(rr.steps.first.beams.length, greaterThanOrEqualTo(2));

      // ColorZap (all matching color)
      final rc = eng.useBooster(CandyBoosterType.colorZap, const GridPos(1, 1));
      expect(rc.valid, isTrue);
      expect(eng.movesLeft, movesBefore);
      expect(rc.steps.first.rainbowTargets.isNotEmpty, isTrue);

      // Hammer (1x1)
      final rh = eng.useBooster(CandyBoosterType.hammer, const GridPos(0, 0));
      expect(rh.valid, isTrue);
      expect(eng.movesLeft, movesBefore);
      expect(rh.steps.first.clearedCells.length, greaterThanOrEqualTo(1));
    });

    test('powerCharge awards free booster after clearing 18+ gems', () {
      final eng = CandyEngine(CandyLevels.all.first, rng: Random(12));
      eng.powerCharge = CandyEngine.powerChargeMax - 2;
      final totalBefore = eng.boosters.values.fold(0, (a, b) => a + b);

      final res = eng.useBooster(CandyBoosterType.bomb, const GridPos(2, 2));
      expect(res.valid, isTrue);
      expect(res.rewardedBooster, isNotNull);
      final totalAfter = eng.boosters.values.fold(0, (a, b) => a + b);
      // Used 1 bomb, gained 1 free booster -> net >= totalBefore
      expect(totalAfter, greaterThanOrEqualTo(totalBefore));
    });
  });
}
