import 'dart:math';
import 'package:flutter/material.dart';
import '../../../core/app_state.dart';
import '../../../core/sound_service.dart';
import '../logic/zot_battle.dart';
import '../models/zot_area.dart';
import '../models/zot_book.dart';
import '../models/zot_save.dart';
import '../models/zot_species.dart';
import '../models/zot_tasks.dart';
import '../rendering/zot_battle_art.dart';
import '../rendering/zot_brush.dart';
import '../rendering/zot_ground.dart';
import '../rendering/zot_hand.dart';
import '../rendering/zot_sprites.dart';
import '../rendering/zot_symbols.dart';
import 'zot_item_card.dart';
import 'zot_ui.dart';

/// The book that grows with everything the child finds. Pictures explain it,
/// the text next to them says the same for those who read.
class ZotBookScreen extends StatefulWidget {
  final AppState appState;
  final SoundService sound;
  const ZotBookScreen({super.key, required this.appState, required this.sound});

  /// Something in here waits to be looked at.
  static bool calls(ZotSave s) => s.fresh.isNotEmpty || ZotTask.all.any((t) => t.open(s));

  @override
  State<ZotBookScreen> createState() => ZotBookScreenState();
}

class ZotBookScreenState extends ZotState<ZotBookScreen> {
  @override
  AppState get app => widget.appState;
  @override
  SoundService get sound => widget.sound;
  ZotSave get _save => app.zottel;

  late BookChapter chapter = _first();
  final Map<BookChapter, int> _chosen = {};
  double _touchedAt = -9, _tookAt = -9;
  int _tookRow = 0;
  ZotTask? _took;

  BookChapter _first() {
    if (ZotTask.all.any((t) => t.open(_save))) return BookChapter.tasks;
    return BookChapter.values.firstWhere((c) => _news(c), orElse: () => BookChapter.zottel);
  }

  List<BookEntry> get entries => zotBook[chapter] ?? const [];
  bool _news(BookChapter c) => c == BookChapter.tasks ? ZotTask.all.any((t) => t.open(_save)) : zotBook[c]!.any((e) => e.isNew(_save));

  int get chosen => _chosen[chapter] ??= max(0, entries.indexWhere((e) => e.isNew(_save)) >= 0 ? entries.indexWhere((e) => e.isNew(_save)) : entries.indexWhere((e) => e.known(_save)));

  /// The figures share one place for their whole family.
  bool get _families => chapter == BookChapter.zottel;
  int get places => _families ? entries.length ~/ 4 : entries.length;

  /// Highest step of a family that is known, for its place on the left page.
  int _stage(int family) => [3, 2, 1, 0].firstWhere((j) => entries[family * 4 + j].known(_save), orElse: () => 0);

  /// Place of step [j] of the open family, on the right page.
  Rect step(int j, Size size) {
    final p = _paper(size), s = size.height / 800, left = p.left + p.width * 0.555, w = p.right - 16 * s - left, d = min(108 * s, w * 0.2);
    return Rect.fromCenter(center: Offset(left + w * (0.125 + j * 0.25), p.top + 16 * s + 372 * s - d * 0.62), width: d, height: d);
  }

  Rect _paper(Size size) {
    final s = size.height / 800;
    return Rect.fromLTRB(168 * s, 22 * s, size.width - 20 * s, size.height - 22 * s);
  }

  Rect _tab(int i, Size size) {
    final s = size.height / 800;
    return Rect.fromLTWH(24 * s, (140 + i * 128) * s, 116 * s, 116 * s);
  }

  /// Place of picture [i] on the left page.
  Rect cell(int i, Size size) {
    final p = _paper(size), s = size.height / 800;
    final (cols, rows) = switch (chapter) { BookChapter.zottel => (5, 5), BookChapter.things => (6, 7), BookChapter.places => (3, 6), _ => (3, 4) };
    final page = Rect.fromLTRB(p.left + 14 * s, p.top + 14 * s, p.left + p.width * 0.54, p.bottom - 14 * s), w = page.width / cols, h = page.height / rows;
    return Rect.fromLTWH(page.left + i % cols * w, page.top + i ~/ cols * h, w, h).deflate(5 * s);
  }

