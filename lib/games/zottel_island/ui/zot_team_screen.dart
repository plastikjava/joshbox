import 'dart:math';
import 'package:flutter/material.dart';
import '../../../core/app_state.dart';
import '../../../core/sound_service.dart';
import '../logic/zot_battle.dart';
import '../logic/zot_growth.dart';
import '../models/zot_area.dart';
import '../models/zot_save.dart';
import '../models/zot_species.dart';
import '../rendering/zot_battle_art.dart';
import '../rendering/zot_brush.dart';
import '../rendering/zot_ground.dart';
import '../rendering/zot_hand.dart';
import '../rendering/zot_symbols.dart';
import 'zot_care_screen.dart';
import 'zot_ui.dart';

/// All species at a glance: who is here, how strong they are, who is
/// good against the boss, and who comes along.
class ZotTeamScreen extends StatefulWidget {
  final AppState appState;
  final SoundService sound;
  const ZotTeamScreen({super.key, required this.appState, required this.sound});

  @override
  State<ZotTeamScreen> createState() => ZotTeamScreenState();
}

class ZotTeamScreenState extends ZotState<ZotTeamScreen> {
  @override
  AppState get app => widget.appState;
  @override
  SoundService get sound => widget.sound;
  ZotSave get _save => app.zottel;

  late ZotKind selected = _save.team.first;
  ZotElement? filter;
  double _touchedAt = -9, _idle = 0, _movedAt = -9;
  bool _leaving = false;

  ZotMon? get _mon => _save.mons[selected];
  ZotBoss get _boss => ZotArea.all[_save.area].guard;
  bool get _home => _mon != null && !_save.team.contains(selected);

  // --- Places ----------------------------------------------------------------

  Rect _left(Size size) {
    final s = size.height / 800;
    return Rect.fromLTRB(20 * s, 20 * s, size.width * 0.37, size.height - 20 * s);
  }

  Rect _right(Size size) {
    final s = size.height / 800;
    return Rect.fromLTRB(size.width * 0.37 + 18 * s, 20 * s, size.width - 20 * s, size.height - 20 * s);
  }

  static const _tabs = 6;

  /// Filter [i]: all, then one for every element.
  Rect tab(int i, Size size) {
    final r = _right(size), s = size.height / 800;
    final w = min(104 * s, (r.width - 184 * s) / _tabs);
    return Rect.fromLTWH(r.left + 4 * s + i * w, r.top, w - 10 * s, 88 * s);
  }

  Rect cell(ZotKind small, Size size) {
    final i = small.familyIndex, r = _right(size), s = size.height / 800, page = Rect.fromLTRB(r.left, r.top + 98 * s, r.right, r.bottom - 176 * s);
    final w = page.width / 7, h = page.height / 4;
    return Rect.fromLTWH(page.left + i % 7 * w, page.top + i ~/ 7 * h, w, h).deflate(4 * s);
  }

  Rect slot(int i, Size size) {
    final r = _right(size), s = size.height / 800;
    return Rect.fromLTWH(r.left + (104 + i * 156) * s, r.bottom - 160 * s, 148 * s, 148 * s);
  }

  void _tap(Offset p, Size size) {
    _idle = 0;
    for (var i = 0; i < _tabs; i++) {
      if (!tab(i, size).contains(p)) continue;
      sound.playSwap();
      filter = i == 0 ? null : ZotElement.values[i - 1];
      return;
    }
    for (final k in ZotKind.smallOnes) {
      if (!cell(k, size).contains(p)) continue;
      _choose(k);
      return;
    }
    for (var i = 0; i < ZotSave.teamSize; i++) {
      if (!slot(i, size).contains(p)) continue;
      if (_home) {
        _save.setTeam(i, selected);
        _movedAt = clock.value;
        sound.playPowerUp();
        voice(_mon!.kind);
        app.saveZottel();
      } else if (i < _save.team.length) {
        _choose(_save.team[i]);
      }
      return;
    }
    if (_left(size).contains(p) && p.dy > 130 * size.height / 800) _choose(selected);
  }

  void _choose(ZotKind k) {
    setState(() => selected = k);
    _touchedAt = clock.value;
    if (_save.mons[k] case final m?) {
      voice(m.kind);
    } else {
      sound.playInvalid();
    }
  }

  @override
  void tick(double dt) => _idle += dt;

  // --- Pictures --------------------------------------------------------------

