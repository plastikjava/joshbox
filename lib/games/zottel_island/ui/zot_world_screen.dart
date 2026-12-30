import 'dart:math';
import 'package:flutter/material.dart';
import '../../../core/app_state.dart';
import '../../../core/sound_service.dart';
import '../logic/zot_battle.dart';
import '../logic/zot_world.dart';
import '../models/zot_area.dart';
import '../models/zot_save.dart';
import '../models/zot_species.dart';
import '../rendering/zot_battle_art.dart';
import '../rendering/zot_brush.dart';
import '../rendering/zot_ground.dart';
import '../rendering/zot_hand.dart';
import '../rendering/zot_world_art.dart';
import 'zot_album_screen.dart';
import 'zot_battle_screen.dart';
import 'zot_care_screen.dart';
import 'zot_help_screen.dart';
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

  late final ZotWorld world = ZotWorld(ZotArea.meadow, bossWins: _save.stumpWins);
  late final ZotWorldArt art = ZotWorldArt(world, _save);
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
      app.saveZottel();
      sound.playWin();
    }
    if (!_save.started || _leaving) return;
    _idle = world.walking ? 0 : _idle + dt;
    final events = world.update(dt);
    final aim = Offset(world.hero.x + (world.walking ? (world.left ? -1 : 1) : 0), world.hero.y - 0.7);
    _camera = Offset.lerp(_camera ?? aim, aim, min(1, dt * 3.5));
    _guide();
    for (final e in events) {
      switch (e.kind) {
        case WorldEventKind.berry:
          _save.berries += e.berries;
          art.fx.add(WorldFx(Offset(e.at!.x, e.at!.y), clock.value, berries: e.berries));
          sound.playPop(min(6, e.berries + 1));
          app.saveZottel();
        case WorldEventKind.camp:
          if (_save.anyTired) {
            _save.heal();
            art.fx.add(WorldFx(Offset(world.area.camp.x, world.area.camp.y), clock.value, hearts: true));
            sound.playPowerUp();
            app.saveZottel();
          }
        case WorldEventKind.wild:
          _fight(e.wild!.kind, e.wild!.level, wild: e.wild);
        case WorldEventKind.boss:
          _fight(ZotKind.moosbart, ZotArea.bossLevel(_save.stumpWins));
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
      art.hand = Offset(world.campPlace.x, world.campPlace.y);
      return;
    }
    if (!_save.hints.contains('walk')) {
      art.hand = Offset(world.hero.x + 2.6, world.hero.y + 0.4);
      return;
    }
    final near = world.wilds.where((w) => !art.tooStrong(w.level)).toList()..sort((a, b) => a.pos.distanceTo(world.hero).compareTo(b.pos.distanceTo(world.hero)));
    if (near.isEmpty) return;
    final to = near.first.pos, d = to - world.hero, far = d.magnitude;
    // Always on the screen, also if the figure is still further away
    final p = far < 4 ? Offset(to.x, to.y - 0.5) : Offset(world.hero.x + d.x / far * 3.2, world.hero.y + d.y / far * 3.2);
    art.hand = p;
  }

  Future<void> _fight(ZotKind kind, int level, {WildZot? wild}) async {
    if (_leaving) return;
    // Those who sleep stay out; with nobody left it goes home first
    if (_save.teamMons.every((m) => m.tired)) {
      world.afterFight(lost: true);
      _save.heal();
      return;
    }
    _leaving = true;
    sound.playSpecial();
    final battle = ZotBattle(team: _save.teamMons, wild: kind, wildLevel: level, boss: wild == null);
    final phase = await Navigator.of(context).push(zotRoute<BattlePhase>(ZotBattleScreen(appState: app, sound: sound, battle: battle)));
    if (!mounted) return;
    _leaving = false;
    _idle = 0;
    world.afterFight(gone: phase == BattlePhase.won || phase == BattlePhase.caught ? wild : null, lost: phase == BattlePhase.lost);
    if (phase == BattlePhase.lost) _camera = null;
    if (world.bossWins != _save.stumpWins) world.bossMoved(_save.stumpWins);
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
    final k = size.height / viewHeight, z = spritesFor(k), px = k * MediaQuery.devicePixelRatioOf(context);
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
    if (!_save.started) _paintStart(c, size);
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
            Positioned(
              right: 22 * s, bottom: 22 * s,
              child: Row(children: [
                ZotButton(
                  key: const ValueKey('care'), size: b, color: const Color(0xFFE88AC4), label: 'Füttern und Team', count: _save.berries, glowing: _save.anyCanGrow,
                  sign: (c) => berry(c, const Offset(0, 0.08), 0.62), onTap: () => _open(ZotCareScreen(appState: app, sound: sound)),
                ),
                SizedBox(width: 20 * s),
                ZotButton(key: const ValueKey('album'), size: b, color: const Color(0xFFF2A65A), label: 'Album', sign: bookSign, onTap: () => _open(ZotAlbumScreen(appState: app, sound: sound))),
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
