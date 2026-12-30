import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../../../core/app_state.dart';
import '../../../core/app_theme.dart';
import '../../../core/sound_service.dart';
import '../../../core/widgets/play_timer_overlay.dart';
import '../../dino_dash/ui/dash_widgets.dart';
import '../logic/gang_engine.dart';
import '../models/gang_levels.dart';
import '../models/gang_perks.dart';
import '../models/gang_types.dart';
import '../rendering/gang_art.dart';
import '../rendering/gang_ground.dart';
import '../rendering/gang_painter.dart';
import '../rendering/gang_perk_icons.dart';
import '../rendering/gang_scene.dart';
import '../rendering/gang_sprites.dart';
import 'gang_difficulty.dart';
import 'gang_help_screen.dart';
import 'gang_team_screen.dart';
import 'gang_widgets.dart';

enum _Card { none, pause, win, fail }

class GangGameScreen extends StatefulWidget {
  final AppState appState;
  final SoundService sound;
  final GangLevel level;
  const GangGameScreen({super.key, required this.appState, required this.sound, required this.level});

  @override
  State<GangGameScreen> createState() => _GangGameScreenState();
}

class _GangGameScreenState extends State<GangGameScreen> with TickerProviderStateMixin {
  static const Map<int, String> _tips = {
    1: 'Zieh Piks auf die Wiese, nah an den Weg!',
    2: 'Neu: Otto spritzt in alle Richtungen. Stell ihn in eine Kurve!',
    3: 'Tippe einen Helden an, um ihn stärker zu machen!',
    4: 'Neu: Pingo macht Ballons langsam!',
    5: 'Ist das Konfetti voll? Dann drück drauf!',
    6: 'Neu: Berta legt Münzen. Achtung, am Ende kommt ein Zeppelin!',
    7: 'Neu: Egon rollt Nüsse über den Weg, den Ballons entgegen!',
    8: 'Mit Diamanten werden deine Helden für immer stärker!',
    9: 'Neu: Rocco trifft viele Ballons auf einmal!',
    11: 'Neu: Elli spritzt Ballons mit Wasser zurück!',
    13: 'Neu: Eulilia trifft auch ganz weit weg!',
    15: 'Neu: Pinky nagt Steinballons an!',
    17: 'Neu: Wolli macht Blitze, die von Ballon zu Ballon springen!',
  };

  late GangEngine _engine;
  late GangScene _scene;
  GangSprites? _sprites;
  late final Ticker _ticker;
  final ValueNotifier<double> _clock = ValueNotifier(0);

  /// Moves the pictures in the upgrade panel.
  late final AnimationController _preview;
  final GlobalKey _fieldKey = GlobalKey();
  Duration _lastElapsed = Duration.zero;

  _Card _card = _Card.none;
  double? _cardAt; // scene time at which the result appears
  bool _fast = false;
  GuardKind? _armed; // chosen by tapping, waits for a tap on the field
  double _ghostUntil = 0;
  Object? _shown; // values the panels were last built with

  int _stars = 0;
  int _newStars = 0;
  int _gems = 0;
  List<GuardKind> _newGuards = const [];
  BalloonDifficulty? _newMode;

  @override
  void initState() {
    super.initState();
    _setUp();
    _preview = AnimationController(vsync: this, duration: const Duration(seconds: 6));
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final ratio = MediaQuery.devicePixelRatioOf(context);
    if (_sprites?.devicePixelRatio != ratio) {
      _sprites?.dispose();
      _sprites = GangSprites(ratio);
    }
  }

  void _setUp() {
    _engine = GangEngine(widget.level, widget.appState.gangLoadout);
    _scene = GangScene(_engine);
    _card = _Card.none;
    _cardAt = null;
    _armed = null;
    _newGuards = const [];
    _newMode = null;
  }

  @override
  void dispose() {
    _sprites?.dispose();
    _preview.dispose();
    _ticker.dispose();
    _clock.dispose();
    super.dispose();
  }

