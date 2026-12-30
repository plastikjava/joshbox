import 'dart:math';
import 'package:flutter/material.dart';
import '../../../core/app_state.dart';
import '../../../core/sound_service.dart';
import '../logic/zot_battle.dart';
import '../logic/zot_world.dart';
import '../models/zot_area.dart';
import '../models/zot_save.dart';
import '../models/zot_secrets.dart';
import '../models/zot_species.dart';
import '../rendering/zot_battle_art.dart';
import '../rendering/zot_brush.dart';
import '../rendering/zot_ground.dart';
import '../rendering/zot_hand.dart';
import '../rendering/zot_symbols.dart';
import '../rendering/zot_world_art.dart';
import 'zot_battle_screen.dart';
import 'zot_book_screen.dart';
import 'zot_care_screen.dart';
import 'zot_help_screen.dart';
import 'zot_item_card.dart';
import 'zot_map_screen.dart';
import 'zot_puzzle_screen.dart';
import 'zot_team_screen.dart';
import 'zot_ui.dart';

/// The island: walk around, meet figures, visit the campfire.
class ZotWorldScreen extends StatefulWidget {
  final AppState appState;
  final SoundService sound;
  const ZotWorldScreen({super.key, required this.appState, required this.sound});

  @override
  State<ZotWorldScreen> createState() => ZotWorldScreenState();
}

class ZotWorldScreenState extends ZotState<ZotWorldScreen> {
  @override
  AppState get app => widget.appState;
  @override
  SoundService get sound => widget.sound;
  ZotSave get _save => app.zottel;

  late ZotWorld world;
  late ZotWorldArt art;
  double _cameAt = -9; // when this area was entered

  @override
  void initState() {
    super.initState();
    _enter(_save.area);
  }

  void _enter(int i, {bool fromRight = false, bool cave = false, Point<double>? start}) {
    final a = (cave ? ZotArea.caves : ZotArea.all)[i];
    _later.clear();
    _save.area = i;
    world = ZotWorld(a, bossWins: _save.winsOver(a.guard), opened: _save.charms, found: _save.found, fromRight: fromRight, start: start);
    art = ZotWorldArt(world, _save);
    _ground?.dispose();
    _ground = null;
    _camera = null;
    _idle = 0;
    _cameAt = clock.value;
    if (_save.started) _save.discover('area:${a.id}');
  }

  // --- Secrets ---------------------------------------------------------------

  /// What happens a moment later, when the short show on the map is over.
  final List<(double, VoidCallback)> _later = [];
  void _soon(double seconds, VoidCallback what) => _later.add((clock.value + seconds, what));

  void enterCave(int i) {
    setState(() => _enter(i, cave: true, start: Point(1.8, ZotArea.caves[i].path.first.$2 + 0.2)));
    app.saveZottel();
    sound.playSpecial();
  }

  /// Back to daylight, right in front of the cave.
  void _outside() {
    final i = world.area.index, o = ZotSecret.of(ZotArea.all[i]).firstWhere((o) => o.kind == SecretKind.cave);
    setState(() => _enter(i, start: Point(o.x, o.y + 0.9)));
    app.saveZottel();
    sound.playSpecial();
  }

  void _secret(ZotSecret o) {
    final place = Offset(o.x, o.y);
    _save.discover(switch (o.kind) { SecretKind.dig => 'thing:dig', SecretKind.puzzle => 'thing:puzzle', _ => 'thing:gate' });
    switch (o.kind) {
      case SecretKind.dig:
        sound.playPop(5);
        _present(o);
      case SecretKind.puzzle:
        _puzzle(o);
      case SecretKind.gate || SecretKind.cave:
        if (_save.found.contains(o.id)) {
          if (o.kind == SecretKind.cave) enterCave(world.area.index);
          return;
        }
        // Any friend with the right element helps, those on the team first
        final friend = [..._save.teamMons, ..._save.mons.values].where((m) => m.kind.element == o.need).firstOrNull;
        if (friend == null) {
          art.fx.add(WorldFx(place, clock.value, need: o.need));
          sound.playInvalid();
          return;
        }
        _save.found.add(o.id);
        art.opening[o.id] = clock.value;
        world.rest(); // nobody disturbs the show
        art.fx.add(WorldFx(place, clock.value, helper: friend.kind));
        voice(friend.kind);
        sound.playSpecial();
        if (o.kind == SecretKind.gate) {
          _present(o, wait: 1.7);
        } else {
          _soon(1.9, () {
            // Only if he still stands in front of it
            if (!world.walking && world.hero.distanceTo(world.placeAt(o)) < 1.2) enterCave(world.area.index);
          });
        }
    }
    app.saveZottel();
  }