  /// Place of task [i], over the whole width.
  Rect row(int i, Size size) {
    final p = _paper(size), s = size.height / 800, h = (p.height - 28 * s) / 5;
    return Rect.fromLTWH(p.left + 18 * s, p.top + 14 * s + i * h, p.width - 36 * s, h).deflate(6 * s);
  }

  List<ZotTask> get _tasks => ZotTask.current(_save).take(5).toList();

  void _tap(Offset p, Size size) {
    for (final c in BookChapter.values) {
      if (_tab(c.index, size).inflate(6).contains(p)) {
        sound.playSwap();
        chapter = c;
        _touchedAt = -9;
        return;
      }
    }
    if (chapter == BookChapter.tasks) {
      for (final (i, t) in _tasks.indexed) {
        if (!row(i, size).contains(p)) continue;
        if (t.take(_save)) {
          _tookAt = clock.value;
          _tookRow = i;
          _took = t;
          sound.playWin();
          app.saveZottel();
        } else {
          sound.playInvalid();
        }
        return;
      }
      return;
    }
    for (var i = 0; i < places; i++) {
      if (!cell(i, size).contains(p)) continue;
      _chosen[chapter] = _families ? i * 4 + _stage(i) : i;
      _say(entries[chosen]);
      return;
    }
    for (var j = 0; j < 4 && _families; j++) {
      if (!step(j, size).inflate(6).contains(p)) continue;
      _chosen[chapter] = chosen ~/ 4 * 4 + j;
      _say(entries[chosen]);
      return;
    }
    if (p.dx > _paper(size).left + _paper(size).width * 0.54 && _paper(size).contains(p)) _say(entries[chosen]);
  }

  void _say(BookEntry e) {
    _touchedAt = clock.value;
    if (!e.known(_save)) {
      sound.playInvalid();
      return;
    }
    switch (e.what) {
      case final ZotKind k:
        voice(k);
      case ZotBoss():
        sound.playMeowOops();
      default:
        sound.playPop(2);
    }
  }

  @override
  void tick(double dt) {
    // Looking at it is enough
    if (chapter != BookChapter.tasks && clock.value > 0.6 && _save.fresh.remove(entries[chosen].id)) app.saveZottel();
  }

  // --- Pictures --------------------------------------------------------------

  static const _tabColors = [Color(0xFF7CCB45), Color(0xFFFFB34D), Color(0xFFE88AC4), Color(0xFF5BB8EF), Color(0xFFFFD23E)];

  void _tabSign(Canvas c, BookChapter k) => switch (k) {
        BookChapter.zottel => pawSign(c),
        BookChapter.tricks => trickSign(c, ZotTrick.boost),
        BookChapter.things => chestSign(c),
        BookChapter.places => mapSign(c),
        BookChapter.tasks => _present(c),
      };

  static void _present(Canvas c) {
    bar(c, const Rect.fromLTRB(-0.74, -0.24, 0.74, 0.86), 0.08, const Color(0xFFF0483F), edge: 0.08);
    bar(c, const Rect.fromLTRB(-0.88, -0.46, 0.88, -0.1), 0.08, const Color(0xFFFF7A6B), edge: 0.08);
    c.drawRect(const Rect.fromLTRB(-0.14, -0.44, 0.14, 0.84), fill(const Color(0xFFFFE25E)));
    for (final s in const [-1.0, 1.0]) {
      solid(c, Path()..moveTo(0, -0.46)..cubicTo(s * 0.2, -1.05, s * 0.8, -0.95, s * 0.56, -0.62)..quadraticBezierTo(s * 0.4, -0.46, 0, -0.46)..close(), const Color(0xFFFFE25E), edge: 0.07);
    }
  }

