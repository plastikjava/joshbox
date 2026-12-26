import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../../../core/app_state.dart';
import '../../../core/sound_service.dart';
import '../../../core/widgets/play_timer_overlay.dart';
import '../../dino_dash/ui/dash_widgets.dart';
import '../logic/monster_engine.dart';
import '../models/monster_levels.dart';
import '../models/monster_types.dart';
import '../rendering/monster_art.dart';
import '../rendering/monster_painter.dart';
import '../rendering/monster_scene.dart';

/// A collected goal piece on its way from the board to the goal list.
class _Flight {
  final int goal;
  final MonsterPiece piece;
  final Offset from;
  final double size;
  final double born;
  _Flight(this.goal, this.piece, this.from, this.size, this.born);
}

enum _Card { none, pause, win, outOfMoves }

class MonsterGameScreen extends StatefulWidget {
  final AppState appState;
  final SoundService sound;
  final MonsterLevel level;

  /// Fixed board for tests.
  final int? seed;

  const MonsterGameScreen({super.key, required this.appState, required this.sound, required this.level, this.seed});

  @override
  State<MonsterGameScreen> createState() => _MonsterGameScreenState();
}

class _MonsterGameScreenState extends State<MonsterGameScreen> with SingleTickerProviderStateMixin {
  static const double _flightSeconds = 0.55;
  static const double _hintAfter = 7;

  static const Map<int, String> _tips = {
    1: 'Tippe auf gleiche Monster, die sich berühren!',
    2: '5 gleiche Monster ergeben eine Rakete!',
    3: '7 ergeben eine Bombe, 9 einen Regenbogenball!',
    4: 'Sprenge direkt neben den Kisten!',
    5: 'Ballons platzen, wenn es daneben knallt!',
    6: 'Tippe zwei Spezialsteine nebeneinander an: Das knallt doppelt!',
    7: 'Räume unter den Küken frei, dann fallen sie nach unten!',
    13: 'Neu: Jetzt spielen auch lila Monster mit!',
    18: 'Kisten mit Schloss musst du zweimal treffen!',
  };

  late MonsterEngine _engine;
  late MonsterScene _scene;
  late MonsterArt _art;
  late final Ticker _ticker;
  final ValueNotifier<double> _clock = ValueNotifier(0);
  Duration _lastElapsed = Duration.zero;

  final _stackKey = GlobalKey();
  final _boardKey = GlobalKey();
  late List<GlobalKey> _goalKeys;
  late List<int> _shown; // goal counters, counted down when a piece arrives
  final List<_Flight> _flights = [];

  _Card _card = _Card.none;
  bool _finished = false;
  int _stars = 0;
  int _newStars = 0;
  double _cheerUntil = 0;
  int _popStreak = 0;
  double _shuffledAt = -10;

  @override
  void initState() {
    super.initState();
    _art = MonsterArt(widget.appState.selectedMonsterSkin);
    _setUp();
    _ticker = createTicker(_onTick)..start();
  }

  void _setUp() {
    _engine = MonsterEngine(widget.level, seed: widget.seed);
    _scene = MonsterScene(_engine);
    _shown = [..._engine.remaining];
    _goalKeys = [for (final _ in _engine.goals) GlobalKey()];
    _flights.clear();
    _card = _Card.none;
    _finished = false;
    _cheerUntil = 0;
    _shuffledAt = -10;
  }

  @override
  void dispose() {
    _ticker.dispose();
    _clock.dispose();
    _art.dispose();
    super.dispose();
  }