  /// The present is safe at once, the show may take a moment.
  void _present(ZotSecret o, {double wait = 0.4}) {
    _save
      ..berries += o.berries
      ..apples = min(_save.maxApples, _save.apples + o.apples);
    if (o.gift case final gift?) {
      _save.treasures.add(gift);
      _save.discover('treasure:${gift.name}');
      _soon(wait, () => _showItem(gift));
    }
    _soon(wait, () {
      final at_ = Offset(o.x, o.y);
      if (o.berries > 0) art.fx.add(WorldFx(at_, clock.value, berries: min(7, o.berries)));
      if (o.apples > 0) art.fx.add(WorldFx(at_, clock.value, apple: true));
      sound.playWin();
    });
    app.saveZottel();
  }

  Future<void> _showItem(Object item, {ZotKind? wearer}) async {
    if (_leaving) return;
    _leaving = true;
    await Navigator.of(context).push(ZotItemCard.route(ZotItemCard(appState: app, sound: sound, item: item, found: true, wearer: wearer)));
    if (!mounted) return;
    _leaving = false;
    setState(() => _idle = 0);
  }

  Future<void> _puzzle(ZotSecret o) async {
    if (_leaving) return;
    _leaving = true;
    sound.playSpecial();
    final first = !_save.found.contains(o.id);
    final solved = await Navigator.of(context).push(zotRoute<bool>(ZotPuzzleScreen(appState: app, sound: sound, puzzle: o.puzzle!, level: first ? o.level : min(3, o.level + 1), theme: world.area.theme)));
    if (!mounted) return;
    _leaving = false;
    _idle = 0;
    if (solved ?? false) {
      _save.add('puzzle');
      if (first) {
        _save.found.add(o.id);
        _present(o);
      } else {
        _save.berries += 3;
        art.fx.add(WorldFx(Offset(o.x, o.y), clock.value, berries: 3));
        app.saveZottel();
      }
    }
    setState(() {});
  }

  void _travel(int i, {bool fromRight = false}) {
    if (!zotAreaOpen(app, i)) return;
    setState(() => _enter(i, fromRight: fromRight));
    app.saveZottel();
    sound.playSpecial();
  }

  /// The one who needs it most eats an apple.
  void _apple() {
    final m = _save.weakest;
    if (m == null || !_save.useApple(m)) {
      sound.playInvalid();
      return;
    }
    art.fx.add(WorldFx(Offset(world.hero.x, world.hero.y), clock.value, hearts: true));
    sound.playPowerUp();
    voice(m.kind);
    app.saveZottel();
    setState(() {});
  }
  ZotGroundTiles? _ground;
  double _groundScale = 0;
  Offset? _camera;
  double _idle = 0;
  bool _leaving = false;

  // Choosing the first friend
  static const starters = [ZotKind.loewi, ZotKind.pfuetzel, ZotKind.russel];
  ZotKind? _chosen;
  double _chosenAt = 0;

  /// How many units fit on the screen from top to bottom.
  static const double viewHeight = 9;

  @override
  void dispose() {
    _ground?.dispose();
    super.dispose();
  }

  Rect view(Size size) {
    final w = size.width / size.height * viewHeight, a = world.area;
    final c = _camera ?? Offset(world.hero.x, world.hero.y - 0.7);
    return Rect.fromLTWH((c.dx - w / 2).clamp(0, max(0, a.width - w)), (c.dy - viewHeight / 2).clamp(0, a.height - viewHeight), w, viewHeight);
  }

