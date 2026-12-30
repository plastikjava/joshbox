import 'dart:math';
import 'package:flutter/material.dart';
import '../../../core/app_state.dart';
import '../../../core/sound_service.dart';
import '../logic/zot_puzzles.dart';
import '../logic/zot_voice.dart';
import '../models/zot_area.dart';
import '../models/zot_secrets.dart';
import '../models/zot_species.dart';
import '../rendering/zot_battle_art.dart';
import '../rendering/zot_brush.dart';
import '../rendering/zot_hand.dart';
import '../rendering/zot_symbols.dart';
import 'zot_ui.dart';

/// The little games in the stones. Nobody loses; comes back with true when
/// it is solved.
class ZotPuzzleScreen extends StatefulWidget {
  final AppState appState;
  final SoundService sound;
  final ZotPuzzle puzzle;
  final int level;
  final ZotTheme theme;
  final Random? rng;
  const ZotPuzzleScreen({super.key, required this.appState, required this.sound, required this.puzzle, this.level = 1, this.theme = ZotTheme.meadow, this.rng});

  @override
  State<ZotPuzzleScreen> createState() => ZotPuzzleScreenState();
}

class ZotPuzzleScreenState extends ZotState<ZotPuzzleScreen> {
  @override
  AppState get app => widget.appState;
  @override
  SoundService get sound => widget.sound;

  static const singers = [ZotKind.russel, ZotKind.loewi, ZotKind.pfuetzel, ZotKind.erbsi];

  late final Random _rng = widget.rng ?? Random();
  late final MemoryGame memory = MemoryGame(widget.level, _rng);
  late final ShadowGame shadow = ShadowGame(widget.level, _rng);
  late final MelodyGame melody = MelodyGame(widget.level, _rng);
  late final PipesGame pipes = PipesGame(widget.level, _rng);
  late final OddGame odd = OddGame(widget.level, _rng);
  late final CountGame count = CountGame(widget.level, _rng);
  late final RowGame row = RowGame(widget.level, _rng);
  late final SwapGame swap = SwapGame(widget.level, _rng);

  /// The game with rounds that is played, if it is one of the three.
  RoundGame? get round => switch (widget.puzzle) { ZotPuzzle.odd => odd, ZotPuzzle.count => count, ZotPuzzle.row => row, _ => null };

  double _idle = 0, _wait = 0; // seconds until the next step of the game
  double solvedAt = -1;
  bool _leaving = false;
  int _wrongAt = -1;
  double _wrongTime = -9, _rightTime = -9;
  final Map<int, double> _turned = {}; // when a card or pipe moved last

  // The singing game shows the tune first
  int _playing = 0; // next note of the show, -1 while the child sings
  int _loud = -1;
  double _loudAt = -9;

  bool get solved => switch (widget.puzzle) {
        ZotPuzzle.memory => memory.solved,
        ZotPuzzle.shadow => shadow.solved,
        ZotPuzzle.melody => melody.solved,
        ZotPuzzle.pipes => pipes.solved,
        ZotPuzzle.swap => swap.solved,
        _ => round!.solved,
      };

  /// The child may not touch anything right now.
  bool get busy => _wait > 0 || solvedAt >= 0 || (widget.puzzle == ZotPuzzle.melody && _playing >= 0);

  @override
  void initState() {
    super.initState();
    if (widget.puzzle == ZotPuzzle.melody) _wait = 0.9;
  }

  @override
  void tick(double dt) {
    _idle += dt;
    if (solvedAt >= 0) {
      if (clock.value - solvedAt > 2.2 && !_leaving) {
        _leaving = true;
        Navigator.of(context).pop(true);
      }
      return;
    }
    final waited = _wait > 0;
    _wait = max(0, _wait - dt);
    if (_wait > 0) return;
    if (solved) {
      solvedAt = clock.value;
      sound.playWin();
      sound.hapticHeavy();
      return;
    }
    switch (widget.puzzle) {
      case ZotPuzzle.memory:
        if (memory.waits) {
          for (final i in memory.open) {
            _turned[i] = clock.value;
          }
          memory.close();
          sound.playSwap();
        }
      case ZotPuzzle.shadow:
        if (waited && _rightTime > 0) {
          shadow.next();
          _rightTime = -9;
        }
      case ZotPuzzle.melody:
        if (_playing >= 0) {
          if (_playing < melody.length) {
            _sing(melody.notes[_playing++]);
            _wait = 0.62;
          } else {
            _playing = -1;
            _idle = 0;
          }
        }
      case ZotPuzzle.pipes || ZotPuzzle.swap:
        break;
      default:
        if (waited && _rightTime > 0) {
          round!.next();
          _rightTime = -9;
        }
    }
  }

