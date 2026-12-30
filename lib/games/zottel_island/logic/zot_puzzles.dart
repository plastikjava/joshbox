import 'dart:math';
import '../models/zot_species.dart';

/// Rules of the little games. Nobody can lose, a mistake only takes time.

class MemoryGame {
  final List<ZotKind> cards;
  final Set<int> done = {};
  final List<int> open = []; // turned over right now, two at most
  MemoryGame(int level, Random r) : cards = _deal(const [3, 5, 6][level - 1], r);

  static List<ZotKind> _deal(int pairs, Random r) {
    final kinds = ([...ZotKind.smallOnes]..shuffle(r)).take(pairs);
    return [...kinds, ...kinds]..shuffle(r);
  }

  bool get solved => done.length == cards.length;
  bool get waits => open.length == 2;

  /// Null: nothing happened. Otherwise whether a pair was found.
  ({bool pair, bool second})? tap(int i) {
    if (waits || done.contains(i) || open.contains(i)) return null;
    open.add(i);
    if (open.length < 2) return (pair: false, second: false);
    final pair = cards[open[0]] == cards[open[1]];
    if (pair) {
      done.addAll(open);
      open.clear();
    }
    return (pair: pair, second: true);
  }

  void close() => open.clear();
}

class ShadowGame {
  final int rounds, choices;
  final Random _r;
  int round = 0;
  late List<ZotKind> options;
  late ZotKind answer;
  final Set<ZotKind> wrong = {};
  ShadowGame(int level, this._r)
      : rounds = level + 2,
        choices = level == 1 ? 3 : 4 {
    _deal();
  }

  void _deal() {
    wrong.clear();
    options = ([...ZotKind.values.where((k) => k.stage < 2)]..shuffle(_r)).fold(<ZotKind>[], (l, k) => l.length < choices && !l.any((o) => o.small == k.small) ? (l..add(k)) : l);
    answer = options[_r.nextInt(choices)];
  }

  bool get solved => round >= rounds;

  bool tap(ZotKind k) {
    if (solved || k != answer) {
      wrong.add(k);
      return false;
    }
    round++;
    return true;
  }

  void next() {
    if (!solved) _deal();
  }
}

/// Listen and sing the same again. Every round has one more note.
class MelodyGame {
  final List<int> notes;
  final int first;
  int length, at = 0; // how much is asked now, and how far the player is
  MelodyGame(int level, Random r)
      : first = 2,
        length = 2,
        notes = _compose(level + 3, r);

  static List<int> _compose(int n, Random r) {
    final out = <int>[];
    while (out.length < n) {
      final k = r.nextInt(4);
      // Never the same three times in a row
      if (out.length < 2 || out[out.length - 1] != k || out[out.length - 2] != k) out.add(k);
    }
    return out;
  }

  bool get solved => length > notes.length;
  int get rounds => notes.length - first + 1;
  int get round => length - first;

  /// True: right. [at] is 0 again when the round is over or after a mistake.
  bool tap(int i) {
    if (solved) return false;
    if (notes[at] != i) {
      at = 0;
      return false;
    }
    if (++at == length) {
      at = 0;
      length++;
    }
    return true;
  }
}

/// Turn the pipes until the water runs from the left to the flower on the right.
class PipesGame {
  final int cols, rows;
  late final List<int> pipes; // open sides: 1 up, 2 right, 4 down, 8 left
  late final int from, to; // rows of the tap and the flower
  late final List<int> way; // cells the maker used
  late final List<int> _solution;

  PipesGame(int level, Random r)
      : cols = const [3, 4, 5][level - 1],
        rows = level == 1 ? 2 : 3 {
    from = r.nextInt(rows);
    to = r.nextInt(rows);
    way = _walk(r);
    _solution = List.filled(cols * rows, 0);
    for (var i = 0; i < way.length; i++) {
      final before = i == 0 ? 8 : _side(way[i], way[i - 1]), after = i == way.length - 1 ? 2 : _side(way[i], way[i + 1]);
      _solution[way[i]] = before | after;
    }
    pipes = [for (final s in _solution) s != 0 ? s : (r.nextBool() ? 5 : 3)];
    do {
      for (var i = 0; i < pipes.length; i++) {
        for (var k = r.nextInt(4); k > 0; k--) {
          pipes[i] = _turned(pipes[i]);
        }
      }
    } while (solved || way.where(isWrong).length < 2);
  }

  static int _turned(int p) => ((p << 1) | (p >> 3)) & 15;
  int _side(int a, int b) => b == a - cols ? 1 : (b == a + 1 ? 2 : (b == a + cols ? 4 : 8));
  int? _next(int i, int side) => switch (side) {
        1 => i >= cols ? i - cols : null,
        2 => i % cols < cols - 1 ? i + 1 : null,
        4 => i < cols * (rows - 1) ? i + cols : null,
        _ => i % cols > 0 ? i - 1 : null,
      };

  List<int> _walk(Random r) {
    while (true) {
      final out = [from * cols], goal = to * cols + cols - 1;
      while (out.last != goal) {
        final free = [for (final s in const [1, 2, 4, 8]) _next(out.last, s)].nonNulls.where((n) => !out.contains(n)).toList();
        if (free.isEmpty) break;
        out.add(free[r.nextInt(free.length)]);
      }
      if (out.last == goal && out.length <= cols * rows - 1) return out;
    }
  }

