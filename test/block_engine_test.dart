import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:joshbox/core/app_state.dart';
import 'package:joshbox/core/sound_service.dart';
import 'package:joshbox/games/block_blast/logic/block_engine.dart';
import 'package:joshbox/games/block_blast/models/block_levels.dart';
import 'package:joshbox/games/block_blast/models/block_types.dart';
import 'package:joshbox/games/block_blast/rendering/block_blast_painter.dart';
import 'package:joshbox/games/block_blast/ui/block_blast_game_screen.dart';

void main() {
  group('BlockLevels', () {
    test('all 25 adventure levels have valid 8x8 boards and reachable targets', () {
      expect(BlockLevels.all.length, 25);
      for (final lvl in BlockLevels.all) {
        expect(lvl.initialBoard.length, 8, reason: 'Level ${lvl.number} rows');
        var gemCount = 0;
        for (final row in lvl.initialBoard) {
          expect(row.length, 8, reason: 'Level ${lvl.number} cols');
          for (var i = 0; i < row.length; i++) {
            if (row[i] == '*') gemCount++;
          }
        }
        if (lvl.goalType == BlockGoalType.collectGems) {
          expect(gemCount, greaterThanOrEqualTo(lvl.target),
              reason: 'Level ${lvl.number} has fewer gems ($gemCount) than target (${lvl.target})');
        }
      }
    });
  });

  group('BlockEngine', () {
    test('places piece and clears simultaneous row + column with previewClear', () {
      final eng = BlockEngine(BlockLevels.classic(), rng: Random(1));
      // Fill row 3 except col 3, and col 3 except row 3
      for (var i = 0; i < 8; i++) {
        if (i != 3) {
          eng.board[3][i] = const BlockCell(colorIndex: 1);
          eng.board[i][3] = const BlockCell(colorIndex: 2);
        }
      }
      const single = BlockPiece(id: 99, cells: [BlockOffset(0, 0)], colorIndex: 4);
      eng.tray[0] = single;

      final preview = eng.previewClear(single, 3, 3);
      expect(preview.rows, {3});
      expect(preview.cols, {3});

      final res = eng.placePiece(0, 3, 3);
      expect(res.valid, isTrue);
      expect(res.clearedRows, [3]);
      expect(res.clearedCols, [3]);
      expect(res.perfectClear, isTrue); // entire board cleared!
      expect(res.streak, 1);
      // 10 placement + 2*2*100*1 (400) + 500 perfect clear = 910
      expect(res.pointsEarned, 910);
      expect(eng.board[3][3], isNull);
    });

    test('streak resets after 3 non-clearing placements', () {
      final eng = BlockEngine(BlockLevels.classic(), rng: Random(2));
      for (var c = 0; c < 7; c++) {
        eng.board[0][c] = const BlockCell(colorIndex: 0);
      }
      eng.tray = [
        const BlockPiece(id: 1, cells: [BlockOffset(0, 0)], colorIndex: 1),
        const BlockPiece(id: 2, cells: [BlockOffset(0, 0)], colorIndex: 1),
        const BlockPiece(id: 3, cells: [BlockOffset(0, 0)], colorIndex: 1),
      ];

      expect(eng.placePiece(0, 0, 7).streak, 1);
      expect(eng.placePiece(1, 5, 0).streak, 1); // 1st miss
      expect(eng.placePiece(2, 5, 2).streak, 1); // 2nd miss
      eng.tray[0] = const BlockPiece(id: 4, cells: [BlockOffset(0, 0)], colorIndex: 1);
      expect(eng.placePiece(0, 5, 4).streak, 0); // 3rd miss resets streak
    });

    test('adventure gem collection wins when target reached', () {
      final lvl = BlockLevels.all.first; // Level 1: collect 3 gems
      final eng = BlockEngine(lvl, rng: Random(3));
      eng.gemsCollected = lvl.target - 1;
      for (var c = 0; c < 7; c++) {
        eng.board[7][c] = BlockCell(colorIndex: 0, hasGem: c == 0);
      }
      eng.tray[0] = const BlockPiece(id: 50, cells: [BlockOffset(0, 0)], colorIndex: 2);
      final res = eng.placePiece(0, 7, 7);
      expect(res.valid, isTrue);
      expect(res.gemsCollected, 1);
      expect(res.won, isTrue);
      expect(eng.won, isTrue);
    });

    test('bomb clears 3x3 area and free bomb recharges every 10 lines', () {
      final eng = BlockEngine(BlockLevels.classic(), rng: Random(4));
      eng.board[4][4] = const BlockCell(colorIndex: 1);
      eng.board[3][3] = const BlockCell(colorIndex: 2);
      eng.board[5][5] = const BlockCell(colorIndex: 3);
      final bBefore = eng.bombsLeft;
      final bombRes = eng.useBomb(4, 4);
      expect(bombRes.valid, isTrue);
      expect(eng.bombsLeft, bBefore - 1);
      expect(eng.board[4][4], isNull);
      expect(eng.board[3][3], isNull);
      expect(eng.board[5][5], isNull);

      // Recharge test
      eng.totalLinesCleared = 9;
      for (var c = 0; c < 7; c++) {
        eng.board[0][c] = const BlockCell(colorIndex: 0);
      }
      eng.tray[0] = const BlockPiece(id: 77, cells: [BlockOffset(0, 0)], colorIndex: 0);
      final rechargeRes = eng.placePiece(0, 0, 7);
      expect(rechargeRes.rewardedBomb, isTrue);
      expect(eng.bombsLeft, bBefore);
    });

    test('reroll replaces tray and gameOver triggers when board is full and no helpers remain', () {
      final eng = BlockEngine(BlockLevels.classic(), rng: Random(5));
      expect(eng.useReroll(), isTrue);
      expect(eng.rerollsLeft, 0);

      // Fill board in a checkerboard pattern: no line is complete, and no 1x2 fits anywhere.
      for (var r = 0; r < 8; r++) {
        for (var c = 0; c < 8; c++) {
          eng.board[r][c] = (r + c).isEven ? const BlockCell(colorIndex: 0) : null;
        }
      }
      // Make (0,1) the only empty cell that isn't adjacent to another empty cell after filling (no, checkerboard already has NO two adjacent empty cells!)
      // Use a 1x1 at (0,1) and a 1x2 that cannot fit anywhere on a checkerboard:
      eng.bombsLeft = 0;
      eng.rerollsLeft = 0;
      eng.tray = [
        const BlockPiece(id: 80, cells: [BlockOffset(0, 0)], colorIndex: 1),
        const BlockPiece(id: 81, cells: [BlockOffset(0, 0), BlockOffset(0, 1)], colorIndex: 2),
        null,
      ];
      expect(eng.canPlaceAnywhere(eng.tray[1]!), isFalse);
      final res = eng.placePiece(0, 0, 1);
      expect(res.valid, isTrue);
      expect(res.gameOver, isTrue);
      expect(eng.gameOver, isTrue);
    });
  });

  group('BlockBlastGameScreen layout', () {
    testWidgets('tray preview pieces expand to full size on tablet landscape (1200x720)',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final appState = AppState();
      final sound = SoundService(appState);

      await tester.pumpWidget(
        MaterialApp(
          home: BlockBlastGameScreen(
            appState: appState,
            sound: sound,
            level: BlockLevels.classic(),
          ),
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);

      final previewFinder = find.byWidgetPredicate(
        (w) => w is CustomPaint && w.painter is BlockPiecePreviewPainter,
      );
      expect(previewFinder, findsNWidgets(3));
      for (final element in previewFinder.evaluate()) {
        final box = element.renderObject as RenderBox;
        expect(box.size.width, greaterThanOrEqualTo(180));
        expect(box.size.height, greaterThanOrEqualTo(120));
      }
    });

    testWidgets('renders without overflow on phone landscape (900x412)', (tester) async {
      tester.view.physicalSize = const Size(900, 412);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final appState = AppState();
      final sound = SoundService(appState);

      await tester.pumpWidget(
        MaterialApp(
          home: BlockBlastGameScreen(
            appState: appState,
            sound: sound,
            level: BlockLevels.classic(),
          ),
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
    });
  });
}