  void _sing(int i) {
    _loud = i;
    _loudAt = clock.value;
    sound.playMade('zot_note_$i', () => zotNote(i));
  }

  void _wrong(int i) {
    _wrongAt = i;
    _wrongTime = clock.value;
    sound.playInvalid();
  }

  // --- Places ----------------------------------------------------------------

  Rect _board(Size size) {
    final s = size.height / 800;
    return Rect.fromLTRB(150 * s, 40 * s, size.width - 150 * s, size.height - 40 * s);
  }

  /// Where thing [i] of the game can be touched.
  Rect spot(int i, Size size) {
    final b = _board(size), s = size.height / 800;
    switch (widget.puzzle) {
      case ZotPuzzle.memory:
        final n = memory.cards.length, cols = n == 6 ? 3 : n ~/ 2, d = min((b.width - 40 * s) / cols, (b.height - 60 * s) / 2);
        return Rect.fromCenter(center: b.center + Offset((i % cols - (cols - 1) / 2) * d, (i ~/ cols - 0.5) * d), width: d * 0.9, height: d * 0.9);
      case ZotPuzzle.shadow:
        final n = shadow.choices, w = min(230 * s, (b.width - 30 * s) / n);
        return Rect.fromCenter(center: Offset(b.center.dx + (i - (n - 1) / 2) * w, b.bottom - 128 * s), width: w * 0.92, height: 208 * s);
      case ZotPuzzle.melody:
        final w = min(250 * s, (b.width - 30 * s) / 4);
        return Rect.fromCenter(center: Offset(b.center.dx + (i - 1.5) * w, b.center.dy + 40 * s), width: w * 0.94, height: 420 * s);
      case ZotPuzzle.pipes:
        final d = min((b.width - 260 * s) / pipes.cols, (b.height - 60 * s) / pipes.rows).clamp(0.0, 210 * s);
        return Rect.fromCenter(center: b.center + Offset((i % pipes.cols - (pipes.cols - 1) / 2) * d, (i ~/ pipes.cols - (pipes.rows - 1) / 2) * d), width: d, height: d);
      case ZotPuzzle.odd:
        final n = odd.choices, cols = n ~/ 2, d = min((b.width - 40 * s) / cols, (b.height - 130 * s) / 2);
        return Rect.fromCenter(center: b.center + Offset((i % cols - (cols - 1) / 2) * d, (i ~/ cols - 0.5) * d + 32 * s), width: d * 0.92, height: d * 0.92);
      case ZotPuzzle.count || ZotPuzzle.row:
        final w = min(250 * s, (b.width - 30 * s) / 3);
        return Rect.fromCenter(center: Offset(b.center.dx + (i - 1) * w, b.bottom - 136 * s), width: w * 0.92, height: 220 * s);
      case ZotPuzzle.swap:
        final d = min((b.width - 60 * s) / swap.cols, (b.height - 60 * s) / swap.rows);
        return Rect.fromCenter(center: b.center + Offset((i % swap.cols - (swap.cols - 1) / 2) * d, (i ~/ swap.cols - (swap.rows - 1) / 2) * d), width: d, height: d);
    }
  }

  int get spots => switch (widget.puzzle) { ZotPuzzle.memory => memory.cards.length, ZotPuzzle.shadow => shadow.choices, ZotPuzzle.melody => 4, ZotPuzzle.pipes => pipes.pipes.length, ZotPuzzle.swap => swap.pieces.length, _ => round!.choices };

