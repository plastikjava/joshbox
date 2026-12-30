import 'zot_save.dart';
import 'zot_species.dart';

/// Little goals with a present. The picture shows what to do, the dots how
/// far it is, and the text is only for those who can read.
class ZotTask {
  final String id, text;
  final TaskSign sign;
  final int goal, berries, apples;
  final int Function(ZotSave) _have;
  const ZotTask(this.id, this.sign, this.text, this.goal, this._have, {this.berries = 5, this.apples = 0});

  int have(ZotSave s) => _have(s).clamp(0, goal);
  bool done(ZotSave s) => _have(s) >= goal;
  bool open(ZotSave s) => done(s) && !s.rewarded.contains(id);

  /// Hands out the present once.
  bool take(ZotSave s) {
    if (!open(s)) return false;
    s
      ..rewarded.add(id)
      ..berries += berries
      ..apples = (s.apples + apples).clamp(0, s.maxApples);
    return true;
  }

  static int _friends(ZotSave s) => s.mons.length;
  static int _of(ZotSave s, ZotElement e) => s.mons.keys.where((k) => k.element == e).length;
  static int _grown(ZotSave s) => s.mons.values.where((m) => m.kind.grown).length;
  static int _last(ZotSave s) => s.mons.values.where((m) => m.kind.stage == 2).length;
  static int _puzzles(ZotSave s) => s.count('puzzle');
  static int _caves(ZotSave s) => s.known.where((k) => k.startsWith('area:cave')).length;
  static int _best(ZotSave s) => s.mons.values.fold(0, (a, m) => a > m.level ? a : m.level);

  static final List<ZotTask> all = [
    ZotTask('friends3', TaskSign.friends, 'Fange 3 verschiedene Zottel.', 3, _friends, apples: 2),
    ZotTask('fed10', TaskSign.berry, 'Füttere 10 Beeren.', 10, (s) => s.count('fed'), berries: 8),
    ZotTask('strong10', TaskSign.strong, 'Triff 10-mal mit einem Element, das gut passt.', 10, (s) => s.count('strong'), berries: 8),
    ZotTask('trick5', TaskSign.trick, 'Benutze 5-mal einen Trick.', 5, (s) => s.count('trick'), apples: 2),
    ZotTask('grown1', TaskSign.egg, 'Lass ein Zottel groß werden.', 1, _grown, berries: 10),
    ZotTask('charm1', TaskSign.chest, 'Finde eine Schatzkiste.', 1, (s) => s.charms.length, berries: 8),
    ZotTask('treasure1', TaskSign.treasure, 'Finde einen Schatz.', 1, (s) => s.treasures.length, berries: 10),
    ZotTask('puzzle1', TaskSign.puzzle, 'Löse ein Rätsel.', 1, _puzzles, apples: 2),
    ZotTask('stump', TaskSign.stump, 'Besiege Brummstumpf.', 1, (s) => s.winsOver(ZotBoss.stump), berries: 15),
    ZotTask('cave1', TaskSign.cave, 'Entdecke eine geheime Höhle.', 1, _caves, berries: 15),
    ZotTask('water3', TaskSign.water, 'Sammle 3 Wasser-Zottel.', 3, (s) => _of(s, ZotElement.water), berries: 12),
    ZotTask('friends8', TaskSign.friends, 'Fange 8 verschiedene Zottel.', 8, _friends, berries: 15, apples: 2),
    ZotTask('trick30', TaskSign.trick, 'Benutze 30-mal einen Trick.', 30, (s) => s.count('trick'), berries: 15),
    ZotTask('kraken', TaskSign.kraken, 'Besiege Brüllarm.', 1, (s) => s.winsOver(ZotBoss.kraken), berries: 25),
    ZotTask('fire4', TaskSign.fire, 'Sammle 4 Feuer-Zottel.', 4, (s) => _of(s, ZotElement.fire), berries: 20),
    ZotTask('puzzle5', TaskSign.puzzle, 'Löse 5 Rätsel.', 5, _puzzles, berries: 20),
    ZotTask('grown5', TaskSign.egg, 'Lass 5 Zottel groß werden.', 5, _grown, berries: 25),
    ZotTask('level25', TaskSign.level, 'Bring ein Zottel auf Stufe 25.', 25, _best, berries: 20),
    ZotTask('charm6', TaskSign.chest, 'Finde alle 6 Schatzkisten.', 6, (s) => s.charms.length, berries: 30),
    ZotTask('volcano', TaskSign.volcano, 'Besiege Grollberg.', 1, (s) => s.winsOver(ZotBoss.volcano), berries: 40),
    ZotTask('last1', TaskSign.last, 'Lass ein Zottel seine letzte Stufe erreichen.', 1, _last, berries: 30),
    ZotTask('cave3', TaskSign.cave, 'Entdecke alle 3 Höhlen.', 3, _caves, berries: 30),
    ZotTask('treasure9', TaskSign.treasure, 'Finde alle 9 Schätze.', 9, (s) => s.treasures.length, berries: 50),
    ZotTask('friends15', TaskSign.friends, 'Fange alle 15 Zottel.', 15, _friends, berries: 40),
    ZotTask('strong100', TaskSign.strong, 'Triff 100-mal mit einem Element, das gut passt.', 100, (s) => s.count('strong'), berries: 30),
    ZotTask('grown15', TaskSign.egg, 'Lass alle 15 Zottel groß werden.', 15, _grown, berries: 60),
    ZotTask('last15', TaskSign.last, 'Bring alle 15 Zottel auf die letzte Stufe.', 15, _last, berries: 99),
    ZotTask('level50', TaskSign.level, 'Bring ein Zottel auf Stufe 50.', 50, _best, berries: 60),
  ];

  /// The next three goals and every present that waits.
  static List<ZotTask> current(ZotSave s) {
    final left = all.where((t) => !s.rewarded.contains(t.id)).toList();
    return [...left.where((t) => t.done(s)), ...left.where((t) => !t.done(s)).take(3)];
  }
}

enum TaskSign { friends, berry, strong, trick, egg, chest, stump, kraken, volcano, water, fire, level, treasure, puzzle, cave, last }
