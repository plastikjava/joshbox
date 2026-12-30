import 'dart:math';
import 'package:flutter/material.dart';
import '../../../core/app_state.dart';
import '../../../core/sound_service.dart';
import '../logic/zot_battle.dart';
import '../models/zot_area.dart';
import '../models/zot_save.dart';
import '../models/zot_species.dart';
import '../rendering/zot_battle_art.dart';
import '../rendering/zot_brush.dart';
import '../rendering/zot_ground.dart' as ground;
import '../rendering/zot_hand.dart';
import '../rendering/zot_symbols.dart';
import '../rendering/zot_world_art.dart' show crystalColors;
import 'zot_ui.dart';

/// Comes back with the finished phase, or null after running away.
class ZotBattleScreen extends StatefulWidget {
  final AppState appState;
  final SoundService sound;
  final ZotBattle battle;
  final ZotTheme theme;
  const ZotBattleScreen({super.key, required this.appState, required this.sound, required this.battle, this.theme = ZotTheme.meadow});

  @override
  State<ZotBattleScreen> createState() => ZotBattleScreenState();
}

class ZotBattleScreenState extends ZotState<ZotBattleScreen> {
  @override
  AppState get app => widget.appState;
  @override
  SoundService get sound => widget.sound;

  ZotBattle get battle => widget.battle;
  ZotSave get _save => app.zottel;

  /// Steps that still have to be shown.
  final List<BattleStep> _steps = [];
  double _t = 0;
  bool _hitDone = false;
  late ZotMon _shown = battle.mine;
  late double _mineHealth = battle.mine.health, _wildHealth = 1;
  double _mineAim = 1, _wildAim = 1;
  late BattleStatus _status = battle.status;
  double _idle = 0, _intro = 0;
  BattleReward? reward;
  double _rewardAt = 0;

  bool get busy => _steps.isNotEmpty || reward != null || _intro < 0.9;

  @override
  void initState() {
    super.initState();
    _mineAim = _mineHealth;
    _save.known.add('seen:${battle.wild.id}');
    _save.discover('rule:thumb');
    if (battle.boss case final b?) _save.discover('boss:${b.name}');
    WidgetsBinding.instance.addPostFrameCallback((_) => voice(battle.wild));
  }

  static double _length(BattleStep s) => switch (s.kind) {
        StepKind.attack => s.move == ZotMove.paw ? 0.95 : (s.move == ZotMove.special ? 1.5 : 1.25),
        StepKind.tired => 1.1,
        StepKind.trick => 1.15,
        StepKind.apple => 1.1,
        StepKind.burn => 0.7,
        StepKind.nap => 1.0,
        StepKind.shell => 0.9,
        StepKind.dizzy => 0.9,
        StepKind.enter => 0.75,
        StepKind.bubble => bubbleTime(s.caught),
        StepKind.yawn => 1.3,
        StepKind.end => 0.25,
      };

  static double _hitAt(BattleStep s) => s.move == ZotMove.paw ? 0.42 : 0.75;

  void _play(List<BattleStep> steps) {
    if (steps.isEmpty) return;
    _idle = 0;
    _steps.addAll(steps);
    _begin();
  }

  void _begin() {
    _t = 0;
    _hitDone = false;
    if (_steps.isEmpty) return;
    final s = _steps.first;
    switch (s.kind) {
      case StepKind.trick:
        sound.playShield();
        voice(s.mine ? _shown.kind : battle.wild);
        _save.discover('trick:${s.trick!.name}');
      case StepKind.apple:
        sound.playTap();
      case StepKind.burn:
        sound.playBrick(1);
      case StepKind.nap:
        sound.playSwap();
      case StepKind.shell:
        sound.playMetal();
      case StepKind.enter:
        _shown = battle.mine;
        _mineHealth = _mineAim = _shown.health;
        sound.playSwap();
        voice(_shown.kind);
      case StepKind.bubble:
        sound.playShield();
      case StepKind.yawn:
        sound.playMeowOops();
      case StepKind.tired:
        sound.playLoseBall();
      case StepKind.dizzy:
        sound.playPowerUp();
      case StepKind.attack:
        if (s.move != ZotMove.paw) voice(s.mine ? _shown.kind : battle.wild);
        if (s.move == ZotMove.special) sound.playSpecial();
      case StepKind.end:
        break;
    }
  }