  void _panel(Canvas c, Rect r, double s, Color a, Color b) {
    final box = RRect.fromRectAndRadius(r, Radius.circular(34 * s));
    c.drawRRect(box.shift(Offset(0, 8 * s)), fill(const Color(0x55102848)));
    c.drawRRect(box, vertical(r, a, b));
    c.drawRRect(box, line(Colors.white, 6 * s));
  }

  void _paint(Canvas c, Size size) {
    final z = spritesFor(1, size), s = size.height / 800, time = clock.value;
    z.still(c, 'back', Offset.zero & size, (c) {
      paintBattleMeadow(c, size, ZotArea.all[_save.area].theme);
      c.drawRect(Offset.zero & size, fill(const Color(0x55203050)));
    }, maxScale: 1400 / size.width);
    _paintLeft(c, _left(size), s, time);
    for (var i = 0; i < _tabs; i++) {
      final r = tab(i, size), e = i == 0 ? null : ZotElement.values[i - 1], on = e == filter;
      paintButton(c, r, on ? const Color(0xFFFFD25A) : const Color(0xFFB9C2DA));
      if (e == null) {
        z.sign(c, 'all', r.center, 29 * s, teamSign);
      } else {
        elementSign(c, e, r.center, 29 * s);
      }
    }
    // Who guards this area: the thumbs are about him
    final top = _right(size), face = Offset(top.right - 56 * s, top.top + 44 * s);
    z.sign(c, ('thumb', ZotRating.great), face - Offset(84 * s, 0), 27 * s, (c) => thumbSign(c, ZotRating.great));
    z.bossFace(c, _boss, face, 42 * s, dark: !_save.known.contains('boss:${_boss.name}'));
    for (final k in ZotKind.smallOnes) {
      _paintCell(c, k, cell(k, size), s, time);
    }
    final bench = Rect.fromLTRB(top.left, top.bottom - 168 * s, top.left + 580 * s, top.bottom);
    c.drawRRect(RRect.fromRectAndRadius(bench, Radius.circular(50 * s)), fill(const Color(0xDD7A4E2C)));
    c.drawRRect(RRect.fromRectAndRadius(bench, Radius.circular(50 * s)), line(const Color(0xFFFFD98A), 6 * s));
    at(c, bench.left + 56 * s, bench.center.dy + 34 * s, () => campfire(0, 0, 1, time).draw(c), sx: 52 * s);
    for (var i = 0; i < ZotSave.teamSize; i++) {
      final r = slot(i, size), o = r.center, free = _home && i <= _save.team.length;
      c.drawCircle(o, r.width * 0.45, fill(const Color(0x55FFFFFF)));
      c.drawCircle(o, r.width * 0.45 * (free ? 1.03 + sin(time * 5) * 0.04 : 1), line(free ? const Color(0xFFFFE25E) : const Color(0xAAFFFFFF), (free ? 9 : 5) * s));
      if (i >= _save.team.length) continue;
      final m = _save.mons[_save.team[i]]!, hop = identical(m, _mon) ? sin(((time - _movedAt) * 2).clamp(0, 1) * pi) * 20 * s : 0.0;
      z.face(c, m.kind, o - Offset(0, hop), r.width * 0.39, time: time + i, mood: hop > 0 ? ZotMood.joy : ZotMood.normal);
      healthRing(c, o, r.width * 0.44, m.health);
      levelStar(c, o + Offset(r.width * 0.33, r.width * 0.34), r.width * 0.15, m.level);
    }
    if (_home && _idle > 1.2) drawHand(c, slot(min(2, _save.team.length), size).center, 78 * s, handPress(time));
  }