  @override
  void tick(double dt) {
    if (_chosen case final k? when clock.value - _chosenAt > 1.3) {
      _chosen = null;
      _save.welcome(k, 1);
      _save.discover('area:meadow');
      app.saveZottel();
      sound.playWin();
    }
    if (!_save.started || _leaving) return;
    _idle = world.walking ? 0 : _idle + dt;
    world
      ..wantsApples = _save.apples < _save.maxApples
      ..pace = _save.has(ZotTreasure.boots) ? 1.4 : 1
      ..bushBerries = _save.has(ZotTreasure.basket) ? 5 : 3
      ..glitterBerries = _save.has(ZotTreasure.shovel) ? 8 : 4
      ..growth = _save.has(ZotTreasure.clock) ? 2 : 1;
    if (world.walking && _save.has(ZotTreasure.pillow)) {
      for (final m in _save.teamMons) {
        m.health = min(1, m.health + dt * 0.012);
      }
    }
    final due = [for (final l in _later) if (l.$1 <= clock.value) l];
    _later.removeWhere(due.contains);
    for (final (_, what) in due) {
      what();
    }
    if (_leaving) return;
    final events = world.update(dt);
    final aim = Offset(world.hero.x + (world.walking ? (world.left ? -1 : 1) : 0), world.hero.y - 0.7);
    _camera = Offset.lerp(_camera ?? aim, aim, min(1, dt * 3.5));
    _guide();
    for (final e in events) {
      switch (e.kind) {
        case WorldEventKind.berry:
          _save.berries += e.berries;
          _save.discover('thing:berry');
          art.fx.add(WorldFx(Offset(e.at!.x, e.at!.y), clock.value, berries: e.berries));
          sound.playPop(min(6, e.berries + 1));
          app.saveZottel();
        case WorldEventKind.apple:
          _save.apples++;
          _save.discover('thing:apple');
          art.fx.add(WorldFx(Offset(e.at!.x, e.at!.y), clock.value, apple: true));
          sound.playPop(4);
          app.saveZottel();
        case WorldEventKind.flower:
          if (_save.anyTired) {
            world.flowerIn = ZotWorld.flowerTime;
            _save.heal();
            _save.discover('thing:flower');
            art.fx.add(WorldFx(Offset(e.at!.x, e.at!.y), clock.value, hearts: true));
            sound.playPowerUp();
            app.saveZottel();
          }
        case WorldEventKind.chest:
          final charm = e.charm!;
          _save.charms.add(charm);
          _save.discover('thing:chest');
          _save.discover('charm:${charm.name}');
          // The first one without a charm wears it right away
          final free = _save.teamMons.where((m) => m.charm == null).firstOrNull;
          if (free != null) _save.wear(charm, free);
          _soon(0.5, () => _showItem(charm, wearer: free?.kind));
          sound.playWin();
          app.saveZottel();
        case WorldEventKind.secret:
          _secret(e.secret!);
          return;
        case WorldEventKind.glitter:
          _save.berries += e.berries;
          _save.discover('thing:glitter');
          art.fx.add(WorldFx(Offset(e.at!.x, e.at!.y), clock.value, berries: e.berries));
          sound.playPowerUp();
          app.saveZottel();
        case WorldEventKind.next:
          _travel(world.area.index + 1);
          return;
        case WorldEventKind.back:
          world.area.cave ? _outside() : _travel(world.area.index - 1, fromRight: true);
          return;
        case WorldEventKind.camp:
          _save.discover('thing:camp');
          if (_save.anyTired) {
            _save.heal();
            art.fx.add(WorldFx(Offset(world.area.camp.x, world.area.camp.y), clock.value, hearts: true));
            sound.playPowerUp();
            app.saveZottel();
          }
        case WorldEventKind.wild:
          _fight(e.wild!.kind, e.wild!.level, wild: e.wild);
        case WorldEventKind.boss:
          final g = world.area.guard;
          _fight(g.body, g.level(_save.winsOver(g)), boss: g);
        case WorldEventKind.end:
          art.barrierHit = clock.value;
          sound.playMetal();
      }
    }
  }