  void _tap(Offset p, Size size) {
    if (busy) return;
    final i = [for (var i = 0; i < spots; i++) i].where((i) => spot(i, size).contains(p)).firstOrNull;
    if (i == null) return;
    _idle = 0;
    final now = clock.value;
    switch (widget.puzzle) {
      case ZotPuzzle.memory:
        final r = memory.tap(i);
        if (r == null) return;
        _turned[i] = now;
        sound.playTap();
        if (r.pair) {
          _rightTime = now;
          voice(memory.cards[i]);
          _wait = 0.7;
        } else if (r.second) {
          _wait = 1.3;
        }
      case ZotPuzzle.shadow:
        final k = shadow.options[i];
        if (shadow.wrong.contains(k)) return;
        if (shadow.tap(k)) {
          _rightTime = now;
          _wait = 1.5;
          voice(k);
          sound.playPowerUp();
        } else {
          _wrong(i);
        }
      case ZotPuzzle.melody:
        final length = melody.length, right = melody.tap(i);
        _sing(i);
        if (!right) {
          // Listen once more
          _wrong(i);
          _playing = 0;
          _wait = 1.3;
        } else if (melody.length > length) {
          _rightTime = now;
          _playing = 0;
          _wait = 1.3;
        }
      case ZotPuzzle.pipes:
        final before = pipes.wet.length;
        pipes.turn(i);
        _turned[i] = now;
        final after = pipes.wet.length;
        after > before ? sound.playPop(min(6, after)) : sound.playTap();
        if (pipes.solved) _wait = 0.6;
      case ZotPuzzle.swap:
        final from = swap.held;
        if (swap.tap(i)) {
          _turned[i] = _turned[from!] = now;
          sound.playSwap();
          if (swap.solved) {
            voice(swap.kind);
            _wait = 0.8;
          }
        } else {
          sound.playTap();
        }
      default:
        final g = round!;
        if (g.wrong.contains(i)) return;
        if (g.tap(i)) {
          _rightTime = now;
          _wait = 1.5;
          voice(switch (widget.puzzle) { ZotPuzzle.odd => odd.odd, ZotPuzzle.count => count.kind, _ => row.options[i] });
          sound.playPowerUp();
        } else {
          _wrong(i);
        }
    }
  }

  // --- Pictures --------------------------------------------------------------

  void _paint(Canvas c, Size size) {
    final z = spritesFor(1, size), s = size.height / 800, b = _board(size), time = clock.value;
    z.still(c, 'back', Offset.zero & size, (c) {
      paintBattleMeadow(c, size, widget.theme);
      c.drawRect(Offset.zero & size, fill(const Color(0x662B2348)));
      final box = RRect.fromRectAndRadius(b, Radius.circular(50 * s));
      c.drawRRect(box.shift(Offset(0, 12 * s)), fill(const Color(0x66102848)));
      c.drawRRect(box, vertical(b, const Color(0xFFC3CAE0), const Color(0xFF98A2C4)));
      c.drawRRect(box, line(const Color(0xFF6C7490), 10 * s));
      c.drawRRect(box.deflate(16 * s), line(const Color(0x66FFFFFF), 5 * s));
    }, maxScale: 1400 / size.width);
    switch (widget.puzzle) {
      case ZotPuzzle.memory:
        _paintMemory(c, size, s, time);
      case ZotPuzzle.shadow:
        _paintShadow(c, size, s, time, b);
      case ZotPuzzle.melody:
        _paintMelody(c, size, s, time, b);
      case ZotPuzzle.pipes:
        _paintPipes(c, size, s, time);
      case ZotPuzzle.odd:
        _paintOdd(c, size, s, time, b);
      case ZotPuzzle.count:
        _paintCount(c, size, s, time, b);
      case ZotPuzzle.row:
        _paintRow(c, size, s, time, b);
      case ZotPuzzle.swap:
        _paintSwap(c, size, s, time);
    }
    if (!busy && _idle > (time < 6 ? 1.6 : 5)) {
      if (_help() case final i?) drawHand(c, spot(i, size).center, 84 * s, handPress(time));
    }
    if (solvedAt < 0) return;
    final t = time - solvedAt, k = Curves.easeOutBack.transform((t * 2.4).clamp(0, 1));
    glow(c, b.center, 420 * s * k, 420 * s * k, const Color(0xCCFFF3A0));
    for (var i = 0; i < 16; i++) {
      final a = i * pi / 8, far = (120 + 330 * Curves.easeOut.transform((t / 1.5).clamp(0, 1))) * s;
      solid(c, starPath(b.center + Offset.fromDirection(a, far), (30 + i % 3 * 10) * s * max(0, 1 - t / 2.2)), const [Color(0xFFFFE25E), Color(0xFF7BE05A), Color(0xFF55C8FF), Color(0xFFFF7AB0)][i % 4], edge: 3 * s);
    }
    c.drawCircle(b.center, 130 * s * k, fill(const Color(0xFF55C94F)));
    c.drawCircle(b.center, 130 * s * k, line(Colors.white, 14 * s));
    at(c, b.center.dx, b.center.dy, () => okSign(c), sx: 110 * s * k);
  }