  void _paintCell(Canvas c, ZotKind small, Rect r, double unit, double time) {
    final s = min(unit, r.width / 128);
    final m = _save.mons[small], k = m?.kind ?? small, z = sprites, on = small == selected, dim = filter != null && filter != small.element;
    final box = RRect.fromRectAndRadius(r, Radius.circular(26 * s));
    c.drawRRect(box, vertical(r, m == null ? const Color(0xFFDDE1EC) : Colors.white, m == null ? const Color(0xFFB9C0D2) : tint(k.element.color, 0.55)));
    c.drawRRect(box, line(on ? const Color(0xFFFFB82E) : (m == null ? const Color(0xFF9AA2B8) : k.element.color), (on ? 9 : 4) * s));
    final d = min(r.width * 0.26, r.height * 0.31), foot = Offset(r.center.dx, r.bottom - r.height * 0.17);
    if (m == null) {
      z.shadowOf(c, small, foot, d * 1.05);
      final t = numberText('?', r.height * 0.3, Colors.white);
      t.paint(c, Offset(r.center.dx - t.width / 2, r.center.dy - t.height * 0.42));
    } else {
      z.zot(c, k, foot, d, time: on ? time : 0.5, mood: m.canGrow ? ZotMood.joy : ZotMood.normal);
      levelStar(c, r.topLeft + Offset(24 * s, 26 * s), 23 * s, m.level);
      final rate = effectOf(k.element, _boss.body.element);
      if (rate != 1) z.sign(c, ('thumb', rate > 1), r.topRight + Offset(-25 * s, 27 * s), 20 * s, (c) => thumbSign(c, rate > 1 ? ZotRating.great : ZotRating.bad));
      final bar_ = Rect.fromLTRB(r.left + 14 * s, r.bottom - 18 * s, r.right - 14 * s, r.bottom - 8 * s), round = Radius.circular(5 * s);
      c.drawRRect(RRect.fromRectAndRadius(bar_, round), fill(const Color(0x882B2348)));
      if (m.health > 0) c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(bar_.left, bar_.top, max(bar_.height, bar_.width * m.health), bar_.height), round), fill(healthColor(m.health)));
      if (m.canGrow) {
        at(c, r.right - 24 * s, r.bottom - 42 * s, () => eggSign(c), sx: 20 * s * (1 + sin(time * 5) * 0.12));
      } else if (m.charm case final charm?) {
        z.sign(c, charm, Offset(r.right - 24 * s, r.bottom - 42 * s), 17 * s, (c) => charmSign(c, charm));
      }
      if (_save.team.contains(small)) at(c, r.left + 24 * s, r.bottom - 32 * s, () => campfire(0, 0, 1, time).draw(c), sx: 17 * s);
    }
    if (dim) c.drawRRect(box, fill(const Color(0xB0606A88)));
  }

  void _paintLeft(Canvas c, Rect r, double s, double time) {
    final m = _mon, k = m?.kind ?? selected, z = sprites;
    _panel(c, r, s, tint(k.element.color, 0.88), tint(k.element.color, 0.5));
    final mid = r.center.dx, foot = Offset(mid, r.top + 366 * s), t = ((time - _touchedAt) / 1.2).clamp(0.0, 1.0), big = min(112 * s, r.width * 0.24);
    glow(c, foot - Offset(0, big), big * 1.9, big * 1.7, const Color(0xCCFFFFFF));
    final ground = Rect.fromCenter(center: foot, width: big * 3, height: big * 0.8);
    c.drawOval(ground, vertical(ground, const Color(0xFFFBE8BC), const Color(0xFFE6C487)));
    m == null ? z.shadowOf(c, k, foot, big) : z.zot(c, k, foot, big, time: time, attack: t < 1 ? t : 0, mood: t < 1 ? ZotMood.joy : ZotMood.normal);
    final name = numberText(m == null && !_save.known.contains('seen:${k.id}') && !_save.known.contains('zot:${k.id}') ? '???' : k.label, max(15, 38 * s));
    name.paint(c, Offset(mid - name.width / 2, r.top + 404 * s));
    final x0 = r.left + 24 * s, w = r.width - 48 * s;
    if (m == null) {
      // Where to look for it
      final homes = ZotArea.homesOf(k).toList(), d = min(58 * s, w * 0.13);
      z.sign(c, 'shoe', Offset(mid - d * 2.2, r.top + 540 * s), d * 0.85, shoeSign);
      at(c, mid - d * 0.5, r.top + 540 * s, () => arrowSign(c), sx: d * 0.6);
      for (final (i, a) in homes.take(2).indexed) {
        z.sign(c, a.id, Offset(mid + d * (1.2 + i * 2.2), r.top + 540 * s), d, (c) => areaSign(c, a.theme, a.index));
      }
    } else {
      levelStar(c, Offset(r.right - 58 * s, r.top + 60 * s), 40 * s, m.level);
      // Health and strength, compared with the best friend
      final all = _save.mons.values, hp = all.map((m) => m.maxHp).reduce(max), power = all.map((m) => m.attack).reduce(max);
      for (final (i, (v, col)) in [(m.maxHp / hp, const Color(0xFFFF5A78)), (m.attack / power, const Color(0xFFFFA62E))].indexed) {
        final y = r.top + (480 + i * 48) * s, bar_ = Rect.fromLTRB(x0 + 54 * s, y - 14 * s, x0 + w, y + 14 * s), round = Radius.circular(14 * s);
        i == 0 ? heart(c, Offset(x0 + 20 * s, y), 21 * s) : z.sign(c, 'paw', Offset(x0 + 20 * s, y), 20 * s, pawSign);
        c.drawRRect(RRect.fromRectAndRadius(bar_, round), fill(const Color(0x552B2348)));
        c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(bar_.left, bar_.top, max(bar_.height, bar_.width * v), bar_.height), round), fill(col));
      }
      // Element, trick, good against, bad against, charm
      final u = w / 5.4, y = r.top + 590 * s, d = min(30 * s, u * 0.42);
      Offset at_(double i) => Offset(x0 + u * (i + 0.5), y);
      elementSign(c, k.element, at_(0), d);
      z.sign(c, ('trick', k.trick), at_(1), d, (c) => trickSign(c, k.trick), alpha: m.knowsTrick ? 1 : 0.35);
      for (final (i, es, rate) in [(2.1, k.element.strong, ZotRating.great), (3.3, k.element.weak, ZotRating.bad)]) {
        elementPair(c, es, at_(i), d * 0.95);
        z.sign(c, ('thumb', rate), at_(i) + Offset(d * 1.05, -d * 0.6), d * 0.66, (c) => thumbSign(c, rate));
      }
      if (m.charm case final charm?) {
        z.sign(c, charm, at_(4.5), d, (c) => charmSign(c, charm));
      } else {
        c.drawCircle(at_(4.5), d * 0.9, line(const Color(0x882B2348), 3 * s));
      }
    }
    // All steps, with the level each one needs
    for (final (j, step) in k.family.indexed) {
      final known = _save.known.contains('zot:${step.id}'), d = min(58 * s, w * 0.1), o = Offset(mid + (j - 1.5) * w * 0.255, r.bottom - 76 * s);
      if (j > 0) at(c, o.dx - w * 0.1275, o.dy, () => arrowSign(c), sx: d * 0.3);
      c.drawCircle(o, d, fill(const Color(0xBBFFFFFF)));
      if (m != null && step == k) c.drawCircle(o, d, line(const Color(0xFFFFB82E), 6 * s));
      known ? z.face(c, step, o, d * 0.8, time: 0.5) : z.shadowOf(c, step, o + Offset(0, d * 0.66), d * 0.5);
      if (j > 0 && (m == null || m.kind.stage < j)) levelStar(c, o + Offset(d * 0.75, -d * 0.7), d * 0.36, ZotGrowth.evolveLevels[j - 1]);
    }
  }

  Future<void> _care() async {
    if (_leaving) return;
    _leaving = true;
    sound.playTap();
    await Navigator.of(context).push(zotRoute<void>(ZotCareScreen(appState: app, sound: sound, start: _mon == null ? null : selected)));
    if (!mounted) return;
    _leaving = false;
    setState(() => _idle = 0);
  }

  @override
  Widget build(BuildContext context) => page((context) => LayoutBuilder(builder: (context, box) {
        final size = box.biggest, s = size.height / 800;
        return Stack(fit: StackFit.expand, children: [
          GestureDetector(
            key: const ValueKey('team_page'),
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) => _tap(d.localPosition, size),
            child: RepaintBoundary(child: CustomPaint(painter: ZotPainter(clock, _paint), size: Size.infinite)),
          ),
          Positioned(left: 34 * s, top: 32 * s, child: ZotButton(key: const ValueKey('back'), size: 100 * s, color: const Color(0xFF7A8AA8), label: 'Zurück', sign: backSign, onTap: () {
            sound.playTap();
            Navigator.of(context).pop();
          })),
          Positioned(right: 24 * s, bottom: 34 * s, child: ZotButton(key: const ValueKey('to_care'), size: 132 * s, color: const Color(0xFFE88AC4), label: 'Füttern', count: _save.berries, glowing: _save.anyCanGrow, sign: (c) => berry(c, const Offset(0, 0.08), 0.62), onTap: _care)),
        ]);
      }));
}

/// An egg with a crack: this one can grow up.
void eggSign(Canvas c) {
  ball(c, 0, 0, 0.8, 1, const Color(0xFFFFF0B0), edge: 0.14);
  c.drawPath(Path()..moveTo(-0.6, -0.1)..lineTo(-0.25, 0.2)..lineTo(0, -0.15)..lineTo(0.3, 0.2)..lineTo(0.6, -0.1), line(const Color(0xFFE0A82E), 0.12));
}
