import 'monster_types.dart';

/// Moves are balanced with the simulation in test/monster_engine_test.dart.
class MonsterLevels {
  static const int perWorld = 10;

  static const List<MonsterLevel> all = [
    // 1-10: one new thing at a time
    MonsterLevel(number: 1, size: 6, colors: 3, moves: 13, collect: [20]),
    MonsterLevel(number: 2, size: 6, colors: 3, moves: 13, collect: [18, 18]),
    MonsterLevel(number: 3, size: 7, colors: 4, moves: 26, collect: [20, 20]),
    MonsterLevel(number: 4, size: 7, colors: 4, moves: 26, crates: CrateShape.floor),
    MonsterLevel(number: 5, size: 7, colors: 4, moves: 18, balloons: 8),
    MonsterLevel(number: 6, size: 7, colors: 4, moves: 33, collect: [0, 25], crates: CrateShape.walls),
    MonsterLevel(number: 7, size: 7, colors: 4, moves: 36, chicks: 2),
    MonsterLevel(number: 8, size: 7, colors: 4, moves: 28, collect: [0, 0, 25], balloons: 8),
    MonsterLevel(number: 9, size: 7, colors: 4, moves: 33, crates: CrateShape.block, chicks: 1),
    MonsterLevel(number: 10, size: 8, colors: 4, moves: 43, collect: [30, 0, 0, 30], crates: CrateShape.pyramid),
    // 11-20: combinations
    MonsterLevel(number: 11, size: 8, colors: 4, moves: 47, chicks: 3, balloons: 6),
    MonsterLevel(number: 12, size: 8, colors: 4, moves: 40, crates: CrateShape.twoFloors),
    MonsterLevel(number: 13, size: 8, colors: 5, moves: 41, collect: [25, 0, 0, 0, 25]),
    MonsterLevel(number: 14, size: 8, colors: 4, moves: 45, crates: CrateShape.columns, chicks: 2),
    MonsterLevel(number: 15, size: 8, colors: 4, moves: 30, balloons: 14),
    MonsterLevel(number: 16, size: 8, colors: 4, moves: 30, crates: CrateShape.shelf, collect: [0, 30]),
    MonsterLevel(number: 17, size: 8, colors: 5, moves: 37, collect: [20, 20, 20]),
    MonsterLevel(number: 18, size: 8, colors: 4, moves: 45, crates: CrateShape.floor, crateHp: 2),
    MonsterLevel(number: 19, size: 7, colors: 4, moves: 45, chicks: 3, collect: [0, 0, 20]),
    MonsterLevel(number: 20, size: 8, colors: 4, moves: 58, crates: CrateShape.walls, crateHp: 2, balloons: 8),
    // 21-30: the big party
    MonsterLevel(number: 21, size: 8, colors: 5, moves: 50, crates: CrateShape.block, collect: [0, 0, 30]),
    MonsterLevel(number: 22, size: 7, colors: 4, moves: 45, crates: CrateShape.pyramid, chicks: 1),
    MonsterLevel(number: 23, size: 8, colors: 5, moves: 50, balloons: 12, collect: [0, 0, 0, 30]),
    MonsterLevel(number: 24, size: 8, colors: 4, moves: 38, crates: CrateShape.columns, balloons: 8),
    MonsterLevel(number: 25, size: 8, colors: 4, moves: 47, crates: CrateShape.shelf, chicks: 2),
    MonsterLevel(number: 26, size: 8, colors: 5, moves: 37, collect: [18, 18, 18, 18, 18]),
    MonsterLevel(number: 27, size: 8, colors: 4, moves: 43, crates: CrateShape.twoFloors, balloons: 8),
    MonsterLevel(number: 28, size: 8, colors: 4, moves: 51, crates: CrateShape.walls, crateHp: 2, collect: [0, 0, 0, 30]),
    MonsterLevel(number: 29, size: 8, colors: 5, moves: 52, crates: CrateShape.block, crateHp: 2, balloons: 10),
    MonsterLevel(number: 30, size: 8, colors: 4, moves: 61, crates: CrateShape.pyramid, chicks: 2, balloons: 6, collect: [25]),
  ];
}