  @override
  void tick(double dt) {
    _intro += dt;
    _mineHealth += (_mineAim - _mineHealth) * min(1, dt * 7);
    _wildHealth += (_wildAim - _wildHealth) * min(1, dt * 7);
    if (_steps.isEmpty) {
      _idle += dt;
      return;
    }
    _t += dt;
    final s = _steps.first;
    if (s.kind != StepKind.attack && s.kind != StepKind.enter && !_hitDone && _t >= _length(s) * (s.kind == StepKind.trick ? 0.75 : 0.45)) {
      if (s.kind != StepKind.bubble) _hitDone = true;
      if (s.kind == StepKind.apple || (s.kind == StepKind.trick && s.trick == ZotTrick.heal)) sound.playPowerUp();
      if (s.effect == 0) sound.playInvalid();
      _mineAim = s.mineHealth;
      _wildAim = s.wildHealth;
      _status = s.status;
    }
    if (s.kind == StepKind.enter) _status = s.status;
    if (s.kind == StepKind.attack && !_hitDone && _t >= _hitAt(s)) {
      _hitDone = true;
      _mineAim = s.mineHealth;
      _wildAim = s.wildHealth;
      _status = s.status;
      if (s.big || s.move == ZotMove.special) {
        sound.playExplosion();
        sound.hapticHeavy();
      } else if (s.effect > 1) {
        sound.playBrick(5);
        sound.hapticMedium();
      } else if (s.effect < 1) {
        sound.playMetal();
      } else {
        sound.playBrick(2);
        sound.hapticLight();
      }
    }
    if (s.kind == StepKind.bubble && !_hitDone && _t >= bubbleFly) {
      _hitDone = true;
      sound.playPop(2);
    }
    if (_t < _length(s)) return;
    if (s.kind == StepKind.bubble && !s.caught) sound.playInvalid();
    _steps.removeAt(0);
    if (_steps.isNotEmpty) {
      _begin();
    } else {
      _t = 0;
      if (battle.finished) _finish();
    }
  }

  void _finish() {
    reward = settle(_save, battle);
    if (reward!.gift == CatchGift.star) _save.discover('thing:star');
    for (final m in reward!.learned) {
      _save.discover('trick:${m.kind.trick.name}');
    }
    app.saveZottel();
    _rewardAt = clock.value;
    switch (battle.phase) {
      case BattlePhase.caught:
        sound.playWin();
        voice(battle.wild);
      case BattlePhase.won:
        battle.boss != null ? sound.playWin() : sound.playSpecial();
      default:
        sound.playFail();
    }
    setState(() {});
  }

  List<int> get _others => [for (var i = 0; i < battle.team.length; i++) if (!identical(battle.team[i], _shown)) i];

  void _press(BattleButton b) {
    if (busy || !running) return;
    if (b == BattleButton.away) {
      sound.playSwap();
      _save.apples = battle.apples;
      app.saveZottel();
      Navigator.of(context).pop();
      return;
    }
    final swap = switch (b) { BattleButton.teamA => 0, BattleButton.teamB => 1, _ => -1 };
    final steps = switch (b) {
      BattleButton.paw => battle.attack(ZotMove.paw),
      BattleButton.element => battle.attack(ZotMove.element),
      BattleButton.trick => battle.attack(ZotMove.trick),
      BattleButton.special => battle.attack(ZotMove.special),
      BattleButton.apple => battle.eatApple(),
      BattleButton.bubble => battle.throwBubble(),
      _ => swap < _others.length ? battle.swap(_others[swap]) : const <BattleStep>[],
    };
    if (steps.isEmpty) {
      sound.playInvalid();
      return;
    }
    sound.playTap();
    if (b == BattleButton.paw || b == BattleButton.element) _learned('paw');
    if (b == BattleButton.bubble) _save.discover('thing:bubble');
    if (b == BattleButton.bubble && steps.first.caught) _learned('bubble');
    if (b == BattleButton.element) _save.discover('rule:energy');
    if (b == BattleButton.element && steps.first.effect != 1) _save.discover('rule:wheel');
    if (b == BattleButton.special) _save.discover('rule:super');
    if (b == BattleButton.trick) _learned('trick');
    if (b == BattleButton.apple) _learned('apple');
    _play(steps);
  }

  void _learned(String hint) {
    if (_save.hints.add(hint)) app.saveZottel();
  }