  /// The hand shows the next good place: first how to walk, then to the
  /// nearest figure, home if everybody is tired, or on if nothing happens.
  void _guide() {
    art.hand = null;
    if (world.walking) return;
    final wait = _save.hints.contains('walk') ? 7.0 : 0.8;
    if (_idle < wait) return;
    if (_save.mons.values.every((m) => m.health < 0.4)) {
      final f = Point(world.area.flower.x, world.area.flower.y), camp = world.campPlace;
      _show(world.flowerIn == 0 && f.distanceTo(world.hero) < camp.distanceTo(world.hero) ? f : camp);
      return;
    }
    // The way is free, but nobody went on yet
    if (world.bossWins > 0 && !world.area.last && !world.area.cave && !_save.known.contains('area:${ZotArea.all[world.area.index + 1].theme.name}')) {
      _show(Point(world.area.width - 0.6, world.area.path.last.$2 + 0.2));
      return;
    }
    if (!_save.hints.contains('walk')) {
      art.hand = Offset(world.hero.x + 2.6, world.hero.y + 0.4);
      return;
    }
    final near = world.wilds.where((w) => !art.tooStrong(w.level)).toList()..sort((a, b) => a.pos.distanceTo(world.hero).compareTo(b.pos.distanceTo(world.hero)));
    if (near.isEmpty) return;
    _show(near.first.pos);
  }

  void _show(Point<double> to) {
    final d = to - world.hero, far = d.magnitude;
    // Always on the screen, also if the figure is still further away
    final p = far < 4 ? Offset(to.x, to.y - 0.5) : Offset(world.hero.x + d.x / far * 3.2, world.hero.y + d.y / far * 3.2);
    art.hand = p;
  }

  Future<void> _fight(ZotKind kind, int level, {WildZot? wild, ZotBoss? boss}) async {
    if (_leaving) return;
    // Those who sleep stay out; with nobody left it goes home first
    if (_save.teamMons.every((m) => m.tired)) {
      world.afterFight(lost: true);
      _save.heal();
      return;
    }
    _leaving = true;
    sound.playSpecial();
    final battle = ZotBattle(team: _save.teamMons, wild: kind, wildLevel: level, boss: boss, apples: _save.apples, mercy: boss == null ? 0 : _save.count('lost:${boss.name}'), gear: _save.treasures);
    final phase = await Navigator.of(context).push(zotRoute<BattlePhase>(ZotBattleScreen(appState: app, sound: sound, battle: battle, theme: world.area.theme)));
    if (!mounted) return;
    _leaving = false;
    _idle = 0;
    world.afterFight(gone: phase == BattlePhase.won || phase == BattlePhase.caught ? wild : null, fled: wild, lost: phase == BattlePhase.lost);
    if (phase == BattlePhase.lost) _camera = null;
    final wins = _save.winsOver(world.area.guard);
    if (world.bossWins != wins) world.bossMoved(wins);
    setState(() {});
  }

  Future<void> _open(Widget screen) async {
    if (_leaving) return;
    sound.playTap();
    _leaving = true;
    await Navigator.of(context).push(zotRoute<void>(screen));
    if (!mounted) return;
    _leaving = false;
    _idle = 0;
    setState(() {});
  }

  Future<void> _map() async {
    if (_leaving) return;
    sound.playTap();
    _leaving = true;
    final to = await Navigator.of(context).push(zotRoute<int>(ZotMapScreen(appState: app, sound: sound)));
    if (!mounted) return;
    _leaving = false;
    if (to != null && (world.area.cave || to != world.area.index)) _travel(to);
    setState(() => _idle = 0);
  }

  void _tap(Offset p, Size size) {
    if (!running || _leaving) return;
    final v = view(size), at_ = v.topLeft + p * (viewHeight / size.height);
    if (!_save.started) {
      if (_chosen != null) return;
      for (final (i, k) in starters.indexed) {
        final r = _starter(i, size);
        if (Rect.fromLTRB(r.dx - 190 * size.height / 800, 120 * size.height / 800, r.dx + 190 * size.height / 800, size.height).contains(p)) {
          _chosen = k;
          _chosenAt = clock.value;
          voice(k);
        }
      }
      return;
    }
    _idle = 0;
    if (_save.hints.add('walk')) app.saveZottel();
    world.tap(at_.dx, at_.dy);
    if (world.chased case final w?) {
      voice(w.kind);
    } else {
      sound.playTap();
    }
  }