  void _onTick(Duration elapsed) {
    final dt = ((elapsed - _lastElapsed).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _lastElapsed = elapsed;
    if (widget.appState.timerExpired || _card == _Card.pause) return;
    for (final e in _engine.update(_fast ? dt * 2 : dt)) {
      _scene.show(e);
      _handle(e);
    }
    _scene.update(dt);
    if (_ghostUntil > 0 && _scene.time > _ghostUntil) {
      _ghostUntil = 0;
      _scene.ghost = null;
    }
    final cardAt = _cardAt;
    if (cardAt != null && _scene.time >= cardAt) {
      _cardAt = null;
      final won = _engine.phase == GangPhase.won;
      won ? widget.sound.playWin() : widget.sound.playFail();
      setState(() => _card = won ? _Card.win : _Card.fail);
    }
    final now = (_engine.coins, _engine.hearts, _engine.wave, _engine.phase, (_engine.charge * 30).floor(), _engine.confettiReady);
    if (now != _shown) setState(() => _shown = now);
    _clock.value += dt;
  }

  void _handle(GangEvent e) {
    final s = widget.sound;
    switch (e.kind) {
      case GangEventKind.pop:
        e.balloon == BalloonKind.blimp ? s.playExplosion() : s.playPop(e.balloon!.index + 1);
      case GangEventKind.boom:
        s.playBrick(1);
      case GangEventKind.egg:
        s.playBrick(4);
      case GangEventKind.leak:
        s.playLoseBall();
        s.hapticMedium();
      case GangEventKind.waveDone:
        s.playPowerUp();
      case GangEventKind.confetti:
        s.playSpecial();
        s.hapticHeavy();
      case GangEventKind.won || GangEventKind.lost:
        _finish();
      case GangEventKind.bite:
        s.playBrick(2);
      case GangEventKind.crack || GangEventKind.shoot || GangEventKind.frost || GangEventKind.water || GangEventKind.zap:
        break;
    }
  }

  void _finish() {
    final state = widget.appState, n = widget.level.number, mode = widget.level.mode;
    final open = BalloonDifficulty.values.where(state.balloonDifficultyUnlocked).toSet();
    final before = GuardKind.values.where(state.guardUnlocked).toSet();
    _stars = _engine.stars;
    _newStars = max(0, _stars - state.balloonLevelProgress(n, mode).stars);
    _gems = _stars > 0 ? gemsForWin(n, _newStars, mode) : gemsForLoss(n, _engine.wave, _engine.waves, mode);
    state.recordBalloonResult(n, _stars, _engine.pops, _gems, mode);
    _newMode = BalloonDifficulty.values.where((d) => state.balloonDifficultyUnlocked(d) && !open.contains(d)).firstOrNull;
    _newGuards = [for (final k in GuardKind.values) if (state.guardUnlocked(k) && !before.contains(k)) k];
    _cancelPlacing();
    _select(null);
    _cardAt = _scene.time + 1.3;
  }

  // --- Placing ------------------------------------------------------------

  bool get _canPlay => _card == _Card.none && !_engine.finished && !widget.appState.timerExpired;

  Point<double>? _fieldPoint(Offset global) {
    final box = _fieldKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return null;
    final p = box.globalToLocal(global) * (GangEngine.width / box.size.width);
    return p.dx < 0 || p.dy < 0 || p.dx > GangEngine.width || p.dy > GangEngine.height ? null : Point(p.dx, p.dy);
  }

  void _cancelPlacing() {
    _armed = null;
    _scene
      ..ghost = null
      ..ghostAt = null;
  }

  bool _choose(GuardKind kind) {
    if (!_canPlay || !_engine.loadout.guards.containsKey(kind) || _engine.coins < kind.cost) {
      widget.sound.playInvalid();
      return false;
    }
    return true;
  }

  void _tapGuard(GuardKind kind) {
    if (_armed == kind) {
      setState(_cancelPlacing);
    } else if (_choose(kind)) {
      widget.sound.playTap();
      setState(() {
        _cancelPlacing();
        _armed = kind;
      });
    }
  }

  void _dragGhost(GuardKind kind, Offset global) {
    final p = _fieldPoint(global);
    _ghostUntil = 0;
    if (p == null) {
      _scene.ghost = null;
      return;
    }
    final free = _engine.findPlace(p);
    _scene
      ..ghost = kind
      ..ghostAt = Offset((free ?? p).x, (free ?? p).y)
      ..ghostOk = free != null;
  }

  void _dropGhost() {
    final kind = _scene.ghost, at = _scene.ghostAt;
    if (kind == null || at == null) return;
    final guard = _canPlay && _scene.ghostOk ? _engine.place(kind, Point(at.dx, at.dy)) : null;
    if (guard == null) {
      // Shows for a moment why it does not work
      widget.sound.playInvalid();
      _ghostUntil = _scene.time + 0.5;
      return;
    }
    widget.sound.playSwap();
    widget.sound.hapticMedium();
    _scene.placed(guard);
    setState(_cancelPlacing);
  }

  void _tapField(Offset global) {
    if (!_canPlay) return;
    final armed = _armed;
    if (armed != null) {
      _dragGhost(armed, global);
      _dropGhost();
      return;
    }
    final p = _fieldPoint(global);
    if (p == null) return;
    Guard? best;
    for (final g in _engine.guards) {
      final d = g.pos.distanceTo(p);
      if (d < 0.9 && (best == null || d < best.pos.distanceTo(p))) best = g;
    }
    if (best != null) widget.sound.playTap();
    setState(() => _select(best));
  }

  void _select(Guard? guard) {
    _scene.selected = guard;
    guard == null ? _preview.stop() : _preview.repeat();
  }

  void _upgrade(Guard guard) {
    if (!_canPlay || !_engine.upgrade(guard)) {
      widget.sound.playInvalid();
      return;
    }
    widget.sound.playPowerUp();
    widget.sound.hapticMedium();
    setState(() => _scene.upgraded(guard));
  }

  void _sell(Guard guard) {
    if (!_canPlay) return;
    widget.sound.playBrick(4);
    setState(() {
      _engine.sell(guard);
      _select(null);
    });
  }

  void _restart() {
    widget.sound.playTap();
    setState(_setUp);
  }

  void _openTeam() {
    widget.sound.playTap();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => GangTeamScreen(appState: widget.appState, sound: widget.sound)),
    );
  }

  // --- Widgets ------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final colors = GangWorldColors.of(widget.level.world);
    return ListenableBuilder(
      listenable: widget.appState,
      builder: (context, _) => Scaffold(
        backgroundColor: colors.frame,
        body: Stack(
          fit: StackFit.expand,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  radius: 1.1,
                  colors: [Color.lerp(colors.frame, Colors.white, 0.3)!, colors.frame, Color.lerp(colors.frame, kDashInk, 0.45)!],
                  stops: const [0, 0.55, 1],
                ),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: LayoutBuilder(
                  builder: (context, box) {
                    final side = (box.maxWidth * 0.19).clamp(150.0, 230.0);
                    final width = min(box.maxWidth - side - 10, box.maxHeight * GangEngine.width / GangEngine.height);
                    final height = width * GangEngine.height / GangEngine.width;
                    final onTop = box.maxHeight - height >= 66;
                    return Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: width,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (onTop) ...[SizedBox(height: 54, child: _hudRow()), const SizedBox(height: 8)],
                              SizedBox(width: width, height: height, child: _field()),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        SizedBox(width: min(260, box.maxWidth - width - 10), child: _sidebar(hud: !onTop)),
                      ],
                    );
                  },
                ),
              ),
            ),
            if (_card == _Card.pause) _pauseCard(),
            if (_card == _Card.win) _winCard(),
            if (_card == _Card.fail) _failCard(),
            if (widget.appState.timerExpired) PlayTimerOverlay(appState: widget.appState),
          ],
        ),
      ),
    );
  }

  Widget _pauseButton() => DashButton(
        icon: Icons.pause_rounded,
        onTap: () {
          widget.sound.playTap();
          if (_canPlay) setState(() => _card = _Card.pause);
        },
      );

  String get _waveText => 'Welle ${min(_engine.wave + 1, _engine.waves)}/${_engine.waves}';

  Widget _hudRow() => Row(
        children: [
          _pauseButton(),
          const SizedBox(width: 12),
          DashPill(child: GangCount(GangIcon.heart, '${_engine.hearts}', size: 24)),
          const SizedBox(width: 10),
          DashPill(child: GangCount(GangIcon.coin, '${_engine.coins}', size: 24)),
          const Spacer(),
          DashPill(
            child: Row(
              children: [
                _modePicture(26),
                const SizedBox(width: 7),
                Text(
                  'Level ${widget.level.number} · $_waveText',
                  style: const TextStyle(color: kDashInk, fontSize: 20, fontWeight: FontWeight.w900),
                ),
              ],
            ),
          ),
        ],
      );

  Widget _modePicture(double size) =>
      SizedBox.square(dimension: size, child: CustomPaint(painter: DifficultyPainter(widget.level.mode)));

  Widget _hudBlock() => FittedBox(
        child: SizedBox(
          width: 220,
          child: Column(
            children: [
              Row(
                children: [
                  _pauseButton(),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DashPill(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
                      child: Center(
                        child: Text(_waveText, style: const TextStyle(color: kDashInk, fontSize: 19, fontWeight: FontWeight.w900)),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  for (final (icon, value) in [(GangIcon.heart, _engine.hearts), (GangIcon.coin, _engine.coins)])
                    Expanded(
                      child: DashPill(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                        child: Center(child: FittedBox(child: GangCount(icon, '$value', size: 21))),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      );

  Widget _field() {
    final tip = widget.level.mode == BalloonDifficulty.easy && _engine.wave == 0 && _engine.phase == GangPhase.build
        ? (widget.level.number == 1 && _engine.guards.isNotEmpty ? 'Super! Drück jetzt auf Start!' : _tips[widget.level.number])
        : null;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [BoxShadow(color: Color(0x66201038), blurRadius: 14, offset: Offset(0, 5))],
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: kDashInk, width: 4),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedBuilder(
            animation: _clock,
            builder: (_, child) => Transform.translate(
              offset: Offset(sin(_scene.time * 80), cos(_scene.time * 67)) * 5 * _scene.shake,
              child: child,
            ),
            child: GestureDetector(
              key: _fieldKey,
              behavior: HitTestBehavior.opaque,
              onTapUp: (d) => _tapField(d.globalPosition),
              onPanStart: (d) => _armed == null ? null : _dragGhost(_armed!, d.globalPosition),
              onPanUpdate: (d) => _armed == null ? null : _dragGhost(_armed!, d.globalPosition),
              onPanEnd: (_) => _armed == null ? null : _dropGhost(),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  GangGround(widget.level),
                  RepaintBoundary(child: CustomPaint(painter: GangPainter(scene: _scene, sprites: _sprites!, clock: _clock))),
                ],
              ),
            ),
          ),
          if (tip != null)
            IgnorePointer(
              child: Align(
                alignment: const Alignment(0, 0.96),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 12),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: kDashInk, width: 3),
                  ),
                  child: Text(
                    tip,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: kDashInk, fontSize: 17, height: 1.2, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _sidebar({required bool hud}) {
    final selected = _scene.selected;
    final building = _engine.phase == GangPhase.build;
    return LayoutBuilder(
      builder: (context, box) {
        final bottom = (box.maxHeight * 0.18).clamp(52.0, 84.0);
        return Column(
          children: [
            if (hud) ...[
              SizedBox(height: min(104, box.maxHeight * 0.28), child: _hudBlock()),
              const SizedBox(height: 6),
            ],
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: box.maxWidth * 1.6),
                  child: selected == null ? _palette() : _guardPanel(selected),
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: bottom,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(flex: 2, child: _confettiButton()),
                  const SizedBox(width: 6),
                  Expanded(
                    flex: 3,
                    child: building
                        ? AnimatedBuilder(
                            animation: _clock,
                            builder: (_, child) => Transform.scale(
                              // Nudges once there is somebody to defend the cake
                              scale: _engine.guards.isEmpty ? 1 : 1 + 0.03 * sin(_scene.time * 5),
                              child: child,
                            ),
                            child: GangButton(
                              color: kDashGreen,
                              onTap: () {
                                if (!_canPlay) return;
                                widget.sound.playTap();
                                setState(_engine.startWave);
                              },
                              child: const Row(
                                children: [
                                  Icon(Icons.play_arrow_rounded, color: kDashInk, size: 32),
                                  Text('Start', style: TextStyle(color: kDashInk, fontSize: 22, fontWeight: FontWeight.w900)),
                                ],
                              ),
                            ),
                          )
                        : GangButton(
                            label: _fast ? 'Normal schnell' : 'Doppelt so schnell',
                            color: _fast ? kDashYellow : Colors.white,
                            onTap: () {
                              widget.sound.playTap();
                              setState(() => _fast = !_fast);
                            },
                            child: Row(
                              children: [
                                const SizedBox.square(dimension: 34, child: CustomPaint(painter: PerkPainter(Perk.faster))),
                                const SizedBox(width: 6),
                                Text(
                                  _fast ? 'Turbo an' : 'Turbo',
                                  style: const TextStyle(color: kDashInk, fontSize: 21, fontWeight: FontWeight.w900),
                                ),
                              ],
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _confettiButton() {
    final ready = _engine.confettiReady;
    return Semantics(
      button: true,
      label: 'Konfetti',
      child: GestureDetector(
        key: const ValueKey('confetti'),
        onTap: () => ready && _canPlay ? setState(_engine.fireConfetti) : widget.sound.playInvalid(),
        child: Container(
          margin: const EdgeInsets.only(bottom: 4),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: const Color(0xFFE6E0EF),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: ready ? const Color(0xFFFF4D9E) : kDashInk, width: ready ? 4 : 3),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Fills up from below with every popped balloon
              FractionallySizedBox(
                alignment: Alignment.bottomCenter,
                heightFactor: _engine.charge,
                child: ColoredBox(color: ready ? const Color(0xFFFFE14D) : const Color(0xFFFFC2DD)),
              ),
              Padding(
                padding: const EdgeInsets.all(5),
                child: Opacity(
                  opacity: _engine.charge >= 1 ? 1 : 0.55,
                  child: const CustomPaint(painter: GangIconPainter(GangIcon.confetti)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _palette() => LayoutBuilder(builder: (context, box) => _paletteRows(box.maxHeight > box.maxWidth * 1.1 ? 3 : 4));

  Widget _paletteRows(int columns) => Column(
        children: [
          for (var i = 0; i < GuardKind.values.length; i += columns)
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var k = i; k < i + columns; k++)
                    Expanded(child: k < GuardKind.values.length ? _paletteTile(GuardKind.values[k]) : const SizedBox()),
                ],
              ),
            ),
        ],
      );

  Widget _paletteTile(GuardKind kind) {
    final level = _engine.loadout.guards[kind];
    final enough = level != null && _engine.coins >= kind.cost;
    final armed = _armed == kind;
    return Semantics(
      button: true,
      label: level == null ? '${kind.label}, gesperrt' : '${kind.label}, ${kind.cost} Münzen',
      excludeSemantics: true,
      child: GestureDetector(
        key: ValueKey('guard_${kind.id}'),
        behavior: HitTestBehavior.opaque,
        onTap: () => _tapGuard(kind),
        onPanStart: (d) {
          if (!_choose(kind)) return;
          setState(() {
            _cancelPlacing();
            _armed = kind;
          });
        },
        onPanUpdate: (d) => _armed == kind ? _dragGhost(kind, d.globalPosition) : null,
        onPanEnd: (_) {
          if (_armed != kind) return;
          _dropGhost();
          if (_armed != null) {
            setState(() => _armed = null);
          }
        },
        child: Container(
          margin: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: armed ? kDashYellow : (enough ? Colors.white : const Color(0xFFDAD5E3)),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: armed ? const Color(0xFFFF7A00) : kDashInk, width: 3),
          ),
          child: LayoutBuilder(
            builder: (context, box) {
              // Flat tiles on phones: picture and price side by side
              final flat = box.maxWidth > box.maxHeight * 1.35;
              final parts = level == null
                  ? [
                      const Icon(Icons.lock_rounded, color: Color(0xFF8F86A3), size: 36),
                      Text(
                        'Level ${kind.unlockAfter}',
                        style: const TextStyle(color: Color(0xFF7A7090), fontSize: 16, fontWeight: FontWeight.w800),
                      ),
                    ]
                  : [
                      GuardPortrait(kind, level: level, size: 76),
                      GangCount(GangIcon.coin, '${kind.cost}', size: flat ? 24 : 22),
                    ];
              return Opacity(
                opacity: level == null || enough ? 1 : 0.55,
                child: Padding(
                  padding: const EdgeInsets.all(2),
                  child: FittedBox(
                    child: Flex(
                      direction: flat ? Axis.horizontal : Axis.vertical,
                      mainAxisSize: MainAxisSize.min,
                      children: parts,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _guardPanel(Guard guard) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: kDashInk, width: 3),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          final pictures = _guardPictures(guard);
          final buttons = _guardButtons(guard);
          // On phones the buttons sit beside the pictures, so they stay big
          final flat = box.maxWidth > box.maxHeight * 0.95;
          return FittedBox(
            child: SizedBox(
              width: flat ? 270 : 210,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      const SizedBox(width: 42),
                      Expanded(
                        child: Text(
                          guard.kind.label,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: kDashInk, fontSize: 23, height: 1.1, fontWeight: FontWeight.w900),
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          widget.sound.playTap();
                          setState(() => _select(null));
                        },
                        behavior: HitTestBehavior.opaque,
                        child: const Padding(padding: EdgeInsets.all(6), child: Icon(Icons.close_rounded, color: kDashInk, size: 30)),
                      ),
                    ],
                  ),
                  if (flat)
                    Row(children: [SizedBox(width: 130, child: FittedBox(child: pictures)), const SizedBox(width: 8), Expanded(child: buttons)])
                  else ...[
                    pictures,
                    const SizedBox(height: 4),
                    buttons,
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  /// How the hero looks now and after the upgrade.
  Widget _guardPictures(Guard guard) {
    final full = guard.tier >= GuardKind.maxTier;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox.square(
          dimension: full ? 120 : 76,
          child: CustomPaint(painter: GuardPainter(guard.kind, tier: guard.tier, level: guard.level, clock: _preview)),
        ),
        if (!full) ...[
          const Icon(Icons.play_arrow_rounded, color: Color(0xFFFF9A1E), size: 26),
          Container(
            width: 104,
            height: 104,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const RadialGradient(colors: [Color(0xFFFFFFFF), Color(0xFFFFE9A6)]),
              border: Border.all(color: const Color(0xFFFFC52E), width: 3),
            ),
            child: CustomPaint(painter: GuardPainter(guard.kind, tier: guard.tier + 1, level: guard.level, clock: _preview)),
          ),
        ],
      ],
    );
  }

  Widget _guardButtons(Guard guard) {
    final full = guard.tier >= GuardKind.maxTier;
    final cost = full ? 0 : guard.kind.tierCost(guard.tier);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (full)
          const Text(
            'Super stark!',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFF6E5E8C), fontSize: 17, height: 1.15, fontWeight: FontWeight.w800),
          )
        else
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (final step in PerkStep.ofTier(guard.kind, guard.tier, guard.level))
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: PerkGain(step, kind: guard.kind, clock: _preview),
                ),
            ],
          ),
        const SizedBox(height: 6),
        if (!full)
          SizedBox(
            height: 62,
            width: double.infinity,
            child: GangButton(
              key: const ValueKey('upgrade'),
              label: 'Verbessern, $cost Münzen',
              color: _engine.coins >= cost ? kDashGreen : const Color(0xFFD3CDDD),
              onTap: () => _upgrade(guard),
              child: Row(
                children: [
                  const Icon(Icons.star_rounded, color: kDashInk, size: 30),
                  const SizedBox(width: 4),
                  GangCount(GangIcon.coin, '$cost', size: 24),
                ],
              ),
            ),
          ),
        const SizedBox(height: 6),
        SizedBox(
          height: 44,
          width: double.infinity,
          child: GangButton(
            color: const Color(0xFFFFD9DF),
            onTap: () => _sell(guard),
            child: Row(
              children: [
                const Text('Weg ', style: TextStyle(color: kDashInk, fontSize: 17, fontWeight: FontWeight.w900)),
                GangCount(GangIcon.coin, '+${guard.sellValue}', size: 17),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // --- Cards --------------------------------------------------------------

  Widget _cardFrame({required Color border, required List<Widget> children}) => ColoredBox(
        color: const Color(0x802B2140),
        child: SafeArea(
          minimum: const EdgeInsets.all(8),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Container(
                width: 560,
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(32),
                  border: Border.all(color: border, width: 6),
                ),
                child: Column(mainAxisSize: MainAxisSize.min, children: children),
              ),
            ),
          ),
        ),
      );

  Widget _title(String text) => Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(color: kDashInk, fontSize: 34, fontWeight: FontWeight.w900),
      );

  Widget _buttons(List<Widget> buttons) => Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Row(
          children: [
            for (final (i, b) in buttons.indexed) ...[if (i > 0) const SizedBox(width: 12), Expanded(child: b)],
          ],
        ),
      );

  Widget _mapButton() => DashButton(
        icon: Icons.map_rounded,
        label: 'Karte',
        color: Colors.white,
        onTap: () {
          widget.sound.playTap();
          Navigator.of(context).pop();
        },
      );

  Widget _againButton({Color color = Colors.white}) =>
      DashButton(icon: Icons.refresh_rounded, label: 'Nochmal', color: color, onTap: _restart);

  Widget _teamButton() =>
      DashButton(icon: Icons.auto_awesome_rounded, label: 'Helden', color: kDashYellow, onTap: _openTeam);

  Widget _gemLine() => Padding(
        padding: const EdgeInsets.only(top: 6),
        child: GangCount(GangIcon.gem, '+$_gems', size: 28),
      );

  Widget _pauseCard() => _cardFrame(
        border: kDashYellow,
        children: [
          _title('Pause'),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _modePicture(38),
              const SizedBox(width: 8),
              Text(
                'Level ${widget.level.number} · ${widget.level.mode.label}',
                style: const TextStyle(color: Color(0xFF6E5E8C), fontSize: 20, fontWeight: FontWeight.w900),
              ),
            ],
          ),
          _buttons([
            _mapButton(),
            _againButton(),
            DashButton(
              icon: Icons.help_outline_rounded,
              label: 'Hilfe',
              color: Colors.white,
              onTap: () {
                widget.sound.playTap();
                Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => GangHelpScreen(appState: widget.appState, sound: widget.sound)),
                );
              },
            ),
            DashButton(
              icon: Icons.play_arrow_rounded,
              label: 'Weiter',
              color: kDashGreen,
              onTap: () {
                widget.sound.playTap();
                setState(() => _card = _Card.none);
              },
            ),
          ]),
        ],
      );

  Widget _winCard() {
    final next = widget.level.number + 1;
    return _cardFrame(
      border: kDashGreen,
      children: [
        _title('Torte gerettet!'),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < 3; i++)
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: Duration(milliseconds: 450 + i * 280),
                curve: Interval(i * 0.25, 1, curve: Curves.easeOutBack),
                builder: (_, v, child) => Transform.scale(scale: v, child: child),
                child: Icon(
                  Icons.star_rounded,
                  size: 64,
                  color: i < _stars ? const Color(0xFFFFB51E) : const Color(0xFFDDD6E8),
                ),
              ),
          ],
        ),
        _gemLine(),
        if (_newMode case final mode?)
          Container(
            margin: const EdgeInsets.only(top: 10),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(color: Color.lerp(mode.color, Colors.white, 0.7), borderRadius: BorderRadius.circular(22)),
            child: Row(
              children: [
                SizedBox.square(dimension: 64, child: CustomPaint(painter: DifficultyPainter(mode))),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Neu: ${mode.label}!\nWähle es auf der Karte oben rechts. Dort gibt es mehr Diamanten!',
                    style: const TextStyle(color: kDashInk, fontSize: 18, height: 1.25, fontWeight: FontWeight.w900),
                  ),
                ),
              ],
            ),
          ),
        for (final kind in _newGuards)
          Container(
            margin: const EdgeInsets.only(top: 10),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(color: const Color(0xFFFFF1C2), borderRadius: BorderRadius.circular(22)),
            child: Row(
              children: [
                GuardPortrait(kind, size: 92),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Neuer Held: ${kind.label}!\n${kind.description}',
                    style: const TextStyle(color: kDashInk, fontSize: 19, height: 1.25, fontWeight: FontWeight.w900),
                  ),
                ),
              ],
            ),
          ),
        _buttons([
          _mapButton(),
          _teamButton(),
          if (next <= GangLevels.count)
            DashButton(
              icon: Icons.play_arrow_rounded,
              label: 'Weiter',
              color: kDashGreen,
              onTap: () {
                widget.sound.playTap();
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute<void>(
                    builder: (_) => GangGameScreen(appState: widget.appState, sound: widget.sound, level: GangLevels.of(widget.level.mode)[next - 1]),
                  ),
                );
              },
            )
          else
            _againButton(color: kDashGreen),
        ]),
      ],
    );
  }

  Widget _failCard() => _cardFrame(
        border: const Color(0xFFFF8FA8),
        children: [
          SizedBox(width: 130, height: 110, child: CustomPaint(painter: GuardPainter(_engine.guards.isEmpty ? GuardKind.hedgehog : _engine.guards.first.kind))),
          _title('Oh nein, die Torte!'),
          Text(
            widget.appState.gangUpgradeReady ? 'Mach deine Helden stärker, dann klappt es!' : 'Gleich nochmal versuchen?',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFF6E5E8C), fontSize: 18, fontWeight: FontWeight.w800),
          ),
          _gemLine(),
          _buttons([_mapButton(), _teamButton(), _againButton(color: kDashGreen)]),
        ],
      );
}
