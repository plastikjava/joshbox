import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../../../core/app_state.dart';
import '../../../core/app_theme.dart';
import '../../../core/sound_service.dart';
import '../../../core/widgets/play_timer_overlay.dart';
import '../logic/candy_engine.dart';
import '../models/candy_levels.dart';
import '../models/candy_types.dart';
import '../rendering/candy_painter.dart';

class CandyGameScreen extends StatefulWidget {
  final AppState appState;
  final SoundService sound;
  final CandyLevel level;

  const CandyGameScreen({
    super.key,
    required this.appState,
    required this.sound,
    required this.level,
  });

  @override
  State<CandyGameScreen> createState() => _CandyGameScreenState();
}

class _CandyGameScreenState extends State<CandyGameScreen>
    with SingleTickerProviderStateMixin {
  late CandyEngine _engine;
  late final Ticker _ticker;
  final Random _rng = Random();

  Duration _lastElapsed = Duration.zero;
  double _time = 0;

  List<VisualTile> _visuals = [];
  final Map<int, VisualTile> _visualById = {};

  final List<CandyParticle> _particles = [];
  final List<ActiveBeam> _beams = [];
  final List<ActiveShockwave> _shockwaves = [];
  final List<ActiveRainbowRay> _rainbowRays = [];
  final List<FloatingCallout> _callouts = [];

  GridPos? _selected;
  GridPos? _dragStartCell;
  Offset? _dragStartPos;
  CandyBoosterType? _armedBooster;

  bool _busy = false;
  bool _showWin = false;
  bool _showFail = false;
  int _earnedStars = 0;
  int _newlyGainedStars = 0;

  // Idle hint
  double _idleTimer = 0;
  HintMove? _hint;

  // Screen shake
  double _shakeMag = 0;

  @override
  void initState() {
    super.initState();
    _engine = CandyEngine(widget.level);
    _syncVisualsInstant();
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _onTick(Duration elapsed) {
    final dt = (_lastElapsed == Duration.zero)
        ? 0.016
        : ((elapsed - _lastElapsed).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _lastElapsed = elapsed;
    _time += dt;

    if (!_busy && !_showWin && !_showFail) {
      _idleTimer += dt;
      if (_idleTimer > 4.5 && _hint == null) {
        _hint = _engine.findHint();
      }
    }

    // Update particles
    for (var i = _particles.length - 1; i >= 0; i--) {
      final p = _particles[i];
      p.life -= dt;
      if (p.life <= 0) {
        _particles.removeAt(i);
      } else {
        p.x += p.vx * dt;
        p.y += p.vy * dt;
        p.vy += 6.5 * dt;
      }
    }
    for (var i = _beams.length - 1; i >= 0; i--) {
      _beams[i].life -= dt;
      if (_beams[i].life <= 0) _beams.removeAt(i);
    }
    for (var i = _shockwaves.length - 1; i >= 0; i--) {
      _shockwaves[i].life -= dt;
      if (_shockwaves[i].life <= 0) _shockwaves.removeAt(i);
    }
    for (var i = _rainbowRays.length - 1; i >= 0; i--) {
      _rainbowRays[i].life -= dt;
      if (_rainbowRays[i].life <= 0) _rainbowRays.removeAt(i);
    }
    for (var i = _callouts.length - 1; i >= 0; i--) {
      final fc = _callouts[i];
      fc.life -= dt;
      fc.y -= dt * 1.1;
      if (fc.life <= 0) _callouts.removeAt(i);
    }

    if (_shakeMag > 0.1) {
      _shakeMag *= pow(0.02, dt).toDouble();
    } else {
      _shakeMag = 0;
    }

    if (mounted) setState(() {});
  }

  void _syncVisualsInstant() {
    _visuals = [];
    _visualById.clear();
    for (var r = 0; r < _engine.level.rows; r++) {
      for (var c = 0; c < _engine.level.cols; c++) {
        final t = _engine.board[r][c];
        if (t != null) {
          final vt = VisualTile(tile: t, x: c.toDouble(), y: r.toDouble());
          _visuals.add(vt);
          _visualById[t.id] = vt;
        }
      }
    }
  }

  void _resetHint() {
    _idleTimer = 0;
    _hint = null;
  }

  Future<void> _animateBetween(
    void Function(double t) updater,
    Duration duration,
  ) async {
    final completer = Completer<void>();
    final startUs = _time * 1e6;
    final durUs = duration.inMicroseconds.toDouble();
    Timer.periodic(const Duration(milliseconds: 16), (timer) {
      if (!mounted) {
        timer.cancel();
        completer.complete();
        return;
      }
      final t = ((_time * 1e6 - startUs) / durUs).clamp(0.0, 1.0);
      updater(t);
      if (t >= 1.0) {
        timer.cancel();
        completer.complete();
      }
    });
    return completer.future;
  }

  Future<void> _attemptSwap(GridPos a, GridPos b) async {
    if (_busy || _showWin || _showFail || _armedBooster != null) return;
    if (!_engine.areAdjacent(a, b)) return;
    _resetHint();
    setState(() {
      _busy = true;
      _selected = null;
    });

    final vtA = _visualById[_engine.board[a.r][a.c]?.id];
    final vtB = _visualById[_engine.board[b.r][b.c]?.id];
    if (vtA == null || vtB == null) {
      setState(() => _busy = false);
      return;
    }

    widget.sound.playSwap();
    await _animateBetween((t) {
      final e = Curves.easeOutCubic.transform(t);
      vtA.x = a.c + (b.c - a.c) * e;
      vtA.y = a.r + (b.r - a.r) * e;
      vtB.x = b.c + (a.c - b.c) * e;
      vtB.y = b.r + (a.r - b.r) * e;
    }, const Duration(milliseconds: 135));

    // Snapshot board before mutating? Actually we apply engine swap and animate each cascade step visually
    final result = _engine.trySwap(a, b);
    if (!result.valid) {
      widget.sound.playInvalid();
      widget.sound.hapticLight();
      await _animateBetween((t) {
        final e = Curves.easeOutCubic.transform(t);
        vtA.x = b.c + (a.c - b.c) * e;
        vtA.y = b.r + (a.r - b.r) * e;
        vtB.x = a.c + (b.c - a.c) * e;
        vtB.y = a.r + (b.r - a.r) * e;
      }, const Duration(milliseconds: 145));
      if (mounted) setState(() => _busy = false);
      return;
    }

    // Play cascade steps visually
    for (final step in result.steps) {
      if (!mounted) return;
      await _playCascadeStep(step);
    }

    // Rebuild final exact visual positions
    _syncVisualsInstant();

    _handlePostMoveFeedback(result);

    if (mounted) setState(() => _busy = false);
  }

  Future<void> _useBooster(CandyBoosterType booster, GridPos target) async {
    if (_busy || _showWin || _showFail) return;
    _resetHint();
    setState(() {
      _busy = true;
      _selected = null;
      _armedBooster = null;
    });

    final result = _engine.useBooster(booster, target);
    if (!result.valid) {
      widget.sound.playInvalid();
      widget.sound.hapticLight();
      if (mounted) setState(() => _busy = false);
      return;
    }

    for (final step in result.steps) {
      if (!mounted) return;
      await _playCascadeStep(step);
    }

    _syncVisualsInstant();
    _handlePostMoveFeedback(result);
    if (mounted) setState(() => _busy = false);
  }

  void _handlePostMoveFeedback(SwapResult result) {
    if (result.rewardedBooster != null && mounted) {
      _callouts.add(FloatingCallout(
        x: _engine.level.cols / 2,
        y: _engine.level.rows / 2 - 0.6,
        maxLife: 1.35,
        text: '+1 ${result.rewardedBooster!.label}!',
        color: AppColors.neonGold,
        fontSize: 28,
      ));
      widget.sound.playPowerUp();
    }

    if (result.shuffledAfter && mounted) {
      _callouts.add(FloatingCallout(
        x: _engine.level.cols / 2,
        y: _engine.level.rows / 2,
        maxLife: 1.1,
        text: 'Neu gemischt!',
        color: AppColors.neonCyan,
        fontSize: 28,
      ));
      widget.sound.playSpecial();
    }

    if (_engine.level.isEndless) {
      widget.appState.recordCandyEndlessScore(_engine.score);
    }

    if (_engine.isWon) {
      final stars = max(1, _engine.currentStars());
      final gained = widget.appState.recordCandyResult(widget.level.number, stars, _engine.score);
      _earnedStars = stars;
      _newlyGainedStars = gained;
      _showWin = true;
      widget.sound.playWin();
      widget.sound.hapticHeavy();
    } else if (_engine.isOutOfMoves) {
      _showFail = true;
      widget.sound.playFail();
    }
  }

  Future<void> _playCascadeStep(CascadeStep step) async {
    final theme = widget.appState.selectedCandyTheme;

    // Audio & haptics
    if (step.bombBursts.isNotEmpty) {
      widget.sound.playExplosion();
      widget.sound.hapticHeavy();
      _shakeMag = 9;
    } else if (step.beams.isNotEmpty || step.rainbowTargets.isNotEmpty) {
      widget.sound.playSpecial();
      widget.sound.hapticMedium();
      _shakeMag = 6;
    } else {
      widget.sound.playPop(step.comboIndex);
      widget.sound.hapticLight();
    }

    // Trigger beams / shockwaves / rainbow rays
    for (final b in step.beams) {
      _beams.add(ActiveBeam(
        horizontal: b.horizontal,
        index: b.index,
        color: gemColorFor(b.color, theme),
      ));
    }
    for (final bb in step.bombBursts) {
      _shockwaves.add(ActiveShockwave(pos: bb));
    }
    if (step.rainbowOrigin != null) {
      for (final rt in step.rainbowTargets) {
        _rainbowRays.add(ActiveRainbowRay(from: step.rainbowOrigin!, to: rt));
      }
    }

    // Spawn particles on cleared cells
    for (final p in step.clearedCells) {
      final col = gemColorFor(step.clearedColors[p] ?? GemColor.yellow, theme);
      for (var i = 0; i < 6; i++) {
        final angle = _rng.nextDouble() * 2 * pi;
        final speed = 1.6 + _rng.nextDouble() * 3.4;
        _particles.add(CandyParticle(
          x: p.c + 0.5,
          y: p.r + 0.5,
          vx: cos(angle) * speed,
          vy: sin(angle) * speed - 1.5,
          maxLife: 0.42 + _rng.nextDouble() * 0.25,
          radius: 3.5 + _rng.nextDouble() * 3.5,
          color: col,
        ));
      }
    }
    for (final tp in step.collectedTreasures) {
      for (var i = 0; i < 14; i++) {
        final angle = _rng.nextDouble() * 2 * pi;
        final speed = 2.0 + _rng.nextDouble() * 4.0;
        _particles.add(CandyParticle(
          x: tp.c + 0.5,
          y: tp.r + 0.5,
          vx: cos(angle) * speed,
          vy: sin(angle) * speed - 2.0,
          maxLife: 0.55,
          radius: 4.5,
          color: AppColors.neonGold,
        ));
      }
    }

    // Combo callouts
    if (step.clearedCells.isNotEmpty) {
      final avgX = step.clearedCells.fold<double>(0, (s, p) => s + p.c + 0.5) / step.clearedCells.length;
      final avgY = step.clearedCells.fold<double>(0, (s, p) => s + p.r + 0.5) / step.clearedCells.length;
      String? word;
      Color wc = AppColors.neonGold;
      if (step.comboIndex >= 5) {
        word = 'WAHNSINN!';
        wc = AppColors.neonCyan;
      } else if (step.comboIndex == 4) {
        word = 'MEGA!';
        wc = AppColors.neonPink;
      } else if (step.comboIndex == 3) {
        word = 'SUPER!';
        wc = AppColors.neonGreen;
      } else if (step.comboIndex == 2) {
        word = 'COOL!';
        wc = AppColors.neonGold;
      }
      _callouts.add(FloatingCallout(
        x: avgX,
        y: avgY,
        maxLife: 0.72,
        text: '+${step.points}',
        color: Colors.white,
        fontSize: 18,
      ));
      if (word != null) {
        _callouts.add(FloatingCallout(
          x: _engine.level.cols / 2,
          y: max(1.2, avgY - 0.55),
          maxLife: 0.95,
          text: word,
          color: wc,
          fontSize: 30,
        ));
      }
    }

    // Brief pop fade out on matching cleared visuals (use visual coords, since tile.row/col already moved!)
    final clearedSet = step.clearedCells.toSet();
    final popping = _visuals
        .where((vt) => clearedSet.contains(GridPos(vt.y.round(), vt.x.round())))
        .toList();
    await _animateBetween((t) {
      for (final vt in popping) {
        vt.scale = 1.0 - t * 0.75;
        vt.alpha = 1.0 - t;
      }
    }, const Duration(milliseconds: 120));

    // Sync visuals to post-drop board and animate drops smoothly
    final dropMap = {for (final d in step.drops) d.tileId: d};
    _syncVisualsInstant();
    final moving = <VisualTile, TileMove>{};
    for (final vt in _visuals) {
      final mv = dropMap[vt.tile.id];
      if (mv != null) {
        vt.x = mv.fromC.toDouble();
        vt.y = mv.fromR.toDouble();
        moving[vt] = mv;
      }
    }
    if (moving.isNotEmpty) {
      await _animateBetween((t) {
        final e = Curves.bounceOut.transform(t);
        moving.forEach((vt, mv) {
          vt.x = mv.fromC + (mv.toC - mv.fromC) * e;
          vt.y = mv.fromR + (mv.toR - mv.fromR) * e;
        });
      }, const Duration(milliseconds: 210));
    }
  }

  GridPos? _hitTestCell(Offset localPos, double boardSize) {
    final cellW = boardSize / _engine.level.cols;
    final cellH = boardSize / _engine.level.rows;
    final c = (localPos.dx / cellW).floor();
    final r = (localPos.dy / cellH).floor();
    if (!_engine.inBounds(r, c)) return null;
    return GridPos(r, c);
  }

  void _onBoardTapDown(Offset localPos, double boardSize) {
    if (_busy || _showWin || _showFail || _armedBooster != null) return;
    final cell = _hitTestCell(localPos, boardSize);
    if (cell == null) return;
    _dragStartCell = cell;
    _dragStartPos = localPos;
    _resetHint();
  }

  void _onBoardDragUpdate(Offset localPos, double boardSize) {
    if (_busy || _armedBooster != null || _dragStartCell == null || _dragStartPos == null) return;
    final delta = localPos - _dragStartPos!;
    final threshold = (boardSize / _engine.level.cols) * 0.34;
    if (delta.distance < threshold) return;

    GridPos target;
    if (delta.dx.abs() > delta.dy.abs()) {
      target = GridPos(_dragStartCell!.r, _dragStartCell!.c + (delta.dx > 0 ? 1 : -1));
    } else {
      target = GridPos(_dragStartCell!.r + (delta.dy > 0 ? 1 : -1), _dragStartCell!.c);
    }
    final start = _dragStartCell!;
    _dragStartCell = null;
    _dragStartPos = null;
    if (_engine.inBounds(target.r, target.c)) {
      _attemptSwap(start, target);
    }
  }

  void _onBoardTapUp(Offset localPos, double boardSize) {
    if (_busy || _showWin || _showFail) return;
    final cell = _hitTestCell(localPos, boardSize);
    _dragStartCell = null;
    _dragStartPos = null;
    if (cell == null) return;

    if (_armedBooster != null) {
      _useBooster(_armedBooster!, cell);
      return;
    }

    if (_selected == null) {
      setState(() => _selected = cell);
      widget.sound.playTap();
      widget.sound.hapticLight();
    } else if (_selected == cell) {
      setState(() => _selected = null);
    } else if (_engine.areAdjacent(_selected!, cell)) {
      _attemptSwap(_selected!, cell);
    } else {
      setState(() => _selected = cell);
      widget.sound.playTap();
    }
  }

  void _restart() {
    widget.sound.playTap();
    setState(() {
      _engine.reset();
      _syncVisualsInstant();
      _particles.clear();
      _beams.clear();
      _shockwaves.clear();
      _rainbowRays.clear();
      _callouts.clear();
      _selected = null;
      _armedBooster = null;
      _busy = false;
      _showWin = false;
      _showFail = false;
      _resetHint();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.appState.selectedCandyTheme;
    final pal = CandyThemePalette.of(theme);

    return ListenableBuilder(
      listenable: widget.appState,
      builder: (context, _) {
        final shakeX = _shakeMag > 0 ? (_rng.nextDouble() * 2 - 1) * _shakeMag : 0.0;
        final shakeY = _shakeMag > 0 ? (_rng.nextDouble() * 2 - 1) * _shakeMag : 0.0;

        return Scaffold(
          backgroundColor: theme.bg,
          body: Stack(
            children: [
              // Background gradient
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [theme.bg, Color.lerp(theme.bg, pal.border, 0.2)!],
                  ),
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                  child: Row(
                    children: [
                      // Left Panel: Level, Moves, Goals
                      SizedBox(
                        width: 192,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _PanelCard(
                              borderColor: pal.border,
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              child: Column(
                                children: [
                                  Text(
                                    _engine.level.isEndless
                                        ? 'ENDLOS'
                                        : 'LEVEL ${_engine.level.number}',
                                    style: TextStyle(
                                      color: pal.border,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 1.2,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _engine.level.isEndless ? '∞' : '${_engine.movesLeft}',
                                    style: TextStyle(
                                      color: (!_engine.level.isEndless && _engine.movesLeft <= 4)
                                          ? const Color(0xFFFF5277)
                                          : Colors.white,
                                      fontSize: 40,
                                      fontWeight: FontWeight.w900,
                                      height: 1.0,
                                    ),
                                  ),
                                  const Text(
                                    'Züge',
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                            Expanded(
                              child: _PanelCard(
                                borderColor: pal.border.withValues(alpha: 0.6),
                                padding: const EdgeInsets.all(12),
                                child: SingleChildScrollView(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'ZIELE',
                                        style: TextStyle(
                                          color: Colors.white70,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 1.2,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      if (_engine.level.isEndless)
                                        Text(
                                          'Bestleistung:\n${max(widget.appState.candyEndlessHighScore, _engine.score)}',
                                          style: const TextStyle(
                                            color: AppColors.neonGold,
                                            fontSize: 18,
                                            fontWeight: FontWeight.w900,
                                            height: 1.3,
                                          ),
                                        )
                                      else
                                        ..._engine.level.goals.map((g) {
                                          final prog = _engine.goalProgress(g);
                                          final done = prog >= g.target;
                                          return Padding(
                                            padding: const EdgeInsets.only(bottom: 10),
                                            child: Row(
                                              children: [
                                                _goalIcon(g, theme),
                                                const SizedBox(width: 8),
                                                Expanded(
                                                  child: Text(
                                                    '$prog / ${g.target}',
                                                    style: TextStyle(
                                                      color: done ? AppColors.neonGreen : Colors.white,
                                                      fontSize: 17,
                                                      fontWeight: FontWeight.w900,
                                                    ),
                                                  ),
                                                ),
                                                if (done)
                                                  const Icon(Icons.check_circle_rounded,
                                                      color: AppColors.neonGreen, size: 20),
                                              ],
                                            ),
                                          );
                                        }),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      // Center Board
                      Expanded(
                        child: Center(
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              final size = min(constraints.maxWidth, constraints.maxHeight);
                              return Transform.translate(
                                offset: Offset(shakeX, shakeY),
                                child: Stack(
                                  alignment: Alignment.topCenter,
                                  children: [
                                    GestureDetector(
                                      onPanStart: (d) => _onBoardTapDown(d.localPosition, size),
                                      onPanUpdate: (d) => _onBoardDragUpdate(d.localPosition, size),
                                      onTapUp: (d) => _onBoardTapUp(d.localPosition, size),
                                      child: SizedBox(
                                        width: size,
                                        height: size,
                                        child: CustomPaint(
                                          painter: CandyBoardPainter(
                                            rows: _engine.level.rows,
                                            cols: _engine.level.cols,
                                            ice: _engine.ice,
                                            tiles: _visuals,
                                            theme: theme,
                                            selected: _selected,
                                            hint: _hint,
                                            hintPulse: _time,
                                            time: _time,
                                            particles: _particles,
                                            beams: _beams,
                                            shockwaves: _shockwaves,
                                            rainbowRays: _rainbowRays,
                                            callouts: _callouts,
                                            armedBooster: _armedBooster,
                                          ),
                                        ),
                                      ),
                                    ),
                                    if (_armedBooster != null)
                                      Positioned(
                                        top: 8,
                                        child: IgnorePointer(
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                            decoration: BoxDecoration(
                                              color: const Color(0xE60B1026),
                                              borderRadius: BorderRadius.circular(20),
                                              border: Border.all(color: AppColors.neonGold, width: 2),
                                            ),
                                            child: Text(
                                              'Tippe auf ein Feld für ${_armedBooster!.label}!',
                                              style: const TextStyle(
                                                color: AppColors.neonGold,
                                                fontSize: 13,
                                                fontWeight: FontWeight.w900,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      // Right Panel: Score, Stars, Boosters, Controls
                      SizedBox(
                        width: 196,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _PanelCard(
                              borderColor: AppColors.neonGold.withValues(alpha: 0.75),
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              child: Column(
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      const Text(
                                        'PUNKTE',
                                        style: TextStyle(
                                          color: Colors.white70,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 1.0,
                                        ),
                                      ),
                                      Row(
                                        children: List.generate(3, (i) {
                                          final achieved = _engine.currentStars() > i;
                                          return Icon(
                                            Icons.star_rounded,
                                            size: 20,
                                            color: achieved ? AppColors.neonGold : Colors.white24,
                                          );
                                        }),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${_engine.score}',
                                    style: const TextStyle(
                                      color: AppColors.neonGold,
                                      fontSize: 24,
                                      fontWeight: FontWeight.w900,
                                      height: 1.1,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(6),
                                    child: LinearProgressIndicator(
                                      minHeight: 7,
                                      value: (_engine.score / _engine.level.starThresholds.last).clamp(0.0, 1.0),
                                      backgroundColor: Colors.white12,
                                      valueColor: const AlwaysStoppedAnimation(AppColors.neonGold),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),
                            // Power-Ups / Boosters Card
                            Expanded(
                              child: _PanelCard(
                                borderColor: AppColors.neonCyan.withValues(alpha: 0.65),
                                padding: const EdgeInsets.all(9),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        const Text(
                                          'POWER-UPS',
                                          style: TextStyle(
                                            color: AppColors.neonCyan,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: 1.0,
                                          ),
                                        ),
                                        Text(
                                          '${_engine.powerCharge}/${CandyEngine.powerChargeMax}',
                                          style: const TextStyle(
                                            color: Colors.white70,
                                            fontSize: 10,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 3),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(6),
                                      child: LinearProgressIndicator(
                                        minHeight: 6,
                                        value: (_engine.powerCharge / CandyEngine.powerChargeMax).clamp(0.0, 1.0),
                                        backgroundColor: Colors.white12,
                                        valueColor: const AlwaysStoppedAnimation(AppColors.neonCyan),
                                      ),
                                    ),
                                    const SizedBox(height: 7),
                                    Expanded(
                                      child: GridView.count(
                                        crossAxisCount: 2,
                                        crossAxisSpacing: 6,
                                        mainAxisSpacing: 6,
                                        childAspectRatio: 1.25,
                                        physics: const NeverScrollableScrollPhysics(),
                                        children: CandyBoosterType.values.map((b) {
                                          final count = _engine.boosters[b] ?? 0;
                                          final armed = _armedBooster == b;
                                          return _BoosterButton(
                                            type: b,
                                            count: count,
                                            armed: armed,
                                            onTap: () {
                                              if (_busy || _showWin || _showFail) return;
                                              if (count <= 0) {
                                                widget.sound.playInvalid();
                                                return;
                                              }
                                              widget.sound.playTap();
                                              widget.sound.hapticLight();
                                              setState(() {
                                                _selected = null;
                                                _armedBooster = armed ? null : b;
                                              });
                                            },
                                          );
                                        }).toList(),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: _ActionButton(
                                    icon: Icons.refresh_rounded,
                                    label: 'Neu',
                                    color: AppColors.neonCyan,
                                    onTap: _restart,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: _ActionButton(
                                    icon: Icons.map_rounded,
                                    label: 'Karte',
                                    color: Colors.white70,
                                    onTap: () {
                                      widget.sound.playTap();
                                      Navigator.of(context).pop();
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              if (_showWin) _buildWinOverlay(context),
              if (_showFail) _buildFailOverlay(context),
              if (widget.appState.timerExpired) PlayTimerOverlay(appState: widget.appState),
            ],
          ),
        );
      },
    );
  }

  Widget _goalIcon(CandyGoal g, CandyThemeId theme) {
    switch (g.type) {
      case GoalType.score:
        return const Icon(Icons.star_rounded, color: AppColors.neonGold, size: 30);
      case GoalType.clearIce:
        return const Icon(Icons.ac_unit_rounded, color: Color(0xFF9BEFFF), size: 28);
      case GoalType.dropTreasure:
        return const Icon(Icons.workspace_premium_rounded, color: AppColors.neonGold, size: 30);
      case GoalType.collectColor:
        return SizedBox(
          width: 30,
          height: 30,
          child: CustomPaint(
            painter: _MiniGemPainter(g.color ?? GemColor.red, theme),
          ),
        );
    }
  }

  Widget _buildWinOverlay(BuildContext context) {
    final nextNum = widget.level.number + 1;
    final hasNext = !widget.level.isEndless && nextNum <= CandyLevels.all.length;
    return Material(
      color: const Color(0xC80B1026),
      child: Center(
        child: Container(
          width: 440,
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: AppColors.cardDark,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: AppColors.neonGold, width: 3),
            boxShadow: [
              BoxShadow(color: AppColors.neonGold.withValues(alpha: 0.35), blurRadius: 30),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'GESCHAFFT!',
                style: TextStyle(
                  color: AppColors.neonGold,
                  fontSize: 34,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(3, (i) {
                  final lit = i < _earnedStars;
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Icon(
                      Icons.star_rounded,
                      size: 56,
                      color: lit ? AppColors.neonGold : Colors.white12,
                    ),
                  );
                }),
              ),
              const SizedBox(height: 10),
              Text(
                'Punkte: ${_engine.score}${_newlyGainedStars > 0 ? '  (+$_newlyGainedStars ★)' : ''}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white38, width: 2),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      onPressed: _restart,
                      child: const Text('Nochmal', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                    ),
                  ),
                  if (hasNext) ...[
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.neonGreen,
                          foregroundColor: AppColors.bgDeep,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        onPressed: () {
                          widget.sound.playTap();
                          Navigator.of(context).pushReplacement(
                            MaterialPageRoute(
                              builder: (_) => CandyGameScreen(
                                appState: widget.appState,
                                sound: widget.sound,
                                level: CandyLevels.all[nextNum - 1],
                              ),
                            ),
                          );
                        },
                        child: const Text('Nächstes!', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFailOverlay(BuildContext context) {
    return Material(
      color: const Color(0xC80B1026),
      child: Center(
        child: Container(
          width: 420,
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: AppColors.cardDark,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: AppColors.neonPink, width: 2.5),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Knapp daneben!',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Du hast ${_engine.score} Punkte geholt.\nVersuch es gleich nochmal!',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 16, height: 1.4),
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white38, width: 2),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Karte', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.neonPink,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      onPressed: _restart,
                      child: const Text('Nochmal!', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PanelCard extends StatelessWidget {
  final Color borderColor;
  final Widget child;
  final EdgeInsetsGeometry padding;
  const _PanelCard({
    required this.borderColor,
    required this.child,
    this.padding = const EdgeInsets.all(14),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.34),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor, width: 2),
      ),
      child: child,
    );
  }
}

class _BoosterButton extends StatelessWidget {
  final CandyBoosterType type;
  final int count;
  final bool armed;
  final VoidCallback onTap;

  const _BoosterButton({
    required this.type,
    required this.count,
    required this.armed,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = switch (type) {
      CandyBoosterType.bomb => const Color(0xFFFF6D3A),
      CandyBoosterType.rocket => AppColors.neonCyan,
      CandyBoosterType.colorZap => AppColors.neonPink,
      CandyBoosterType.hammer => AppColors.neonGold,
    };
    final icon = switch (type) {
      CandyBoosterType.bomb => Icons.local_fire_department_rounded,
      CandyBoosterType.rocket => Icons.rocket_launch_rounded,
      CandyBoosterType.colorZap => Icons.auto_awesome_rounded,
      CandyBoosterType.hammer => Icons.hardware_rounded,
    };
    final enabled = count > 0;
    return Material(
      color: armed
          ? color.withValues(alpha: 0.36)
          : (enabled ? color.withValues(alpha: 0.14) : Colors.white.withValues(alpha: 0.04)),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: armed ? AppColors.neonGold : (enabled ? color.withValues(alpha: 0.72) : Colors.white12),
              width: armed ? 2.5 : 1.5,
            ),
          ),
          child: Stack(
            children: [
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, color: enabled ? color : Colors.white24, size: 22),
                    const SizedBox(height: 1),
                    Text(
                      type.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: enabled ? Colors.white : Colors.white30,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                top: 3,
                right: 4,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(
                    color: enabled ? color : Colors.white12,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '$count',
                    style: TextStyle(
                      color: enabled ? AppColors.bgDeep : Colors.white38,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.36),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color.withValues(alpha: 0.6), width: 1.6),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 18),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniGemPainter extends CustomPainter {
  final GemColor color;
  final CandyThemeId theme;
  _MiniGemPainter(this.color, this.theme);

  @override
  void paint(Canvas canvas, Size size) {
    drawGemShape(
      canvas,
      center: Offset(size.width / 2, size.height / 2),
      radius: size.width * 0.45,
      gemColor: color,
      theme: theme,
    );
  }

  @override
  bool shouldRepaint(covariant _MiniGemPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.theme != theme;
}