  /// What the hand points at.
  int? _help() => switch (widget.puzzle) {
        ZotPuzzle.memory => [for (var i = 0; i < spots; i++) i].where((i) => !memory.done.contains(i) && !memory.open.contains(i)).firstOrNull,
        ZotPuzzle.shadow => _idle > 9 || shadow.wrong.length > 1 ? shadow.options.indexOf(shadow.answer) : null,
        ZotPuzzle.melody => melody.notes[melody.at],
        ZotPuzzle.pipes => pipes.way.where(pipes.isWrong).firstOrNull,
        ZotPuzzle.swap => switch (swap.held) {
            final h? => swap.pieces[h],
            _ => [for (var i = 0; i < spots; i++) i].where((i) => swap.pieces[i] != i).firstOrNull,
          },
        _ => _idle > 9 || round!.wrong.length > 1 ? round!.answer : null,
      };

  void _rounds(Canvas c, Offset o, int done, int all, double s) {
    for (var i = 0; i < all; i++) {
      solid(c, starPath(o + Offset((i - (all - 1) / 2) * 52 * s, 0), 23 * s), i < done ? const Color(0xFFFFD23E) : const Color(0xFF7D86A6), edge: 3 * s);
    }
  }

  void _paintMemory(Canvas c, Size size, double s, double time) {
    for (var i = 0; i < spots; i++) {
      final r = spot(i, size), done = memory.done.contains(i), open = done || memory.open.contains(i);
      final t = ((time - (_turned[i] ?? -9)) / 0.28).clamp(0.0, 1.0), front = t < 0.5 ? !open : open, wide = max(0.03, (t * 2 - 1).abs());
      at(c, r.center.dx, r.center.dy, () {
        final w = Rect.fromCenter(center: Offset.zero, width: r.width * 0.96, height: r.height * 0.96), box = RRect.fromRectAndRadius(w, Radius.circular(r.width * 0.14));
        c.drawRRect(box.shift(Offset(0, 7 * s)), fill(const Color(0x55102848)));
        if (front) {
          final k = memory.cards[i];
          c.drawRRect(box, vertical(w, Colors.white, tint(k.element.color, 0.7)));
          c.drawRRect(box, line(done ? const Color(0xFF55C94F) : k.element.color, 8 * s));
          sprites.zot(c, k, Offset(0, r.height * 0.32), r.height * 0.29, time: time + i, mood: done ? ZotMood.joy : ZotMood.normal);
        } else {
          c.drawRRect(box, vertical(w, const Color(0xFFB79AFF), const Color(0xFF7C5AE0)));
          c.drawRRect(box, line(Colors.white, 7 * s));
          sprites.sign(c, 'back', Offset.zero, r.width * 0.27, (c) => puzzleSign(c, const Color(0xFFFFD25A)));
        }
      }, sx: wide, sy: 1);
    }
  }

  void _paintShadow(Canvas c, Size size, double s, double time, Rect b) {
    _rounds(c, Offset(b.center.dx, b.top + 46 * s), shadow.round, shadow.rounds, s);
    final foot = Offset(b.center.dx, b.top + 420 * s), right = _rightTime > 0, since = time - _rightTime;
    glow(c, foot - Offset(0, 140 * s), 330 * s, 230 * s, const Color(0xCCFFFFFF));
    if (right) {
      sprites.zot(c, shadow.answer, foot - Offset(0, sin((since * 2 % 1) * pi) * 26 * s), 134 * s, time: time, mood: ZotMood.joy);
    } else {
      sprites.shadowOf(c, shadow.answer, foot, 134 * s);
    }
    for (final (i, k) in shadow.options.indexed) {
      final off = _wrongAt == i && time - _wrongTime < 0.4 ? sin(time * 50) * 8 * s : 0.0, r = spot(i, size).shift(Offset(off, 0)), gone = shadow.wrong.contains(k), mine = right && k == shadow.answer;
      final box = RRect.fromRectAndRadius(r, Radius.circular(34 * s));
      c.drawRRect(box.shift(Offset(0, 7 * s)), fill(const Color(0x55102848)));
      c.drawRRect(box, vertical(r, Colors.white, gone ? const Color(0xFFB7BCCB) : tint(k.element.color, 0.65)));
      c.drawRRect(box, line(mine ? const Color(0xFF55C94F) : (gone ? const Color(0xFF8A90A4) : k.element.color), (mine ? 12 : 7) * s));
      final size_ = min(r.height * 0.32, r.width * 0.3);
      sprites.zot(c, k, Offset(r.center.dx, r.bottom - 32 * s), size_, time: time + i, mood: mine ? ZotMood.joy : ZotMood.normal);
      if (gone) c.drawRRect(box, fill(const Color(0x99B7BCCB)));
    }
  }