  /// Where the hand points, if it is needed.
  BattleButton? get hint {
    if (busy) return null;
    if (battle.phase == BattlePhase.swap) return _idle > 1 ? _swapHint : null;
    if (!_save.hints.contains('paw')) return _idle > 0.6 ? BattleButton.paw : null;
    if (battle.dizzy && !_save.hints.contains('bubble')) return _idle > 0.4 ? BattleButton.bubble : null;
    if (_idle > 1.2 && battle.can(ZotMove.trick) && !_save.hints.contains('trick') && battle.rate(ZotMove.trick).index >= ZotRating.good.index) return BattleButton.trick;
    if (_idle > 1 && battle.canEat && !_save.hints.contains('apple') && battle.rateApple == ZotRating.great) return BattleButton.apple;
    if (_idle < 6) return null;
    // The best thumb
    final list = [for (final e in rates.entries) if (e.key != BattleButton.teamA && e.key != BattleButton.teamB) e]..sort((a, b) => b.value.index - a.value.index);
    return list.first.key;
  }

  /// A thumb for everything that can be pressed now.
  Map<BattleButton, ZotRating> get rates {
    final others = _others;
    return {
      if (battle.phase == BattlePhase.choose) ...{
        BattleButton.paw: battle.rate(ZotMove.paw),
        if (battle.can(ZotMove.element)) BattleButton.element: battle.rate(ZotMove.element),
        if (battle.can(ZotMove.trick)) BattleButton.trick: battle.rate(ZotMove.trick),
        if (battle.can(ZotMove.special)) BattleButton.special: battle.rate(ZotMove.special),
        if (battle.boss == null) BattleButton.bubble: battle.rateBubble,
        if (battle.canEat) BattleButton.apple: battle.rateApple,
      },
      for (final (n, i) in others.take(2).indexed)
        if (battle.canSwap(i)) (n == 0 ? BattleButton.teamA : BattleButton.teamB): battle.rateSwap(i),
    };
  }

  BattleButton? get _swapHint {
    for (final (n, i) in _others.take(2).indexed) {
      if (battle.canSwap(i)) return n == 0 ? BattleButton.teamA : BattleButton.teamB;
    }
    return null;
  }

  BattleLook look() {
    final s = _steps.firstOrNull;
    var mineMood = ZotMood.normal, wildMood = ZotMood.normal;
    double mineAttack = 0, wildAttack = 0, shot = 0, impact = 0, yawn = 0, enter = 1;
    if (battle.dizzy || _status.nap > 0) wildMood = ZotMood.tired;
    if (_shown.tired && _mineAim <= 0) mineMood = ZotMood.tired;
    final attack = s?.kind == StepKind.attack ? s : null;
    if (attack != null) {
      final hit = _hitAt(attack), a = (_t / (hit * 1.75)).clamp(0.0, 1.0);
      attack.mine ? mineAttack = a : wildAttack = a;
      if (attack.move != ZotMove.paw) shot = ((_t - 0.25) / (hit - 0.25)).clamp(0.0, 1.0);
      impact = ((_t - hit) / 0.32).clamp(0.0, 1.0);
      final hurt = _t > hit && attack.effect > 0;
      if (hurt) {
        attack.mine ? wildMood = ZotMood.hurt : mineMood = ZotMood.hurt;
      } else if (attack.effect > 1 && shot > 0) {
        attack.mine ? wildMood = ZotMood.scared : mineMood = ZotMood.scared;
      }
    }
    if (s?.kind == StepKind.yawn) yawn = sin((_t / 1.3).clamp(0, 1) * pi / 2);
    if (s == null && battle.yawning) yawn = 1;
    if (attack != null && attack.mine && battle.yawning) yawn = 0.4;
    if (s?.kind == StepKind.burn) s!.mine ? mineMood = ZotMood.hurt : wildMood = ZotMood.hurt;
    if (s?.kind == StepKind.enter) enter = _t / 0.6;
    if (_intro < 0.6) enter = _intro / 0.6;
    if (battle.phase == BattlePhase.won && s?.kind != StepKind.attack) {
      wildMood = battle.boss != null ? ZotMood.joy : ZotMood.tired;
      mineMood = ZotMood.joy;
    }
    if (reward != null && battle.phase == BattlePhase.caught) mineMood = ZotMood.joy;
    return BattleLook(
      mine: _shown.kind, wild: battle.wild, boss: battle.boss, time: clock.value,
      team: [for (final i in _others) (battle.team[i].kind, battle.team[i].health)],
      mineAttack: mineAttack, wildAttack: wildAttack, mineMood: mineMood, wildMood: wildMood,
      mineHealth: _mineHealth, wildHealth: _wildHealth, energy: battle.energy, superCharge: battle.charge,
      catchEase: battle.catchChance, mineLevel: _shown.level, wildLevel: battle.wildLevel,
      yawn: yawn, enter: enter, status: _status, apples: battle.apples, knowsTrick: _shown.knowsTrick, rates: busy ? const {} : rates,
      trickTime: s != null && (s.kind == StepKind.trick || s.kind == StepKind.apple) ? (_t / _length(s)).clamp(0.001, 0.999) : 0,
      trick: s?.trick, trickMine: s?.mine ?? true, eating: s?.kind == StepKind.apple,
      shot: shot, shotFromWild: attack != null && !attack.mine, shotBig: attack != null && (attack.big || attack.move == ZotMove.special),
      impact: impact, impactOnWild: attack?.mine ?? true, strong: attack == null ? 1 : (attack.big ? 1.6 : attack.effect),
      bubble: s?.kind == StepKind.bubble ? _t : (battle.phase == BattlePhase.caught ? bubbleTime(true) : null), caught: s?.caught ?? battle.phase == BattlePhase.caught,
      choosing: !busy, swapOnly: battle.phase == BattlePhase.swap,
    );
  }