  /// The small picture of anything but figures and bosses, radius 1.
  static void _sign(Canvas c, BookEntry e, double time) {
    switch (e.what) {
      case final ZotTrick t:
        return trickSign(c, t);
      case ZotCharm() || ZotTreasure():
        return itemSign(c, e.what!);
      case final ZotArea a:
        return areaSign(c, a.theme, a.index);
    }
    switch (e.id) {
      case 'rule:thumb':
        thumbSign(c, ZotRating.great);
      case 'rule:wheel':
        for (final (i, x) in ZotElement.values.indexed) {
          elementSign(c, x, Offset.fromDirection(-pi / 2 + i * 2 * pi / 5, 0.62), 0.36);
        }
      case 'rule:energy':
        for (final x in const [-0.62, 0.0, 0.62]) {
          glow(c, Offset(x, 0), 0.5, 0.5, const Color(0xCCFFE25E));
          ball(c, x, 0, 0.27, 0.27, const Color(0xFFFFE25E), edge: 0.06);
        }
      case 'rule:super':
        for (var i = 0; i < 12; i++) {
          at(c, 0, 0, () => c.drawPath(polygon(const [Offset(-0.12, -0.62), Offset(0.12, -0.62), Offset(0, -1)]), fill(const Color(0xFFFFC62E))), turn: i * pi / 6);
        }
        solid(c, starPath(Offset.zero, 0.55), const Color(0xFF9B6BFF), edge: 0.07);
      case 'thing:berry':
        berry(c, const Offset(0, 0.08), 0.6);
      case 'thing:apple':
        healSign(c);
      case 'thing:flower':
        flowerSign(c);
      case 'thing:camp':
        at(c, 0, 0.6, () => campfire(0, 0, 1, time).draw(c), sx: 1.05);
      case 'thing:bubble':
        soapBubble(c, Offset.zero, 0.9, time);
      case 'thing:chest':
        chestSign(c, open: true);
      case 'thing:dig':
        at(c, 0, 0.35, () => digSpot(0, 0, found: false, time: time + 1).draw(c), sx: 1.5);
      case 'thing:puzzle':
        puzzleSign(c);
      case 'thing:gate':
        at(c, 0, 0.95, () => gateOf(0, 0, ZotElement.fire, cave: false, gone: 0, time: time).draw(c), sx: 0.92);
      case 'thing:glitter':
        for (final (i, (x, y, r)) in const [(-0.35, 0.2, 0.62), (0.45, -0.4, 0.42), (0.5, 0.55, 0.32), (-0.5, -0.6, 0.26)].indexed) {
          solid(c, starPath(Offset(x, y), r * (1 + sin(time * 4 + i * 1.7) * 0.15), points: 4, inner: 0.32), const Color(0xFFFFE25E), edge: 0.06);
        }
      default:
        solid(c, starPath(Offset.zero, 0.98), const Color(0xFFFFD23E), edge: 0.09);
    }
  }

  void _picture(Canvas c, ZotSprites z, BookEntry e, Offset o, double r, double time) {
    final known = e.known(_save);
    switch (e.what) {
      case final ZotKind k:
        known ? z.face(c, k, o, r * 0.86, time: 0.5) : z.shadowOf(c, k, o + Offset(0, r * (k.grown ? 0.78 : 0.7)), r * (k.grown ? 0.62 : 0.7));
      case final ZotBoss b:
        z.bossFace(c, b, o, r * 0.9, dark: !known);
      default:
        if (known) {
          z.sign(c, ('book', e.id), o, r * 0.8, (c) => _sign(c, e, 0));
        } else {
          final t = numberText('?', r * 1.3, const Color(0xFFB8AD95));
          t.paint(c, o - Offset(t.width / 2, t.height / 2));
        }
    }
  }

