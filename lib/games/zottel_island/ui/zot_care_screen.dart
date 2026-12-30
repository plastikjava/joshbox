import 'dart:math';
import 'package:flutter/material.dart';
import '../../../core/app_state.dart';
import '../../../core/sound_service.dart';
import '../logic/zot_battle.dart';
import '../logic/zot_growth.dart';
import '../models/zot_save.dart';
import '../models/zot_species.dart';
import '../rendering/zot_battle_art.dart';
import '../rendering/zot_brush.dart';
import '../rendering/zot_ground.dart';
import '../rendering/zot_hand.dart';
import '../rendering/zot_symbols.dart';
import 'zot_item_card.dart';
import 'zot_ui.dart';

/// Feeding, growing up and choosing the team, all on one picture.
class ZotCareScreen extends StatefulWidget {
  final AppState appState;
  final SoundService sound;
  final ZotKind? start;
  const ZotCareScreen({super.key, required this.appState, required this.sound, this.start});

  @override
  State<ZotCareScreen> createState() => ZotCareScreenState();
}

class ZotCareScreenState extends ZotState<ZotCareScreen> {
  @override
  AppState get app => widget.appState;
  @override
  SoundService get sound => widget.sound;
  ZotSave get _save => app.zottel;

  late ZotKind _selected = (widget.start ?? _firstToGrow ?? _save.team.first).small;
  ZotMon get mon => _save.mons[_selected]!;
  ZotKind? get _firstToGrow => _save.mons.values.where((m) => m.canGrow).firstOrNull?.kind;

  final List<double> _flying = []; // start times of berries on their way
  double _happy = -9, _levelUp = -9, _idle = 0;
  double hatch = 0; // 0 to 1, how far the egg is open
  bool _holding = false;
  double _grown = -9;
  int _charmPage = 0;

  static const int _charmsPerPage = 5;
  int get _charmPages => (ZotCharm.values.length / _charmsPerPage).ceil();

  /// The found ones come first, five on every page.
  List<ZotCharm> get _charmsShown => [for (final have in const [true, false]) for (final k in ZotCharm.values) if (_save.charms.contains(k) == have) k].skip(_charmPage * _charmsPerPage).take(_charmsPerPage).toList();

  static const double _fly = 0.4;

  @override
  void tick(double dt) {
    _idle += dt;
    if (mon.canGrow) {
      hatch = _holding ? min(1, hatch + dt / 1.5) : max(0, hatch - dt * 0.12);
      if (hatch >= 1) _grow();
    }
    final before = _flying.length;
    _flying.removeWhere((t) => clock.value - t >= _fly);
    if (_flying.length < before) {
      _happy = clock.value;
      sound.playPop(1 + mon.level % 6);
    }
  }

  void _grow() {
    hatch = 0;
    _holding = false;
    if (!mon.grow()) return;
    _save.discover('zot:${mon.kind.id}');
    _grown = _happy = clock.value;
    _save.hints.add('grow');
    app.saveZottel();
    sound.playWin();
    sound.hapticHeavy();
    voice(mon.kind);
  }

  void _feed() {
    _idle = 0;
    final up = feed(_save, mon);
    if (up == null) {
      sound.playInvalid();
      return;
    }
    _flying.add(clock.value);
    _save.hints.add('feed');
    app.saveZottel();
    if (up > 0) {
      _levelUp = clock.value + _fly;
      sound.playPowerUp();
      voice(mon.kind);
    } else {
      sound.playTap();
    }
  }

  void _apple() {
    _idle = 0;
    if (!_save.useApple(mon)) {
      sound.playInvalid();
      return;
    }
    _happy = clock.value;
    sound.playPowerUp();
    voice(mon.kind);
    app.saveZottel();
    setState(() {});
  }

  /// First what it does, then the choice to wear it.
  Future<void> _wear(ZotCharm k) async {
    _idle = 0;
    if (!_save.charms.contains(k)) {
      sound.playInvalid();
      return;
    }
    sound.playTap();
    final owner = _save.mons.values.where((m) => m.charm == k).firstOrNull;
    final yes = await Navigator.of(context).push(ZotItemCard.route(ZotItemCard(appState: app, sound: sound, item: k, wearer: owner?.kind, candidate: mon.kind)));
    if (!mounted || yes != true) return;
    _save.wear(k, mon);
    _happy = clock.value;
    sound.playSwap();
    app.saveZottel();
    setState(() {});
  }