  void _paint(Canvas c, Size size) {
    final z = spritesFor(1, size);
    z.still(c, 'back', Offset.zero & size, (c) => paintBattleMeadow(c, size, widget.theme), maxScale: 1400 / size.width);
    paintBattle(c, size, look(), background: false, sprites: z);
    if (hint case final h?) {
      final r = battleButtons(size)[h]!;
      drawHand(c, r.center + Offset(0, r.height * 0.1), r.width * 0.55, handPress(clock.value));
    }
    if (reward != null) _paintReward(c, size);
  }

  /// Everything the fight brought, as pictures that pop up one after another.
  void _paintReward(Canvas c, Size size) {
    final z = sprites, r = reward!, s = size.height / 800, t = clock.value - _rewardAt, time = clock.value;
    c.drawRect(Offset.zero & size, fill(const Color(0xFF2B2348).withValues(alpha: min(0.62, t * 1.4))));
    double pop(double at_) => Curves.easeOutBack.transform(((t - at_) / 0.35).clamp(0, 1));
    final mid = Offset(size.width / 2, 430 * s);
    if (battle.phase == BattlePhase.lost) {
      // Everybody sleeps at the campfire and is fit again
      final o = mid + Offset(0, 40 * s);
      at(c, o.dx, o.dy - 150 * s, () => ground.campfire(0, 0, 1, time).draw(c), sx: 130 * s * max(0.01, pop(0)));
      for (final (i, m) in battle.team.indexed) {
        z.zot(c, m.kind, o + Offset((i - (battle.team.length - 1) / 2) * 300 * s + (battle.team.length == 1 ? 260 * s : 0), 150 * s), 78 * s, time: time, mood: t < 1.6 ? ZotMood.tired : ZotMood.joy);
        if (t > 1.6) heart(c, o + Offset((i - (battle.team.length - 1) / 2) * 300 * s + (battle.team.length == 1 ? 260 * s : 0), -60 * s - sin(time * 4).abs() * 12 * s), 24 * s * pop(1.6));
      }
    } else {
      // Rays behind the one who is celebrated
      final star = battle.phase == BattlePhase.caught ? battle.wild : _shown.kind;
      at(c, mid.dx, mid.dy, () {
        for (var i = 0; i < 12; i++) {
          at(c, 0, 0, () => c.drawPath(polygon(const [Offset(0, 0), Offset(-0.13, -1), Offset(0.13, -1)]), fill(const Color(0x55FFE27A))), turn: i * pi / 6);
        }
      }, sx: 420 * s * max(0.01, pop(0)), turn: time * 0.3);
      if (battle.boss case final boss?) {
        z.boss(c, boss, mid + Offset(-190 * s, 150 * s), 120 * s, time: time, mood: ZotMood.joy);
        _crystal(c, mid + Offset(190 * s, 120 * s), 210 * s * pop(0.4), crystalColors[boss]!);
      } else {
        z.zot(c, star, mid + Offset(0, 130 * s), 150 * s, time: time, mood: ZotMood.joy);
      }
      if (r.gift == CatchGift.star) {
        final stars = _save.mons[battle.wild.small]!.stars;
        for (var i = 0; i < 5; i++) {
          solid(c, starPath(mid + Offset((i - 2) * 76 * s, -270 * s), 34 * s * (i == stars - 1 ? 1.25 * pop(0.6) : 1)), i < stars ? const Color(0xFFFFD23E) : const Color(0xFF6A6488), edge: 4 * s);
        }
      }
      if (r.gift == CatchGift.friend) heart(c, mid + Offset(170 * s, -190 * s), 46 * s * pop(0.5));
      final n = r.berries + (r.gift == CatchGift.berries ? 5 : 0);
      for (var i = 0; i < n; i++) {
        final k = pop(0.5 + i * 0.07);
        if (k > 0) ground.berry(c, Offset(size.width * 0.055 + (i % 3) * 58 * s, 330 * s + (i ~/ 3) * 62 * s), 24 * s * k);
      }
    }
    // Who reached a new level
    for (final (i, m) in r.levels.keys.take(4).indexed) {
      final k = pop(0.8 + i * 0.25), o = Offset(size.width * 0.86, (210 + i * 135) * s);
      if (k <= 0) continue;
      z.face(c, m.kind, o, 50 * s, time: time, mood: ZotMood.joy);
      levelStar(c, o + Offset(52 * s, 34 * s), 27 * s * k, m.level);
      // A new trick is worth more than an arrow
      if (r.learned.contains(m)) {
        final q = o + Offset(-84 * s, 0);
        glow(c, q, 74 * s, 74 * s, const Color(0xCCFFF3A0));
        at(c, q.dx, q.dy, () => trickSign(c, m.kind.trick), sx: 36 * s * k);
        continue;
      }
      solid(c, polygon([for (final p in const [Offset(0, -1), Offset(0.8, 0), Offset(0.32, 0), Offset(0.32, 0.9), Offset(-0.32, 0.9), Offset(-0.32, 0), Offset(-0.8, 0)]) o + Offset(-74 * s, sin(time * 5) * 6 * s) + p * 26 * s * k]), const Color(0xFF55D84F), edge: 4 * s);
    }
  }