  Offset _starter(int i, Size size) => Offset(size.width / 2 + (i - 1) * min(400 * size.height / 800, size.width * 0.3), size.height * 0.72);

  void _paint(Canvas c, Size size) {
    final k = size.height / viewHeight, z = spritesFor(k, world.area.id), px = k * MediaQuery.devicePixelRatioOf(context);
    if (_ground == null || (px - _groundScale).abs() > 1) {
      _groundScale = px;
      _ground?.dispose();
      _ground = ZotGroundTiles(world.area, px);
    }
    final v = view(size);
    c.save();
    c.clipRect(Offset.zero & size);
    c.scale(k);
    c.translate(-v.left, -v.top);
    art.paint(c, v, clock.value, z, _ground!);
    c.restore();
    if (!_save.started) return _paintStart(c, size);
    final since = clock.value - _cameAt;
    if (since < 0.6) c.drawRect(Offset.zero & size, fill(Colors.white.withValues(alpha: 1 - since / 0.6)));
    if (since < 3 && (_save.area > 0 || world.area.cave) || (since < 3 && _save.known.contains('area:beach'))) {
      // Name of the area with its picture
      final s = size.height / 800, a = min(1.0, min(since * 3, (3 - since) * 2)), t = numberText(world.area.label, 46 * s, Colors.white);
      final box = Rect.fromCenter(center: Offset(size.width / 2, (70 - (1 - a) * 160) * s), width: t.width + 170 * s, height: 92 * s);
      c.drawRRect(RRect.fromRectAndRadius(box, Radius.circular(46 * s)), fill(const Color(0xDD2B2348)));
      at(c, box.left + 52 * s, box.center.dy, () => areaSign(c, world.area.theme, world.area.index), sx: 38 * s);
      t.paint(c, Offset(box.left + 116 * s, box.center.dy - t.height / 2));
    }
  }

  /// Three friends wait, one may come along.
  void _paintStart(Canvas c, Size size) {
    final s = size.height / 800, time = clock.value, since = _chosen == null ? 0.0 : time - _chosenAt;
    c.drawRect(Offset.zero & size, fill(const Color(0x992B2348)));
    final show = (time / 1.6).floor() % 3;
    for (final (i, k) in starters.indexed) {
      final o = _starter(i, size), mine = k == _chosen, other = _chosen != null && !mine;
      glow(c, o - Offset(0, 120 * s), 230 * s, 230 * s, tint(k.element.color, 0.4).withValues(alpha: mine ? 0.95 : 0.55));
      final r = Rect.fromCenter(center: o, width: 320 * s, height: 92 * s);
      c.drawOval(r.shift(Offset(0, 10 * s)), fill(const Color(0xFF9A7443)));
      c.drawOval(r, vertical(r, const Color(0xFFFBE8BC), const Color(0xFFE6C487)));
      final hop = mine ? sin(min(1, since) * pi) * 130 * s : 0.0;
      // Own scale: the pictures of the map are measured in units
      _large(c, k, o - Offset(0, hop), 118 * s, time + i, mine ? ZotMood.joy : (other ? ZotMood.normal : (show == i ? ZotMood.joy : ZotMood.normal)));
      elementSign(c, k.element, o + Offset(0, 84 * s), 34 * s);
    }
    if (_chosen == null && time > 1) drawHand(c, _starter(show, size) - Offset(0, 90 * s), 84 * s, handPress(time % 1.6));
  }

  void _large(Canvas c, ZotKind k, Offset foot, double size, double time, ZotMood mood) {
    c.save();
    c.translate(foot.dx, foot.dy);
    c.scale(size);
    sprites.zot(c, k, Offset.zero, 1, time: time, mood: mood);
    c.restore();
  }