  void _dot(Canvas c, Offset o, double r, double time) {
    final k = r * (1 + sin(time * 5) * 0.12);
    c.drawCircle(o, k * 1.2, fill(Colors.white));
    c.drawCircle(o, k, fill(const Color(0xFFF0433F)));
    c.drawPath(starPath(o, k * 0.72), fill(const Color(0xFFFFE25E)));
  }

  double _words(Canvas c, String text, Offset at_, double width, double size, {bool bold = false, Color color = kInk, bool middle = true}) {
    final t = TextPainter(
      text: TextSpan(text: text, style: TextStyle(color: color, fontSize: size, height: 1.2, fontWeight: bold ? FontWeight.w900 : FontWeight.w600, fontFamily: 'Roboto')),
      textDirection: TextDirection.ltr,
      textAlign: middle ? TextAlign.center : TextAlign.left,
    )..layout(minWidth: middle ? width : 0, maxWidth: width);
    t.paint(c, at_);
    return t.height;
  }

  void _paint(Canvas c, Size size) {
    final z = spritesFor(1, size), s = size.height / 800, time = clock.value, p = _paper(size);
    z.still(c, 'paper', Offset.zero & size, (c) {
      c.drawRect(Offset.zero & size, vertical(Offset.zero & size, const Color(0xFF3A7DC8), const Color(0xFF235A9C)));
      final rad = Radius.circular(30 * s);
      c.drawRRect(RRect.fromRectAndRadius(p.shift(Offset(0, 8 * s)), rad), fill(const Color(0x66102848)));
      c.drawRRect(RRect.fromRectAndRadius(p, rad), fill(const Color(0xFFFFF8E4)));
      c.drawRRect(RRect.fromRectAndRadius(p, rad), line(const Color(0xFFE8D5A0), 6 * s));
    });
    for (final k in BookChapter.values) {
      final on = k == chapter, r = _tab(k.index, size).shift(Offset(on ? 14 * s : 0, 0)), col = _tabColors[k.index];
      if (on) z.still(c, ('tabglow', r), r.inflate(40 * s), (c) => paintButtonGlow(c, r));
      z.still(c, ('tab', r), r.inflate(12 * s), (c) => paintButton(c, r, on ? col : shade(col, 0.22)));
      z.sign(c, k, r.center, r.width * 0.34, (c) => _tabSign(c, k));
      if (_news(k)) _dot(c, r.topRight + Offset(-10 * s, 10 * s), 15 * s, time);
    }
    chapter == BookChapter.tasks ? _paintTasks(c, size, z, s, time) : _paintEntries(c, size, z, s, time);
  }