  void _crystal(Canvas c, Offset o, double h, Color col) {
    if (h <= 0) return;
    at(c, o.dx, o.dy, () {
      glow(c, const Offset(0, -0.5), 0.8, 0.9, tint(col, 0.3).withValues(alpha: 0.67));
      solid(c, polygon(const [Offset(0, 0), Offset(-0.28, -0.36), Offset(-0.14, -1), Offset(0.14, -1), Offset(0.28, -0.36)]), col, edge: 0.035);
      c.drawPath(polygon(const [Offset(0, -0.02), Offset(-0.09, -0.36), Offset(0, -0.97), Offset(0.09, -0.36)]), fill(const Color(0x77FFFFFF)));
    }, sx: h);
  }

  void _leave() {
    if (reward == null || clock.value - _rewardAt < 0.9) return;
    sound.playTap();
    Navigator.of(context).pop(battle.phase);
  }

  static const _labels = {
    BattleButton.paw: 'Rempler',
    BattleButton.element: 'Element-Angriff',
    BattleButton.trick: 'Trick',
    BattleButton.special: 'Super-Angriff',
    BattleButton.apple: 'Apfel essen',
    BattleButton.bubble: 'Fangen',
    BattleButton.teamA: 'Tauschen',
    BattleButton.teamB: 'Tauschen',
    BattleButton.away: 'Weglaufen',
  };

  @override
  Widget build(BuildContext context) => PopScope(
        // After the last blow the reward has to be seen
        canPop: !battle.finished || reward != null,
        child: page((context) => LayoutBuilder(builder: (context, box) {
              final size = box.biggest, s = size.height / 800;
              return Stack(fit: StackFit.expand, children: [
                RepaintBoundary(child: CustomPaint(painter: ZotPainter(clock, _paint))),
                if (reward == null) ...[
                  for (final MapEntry(key: b, value: r) in battleButtons(size).entries)
                    Positioned.fromRect(
                        rect: r.inflate(8 * s),
                        child: Semantics(
                          button: true,
                          label: _labels[b],
                          child: GestureDetector(key: ValueKey(b), behavior: HitTestBehavior.opaque, onTapDown: (_) => _press(b)),
                        ),
                      ),
                ] else ...[
                  GestureDetector(behavior: HitTestBehavior.opaque, onTap: _leave),
                  Align(
                    alignment: const Alignment(0, 0.94),
                    child: ZotButton(key: const ValueKey('go_on'), size: 130 * s, color: const Color(0xFF55C94F), label: 'Weiter', sign: arrowSign, onTap: _leave),
                  ),
                ],
              ]);
            })),
      );
}