  void _onTick(Duration elapsed) {
    final dt = _lastElapsed == Duration.zero ? 0.016 : ((elapsed - _lastElapsed).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _lastElapsed = elapsed;
    if (widget.appState.timerExpired || _card == _Card.pause) return;
    for (final ev in _scene.update(dt)) {
      _handle(ev);
    }
    if (!_finished && _card == _Card.none && _scene.hint.isEmpty && _scene.idleTime > _hintAfter) _scene.showHint();

    final arrived = [for (final f in _flights) if (_scene.time - f.born >= _flightSeconds) f];
    if (arrived.isNotEmpty) {
      _flights.removeWhere(arrived.contains);
      setState(() {
        for (final f in arrived) {
          _shown[f.goal] = max(0, _shown[f.goal] - 1);
        }
      });
    }
    _clock.value += dt;
  }

  void _handle(SceneEvent ev) {
    final s = widget.sound;
    switch (ev) {
      case FxStarted(:final fx):
        switch (fx.kind) {
          case BlastFxKind.pop:
            s.playPop(min(6, 1 + _popStreak++ ~/ 2));
          case BlastFxKind.rocketH || BlastFxKind.rocketV:
            s.playLaser();
            s.hapticMedium();
          case BlastFxKind.bomb || BlastFxKind.bigBomb:
            s.playExplosion();
            s.hapticHeavy();
          case BlastFxKind.rainbow:
            s.playSpecial();
          case BlastFxKind.crateHit:
            s.playBrick(2);
          case BlastFxKind.balloonPop:
            s.playPop(6);
        }
      case PieceLeft():
        _startFlight(ev);
      case Landed():
        s.hapticLight();
      case Shuffled():
        s.playSwap();
        setState(() => _shuffledAt = _scene.time);
      case TurnOver():
        _turnOver();
    }
  }

  void _startFlight(PieceLeft ev) {
    final kind = switch (ev.piece.kind) {
      PieceKind.cube => GoalKind.color,
      PieceKind.crate => GoalKind.crate,
      PieceKind.balloon => GoalKind.balloon,
      PieceKind.chick => GoalKind.chick,
      _ => null,
    };
    final goal = _engine.goals.indexWhere((g) => g.kind == kind && (kind != GoalKind.color || g.color == ev.piece.color));
    if (goal < 0 || _shown[goal] <= _flights.where((f) => f.goal == goal).length) return;
    final board = _boardKey.currentContext?.findRenderObject() as RenderBox?;
    final stack = _stackKey.currentContext?.findRenderObject() as RenderBox?;
    if (board == null || stack == null) return;
    final cell = board.size.width / _engine.size;
    _flights.add(_Flight(
      goal,
      ev.piece,
      board.localToGlobal(Offset((ev.column + 0.5) * cell, (ev.row + 0.5) * cell), ancestor: stack),
      cell,
      _scene.time,
    ));
    if (ev.piece.kind == PieceKind.chick) {
      widget.sound.playPowerUp();
      _cheerUntil = _scene.time + 1.6;
    }
  }

  void _turnOver() {
    _popStreak = 0;
    if (_finished) {
      // The bonus fireworks are over
      widget.sound.playWin();
      setState(() => _card = _Card.win);
      return;
    }
    if (_engine.won) {
      setState(() {
        _finished = true;
        _stars = _engine.stars;
        _cheerUntil = double.infinity;
      });
      final bonus = _engine.bonus();
      _newStars = widget.appState.recordMonsterResult(widget.level.number, _stars, _engine.score);
      widget.sound.hapticHeavy();
      bonus == null ? _turnOver() : _scene.play(bonus);
    } else if (_engine.lost) {
      widget.sound.playFail();
      setState(() => _card = _Card.outOfMoves);
    } else {
      setState(() {}); // booster badges and moves
    }
  }

  void _onTap(Offset local, double boardSize) {
    if (_card != _Card.none || _finished || _scene.phase != ScenePhase.idle || widget.appState.timerExpired) return;
    final cell = boardSize / _engine.size;
    final r = (local.dy / cell).floor(), c = (local.dx / cell).floor();
    if (!_engine.inside(r, c)) return;
    final piece = _engine.grid[r][c];
    if (piece == null) return;
    final result = _engine.tap(r, c);
    if (result == null) {
      widget.sound.playInvalid();
      _scene.nudge(piece);
      return;
    }
    widget.sound.hapticLight();
    if (result.created != null) widget.sound.playPowerUp();
    if (result.created != null || result.removed.length > 11) _cheerUntil = _scene.time + 1.4;
    setState(() => _scene.play(result));
  }

  void _restart() {
    widget.sound.playTap();
    setState(_setUp);
  }

  void _exit() {
    widget.sound.playTap();
    Navigator.of(context).pop();
  }

  void _moreMoves() {
    widget.sound.playPowerUp();
    setState(() {
      _engine.addExtraMoves();
      _card = _Card.none;
      _scene.idleTime = 0;
    });
  }

  MascotMood _mood() {
    if (_card == _Card.outOfMoves) return MascotMood.sad;
    return _scene.time < _cheerUntil ? MascotMood.cheer : MascotMood.idle;
  }

  // --- Widgets ------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final world = MonsterWorld.ofLevel(widget.level.number);
    return ListenableBuilder(
      listenable: widget.appState,
      builder: (context, _) => Scaffold(
        backgroundColor: world.skyBottom,
        body: Stack(
          key: _stackKey,
          fit: StackFit.expand,
          children: [
            RepaintBoundary(child: CustomPaint(painter: MonsterBackdropPainter(world))),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: LayoutBuilder(
                  builder: (context, box) {
                    final board = min(box.maxHeight, box.maxWidth * 0.56);
                    return Row(
                      children: [
                        Expanded(child: _leftPanel()),
                        const SizedBox(width: 12),
                        SizedBox.square(dimension: board, child: _board(world, board)),
                        const SizedBox(width: 12),
                        Expanded(child: _rightPanel()),
                      ],
                    );
                  },
                ),
              ),
            ),
            IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _FlightPainter(
                    flights: _flights,
                    art: _art,
                    clock: _clock,
                    now: () => _scene.time,
                    target: _goalCenter,
                  ),
                ),
              ),
            ),
            if (_card == _Card.pause) _pauseCard(),
            if (_card == _Card.win) _winCard(),
            if (_card == _Card.outOfMoves) _failCard(),
            if (widget.appState.timerExpired) PlayTimerOverlay(appState: widget.appState),
          ],
        ),
      ),
    );
  }

  Offset? _goalCenter(int goal) {
    final box = _goalKeys[goal].currentContext?.findRenderObject() as RenderBox?;
    final stack = _stackKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || stack == null) return null;
    return box.localToGlobal(box.size.center(Offset.zero), ancestor: stack);
  }

  Widget _board(MonsterWorld world, double size) {
    final inset = size * MonsterBoardPainter.border;
    return AnimatedBuilder(
      animation: _clock,
      builder: (_, child) => Transform.translate(
        offset: Offset(sin(_scene.time * 80), cos(_scene.time * 67)) * 6 * _scene.shake,
        child: child,
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(child: CustomPaint(painter: MonsterBoardPainter(_engine.size, world))),
          Padding(
            padding: EdgeInsets.all(inset),
            child: GestureDetector(
              key: _boardKey,
              behavior: HitTestBehavior.opaque,
              onTapDown: (d) => _onTap(d.localPosition, size - inset * 2),
              child: RepaintBoundary(
                child: CustomPaint(painter: MonsterPainter(scene: _scene, art: _art, clock: _clock)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _leftPanel() {
    final low = _engine.moves <= 5;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DashButton(
          icon: Icons.pause_rounded,
          onTap: () {
            widget.sound.playTap();
            if (!_finished && _card == _Card.none) setState(() => _card = _Card.pause);
          },
        ),
        const SizedBox(height: 8),
        Expanded(
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                children: [
                  TweenAnimationBuilder<double>(
                    key: ValueKey((_engine.moves, low)),
                    tween: Tween(begin: low ? 1.3 : 1.1, end: 1),
                    duration: const Duration(milliseconds: 300),
                    builder: (_, v, child) => Transform.scale(scale: v, child: child),
                    child: Container(
                      width: 118,
                      height: 118,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: low ? const Color(0xFFFF6B78) : Colors.white,
                        border: Border.all(color: kDashInk, width: 5),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '${_engine.moves}',
                            style: TextStyle(
                              color: low ? Colors.white : kDashInk,
                              fontSize: 52,
                              height: 1,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          Text(
                            'Züge',
                            style: TextStyle(
                              color: low ? Colors.white : const Color(0xFF6E5E8C),
                              fontSize: 17,
                              height: 1.1,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    width: 196,
                    padding: const EdgeInsets.fromLTRB(10, 8, 10, 12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.94),
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(color: kDashInk, width: 4),
                    ),
                    child: Column(
                      children: [
                        const Text(
                          'Ziel',
                          style: TextStyle(color: Color(0xFF6E5E8C), fontSize: 17, fontWeight: FontWeight.w900),
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 14,
                          runSpacing: 8,
                          children: [for (var i = 0; i < _engine.goals.length; i++) _goal(i)],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _goal(int i) {
    final goal = _engine.goals[i];
    final kind = switch (goal.kind) {
      GoalKind.color => PieceKind.cube,
      GoalKind.crate => PieceKind.crate,
      GoalKind.balloon => PieceKind.balloon,
      GoalKind.chick => PieceKind.chick,
    };
    final done = _shown[i] == 0;
    return Column(
      children: [
        TweenAnimationBuilder<double>(
          key: ValueKey(_shown[i]),
          tween: Tween(begin: _shown[i] == goal.count ? 1 : 1.18, end: 1),
          duration: const Duration(milliseconds: 180),
          builder: (_, v, child) => Transform.scale(scale: v, child: child),
          child: SizedBox.square(
            key: _goalKeys[i],
            dimension: _engine.goals.length > 4 ? 42 : 56,
            child: CustomPaint(
              painter: MonsterPiecePainter(kind, color: goal.color, hp: widget.level.crateHp, skin: _art.skin),
            ),
          ),
        ),
        SizedBox(
          height: 26,
          child: done
              ? const CustomPaint(size: Size(26, 26), painter: _CheckPainter())
              : Text(
                  '${_shown[i]}',
                  style: const TextStyle(color: kDashInk, fontSize: 22, height: 1.15, fontWeight: FontWeight.w900),
                ),
        ),
      ],
    );
  }

  Widget _rightPanel() {
    final tip = _scene.time - _shuffledAt < 3 ? 'Neu gemischt!' : _tips[widget.level.number];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        DashPill(
          child: Text(
            'Level ${widget.level.number}',
            style: const TextStyle(color: kDashInk, fontSize: 19, fontWeight: FontWeight.w900),
          ),
        ),
        const SizedBox(height: 10),
        // What bigger groups turn into
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.topRight,
            child: DashPill(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final (n, kind) in const [
                    (MonsterEngine.rocketSize, PieceKind.rocketV),
                    (MonsterEngine.bombSize, PieceKind.bomb),
                    (MonsterEngine.rainbowSize, PieceKind.rainbow),
                  ])
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Column(
                        children: [
                          SizedBox.square(dimension: 40, child: CustomPaint(painter: MonsterPiecePainter(kind))),
                          Text(
                            'ab $n',
                            style: const TextStyle(color: kDashInk, fontSize: 15, fontWeight: FontWeight.w900),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          flex: 4,
          child: LayoutBuilder(
            builder: (context, box) => Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (tip != null)
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.bottomCenter,
                      child: Container(
                        width: 210,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(22),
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
                SizedBox(
                  width: double.infinity,
                  height: min(230, box.maxHeight * 0.62),
                  child: RepaintBoundary(child: _mascot()),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _mascot() => CustomPaint(
        painter: MonsterMascotPainter(
          skin: _art.skin,
          color: MonsterWorld.ofLevel(widget.level.number).index * 2 % 5,
          mood: _mood,
          clock: _clock,
        ),
      );

  Widget _cardFrame({required Color border, required List<Widget> children}) {
    return ColoredBox(
      color: const Color(0x802B2140),
      child: SafeArea(
        minimum: const EdgeInsets.all(8),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Container(
              width: 520,
              padding: const EdgeInsets.fromLTRB(24, 14, 24, 20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(32),
                border: Border.all(color: border, width: 6),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [SizedBox(width: 190, height: 150, child: _mascot()), ...children],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _title(String text) => Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(color: kDashInk, fontSize: 34, fontWeight: FontWeight.w900),
      );

  Widget _subtitle(String text) => Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(color: Color(0xFF6E5E8C), fontSize: 18, fontWeight: FontWeight.w800),
      );

  Widget _buttons(List<Widget> buttons) => Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Row(
          children: [
            for (final (i, b) in buttons.indexed) ...[if (i > 0) const SizedBox(width: 12), Expanded(child: b)],
          ],
        ),
      );

  Widget _mapButton() => DashButton(icon: Icons.map_rounded, label: 'Karte', color: Colors.white, onTap: _exit);

  Widget _pauseCard() => _cardFrame(
        border: kDashYellow,
        children: [
          _title('Pause'),
          _buttons([
            _mapButton(),
            DashButton(icon: Icons.refresh_rounded, label: 'Nochmal', color: Colors.white, onTap: _restart),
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
        _title('Geschafft!'),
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
        _subtitle(
          _newStars > 0
              ? '${_engine.score} Punkte · +$_newStars ${_newStars == 1 ? 'Stern' : 'Sterne'}'
              : '${_engine.score} Punkte',
        ),
        _buttons([
          _mapButton(),
          DashButton(icon: Icons.refresh_rounded, label: 'Nochmal', color: Colors.white, onTap: _restart),
          if (next <= MonsterLevels.all.length)
            DashButton(
              icon: Icons.play_arrow_rounded,
              label: 'Weiter',
              color: kDashGreen,
              onTap: () {
                widget.sound.playTap();
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute<void>(
                    builder: (_) => MonsterGameScreen(
                      appState: widget.appState,
                      sound: widget.sound,
                      level: MonsterLevels.all[next - 1],
                    ),
                  ),
                );
              },
            ),
        ]),
      ],
    );
  }

  Widget _failCard() {
    final again = !_engine.usedExtraMoves;
    return _cardFrame(
      border: const Color(0xFFFF8FA8),
      children: [
        _title('Keine Züge mehr!'),
        _subtitle(again ? 'Fast geschafft! Möchtest du weiterspielen?' : 'Gleich nochmal versuchen?'),
        _buttons([
          _mapButton(),
          DashButton(
            icon: Icons.refresh_rounded,
            label: 'Nochmal',
            color: again ? Colors.white : kDashGreen,
            onTap: _restart,
          ),
          if (again)
            DashButton(
              icon: Icons.auto_awesome_rounded,
              label: '+${MonsterEngine.extraMoves} Züge',
              color: kDashGreen,
              onTap: _moreMoves,
            ),
        ]),
      ],
    );
  }
}

class _FlightPainter extends CustomPainter {
  final List<_Flight> flights;
  final MonsterArt art;
  final double Function() now;
  final Offset? Function(int goal) target;
  _FlightPainter({
    required this.flights,
    required this.art,
    required ValueNotifier<double> clock,
    required this.now,
    required this.target,
  }) : super(repaint: clock);

  @override
  void paint(Canvas canvas, Size size) {
    for (final f in flights) {
      final to = target(f.goal);
      if (to == null) continue;
      final k = ((now() - f.born) / _MonsterGameScreenState._flightSeconds).clamp(0.0, 1.0);
      final e = Curves.easeInOut.transform(k);
      final o = Offset.lerp(f.from, to, e)! - Offset(0, sin(k * pi) * f.size);
      final s = 0.85 - 0.3 * e;
      art.draw(canvas, f.piece, o, f.size, scaleX: s, scaleY: s, angle: sin(k * pi) * 0.4);
    }
  }

  @override
  bool shouldRepaint(covariant _FlightPainter old) => old.art != art || old.flights != flights;
}

class _CheckPainter extends CustomPainter {
  const _CheckPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.drawCircle(size.center(Offset.zero), w / 2, Paint()..color = const Color(0xFF3DBB55));
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.27, h * 0.52)
        ..lineTo(w * 0.44, h * 0.69)
        ..lineTo(w * 0.74, h * 0.34),
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.13
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