  void _paintEntries(Canvas c, Size size, ZotSprites z, double s, double time) {
    final p = _paper(size), now = chosen;
    for (var i = 0; i < places; i++) {
      final e = entries[_families ? i * 4 + _stage(i) : i], here = _families ? i == now ~/ 4 : i == now;
      final r = cell(i, size), col = switch (e.what) { final ZotKind k => k.element.color, _ => _tabColors[chapter.index] };
      final box = RRect.fromRectAndRadius(r, Radius.circular(18 * s));
      c.drawRRect(box, fill(tint(col, here ? 0.45 : 0.8)));
      c.drawRRect(box, line(here ? shade(col, 0.2) : tint(col, 0.45), (here ? 6 : 3) * s));
      _picture(c, z, e, r.center, min(r.width, r.height) * 0.46, time);
      if (_families) {
        // One point for every step that is known
        for (var j = 0; j < 4; j++) {
          ball(c, r.left + (15 + j * 15) * s, r.bottom - 13 * s, 5.5 * s, 5.5 * s, entries[i * 4 + j].known(_save) ? const Color(0xFFFFC62E) : const Color(0xFFD5C9AC), edge: 2 * s);
        }
      }
      if (_families ? entries.skip(i * 4).take(4).any((x) => x.isNew(_save)) : e.isNew(_save)) _dot(c, r.topRight + Offset(-13 * s, 13 * s), 12 * s, time);
    }
    final e = entries[now], known = e.known(_save);
    final page = Rect.fromLTRB(p.left + p.width * 0.555, p.top + 16 * s, p.right - 16 * s, p.bottom - 16 * s);
    final tint_ = switch (e.what) { final ZotKind k => k.element.color, _ => _tabColors[chapter.index] };
    final picture = Rect.fromLTWH(page.left, page.top, page.width, 372 * s), t = ((time - _touchedAt) / 1.2).clamp(0.0, 1.0);
    c.drawRRect(RRect.fromRectAndRadius(picture, Radius.circular(26 * s)), vertical(picture, tint(tint_, 0.85), tint(tint_, 0.55)));
    final foot = Offset(picture.center.dx, picture.bottom - (_families ? 138 : 40) * s), mid = picture.center;
    c.save();
    c.clipRRect(RRect.fromRectAndRadius(picture, Radius.circular(26 * s)));
    switch (e.what) {
      case final ZotKind k:
        final k2 = const [98.0, 88.0, 76.0, 72.0][k.stage] * s;
        known ? z.zot(c, k, foot, k2, time: time, attack: t < 1 ? t : 0, mood: t < 1 ? ZotMood.joy : ZotMood.normal) : z.shadowOf(c, k, foot, k2);
      case final ZotBoss b:
        known ? z.boss(c, b, foot, 116 * s, time: time, attack: t < 1 ? t : 0, mood: _save.winsOver(b) > 0 ? ZotMood.joy : ZotMood.normal) : z.shadowOfBoss(c, b, foot, 116 * s);
        for (var n = 0; n < 3; n++) {
          solid(c, starPath(Offset(picture.left + 40 * s, picture.top + (44 + n * 50) * s), 21 * s), n < _save.winsOver(b) ? const Color(0xFFFFD23E) : const Color(0xFFCFC6B4), edge: 3 * s);
        }
      default:
        if (!known) {
          _picture(c, z, e, mid, 130 * s, time);
        } else if (e.id == 'rule:thumb') {
          for (final (i, r) in ZotRating.values.reversed.indexed) {
            at(c, picture.left + picture.width * (0.17 + i * 0.22), mid.dy, () => thumbSign(c, r), sx: 44 * s * (1 + max(0, sin(time * 2 - i * 0.7)) * 0.14));
          }
        } else if (e.id == 'rule:wheel') {
          _wheel(c, z, picture, s, time);
        } else if (e.what is ZotCharm || e.what is ZotTreasure) {
          at(c, mid.dx, mid.dy - 70 * s, () => itemSign(c, e.what!), sx: 98 * s * (1 + sin(t * pi) * 0.12));
          final strip = Rect.fromLTRB(picture.left + 30 * s, picture.bottom - 122 * s, picture.right - 30 * s, picture.bottom - 18 * s);
          c.drawRRect(RRect.fromRectAndRadius(strip, Radius.circular(30 * s)), fill(const Color(0xDDFFFFFF)));
          paintEffect(c, e.what!, strip, time);
        } else {
          at(c, mid.dx, mid.dy, () => _sign(c, e, time), sx: 112 * s * (1 + sin(t * pi) * 0.12));
        }
    }
    c.restore();
    if (_families) {
      for (var j = 0; j < 4; j++) {
        final x = entries[now ~/ 4 * 4 + j], r = step(j, size), open = x.known(_save), here = j == now % 4;
        if (j > 0) at(c, (r.center.dx + step(j - 1, size).center.dx) / 2, r.center.dy, () => arrowSign(c), sx: 20 * s);
        c.drawCircle(r.center, r.width * 0.5, fill(here ? Colors.white : const Color(0xAAFFFFFF)));
        if (here) c.drawCircle(r.center, r.width * 0.5, line(const Color(0xFFFFB82E), 6 * s));
        final k = x.what! as ZotKind;
        open ? z.face(c, k, r.center, r.width * 0.4, time: 0.5) : z.shadowOf(c, k, r.center + Offset(0, r.width * 0.32), r.width * 0.25);
        if (x.isNew(_save)) _dot(c, r.topRight + Offset(-8 * s, 10 * s), 11 * s, time);
      }
    }
    var y = picture.bottom + 10 * s;
    final name = known || e.seen(_save) ? e.label : '???';
    y += _words(c, name, Offset(page.left, y), page.width, max(16, 40 * s), bold: true) + 8 * s;
    if (e.what case final ZotKind k when known) {
      y = _facts(c, z, k, page, y, s);
    }
    final text = known ? e.text : (e.seen(_save) ? 'Dieses Zottel hast du schon getroffen. Jetzt musst du es noch fangen oder groß werden lassen.' : 'Das hast du noch nicht entdeckt.');
    _words(c, text, Offset(page.left + 6 * s, y), page.width - 12 * s, max(12.5, 27 * s), color: const Color(0xFF5A4A66));
  }