  /// A card that can be chosen. Comes back with its place, shaken when wrong.
  Rect _card(Canvas c, int i, Size size, double s, double time, Color col) {
    final g = round!, off = _wrongAt == i && time - _wrongTime < 0.4 ? sin(time * 50) * 8 * s : 0.0, r = spot(i, size).shift(Offset(off, 0));
    final gone = g.wrong.contains(i), mine = _rightTime > 0 && i == g.answer, box = RRect.fromRectAndRadius(r, Radius.circular(34 * s));
    c.drawRRect(box.shift(Offset(0, 7 * s)), fill(const Color(0x55102848)));
    c.drawRRect(box, vertical(r, Colors.white, gone ? const Color(0xFFB7BCCB) : tint(col, 0.65)));
    c.drawRRect(box, line(mine ? const Color(0xFF55C94F) : (gone ? const Color(0xFF8A90A4) : col), (mine ? 13 : 7) * s));
    return r;
  }

  double _hop(double s) => sin(((clock.value - _rightTime) * 2 % 1) * pi) * 20 * s;

  void _paintOdd(Canvas c, Size size, double s, double time, Rect b) {
    _rounds(c, Offset(b.center.dx, b.top + 46 * s), odd.round, odd.rounds, s);
    for (var i = 0; i < spots; i++) {
      final other = i == odd.answer, right = _rightTime > 0 && other, k = other ? odd.odd : odd.usual, r = _card(c, i, size, s, time, const Color(0xFF9B7BE8));
      final mood = odd.byFace ? (other && !right ? ZotMood.tired : ZotMood.joy) : (right ? ZotMood.joy : ZotMood.normal);
      sprites.zot(c, k, Offset(r.center.dx, r.bottom - r.height * 0.18 - (right ? _hop(s) : 0)), r.height * 0.31, time: time, /* they blink together, or it would look like the answer */ mood: mood);
      if (odd.wrong.contains(i)) c.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(34 * s)), fill(const Color(0x99B7BCCB)));
    }
  }

  void _paintCount(Canvas c, Size size, double s, double time, Rect b) {
    _rounds(c, Offset(b.center.dx, b.top + 46 * s), count.round, count.rounds, s);
    final field = Rect.fromLTRB(b.left + 40 * s, b.top + 86 * s, b.right - 40 * s, b.bottom - 268 * s), box = RRect.fromRectAndRadius(field, Radius.circular(40 * s));
    c.drawRRect(box, fill(const Color(0xAAFFFFFF)));
    // Whom to count
    final sign = Offset(field.left + 82 * s, field.center.dy);
    c.drawCircle(sign, 64 * s, fill(tint(count.kind.element.color, 0.7)));
    sprites.face(c, count.kind, sign, 54 * s, time: time);
    final t = numberText('?', 46 * s);
    t.paint(c, sign + Offset(44 * s, 22 * s));
    final right = _rightTime > 0, crowd = count.crowd, rows = crowd.length > 5 ? 2 : 1, cols = (crowd.length / rows).ceil(), left = field.left + 176 * s, w = (field.right - 14 * s - left) / cols, h = field.height / rows;
    var n = 0;
    for (final (i, yes) in crowd.indexed) {
      final foot = Offset(left + (i % cols + 0.5) * w, field.top + (i ~/ cols + 0.84) * h), d = min(w * 0.27, h * 0.33);
      sprites.zot(c, yes ? count.kind : count.other, foot - Offset(0, right && yes ? _hop(s) : 0), d, time: time + i * 0.5, mood: right && yes ? ZotMood.joy : ZotMood.normal);
      if (yes) n++;
      // Count along when it was right
      if (right && yes && time - _rightTime > n * 0.1) levelStar(c, foot - Offset(0, d * 2.3), d * 0.42, n);
    }
    for (final (i, v) in count.options.indexed) {
      final r = _card(c, i, size, s, time, const Color(0xFF5BB8EF)), t = numberText('$v', 86 * s);
      t.paint(c, Offset(r.center.dx - t.width / 2, r.top + 8 * s));
      final per = min(5, v), d = min(34 * s, r.width * 0.86 / 5);
      for (var q = 0; q < v; q++) {
        final line_ = q ~/ 5, inLine = min(5, v - line_ * 5);
        ball(c, r.center.dx + (q % 5 - (min(per, inLine) - 1) / 2) * d, r.bottom - (v > 5 ? 70 : 54) * s + line_ * d * 1.1, d * 0.38, d * 0.38, const Color(0xFFFF9A3A), edge: d * 0.08);
      }
      if (count.wrong.contains(i)) c.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(34 * s)), fill(const Color(0x99B7BCCB)));
    }
  }

  void _paintRow(Canvas c, Size size, double s, double time, Rect b) {
    _rounds(c, Offset(b.center.dx, b.top + 46 * s), row.round, row.rounds, s);
    final all = row.row, right = _rightTime > 0, w = min(190 * s, (b.width - 50 * s) / (all.length + 1)), foot = b.top + 330 * s, x0 = b.center.dx - all.length / 2 * w;
    final way = Rect.fromLTRB(x0 - w * 0.5, foot - 14 * s, x0 + (all.length + 0.5) * w, foot + 30 * s);
    c.drawRRect(RRect.fromRectAndRadius(way, Radius.circular(22 * s)), vertical(way, const Color(0xFFFAE6B8), const Color(0xFFD9B070)));
    for (final (i, k) in all.indexed) {
      sprites.zot(c, k, Offset(x0 + i * w, foot), min(92 * s, w * 0.42), time: time + i * 0.3, mood: right ? ZotMood.joy : ZotMood.normal);
    }
    final last = Offset(x0 + all.length * w, foot);
    if (right) {
      sprites.zot(c, row.options[row.answer], last - Offset(0, _hop(s)), min(92 * s, w * 0.42), time: time, mood: ZotMood.joy);
    } else {
      final o = last - Offset(0, w * 0.44), d = w * 0.4 * (1 + sin(time * 4) * 0.05), t = numberText('?', d * 1.3, Colors.white);
      c.drawCircle(o, d, fill(const Color(0xFF7C5AE0)));
      c.drawCircle(o, d, line(Colors.white, 6 * s));
      t.paint(c, o - Offset(t.width / 2, t.height / 2));
    }
    for (final (i, k) in row.options.indexed) {
      final r = _card(c, i, size, s, time, k.element.color);
      sprites.zot(c, k, Offset(r.center.dx, r.bottom - 36 * s), min(r.height * 0.33, r.width * 0.32), time: time + i, mood: right && i == row.answer ? ZotMood.joy : ZotMood.normal);
      if (row.wrong.contains(i)) c.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(34 * s)), fill(const Color(0x99B7BCCB)));
    }
  }

  void _paintSwap(Canvas c, Size size, double s, double time) {
    final whole = spot(0, size).expandToInclude(spot(spots - 1, size)), k = swap.kind, done = swap.solved;
    // The same picture for every piece, only shifted and cut
    void picture() {
      c.drawRect(whole, vertical(whole, tint(k.element.color, 0.75), tint(k.element.color, 0.2)));
      for (var i = 0; i < 12; i++) {
        c.drawPath(starPath(whole.topLeft + Offset(whole.width * (i * 0.37 % 1), whole.height * (0.06 + i * 0.23 % 0.6)), (14 + i % 3 * 7) * s), fill(const Color(0xAAFFFFFF)));
      }
      final ground = Rect.fromLTRB(whole.left, whole.bottom - whole.height * 0.24, whole.right, whole.bottom);
      c.drawRect(ground, vertical(ground, const Color(0xFF9BE06A), const Color(0xFF55B14C)));
      sprites.zot(c, k, Offset(whole.center.dx, whole.bottom - whole.height * 0.12), min(whole.height * 0.31, whole.width * 0.27), time: done ? time : 0.5, mood: done ? ZotMood.joy : ZotMood.normal);
    }

    c.drawRRect(RRect.fromRectAndRadius(whole.inflate(14 * s), Radius.circular(24 * s)), fill(const Color(0xFF6B4427)));
    for (var i = 0; i < spots; i++) {
      final r = spot(i, size), held = swap.held == i, from = spot(swap.pieces[i], size), t = ((time - (_turned[i] ?? -9)) / 0.25).clamp(0.0, 1.0);
      c.save();
      c.translate(r.center.dx, r.center.dy);
      c.scale((held ? 0.88 : 1) * (0.7 + 0.3 * Curves.easeOut.transform(t)));
      c.translate(-from.center.dx, -from.center.dy);
      c.save();
      c.clipRect(from);
      picture();
      c.restore();
      if (!done) c.drawRect(from.deflate(3 * s), line(held ? const Color(0xFFFFE25E) : const Color(0xCCFFFFFF), (held ? 12 : 5) * s));
      c.restore();
    }
  }

  void _paintMelody(Canvas c, Size size, double s, double time, Rect b) {
    _rounds(c, Offset(b.center.dx, b.top + 46 * s), melody.round, melody.rounds, s);
    final listen = _playing >= 0;
    // Ear while they sing, hand when it is the child's turn
    final sign = Offset(b.center.dx, b.top + 128 * s);
    c.drawCircle(sign, 50 * s, fill(listen ? const Color(0xFF7C5AE0) : const Color(0xFF55C94F)));
    c.drawCircle(sign, 50 * s, line(Colors.white, 7 * s));
    if (listen) {
      at(c, sign.dx, sign.dy, () {
        final ear = Path()..moveTo(-0.38, -0.05)..cubicTo(-0.45, -0.95, 0.62, -0.95, 0.5, -0.05)..cubicTo(0.42, 0.3, 0.12, 0.3, 0.12, 0.6)..cubicTo(0.05, 0.98, -0.42, 0.85, -0.36, 0.5);
        c.drawPath(ear, line(Colors.white, 0.2));
        c.drawPath(Path()..moveTo(-0.08, -0.1)..cubicTo(-0.1, -0.5, 0.3, -0.45, 0.2, -0.1), line(Colors.white, 0.15));
      }, sx: 44 * s * (1 + sin(time * 6) * 0.05));
    } else {
      drawHand(c, sign - Offset(10 * s, 28 * s), 40 * s, 0);
    }
    for (final (i, k) in singers.indexed) {
      final off = _wrongAt == i && time - _wrongTime < 0.4 ? sin(time * 50) * 8 * s : 0.0, r = spot(i, size).shift(Offset(off, 0)), t = time - _loudAt, on = _loud == i && t < 0.5;
      final col = const [Color(0xFFFF7A5A), Color(0xFFFFD23E), Color(0xFF55B8FF), Color(0xFF7BD65A)][i], foot = Offset(r.center.dx, r.bottom - 74 * s);
      if (on) glow(c, r.center, r.width * 0.8, r.height * 0.6, tint(col, 0.4));
      final base = Rect.fromCenter(center: foot + Offset(0, 18 * s), width: r.width * 0.86, height: 104 * s);
      c.drawRRect(RRect.fromRectAndRadius(base.shift(Offset(0, 8 * s)), Radius.circular(40 * s)), fill(shade(col, 0.4)));
      c.drawRRect(RRect.fromRectAndRadius(base, Radius.circular(40 * s)), vertical(base, tint(col, on ? 0.7 : 0.3), col));
      sprites.zot(c, k, foot - Offset(0, on ? sin(t / 0.5 * pi) * 46 * s : 0), min(98 * s, r.width * 0.42), time: time + i, mood: on ? ZotMood.joy : ZotMood.normal);
      if (on) {
        final o = Offset(r.center.dx + r.width * 0.2, r.top + (40 - t * 120) * s);
        ball(c, o.dx, o.dy, 17 * s, 13 * s, col, edge: 3 * s);
        c.drawLine(o + Offset(14 * s, 0), o + Offset(14 * s, -54 * s), line(kInk, 7 * s));
        c.drawLine(o + Offset(14 * s, -54 * s), o + Offset(34 * s, -40 * s), line(kInk, 7 * s));
      }
    }
  }

  void _paintPipes(Canvas c, Size size, double s, double time) {
    final wet = pipes.wet, d = spot(0, size).width;
    const water = Color(0xFF3FB2F5);
    final tap = spot(pipes.from * pipes.cols, size).centerLeft, flower = spot(pipes.to * pipes.cols + pipes.cols - 1, size).centerRight;
    // From the tap into the first field, and out to the flower
    void tube(Offset a, Offset b, bool full) {
      c.drawLine(a, b, line(const Color(0xFF55607A), d * 0.36));
      c.drawLine(a, b, line(const Color(0xFFDDE4F0), d * 0.27));
      if (full) c.drawLine(a, b, line(water, d * 0.17));
    }

    tube(tap - Offset(d * 0.42, 0), tap + Offset(d * 0.02, 0), true);
    tube(flower - Offset(d * 0.02, 0), flower + Offset(d * 0.2, 0), pipes.solved);
    for (var i = 0; i < spots; i++) {
      final r = spot(i, size), box = RRect.fromRectAndRadius(r.deflate(d * 0.03), Radius.circular(d * 0.14)), full = wet.contains(i);
      c.drawRRect(box, fill(full ? const Color(0xFFD8F2FF) : const Color(0xFFF4F0E2)));
      c.drawRRect(box, line(const Color(0xFF8D93B0), d * 0.025));
      // The turn is played after it happened
      final t = Curves.easeOut.transform(((time - (_turned[i] ?? -9)) / 0.18).clamp(0, 1));
      at(c, r.center.dx, r.center.dy, () {
        final sides = [for (final (bit, to) in const [(1, Offset(0, -0.52)), (2, Offset(0.52, 0)), (4, Offset(0, 0.52)), (8, Offset(-0.52, 0))]) if (pipes.pipes[i] & bit != 0) to];
        c.clipRect(Rect.fromCircle(center: Offset.zero, radius: 0.485));
        final p = Path()..moveTo(sides[0].dx, sides[0].dy)..quadraticBezierTo(0, 0, sides[1].dx, sides[1].dy);
        c.drawPath(p, line(const Color(0xFF55607A), 0.36));
        c.drawPath(p, line(const Color(0xFFDDE4F0), 0.27));
        if (full && t == 1) {
          c.drawPath(p, line(water, 0.17));
          for (final m in p.computeMetrics()) {
            final o = m.getTangentForOffset(m.length * (time * 0.9 % 1))!.position;
            c.drawCircle(o, 0.045, fill(Colors.white));
          }
        }
      }, sx: d, turn: (t - 1) * pi / 2);
    }
    // Tap on the left
    at(c, tap.dx - d * 0.5, tap.dy, () {
      bar(c, const Rect.fromLTRB(-0.5, -0.34, 0.24, 0.34), 0.12, const Color(0xFFF0B429), edge: 0.06);
      bar(c, const Rect.fromLTRB(-0.24, -0.66, -0.06, -0.3), 0.05, const Color(0xFFF0B429), edge: 0.05);
      bar(c, const Rect.fromLTRB(-0.5, -0.8, 0.2, -0.6), 0.1, const Color(0xFFF0483F), edge: 0.05);
    }, sx: d * 0.62);
    // The flower wakes up when the water arrives
    final bloom = pipes.solved, o = flower + Offset(d * 0.44, 0), sway = sin(time * 2) * 0.05;
    at(c, o.dx, o.dy + d * 0.36, () {
      bar(c, const Rect.fromLTRB(-0.3, -0.12, 0.3, 0.26), 0.08, const Color(0xFFC9743F), edge: 0.05);
      at(c, 0, -0.1, () {
        c.drawPath(Path()..moveTo(0, 0)..quadraticBezierTo(bloom ? 0 : 0.05, -0.4, bloom ? 0 : 0.26, bloom ? -0.62 : -0.34), line(const Color(0xFF3F9E45), 0.09));
        leaf(c, 0, -0.1, 0.36, -0.9, const Color(0xFF7FD657), wide: 0.5);
        bloom ? daisy(c, 0, -0.72, 0.36, const Color(0xFFFF7AB0)) : ball(c, 0.3, -0.28, 0.13, 0.16, const Color(0xFFC79AB0), edge: 0.04);
      }, turn: sway);
    }, sx: d * 0.75);
  }

  @override
  Widget build(BuildContext context) => page((context) => LayoutBuilder(builder: (context, box) {
        final size = box.biggest, s = size.height / 800;
        return Stack(fit: StackFit.expand, children: [
          GestureDetector(
            key: const ValueKey('puzzle'),
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) => _tap(d.localPosition, size),
            child: Semantics(label: widget.puzzle.label, child: RepaintBoundary(child: CustomPaint(painter: ZotPainter(clock, _paint), size: Size.infinite))),
          ),
          Positioned(left: 24 * s, top: 20 * s, child: ZotButton(key: const ValueKey('back'), size: 104 * s, color: const Color(0xFF7A8AA8), label: 'Zurück', sign: backSign, onTap: () {
            if (_leaving) return;
            _leaving = true;
            sound.playTap();
            Navigator.of(context).pop(solved);
          })),
        ]);
      }));
}
