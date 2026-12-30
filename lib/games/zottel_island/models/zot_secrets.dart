import 'zot_area.dart';
import 'zot_save.dart';
import 'zot_species.dart';

/// The little games in the stones all over the island.
enum ZotPuzzle {
  memory('Paare finden'),
  shadow('Wem gehört der Schatten?'),
  melody('Nachsingen'),
  pipes('Wasser marsch');

  final String label;
  const ZotPuzzle(this.label);
}

enum SecretKind { dig, gate, puzzle, cave }

/// Something to discover on the map. [need]: only a friend of this element
/// can clear the way.
class ZotSecret {
  final String id;
  final SecretKind kind;
  final double x, y;
  final ZotElement? need;
  final ZotTreasure? gift;
  final int berries, apples;
  final ZotPuzzle? puzzle;
  final int level; // of the puzzle, 1 to 3
  const ZotSecret(this.id, this.kind, this.x, this.y, {this.need, this.gift, this.berries = 0, this.apples = 0, this.puzzle, this.level = 1});

  /// Things that stand in the way; a glitter in the ground does not.
  bool get solid => kind != SecretKind.dig;

  static List<ZotSecret> of(ZotArea a) => _all[a.id]!;

  /// Done and all there are in an area and its cave.
  static (int, int) progress(ZotSave s, int area) {
    final list = [..._all[ZotArea.all[area].id]!, ..._all[ZotArea.caves[area].id]!];
    return (list.where((x) => s.found.contains(x.id)).length, list.length);
  }

  static const Map<String, List<ZotSecret>> _all = {
    'meadow': [
      ZotSecret('m_dig1', SecretKind.dig, 3.2, 14.0, gift: ZotTreasure.boots),
      ZotSecret('m_dig2', SecretKind.dig, 22.4, 2.4, berries: 8, apples: 2),
      ZotSecret('m_gate', SecretKind.gate, 29.4, 14.6, need: ZotElement.water, gift: ZotTreasure.basket),
      ZotSecret('m_puzzle1', SecretKind.puzzle, 10.0, 7.4, puzzle: ZotPuzzle.memory, berries: 8),
      ZotSecret('m_puzzle2', SecretKind.puzzle, 27.8, 5.8, puzzle: ZotPuzzle.shadow, berries: 8, apples: 1),
      ZotSecret('m_cave', SecretKind.cave, 17.4, 2.9, need: ZotElement.fire),
    ],
    'cave0': [
      ZotSecret('c0_dig', SecretKind.dig, 10.4, 5.6, berries: 10, apples: 1),
      ZotSecret('c0_puzzle', SecretKind.puzzle, 23.0, 5.0, puzzle: ZotPuzzle.melody, gift: ZotTreasure.spoon),
    ],
    'beach': [
      ZotSecret('b_dig1', SecretKind.dig, 3.8, 14.2, gift: ZotTreasure.bag),
      ZotSecret('b_dig2', SecretKind.dig, 26.8, 3.0, berries: 12, apples: 2),
      ZotSecret('b_gate', SecretKind.gate, 34.6, 14.2, need: ZotElement.leaf, gift: ZotTreasure.wand),
      ZotSecret('b_puzzle1', SecretKind.puzzle, 10.4, 7.6, puzzle: ZotPuzzle.pipes, berries: 12),
      ZotSecret('b_puzzle2', SecretKind.puzzle, 29.6, 7.8, puzzle: ZotPuzzle.memory, level: 2, berries: 12, apples: 1),
      ZotSecret('b_cave', SecretKind.cave, 21.0, 2.9, need: ZotElement.fire),
    ],
    'cave1': [
      ZotSecret('c1_dig', SecretKind.dig, 4.4, 11.4, berries: 15, apples: 1),
      ZotSecret('c1_puzzle', SecretKind.puzzle, 23.0, 5.0, puzzle: ZotPuzzle.shadow, level: 2, gift: ZotTreasure.lens),
    ],
    'volcano': [
      ZotSecret('v_dig1', SecretKind.dig, 3.8, 12.0, gift: ZotTreasure.stone),
      ZotSecret('v_dig2', SecretKind.dig, 35.6, 14.6, berries: 18, apples: 3),
      ZotSecret('v_gate', SecretKind.gate, 25.8, 12.2, need: ZotElement.leaf, gift: ZotTreasure.coin),
      ZotSecret('v_puzzle1', SecretKind.puzzle, 14.5, 10.3, puzzle: ZotPuzzle.melody, level: 2, berries: 18),
      ZotSecret('v_puzzle2', SecretKind.puzzle, 34.0, 6.2, puzzle: ZotPuzzle.pipes, level: 2, berries: 18, apples: 1),
      ZotSecret('v_cave', SecretKind.cave, 16.6, 2.9, need: ZotElement.water),
    ],
    'cave2': [
      ZotSecret('c2_dig', SecretKind.dig, 10.6, 5.6, berries: 20, apples: 2),
      ZotSecret('c2_puzzle', SecretKind.puzzle, 23.0, 5.0, puzzle: ZotPuzzle.pipes, level: 3, gift: ZotTreasure.crown),
    ],
  };
}