  /// Element, trick, who it is good against, who is hard for it and where it lives.
  double _facts(Canvas c, ZotSprites z, ZotKind k, Rect page, double y, double s) {
    final homes = ZotArea.homesOf(k).toList();
    final h = 76 * s, m = _save.mons[k.small];
    final items = <(double, void Function(Offset))>[
      (1, (o) => elementSign(c, k.element, o, 30 * s)),
      (1, (o) => z.sign(c, ('trick', k.trick), o, 27 * s, (c) => trickSign(c, k.trick))),
      (1.7, (o) {
        elementPair(c, k.element.strong, o - Offset(16 * s, 0), 28 * s);
        z.sign(c, ('thumb', ZotRating.great), o + Offset(26 * s, -14 * s), 18 * s, (c) => thumbSign(c, ZotRating.great));
      }),
      (1.7, (o) {
        elementPair(c, k.element.weak, o - Offset(16 * s, 0), 28 * s);
        z.sign(c, ('thumb', ZotRating.bad), o + Offset(26 * s, -14 * s), 18 * s, (c) => thumbSign(c, ZotRating.bad));
      }),
      for (final a in homes.take(2)) (1, (o) => z.sign(c, a.id, o, 30 * s, (c) => areaSign(c, a.theme, a.index))),
      if (m != null) (1, (o) => levelStar(c, o, 32 * s, m.level)),
    ];
    final whole = items.fold(0.0, (a, b) => a + b.$1), unit = min(72 * s, page.width / whole);
    var x = page.center.dx - whole * unit / 2;
    for (final (w, draw) in items) {
      draw(Offset(x + w * unit / 2, y + h / 2));
      x += w * unit;
    }
    return y + h + 6 * s;
  }