  void turn(int i) => pipes[i] = _turned(pipes[i]);
  bool isWrong(int i) => way.contains(i) && pipes[i] != _solution[i];

  /// All cells the water reaches, in the order it runs.
  List<int> get wet {
    final start = from * cols;
    if (pipes[start] & 8 == 0) return const [];
    final out = [start];
    for (var q = 0; q < out.length; q++) {
      for (final s in const [1, 2, 4, 8]) {
        if (pipes[out[q]] & s == 0) continue;
        final n = _next(out[q], s);
        if (n != null && !out.contains(n) && pipes[n] & (s <= 2 ? s << 2 : s >> 2) != 0) out.add(n);
      }
    }
    return out;
  }

  bool get solved => wet.contains(to * cols + cols - 1) && pipes[to * cols + cols - 1] & 2 != 0;
}

/// Games with one right answer per round. Wrong ones only turn gray.
abstract class RoundGame {
  final int rounds;
  int round = 0, answer = 0;
  final Set<int> wrong = {};
  RoundGame(this.rounds);

  int get choices;
  void _deal();
  bool get solved => round >= rounds;

  bool tap(int i) {
    if (solved || i != answer) {
      wrong.add(i);
      return false;
    }
    round++;
    return true;
  }

  void next() {
    if (solved) return;
    wrong.clear();
    _deal();
  }
}

List<ZotKind> _some(int n, Random r) => ([for (final k in ZotKind.values) if (k.stage < 2) k]..shuffle(r)).fold(<ZotKind>[], (l, k) => l.length < n && !l.any((o) => o.familyIndex == k.familyIndex) ? (l..add(k)) : l);

/// All look the same but one. Later it is only its face.
class OddGame extends RoundGame {
  final int level;
  final Random _r;
  late ZotKind usual, odd;

  /// Same figure, only sad instead of happy.
  bool get byFace => usual == odd;
  OddGame(this.level, this._r) : super(3) {
    _deal();
  }

  @override
  int get choices => const [4, 6, 8][level - 1];

  @override
  void _deal() {
    final two = _some(2, _r);
    usual = two[0];
    odd = level > 1 && round > 0 ? usual : two[1];
    answer = _r.nextInt(choices);
  }
}

/// Count the figures, then choose the number with dots.
class CountGame extends RoundGame {
  final int level;
  final Random _r;
  late ZotKind kind, other;
  late int number, others; // others only want to confuse
  late List<int> options;
  CountGame(this.level, this._r) : super(3) {
    _deal();
  }

  @override
  int get choices => 3;

  @override
  void _deal() {
    final two = _some(2, _r);
    kind = two[0];
    other = two[1];
    number = 2 + _r.nextInt(const [3, 5, 6][level - 1]) + (level > 1 ? 1 : 0);
    others = level == 1 ? 0 : 1 + _r.nextInt(2);
    final first = number - _r.nextInt(3);
    options = [for (var i = 0; i < 3; i++) max(1, first) + i];
    answer = options.indexOf(number);
  }

  /// Who stands where, mixed.
  late final Map<int, List<bool>> _mixed = {};
  List<bool> get crowd => _mixed[round] ??= [for (var i = 0; i < number; i++) true, for (var i = 0; i < others; i++) false]..shuffle(_r);
}

/// A row that repeats. Who is next?
class RowGame extends RoundGame {
  final int level;
  final Random _r;
  late List<ZotKind> row, options;
  RowGame(this.level, this._r) : super(3) {
    _deal();
  }

  @override
  int get choices => 3;

  @override
  void _deal() {
    final k = _some(3, _r);
    final patterns = level == 1 ? const [[0, 1]] : (level == 2 ? const [[0, 0, 1], [0, 1, 1], [0, 1, 2]] : const [[0, 1, 2], [0, 1, 1, 2], [0, 0, 1, 2]]);
    final p = patterns[_r.nextInt(patterns.length)], length = p.length == 2 ? 5 : p.length + 2 + _r.nextInt(2);
    row = [for (var i = 0; i < length; i++) k[p[i % p.length]]];
    options = [...k]..shuffle(_r);
    answer = options.indexOf(k[p[length % p.length]]);
  }
}

/// A picture in pieces. Two taps swap two of them.
class SwapGame {
  final int cols, rows;
  final ZotKind kind;
  final List<int> pieces; // which piece lies at which place
  int? held;
  SwapGame(int level, Random r)
      : cols = const [2, 3, 3][level - 1],
        rows = const [2, 2, 3][level - 1],
        kind = ZotKind.of(r.nextInt(ZotKind.families), level),
        pieces = [for (var i = 0; i < const [4, 6, 9][level - 1]; i++) i] {
    do {
      pieces.shuffle(r);
    } while ([for (var i = 0; i < pieces.length; i++) if (pieces[i] == i) i].length > 1);
  }

  bool get solved => held == null && [for (var i = 0; i < pieces.length; i++) pieces[i] == i].every((x) => x);

  /// True when two pieces changed places.
  bool tap(int i) {
    final h = held;
    held = h == null ? i : null;
    if (h == null || h == i) return false;
    final a = pieces[h];
    pieces[h] = pieces[i];
    pieces[i] = a;
    return true;
  }
}