  @override
  Widget build(BuildContext context) => page((context) => LayoutBuilder(builder: (context, box) {
        final size = box.biggest, s = size.height / 800, b = 116 * s;
        return Stack(fit: StackFit.expand, children: [
          GestureDetector(
            key: const ValueKey('island'),
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) => _tap(d.localPosition, size),
            child: RepaintBoundary(child: CustomPaint(painter: ZotPainter(clock, _paint), size: Size.infinite)),
          ),
          Positioned(left: 22 * s, bottom: 22 * s, child: ZotButton(key: const ValueKey('home'), size: b, color: const Color(0xFF7A8AA8), label: 'Zum Hauptmenü', sign: homeSign, onTap: () {
            sound.playTap();
            Navigator.of(context).maybePop();
          })),
          Positioned(right: 22 * s, top: 20 * s, child: ZotButton(key: const ValueKey('help'), size: b * 0.8, color: const Color(0xFF5B8DEF), label: 'Hilfe', sign: helpSign, onTap: () => _open(ZotHelpScreen(appState: app, sound: sound)))),
          if (_save.started) ...[
            if (_save.found.length > 1 || [1, 2].any((i) => zotAreaOpen(app, i)))
              Positioned(left: 44 * s + b, bottom: 22 * s, child: ZotButton(key: const ValueKey('map'), size: b, color: const Color(0xFF45BFC9), label: 'Karte', sign: mapSign, onTap: _map)),
            Positioned(
              right: 22 * s, bottom: 22 * s,
              child: Row(children: [
                ZotButton(key: const ValueKey('team'), size: b, color: const Color(0xFF8FD46A), label: 'Alle Zottel', sign: teamSign, onTap: () => _open(ZotTeamScreen(appState: app, sound: sound))),
                SizedBox(width: 20 * s),
                ZotButton(
                  key: const ValueKey('care'), size: b, color: const Color(0xFFE88AC4), label: 'Füttern und Team', count: _save.berries, glowing: _save.anyCanGrow,
                  sign: (c) => berry(c, const Offset(0, 0.08), 0.62), onTap: () => _open(ZotCareScreen(appState: app, sound: sound)),
                ),
                SizedBox(width: 20 * s),
                ZotButton(key: const ValueKey('book_button'), size: b, color: const Color(0xFFF2A65A), label: 'Buch', sign: bookSign, glowing: ZotBookScreen.calls(_save), count: _save.fresh.isEmpty ? null : _save.fresh.length, onTap: () => _open(ZotBookScreen(appState: app, sound: sound))),
              ]),
            ),
            // The team; a touch leads to its care
            Positioned(
              left: 22 * s, top: 20 * s,
              child: Column(children: [
                for (final (i, k) in _save.team.indexed)
                  GestureDetector(
                    key: ValueKey('face_$i'),
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _open(ZotCareScreen(appState: app, sound: sound, start: k)),
                    child: Padding(
                      padding: EdgeInsets.only(bottom: 10 * s),
                      child: RepaintBoundary(
                        child: CustomPaint(size: Size.square((i == 0 ? 116 : 96) * s), painter: ZotPainter(clock, (c, d) => _face(c, d, _save.mons[k]!, i))),
                      ),
                    ),
                  ),
                ZotButton(
                  key: const ValueKey('apple'), size: 96 * s, color: _save.apples > 0 && _save.weakest != null ? const Color(0xFF8FD46A) : const Color(0xFF9AA0AE), label: 'Apfel geben', count: _save.apples,
                  glowing: _save.apples > 0 && (_save.weakest?.health ?? 1) < 0.4, sign: healSign, onTap: _apple,
                ),
              ]),
            ),
          ],
        ]);
      }));

  void _face(Canvas c, Size d, ZotMon m, int i) {
    final o = d.center(Offset.zero), k = sprites.scale == null ? 1.0 : sprites.scale! / MediaQuery.devicePixelRatioOf(context);
    c.save();
    c.translate(o.dx, o.dy);
    c.scale(k);
    final r = d.width * 0.4 / k;
    sprites.face(c, m.kind, Offset.zero, r, time: clock.value + i, mood: m.tired ? ZotMood.tired : (m.canGrow ? ZotMood.joy : ZotMood.normal));
    c.restore();
    healthRing(c, o, d.width * 0.455, m.health);
    levelStar(c, o + Offset(d.width * 0.32, d.width * 0.34), d.width * 0.16, m.level);
  }
}