  void _select(ZotKind k) {
    _idle = 0;
    voice(_save.mons[k]!.kind);
    setState(() {
      _selected = k;
      hatch = 0;
      _flying.clear();
      _levelUp = _grown = -9;
    });
  }

  void _toTeam(int place, ZotKind k) {
    _idle = 0;
    sound.playSwap();
    _save.setTeam(place, k);
    app.saveZottel();
    setState(() => _selected = k);
  }

  void _paint(Canvas c, Size size) {
    final z = spritesFor(1, size), s = size.height / 800, time = clock.value, m = mon;
    z.still(c, 'back', Offset.zero & size, (c) {
      paintBattleMeadow(c, size);
      c.drawRect(Offset.zero & size, fill(const Color(0x22FFF3C0)));
    }, maxScale: 1400 / size.width);
    final foot = Offset(size.width * 0.44, 520 * s), big = 150 * s;
    final rect = Rect.fromCenter(center: foot - Offset(0, 6 * s), width: 470 * s, height: 130 * s);
    c.drawOval(rect.shift(Offset(0, 12 * s)), fill(const Color(0xFF9A7443)));
    c.drawOval(rect, vertical(rect, const Color(0xFFFBE8BC), const Color(0xFFE6C487)));

    final fresh = time - _grown;
    if (fresh < 3) {
      at(c, foot.dx, foot.dy - big, () {
        for (var i = 0; i < 12; i++) {
          at(c, 0, 0, () => c.drawPath(polygon(const [Offset(0, 0), Offset(-0.13, -1), Offset(0.13, -1)]), fill(const Color(0x88FFF3A0))), turn: i * pi / 6);
        }
      }, sx: 380 * s, turn: time * 0.6);
    }
    if (m.canGrow) {
      // The shadow of what comes next
      final o = foot + Offset(320 * s, -4 * s);
      final p = 0.5 + sin(time * 4) * 0.3;
      glow(c, o - Offset(0, 110 * s), 190 * s, 190 * s, const Color(0xFFFFF3A0).withValues(alpha: p));
      z.shadowOf(c, m.kind.next, o, 78 * s);
      at(c, foot.dx + 205 * s, foot.dy - 250 * s, () => arrowSign(c), sx: 44 * s * (1 + sin(time * 5) * 0.12));
      glow(c, foot - Offset(0, big), 260 * s, 260 * s, const Color(0xFFFFF3A0).withValues(alpha: 0.35 + hatch * 0.6));
    }
    final mood = time - _happy < 0.9 || fresh < 3 ? ZotMood.joy : ZotMood.normal;
    final shake = m.canGrow ? sin(time * 34) * hatch * 12 * s : 0.0, k = 1 + hatch * 0.18 + (fresh < 0.5 ? (0.5 - fresh) * 0.5 : 0);
    c.save();
    c.translate(foot.dx + shake, foot.dy);
    c.scale(k);
    z.zot(c, m.kind, Offset.zero, big, time: time, mood: mood);
    c.restore();
    if (hatch > 0) {
      c.drawArc(Rect.fromCircle(center: foot - Offset(0, big), radius: 240 * s), -pi / 2, hatch * 2 * pi, false, line(Colors.white, 26 * s));
      c.drawArc(Rect.fromCircle(center: foot - Offset(0, big), radius: 240 * s), -pi / 2, hatch * 2 * pi, false, line(const Color(0xFFFFC62E), 16 * s));
    }
    if (fresh < 0.35) c.drawRect(Offset.zero & size, fill(Colors.white.withValues(alpha: 1 - fresh / 0.35)));

    // Ring that fills with every berry, level on a star, collected stars
    final ring = Offset(size.width * 0.44 - 330 * s, 330 * s), full = m.level >= ZotGrowth.maxLevel;
    c.drawCircle(ring, 74 * s, line(const Color(0xCC2B2348), 30 * s));
    c.drawArc(Rect.fromCircle(center: ring, radius: 74 * s), -pi / 2, 2 * pi * (full ? 1 : max(0.02, m.progress)), false, line(full ? const Color(0xFFFFD23E) : const Color(0xFFE858B0), 20 * s));
    final jump = time - _levelUp, grow = jump > 0 && jump < 0.6 ? 1 + sin(jump / 0.6 * pi) * 0.5 : 1.0;
    levelStar(c, ring, 56 * s * grow, m.level);
    for (var i = 0; i < ZotGrowth.maxStars; i++) {
      solid(c, starPath(ring + Offset((i - 2) * 38 * s, 128 * s), 18 * s), i < m.stars ? const Color(0xFFFFD23E) : const Color(0x99574F78), edge: 2.5 * s);
    }
    elementSign(c, m.kind.element, ring + Offset(-42 * s, -128 * s), 34 * s);
    z.sign(c, ('trick', m.kind.trick), ring + Offset(42 * s, -128 * s), 32 * s, (c) => trickSign(c, m.kind.trick), alpha: m.knowsTrick ? 1 : 0.35);
    // How fit it is
    final bar_ = Rect.fromCenter(center: foot - Offset(0, big * 2.45), width: 230 * s, height: 24 * s), round = Radius.circular(12 * s);
    c.drawRRect(RRect.fromRectAndRadius(bar_.inflate(5 * s), round * 1.4), fill(const Color(0xDD2B2348)));
    if (m.health > 0) c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(bar_.left, bar_.top, max(bar_.height, bar_.width * m.health), bar_.height), round), fill(healthColor(m.health)));
    heart(c, bar_.centerLeft, 22 * s);
    if (m.charm case final charm?) {
      final o = foot + Offset(-168 * s, -52 * s);
      c.drawCircle(o, 42 * s, fill(const Color(0xDDFFFFFF)));
      z.sign(c, charm, o, 30 * s, (c) => charmSign(c, charm));
    }

    for (final t in _flying) {
      final f = (time - t) / _fly, from = _basket(size).center;
      berry(c, Offset.lerp(from, foot - Offset(0, big), Curves.easeIn.transform(f.clamp(0, 1)))! - Offset(0, sin(f * pi) * 120 * s), 30 * s * (1.2 - f * 0.5));
    }
    if (m.canGrow && !_holding && (_idle > 0.8 && !_save.hints.contains('grow') || _idle > 6)) {
      drawHand(c, foot - Offset(0, big), 90 * s, (time % 2.4 / 0.4).clamp(0, 1));
    } else if (!m.canGrow && _save.berries > 0 && !full && (_idle > 0.8 && !_save.hints.contains('feed') || _idle > 6)) {
      drawHand(c, _basket(size).center, 90 * s, handPress(time));
    }
  }

  Rect _basket(Size size) {
    final s = size.height / 800;
    return Rect.fromCenter(center: Offset(size.width - 165 * s, 180 * s), width: 210 * s, height: 210 * s);
  }

  Widget _face(ZotKind small, double d) {
    final m = _save.mons[small]!;
    return CustomPaint(
      size: Size.square(d),
      painter: ZotPainter(clock, (c, size) {
        final o = size.center(Offset.zero), chosen = small == _selected;
        if (chosen) glow(c, o, d * 0.62, d * 0.62, const Color(0xFFFFF3A0));
        sprites.face(c, m.kind, o, d * 0.4, time: clock.value + small.index);
        healthRing(c, o, d * 0.455, m.health);
        if (m.canGrow) _egg(c, o + Offset(d * 0.32, -d * 0.32), d * (0.16 + sin(clock.value * 5) * 0.02));
        levelStar(c, o + Offset(-d * 0.32, d * 0.34), d * 0.15, m.level);
      }),
    );
  }

  void _charm(Canvas c, Size d, ZotCharm k) {
    final o = Offset(d.width / 2, d.width / 2), r = d.width * 0.46, have = _save.charms.contains(k);
    final owner = _save.mons.values.where((m) => m.charm == k).firstOrNull, mine = identical(owner, mon);
    if (mine) glow(c, o, r * 1.4, r * 1.4, const Color(0xFFFFF3A0));
    c.drawCircle(o, r, fill(have ? const Color(0xEEFFFBE8) : const Color(0x66FFFFFF)));
    c.drawCircle(o, r, line(mine ? const Color(0xFFFFB82E) : Colors.white, r * (mine ? 0.14 : 0.08)));
    if (!have) {
      final t = numberText('?', r, const Color(0x99574F78));
      t.paint(c, o - Offset(t.width / 2, t.height / 2));
      return;
    }
    sprites.sign(c, k, o, r * 0.68, (c) => charmSign(c, k));
    if (owner != null) sprites.face(c, owner.kind, Offset(d.width / 2, d.width * 1.12), d.width * 0.23, time: 0.5);
  }

  void _moreCharms(Canvas c, Size d) {
    final o = Offset(d.width / 2, d.width / 2), r = d.width * 0.46;
    c.drawCircle(o, r, fill(const Color(0xFF6BB8E8)));
    c.drawCircle(o, r, line(Colors.white, r * 0.08));
    at(c, o.dx, o.dy, () => backSign(c), sx: -r * 0.8, sy: r * 0.8);
    for (var i = 0; i < _charmPages; i++) {
      c.drawCircle(Offset(o.dx + (i - (_charmPages - 1) / 2) * r * 0.5, d.width * 1.12), r * (i == _charmPage ? 0.17 : 0.11), fill(i == _charmPage ? Colors.white : const Color(0x99FFFFFF)));
    }
  }

  void _egg(Canvas c, Offset o, double r) {
    ball(c, o.dx, o.dy, r * 0.8, r, const Color(0xFFFFF0B0), edge: r * 0.14);
    final crack = Path()..moveTo(o.dx - 0.6 * r, o.dy - 0.1 * r);
    for (final (x, y) in const [(-0.25, 0.2), (0.0, -0.15), (0.3, 0.2), (0.6, -0.1)]) {
      crack.lineTo(o.dx + x * r, o.dy + y * r);
    }
    c.drawPath(crack, line(const Color(0xFFE0A82E), r * 0.12));
  }

  @override
  Widget build(BuildContext context) => page((context) => LayoutBuilder(builder: (context, box) {
        final size = box.biggest, s = size.height / 800, basket = _basket(size), d = 148 * s;
        final rest = [for (final k in _save.mons.keys) if (!_save.team.contains(k)) k];
        final chosenAtHome = rest.contains(_selected);
        return Stack(fit: StackFit.expand, children: [
          RepaintBoundary(child: CustomPaint(painter: ZotPainter(clock, _paint))),
          // The figure takes berries and hatches under the finger
          Positioned(
            left: size.width * 0.44 - 200 * s, top: 150 * s, width: 400 * s, height: 420 * s,
            child: DragTarget<String>(
              onWillAcceptWithDetails: (d) => d.data == 'berry',
              onAcceptWithDetails: (_) => _feed(),
              builder: (_, _, _) => Listener(
                behavior: HitTestBehavior.opaque,
                onPointerDown: (_) {
                  _idle = 0;
                  if (mon.canGrow) {
                    _holding = true;
                    hatch = min(0.99, hatch + 0.12); // tapping again and again works too
                    sound.playSwap();
                  } else {
                    _happy = clock.value;
                    voice(mon.kind);
                  }
                },
                onPointerUp: (_) => _holding = false,
                onPointerCancel: (_) => _holding = false,
                child: Semantics(label: mon.canGrow ? 'Entwickeln: gedrückt halten' : mon.kind.label, button: true, child: const SizedBox.expand(key: ValueKey('figure'))),
              ),
            ),
          ),
          Positioned.fromRect(
            rect: basket,
            child: Draggable<String>(
              data: 'berry',
              maxSimultaneousDrags: _save.berries > 0 ? 1 : 0,
              dragAnchorStrategy: pointerDragAnchorStrategy,
              feedback: CustomPaint(painter: _BerryPainter(34 * s)),
              child: ZotButton(
                key: const ValueKey('berries'), size: basket.width, color: const Color(0xFFE88AC4), label: 'Füttern, ${_save.berries} Beeren', count: _save.berries,
                sign: (c) => berry(c, const Offset(0, 0.08), 0.62), onTap: _feed,
              ),
            ),
          ),
          Positioned(
            left: size.width * 0.44 - 384 * s, top: 484 * s,
            child: ZotButton(
              key: const ValueKey('apple'), size: 108 * s, color: _save.apples > 0 && mon.health < 1 ? const Color(0xFF8FD46A) : const Color(0xFF9AA0AE), label: 'Apfel geben', count: _save.apples,
              glowing: _save.apples > 0 && mon.health < 0.4, sign: healSign, onTap: _apple,
            ),
          ),
          // Lucky charms: a touch puts one on or takes it off
          Positioned(
            right: 24 * s, top: 318 * s, width: 288 * s, height: 266 * s,
            child: Wrap(spacing: 6 * s, runSpacing: 6 * s, children: [
              for (final k in _charmsShown)
                GestureDetector(
                  key: ValueKey(k), behavior: HitTestBehavior.opaque, onTap: () => _wear(k),
                  child: Semantics(
                    button: true, label: _save.charms.contains(k) ? '${k.label}: ${k.text}' : 'Noch nicht gefunden',
                    child: CustomPaint(size: Size(92 * s, 128 * s), painter: ZotPainter(clock, (c, d) => _charm(c, d, k))),
                  ),
                ),
              // Turns to the next five, the dots show the page
              GestureDetector(
                key: const ValueKey('more_charms'), behavior: HitTestBehavior.opaque,
                onTap: () {
                  _idle = 0;
                  sound.playTap();
                  setState(() => _charmPage = (_charmPage + 1) % _charmPages);
                },
                child: Semantics(button: true, label: 'Mehr Glücksbringer', child: CustomPaint(size: Size(92 * s, 128 * s), painter: ZotPainter(clock, _moreCharms))),
              ),
            ]),
          ),
          Positioned(left: 24 * s, top: 20 * s, child: ZotButton(key: const ValueKey('back'), size: 104 * s, color: const Color(0xFF7A8AA8), label: 'Zurück', sign: backSign, onTap: () {
            sound.playTap();
            Navigator.of(context).pop();
          })),
          // Three places by the fire, everybody else next to them
          Positioned(
            left: 20 * s, right: 20 * s, bottom: 14 * s, height: 186 * s,
            child: Row(children: [
              Container(
                padding: EdgeInsets.symmetric(horizontal: 14 * s),
                decoration: BoxDecoration(color: const Color(0xCC7A4E2C), borderRadius: BorderRadius.circular(50 * s), border: Border.all(color: const Color(0xFFFFD98A), width: 5 * s)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  SizedBox(width: 84 * s, height: d, child: CustomPaint(painter: ZotPainter(clock, (c, z) => at(c, z.width / 2, z.height * 0.66, () => campfire(0, 0, 1, clock.value).draw(c), sx: 46 * s)))),
                  for (var i = 0; i < ZotSave.teamSize; i++)
                    DragTarget<ZotKind>(
                      onWillAcceptWithDetails: (d) => i <= _save.team.length && !(i == _save.team.length && _save.team.contains(d.data)),
                      onAcceptWithDetails: (d) => _toTeam(i, d.data),
                      builder: (_, over, _) => GestureDetector(
                        key: ValueKey('team_$i'),
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          if (chosenAtHome) {
                            _toTeam(i, _selected);
                          } else if (i < _save.team.length) {
                            _select(_save.team[i]);
                          }
                        },
                        child: SizedBox.square(
                          dimension: d,
                          child: Stack(fit: StackFit.expand, children: [
                            CustomPaint(painter: _SlotPainter(clock, over.isNotEmpty || chosenAtHome)),
                            if (i < _save.team.length) Draggable<ZotKind>(data: _save.team[i], feedback: _face(_save.team[i], d), child: _face(_save.team[i], d)),
                          ]),
                        ),
                      ),
                    ),
                ]),
              ),
              SizedBox(width: 20 * s),
              Expanded(
                child: ListView(scrollDirection: Axis.horizontal, clipBehavior: Clip.none, children: [
                  for (final k in rest)
                    Center(
                      child: Draggable<ZotKind>(
                        data: k,
                        affinity: Axis.vertical,
                        feedback: _face(k, d),
                        child: GestureDetector(key: ValueKey('home_${k.id}'), behavior: HitTestBehavior.opaque, onTap: () => _select(k), child: _face(k, d)),
                      ),
                    ),
                ]),
              ),
            ]),
          ),
        ]);
      }));
}

class _BerryPainter extends CustomPainter {
  final double r;
  _BerryPainter(this.r);
  @override
  void paint(Canvas canvas, Size size) => berry(canvas, Offset.zero, r);
  @override
  bool shouldRepaint(_BerryPainter old) => false;
}

class _SlotPainter extends CustomPainter {
  final ValueNotifier<double> clock;
  final bool open;
  _SlotPainter(this.clock, this.open) : super(repaint: open ? clock : null);

  @override
  void paint(Canvas canvas, Size size) {
    final o = size.center(Offset.zero), r = size.width * 0.44;
    canvas.drawCircle(o, r, fill(const Color(0x55FFFFFF)));
    canvas.drawCircle(o, r * (open ? 1.03 + sin(clock.value * 5) * 0.05 : 1), line(open ? const Color(0xFFFFE25E) : const Color(0xAAFFFFFF), size.width * (open ? 0.06 : 0.03)));
  }

  @override
  bool shouldRepaint(_SlotPainter old) => old.open != open;
}
