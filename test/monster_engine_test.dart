import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:joshbox/games/monster_blast/logic/monster_engine.dart';
import 'package:joshbox/games/monster_blast/models/monster_levels.dart';
import 'package:joshbox/games/monster_blast/models/monster_types.dart';

const _plain = MonsterLevel(number: 0, size: 6, colors: 3, moves: 20, collect: [99]);

/// Fills the board from a drawing: 0-9 cubes, C crate, B balloon, K chick, > rocket, ^ rocket, o bomb, * rainbow.
MonsterEngine _board(List<String> rows, {MonsterLevel level = _plain}) {
  final e = MonsterEngine(level, seed: 1);
  var id = 1000;
  for (final (r, row) in rows.indexed) {
    for (final (c, ch) in row.split('').indexed) {
      e.grid[r][c] = switch (ch) {
        'C' => MonsterPiece(id++, PieceKind.crate),
        'D' => MonsterPiece(id++, PieceKind.crate, hp: 2),
        'B' => MonsterPiece(id++, PieceKind.balloon),
        'K' => MonsterPiece(id++, PieceKind.chick),
        '>' => MonsterPiece(id++, PieceKind.rocketH),
        '^' => MonsterPiece(id++, PieceKind.rocketV),
        'o' => MonsterPiece(id++, PieceKind.bomb),
        '*' => MonsterPiece(id++, PieceKind.rainbow),
        _ => MonsterPiece(id++, PieceKind.cube, color: int.parse(ch)),
      };
    }
  }
  return e;
}

const _mixed = ['012012', '120120', '201201', '012012', '120120', '201201'];

List<String> _with(Map<int, String> rows) => [for (var r = 0; r < 6; r++) rows[r] ?? _mixed[r]];

void main() {
  test('single cubes cannot be blasted and cost no move', () {
    final e = _board(_mixed);
    expect(e.tap(0, 0), isNull);
    expect(e.moves, 20);
  });

  test('group size decides about the booster', () {
    for (final (row, n, kinds) in [
      ('001212', 2, <PieceKind>{}),
      ('000001', 5, {PieceKind.rocketH, PieceKind.rocketV}),
    ]) {
      final e = _board(_with({0: row, 1: '121212'}));
      final result = e.tap(0, 0)!;
      expect(result.removed.length, n);
      expect(kinds.isEmpty ? result.created : kinds.contains(result.created?.kind), kinds.isEmpty ? isNull : isTrue);
      expect(e.moves, 19);
    }
    expect(MonsterEngine.boosterFor(7), PieceKind.bomb);
    expect(MonsterEngine.boosterFor(9), PieceKind.rainbow);
  });

  test('rocket clears the row, bomb 3x3, and they set each other off', () {
    expect(_board(_with({3: '>12012'})).tap(3, 0)!.removed.length, 6);
    expect(_board(_with({3: '01o012'})).tap(3, 2)!.removed.length, 9);
    // The rocket reaches a bomb: row (6) + the rest of the bomb's 3x3 (6)
    expect(_board(_with({3: '>120o2'})).tap(3, 0)!.removed.length, 12);
    // Two rockets side by side make a cross
    expect(_board(_with({3: '>^2012'})).tap(3, 0)!.removed.length, 11);
  });

  test('rainbow ball takes one color, two of them take everything but chicks', () {
    final e = _board(_with({3: '*12012'}));
    final zeros = e.grid.expand((r) => r).where((p) => p!.isCube && p.color == 0).length;
    expect(e.tap(3, 0)!.removed.length, zeros + 1);
    expect(_board(_with({3: '**K012'})).tap(3, 0)!.removed.length, 35);
  });

  test('crates and balloons react to neighbours, strong crates need two hits', () {
    final e = _board(_with({3: '00C012', 4: 'BD0120'}));
    final result = e.tap(3, 0)!;
    expect(result.removed.map((x) => x.piece.kind), containsAll([PieceKind.crate, PieceKind.balloon]));
    expect(e.grid[4][1]!.kind, PieceKind.crate);
    expect(e.grid[4][1]!.hp, 1);
  });

  test('crates stay in the air, chicks are rescued at the bottom', () {
    final e = _board(_with({2: 'C01201', 4: '1K0120', 5: '200201'}));
    e.tap(5, 1);
    e.settle();
    expect(e.rescued.single.piece.kind, PieceKind.chick);
    expect(e.grid[2][0]!.kind, PieceKind.crate);
    expect(e.grid.expand((r) => r).where((p) => p == null), isEmpty);
  });

  test('all levels can be won by a clumsy player, mostly with moves to spare', () {
    for (final level in MonsterLevels.all) {
      var wins = 0;
      for (var seed = 0; seed < 40; seed++) {
        final rng = Random(seed);
        final e = MonsterEngine(level, seed: seed + 5000);
        expect(e.goals, isNotEmpty);
        while (!e.won) {
          if (e.lost) {
            if (e.usedExtraMoves) break;
            e.addExtraMoves();
          }
          expect(e.hasMove, isTrue);
          var t = e.suggest();
          if (rng.nextDouble() > 0.35) {
            final all = <Cell>[
              for (var r = 0; r < level.size; r++)
                for (var c = 0; c < level.size; c++)
                  if (e.grid[r][c] case final p? when p.isBooster || e.group(r, c).length > 1) (r: r, c: c),
            ];
            t = all[rng.nextInt(all.length)];
          }
          expect(e.tap(t.r, t.c), isNotNull);
          final spawned = e.settle();
          for (final s in spawned) {
            expect(identical(e.grid[s.at.r][s.at.c], s.piece) || e.shuffled, isTrue);
          }
        }
        if (e.won) wins++;
      }
      expect(wins, greaterThan(26), reason: 'level ${level.number}');
    }
  });
}