  /// Every element in a row: who it beats, one after the other.
  void _wheel(Canvas c, ZotSprites z, Rect r, double s, double time) {
    final all = ZotElement.values, w = r.width / all.length, now = (time / 1.6).floor() % all.length, k = min(38 * s, w * 0.4);
    for (final (i, e) in all.indexed) {
      final x = r.left + w * (i + 0.5), on = i == now;
      if (on) c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(x, r.center.dy), width: w * 0.94, height: r.height * 0.92), Radius.circular(26 * s)), fill(const Color(0xCCFFFFFF)));
      elementSign(c, e, Offset(x, r.top + 74 * s), k * (on ? 1.15 : 1));
      at(c, x, r.top + 142 * s, () => arrowSign(c), sx: 20 * s, turn: pi / 2);
      for (final (j, x2) in e.strong.indexed) {
        final o = Offset(x, r.top + (208 + j * 82) * s);
        elementSign(c, x2, o, k * 0.86);
        z.sign(c, ('thumb', ZotRating.great), o + Offset(k * 0.72, -k * 0.62), k * 0.42, (c) => thumbSign(c, ZotRating.great));
      }
    }
  }

  void _taskSign(Canvas c, ZotSprites z, ZotTask t, Offset o, double r) {
    void sign(void Function(Canvas) draw) => z.sign(c, ('task', t.sign), o, r, draw);
    switch (t.sign) {
      case TaskSign.friends:
        sign((c) => soapBubble(c, Offset.zero, 0.95, 0));
        z.face(c, ZotKind.erbsi, o, r * 0.62, time: 0.5);
      case TaskSign.berry:
        sign((c) => berry(c, const Offset(0, 0.08), 0.62));
      case TaskSign.strong:
        sign((c) => thumbSign(c, ZotRating.great));
      case TaskSign.trick:
        sign((c) => trickSign(c, ZotTrick.boost));
      case TaskSign.egg:
        sign((c) {
          ball(c, 0, 0.05, 0.7, 0.9, const Color(0xFFFFF0B0), edge: 0.09);
          c.drawPath(Path()..moveTo(-0.62, 0)..lineTo(-0.3, 0.26)..lineTo(-0.02, -0.1)..lineTo(0.28, 0.24)..lineTo(0.62, -0.06), line(const Color(0xFFE0A82E), 0.1));
        });
      case TaskSign.chest:
        sign(chestSign);
      case TaskSign.stump:
        z.bossFace(c, ZotBoss.stump, o, r);
      case TaskSign.kraken:
        z.bossFace(c, ZotBoss.kraken, o, r);
      case TaskSign.volcano:
        z.bossFace(c, ZotBoss.volcano, o, r);
      case TaskSign.water:
        sign((c) => elementSign(c, ZotElement.water, Offset.zero, 0.95));
      case TaskSign.fire:
        sign((c) => elementSign(c, ZotElement.fire, Offset.zero, 0.95));
      case TaskSign.treasure:
        sign((c) => treasureSign(c, ZotTreasure.lens));
      case TaskSign.puzzle:
        sign(puzzleSign);
      case TaskSign.cave:
        sign((c) => areaSign(c, ZotTheme.cave));
      case TaskSign.owl:
        z.bossFace(c, ZotBoss.owl, o, r);
      case TaskSign.rex:
        z.bossFace(c, ZotBoss.rex, o, r);
      case TaskSign.dragon:
        z.bossFace(c, ZotBoss.dragon, o, r);
      case TaskSign.bolt:
        sign((c) => elementSign(c, ZotElement.bolt, Offset.zero, 0.95));
      case TaskSign.stone:
        sign((c) => elementSign(c, ZotElement.stone, Offset.zero, 0.95));
      case TaskSign.star:
        z.face(c, ZotKind.sternLoewe, o, r, time: 0.5);
      case TaskSign.last:
        z.face(c, ZotKind.erbsenkoenig, o, r, time: 0.5);
      case TaskSign.level:
        levelStar(c, o, r, t.goal);
    }
  }

  void _paintTasks(Canvas c, Size size, ZotSprites z, double s, double time) {
    var first = true;
    for (final (i, t) in _tasks.indexed) {
      final r = row(i, size), open = t.open(_save), box = RRect.fromRectAndRadius(r, Radius.circular(28 * s)), have = t.have(_save);
      if (open) glow(c, r.center, r.width * 0.6, r.height * 0.95, Color.fromRGBO(255, 225, 90, 0.5 + sin(time * 4) * 0.3));
      c.drawRRect(box, fill(open ? const Color(0xFFFFF0A8) : const Color(0xFFF6EBCB)));
      c.drawRRect(box, line(open ? const Color(0xFFFFB82E) : const Color(0xFFE2D2A2), 4 * s));
      final k = r.height * 0.36;
      _taskSign(c, z, t, Offset(r.left + r.height * 0.55, r.center.dy), k);
      // Dots to count, or a bar for many
      final left = r.left + r.height * 1.12, right = r.right - r.height * 1.85;
      if (t.goal <= 15) {
        final d = min(38 * s, (right - left) / t.goal);
        for (var n = 0; n < t.goal; n++) {
          ball(c, left + d * (n + 0.5), r.top + r.height * 0.3, d * 0.36, d * 0.36, n < have ? const Color(0xFF55C94F) : const Color(0xFFD5C9AC), edge: d * 0.07);
        }
      } else {
        final all = Rect.fromLTWH(left, r.top + r.height * 0.18, min(right - left, 480 * s), r.height * 0.26);
        c.drawRRect(RRect.fromRectAndRadius(all, Radius.circular(all.height / 2)), fill(const Color(0xFFD5C9AC)));
        c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(all.left, all.top, max(all.height, all.width * have / t.goal), all.height), Radius.circular(all.height / 2)), fill(const Color(0xFF55C94F)));
        final n = numberText('$have / ${t.goal}', all.height * 0.75);
        n.paint(c, all.center - Offset(n.width / 2, n.height / 2));
      }
      _words(c, t.text, Offset(left, r.top + r.height * 0.52), right - left, max(12, 25 * s), color: const Color(0xFF5A4A66), middle: false);
      // The present
      final gift = Offset(r.right - r.height * 0.55, r.center.dy);
      if (open) {
        at(c, gift.dx, gift.dy, () => _present(c), sx: k * (1 + sin(time * 5) * 0.08), turn: sin(time * 7) * 0.08);
        if (first && time > 1) drawHand(c, gift, 70 * s, handPress(time));
        first = false;
      } else {
        z.sign(c, 'present', gift, k * 0.8, _present, alpha: 0.6);
      }
      final what = Offset(r.right - r.height * 1.5, r.center.dy);
      berry(c, what - Offset(0, t.apples > 0 ? 24 * s : 10 * s), 17 * s);
      _words(c, '${t.berries}', what + Offset(30 * s, t.apples > 0 ? -40 * s : -26 * s), 60 * s, max(12, 26 * s), bold: true, middle: false);
      if (t.apples > 0) {
        z.sign(c, 'apple', what + Offset(0, 26 * s), 19 * s, appleSign);
        _words(c, '${t.apples}', what + Offset(30 * s, 10 * s), 60 * s, max(12, 26 * s), bold: true, middle: false);
      }
    }
    final since = time - _tookAt;
    if (_took case final t? when since < 1.4) {
      final from = row(_tookRow, size).centerRight - Offset(60 * s, 0);
      for (var i = 0; i < min(14, t.berries) + t.apples; i++) {
        final k = (since * 1.2 - i * 0.04).clamp(0.0, 1.0);
        if (k <= 0 || k >= 1) continue;
        final o = from + Offset(sin(i * 2.4) * 240 * s * k, (-260 * sin(k * pi) + k * 160 + i % 3 * 30) * s);
        i < t.apples ? at(c, o.dx, o.dy, () => appleSign(c), sx: 26 * s) : berry(c, o, 21 * s);
      }
    }
  }

  @override
  Widget build(BuildContext context) => page((context) => LayoutBuilder(builder: (context, box) {
        final size = box.biggest, s = size.height / 800;
        return Stack(fit: StackFit.expand, children: [
          GestureDetector(
            key: const ValueKey('book'),
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) => _tap(d.localPosition, size),
            child: RepaintBoundary(child: CustomPaint(painter: ZotPainter(clock, _paint), size: Size.infinite)),
          ),
          for (final k in BookChapter.values) Positioned.fromRect(rect: _tab(k.index, size), child: IgnorePointer(child: Semantics(button: true, label: k.label, child: SizedBox.expand(key: ValueKey(k))))),
          Positioned(left: 24 * s, top: 22 * s, child: ZotButton(key: const ValueKey('back'), size: 104 * s, color: const Color(0xFF7A8AA8), label: 'Zurück', sign: backSign, onTap: () {
            sound.playTap();
            Navigator.of(context).pop();
          })),
        ]);
      }));
}
