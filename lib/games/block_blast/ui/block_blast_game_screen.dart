import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../../../core/app_state.dart';
import '../../../core/app_theme.dart';
import '../../../core/sound_service.dart';
import '../../../core/widgets/play_timer_overlay.dart';
import '../logic/block_engine.dart';
import '../models/block_levels.dart';
import '../models/block_types.dart';
import '../rendering/block_blast_painter.dart';

class BlockBlastGameScreen extends StatefulWidget {
  final AppState appState;
  final SoundService sound;
  final BlockLevel level;

  const BlockBlastGameScreen({
    super.key,
    required this.appState,
    required this.sound,
    required this.level,
  });

  @override
  State<BlockBlastGameScreen> createState() => _BlockBlastGameScreenState();
}

class _BlockBlastGameScreenState extends State<BlockBlastGameScreen>
    with SingleTickerProviderStateMixin {
  late BlockEngine _engine;
  late final Ticker _ticker;
  final Random _rng = Random();
  final GlobalKey _boardKey = GlobalKey();
  final GlobalKey _stackKey = GlobalKey();

  Duration _lastElapsed = Duration.zero;
  double _time = 0;

  // FX
  final List<BlockLineFlash> _flashes = [];
  final List<BlockShockwave> _shockwaves = [];
  final List<BlockParticle> _particles = [];
  final List<BlockCallout> _callouts = [];
  double _shakeMag = 0;

  // Dragging state
  int? _draggingIndex;
  Offset? _dragGlobalPos;
  int? _hoverR;
  int? _hoverC;
  ClearPreview _preview = const ClearPreview(rows: {}, cols: {});
  double _boardCellSize = 40;

  // Bomb helper state
  bool _bombArmed = false;
  (int, int)? _bombHover;

  bool _showWin = false;
  bool _showGameOver = false;
  int _earnedStars = 0;
  int _newlyGainedStars = 0;

  @override
  void initState() {
    super.initState();
    _engine = BlockEngine(widget.level);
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

    for (var i = _flashes.length - 1; i >= 0; i--) {
      _flashes[i].life -= dt;
      if (_flashes[i].life <= 0) _flashes.removeAt(i);
    }
    for (var i = _shockwaves.length - 1; i >= 0; i--) {
      _shockwaves[i].life -= dt;
      if (_shockwaves[i].life <= 0) _shockwaves.removeAt(i);
    }
    for (var i = _particles.length - 1; i >= 0; i--) {
      final p = _particles[i];
      p.life -= dt;
      if (p.life <= 0) {
        _particles.removeAt(i);
      } else {
        p.x += p.vx * dt;
        p.y += p.vy * dt;
        p.vy += 8.0 * dt;
        p.angle += p.spin * dt;
      }
    }
    for (var i = _callouts.length - 1; i >= 0; i--) {
      final fc = _callouts[i];
      fc.life -= dt;
      fc.y -= dt * 1.15;
      if (fc.life <= 0) _callouts.removeAt(i);
    }
    if (_shakeMag > 0.1) {
      _shakeMag *= pow(0.02, dt).toDouble();
    } else {
      _shakeMag = 0;
    }

    if (mounted) setState(() {});
  }

  RenderBox? get _boardBox {
    final ro = _boardKey.currentContext?.findRenderObject();
    return ro is RenderBox ? ro : null;
  }

  /// Offset the lifted piece slightly left & up from the finger so Josh's hand never hides it.
  Offset _liftedPieceCenter(Offset globalPointer) {
    return globalPointer + Offset(-_boardCellSize * 0.95, -_boardCellSize * 1.15);
  }

  void _updateDrag(Offset globalPos) {
    _dragGlobalPos = globalPos;
    final box = _boardBox;
    final idx = _draggingIndex;
    if (box == null || idx == null) return;
    final piece = _engine.tray[idx];
    if (piece == null) return;

    _boardCellSize = box.size.width / BlockEngine.gridSize;
    final localCenter = box.globalToLocal(_liftedPieceCenter(globalPos));
    final rawLeftC = (localCenter.dx / _boardCellSize) - piece.cols / 2;
    final rawTopR = (localCenter.dy / _boardCellSize) - piece.rows / 2;

    // Forgiving snap: check rounded cell first, then immediate neighbors if within 0.5 cell
    final baseR = rawTopR.round();
    final baseC = rawLeftC.round();

    int? bestR;
    int? bestC;
    var bestDist = 0.72;
    for (var dr = -1; dr <= 1; dr++) {
      for (var dc = -1; dc <= 1; dc++) {
        final rr = baseR + dr;
        final cc = baseC + dc;
        if (_engine.canPlace(piece, rr, cc)) {
          final d = sqrt(pow(rr - rawTopR, 2) + pow(cc - rawLeftC, 2));
          if (d < bestDist) {
            bestDist = d;
            bestR = rr;
            bestC = cc;
          }
        }
      }
    }

    _hoverR = bestR;
    _hoverC = bestC;
    _preview = (bestR != null && bestC != null)
        ? _engine.previewClear(piece, bestR, bestC)
        : const ClearPreview(rows: {}, cols: {});
  }

  void _onStartDrag(int trayIdx, Offset globalPos) {
    if (_showWin || _showGameOver || _bombArmed) return;
    if (_engine.tray[trayIdx] == null) return;
    widget.sound.playTap();
    widget.sound.hapticLight();
    setState(() {
      _draggingIndex = trayIdx;
      _updateDrag(globalPos);
    });
  }

  void _onEndDrag() {
    final idx = _draggingIndex;
    final r = _hoverR;
    final c = _hoverC;
    if (idx != null && r != null && c != null) {
      final piece = _engine.tray[idx];
      final res = _engine.placePiece(idx, r, c);
      if (res.valid) {
        _handlePlacementFX(res, r, c, piece);
      } else {
        widget.sound.playInvalid();
      }
    }
    setState(() {
      _draggingIndex = null;
      _dragGlobalPos = null;
      _hoverR = null;
      _hoverC = null;
      _preview = const ClearPreview(rows: {}, cols: {});
    });
  }

  void _onBoardTapForBomb(Offset localPos, double boardSize) {
    if (!_bombArmed || _showWin || _showGameOver) return;
    final cell = boardSize / BlockEngine.gridSize;
    final c = (localPos.dx / cell).floor().clamp(0, BlockEngine.gridSize - 1);
    final r = (localPos.dy / cell).floor().clamp(0, BlockEngine.gridSize - 1);
    final res = _engine.useBomb(r, c);
    if (!res.valid) return;

    _bombArmed = false;
    _bombHover = null;
    _shockwaves.add(BlockShockwave(r: r, c: c));
    _shakeMag = 10;
    widget.sound.playExplosion();
    widget.sound.hapticHeavy();

    final skin = widget.appState.selectedBlockSkin;
    for (var i = 0; i < 24; i++) {
      final a = _rng.nextDouble() * 2 * pi;
      final sp = 2.0 + _rng.nextDouble() * 4.5;
      _particles.add(BlockParticle(
        x: c + 0.5,
        y: r + 0.5,
        vx: cos(a) * sp,
        vy: sin(a) * sp - 2.2,
        maxLife: 0.55 + _rng.nextDouble() * 0.25,
        size: 8.0 + _rng.nextDouble() * 6.0,
        color: i.isEven ? const Color(0xFFFF9800) : blockBaseColor(i % 7, skin),
        isStar: i % 3 == 0,
        spin: (_rng.nextDouble() - 0.5) * 8,
      ));
    }
    _callouts.add(BlockCallout(
      x: c + 0.5,
      y: max(1.0, r.toDouble()),
      maxLife: 0.85,
      text: 'BOOM! +${res.pointsEarned}',
      color: AppColors.neonGold,
      fontSize: 26,
    ));
    _checkEndStates(res);
    setState(() {});
  }

  void _handlePlacementFX(PlacementResult res, int topR, int leftC, BlockPiece? piece) {
    final skin = widget.appState.selectedBlockSkin;
    final lineCount = res.clearedRows.length + res.clearedCols.length;
    final baseColor = blockBaseColor(piece?.colorIndex ?? 0, skin);

    if (lineCount > 0) {
      widget.sound.playPop(min(6, res.streak + lineCount - 1));
      widget.sound.hapticMedium();
      _shakeMag = min(10.0, 3.0 + lineCount * 2.2);

      for (final r in res.clearedRows) {
        _flashes.add(BlockLineFlash(horizontal: true, index: r));
        for (var c = 0; c < BlockEngine.gridSize; c++) {
          _spawnCubeBurst(c + 0.5, r + 0.5, baseColor, 3);
        }
      }
      for (final c in res.clearedCols) {
        _flashes.add(BlockLineFlash(horizontal: false, index: c));
        for (var r = 0; r < BlockEngine.gridSize; r++) {
          _spawnCubeBurst(c + 0.5, r + 0.5, baseColor, 3);
        }
      }

      String? word;
      Color wc = AppColors.neonGold;
      if (res.perfectClear) {
        word = 'ALLES LEER! +500';
        wc = AppColors.neonCyan;
      } else if (lineCount >= 3 || res.streak >= 4) {
        word = 'WAHNSINN! ×${res.streak}';
        wc = AppColors.neonPink;
      } else if (lineCount == 2 || res.streak == 3) {
        word = 'MEGA! ×${res.streak}';
        wc = AppColors.neonGreen;
      } else if (res.streak == 2) {
        word = 'KOMBO ×2!';
        wc = AppColors.neonGold;
      }
      _callouts.add(BlockCallout(
        x: BlockEngine.gridSize / 2,
        y: BlockEngine.gridSize / 2,
        maxLife: 0.95,
        text: '+${res.pointsEarned}',
        color: Colors.white,
        fontSize: 24,
      ));
      if (word != null) {
        _callouts.add(BlockCallout(
          x: BlockEngine.gridSize / 2,
          y: BlockEngine.gridSize / 2 - 0.85,
          maxLife: 1.15,
          text: word,
          color: wc,
          fontSize: 30,
        ));
      }
    } else {
      widget.sound.playSwap();
      widget.sound.hapticLight();
      if (piece != null) {
        _spawnCubeBurst(leftC + piece.cols / 2, topR + piece.rows / 2, baseColor, 5);
      }
    }

    if (res.rewardedBomb) {
      widget.sound.playPowerUp();
      _callouts.add(BlockCallout(
        x: BlockEngine.gridSize / 2,
        y: 1.8,
        maxLife: 1.3,
        text: '+1 Gratis-Bombe!',
        color: const Color(0xFFFF9800),
        fontSize: 26,
      ));
    }

    _checkEndStates(res);
  }

  void _spawnCubeBurst(double x, double y, Color col, int count) {
    for (var i = 0; i < count; i++) {
      final a = _rng.nextDouble() * 2 * pi;
      final sp = 1.4 + _rng.nextDouble() * 3.4;
      _particles.add(BlockParticle(
        x: x,
        y: y,
        vx: cos(a) * sp,
        vy: sin(a) * sp - 1.8,
        maxLife: 0.4 + _rng.nextDouble() * 0.25,
        size: 6.5 + _rng.nextDouble() * 5.0,
        color: i.isEven ? col : Colors.white,
        isStar: i % 3 == 0,
        spin: (_rng.nextDouble() - 0.5) * 9,
      ));
    }
  }

  void _checkEndStates(PlacementResult res) {
    if (widget.level.isClassic) {
      widget.appState.recordBlockClassicScore(_engine.score);
    }
    if (res.won && !_showWin) {
      _earnedStars = max(1, _engine.currentStars());
      _newlyGainedStars = widget.appState.recordBlockAdventureResult(
        widget.level.number,
        _earnedStars,
        _engine.score,
      );
      _showWin = true;
      widget.sound.playWin();
      widget.sound.hapticHeavy();
    } else if (res.gameOver && !_showGameOver) {
      _showGameOver = true;
      widget.sound.playFail();
    }
  }

  void _restart() {
    widget.sound.playTap();
    setState(() {
      _engine.reset();
      _flashes.clear();
      _shockwaves.clear();
      _particles.clear();
      _callouts.clear();
      _draggingIndex = null;
      _dragGlobalPos = null;
      _hoverR = null;
      _hoverC = null;
      _preview = const ClearPreview(rows: {}, cols: {});
      _bombArmed = false;
      _bombHover = null;
      _showWin = false;
      _showGameOver = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final skin = widget.appState.selectedBlockSkin;

    return ListenableBuilder(
      listenable: widget.appState,
      builder: (context, _) {
        final shakeX = _shakeMag > 0 ? (_rng.nextDouble() * 2 - 1) * _shakeMag : 0.0;
        final shakeY = _shakeMag > 0 ? (_rng.nextDouble() * 2 - 1) * _shakeMag : 0.0;
        final stackBox = _stackKey.currentContext?.findRenderObject() as RenderBox?;
        final dragLocalInStack = (_dragGlobalPos != null && stackBox != null)
            ? stackBox.globalToLocal(_liftedPieceCenter(_dragGlobalPos!))
            : null;
        final activeDragPiece = _draggingIndex != null ? _engine.tray[_draggingIndex!] : null;
        final stuckHint = !_engine.hasAnyTrayMove && !_showWin && !_showGameOver && !_bombArmed;

        return Scaffold(
          backgroundColor: const Color(0xFF1A0F35),
          body: Listener(
            onPointerMove: (e) {
              if (_draggingIndex != null) {
                setState(() => _updateDrag(e.position));
              }
            },
            onPointerUp: (_) {
              if (_draggingIndex != null) _onEndDrag();
            },
            onPointerCancel: (_) {
              if (_draggingIndex != null) {
                setState(() {
                  _draggingIndex = null;
                  _dragGlobalPos = null;
                  _hoverR = null;
                  _hoverC = null;
                  _preview = const ClearPreview(rows: {}, cols: {});
                });
              }
            },
            child: Stack(
              key: _stackKey,
              children: [
                Positioned.fill(
                  child: CustomPaint(painter: BlockBackdropPainter(skin, _time)),
                ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    child: LayoutBuilder(
                      builder: (context, layout) {
                        final totalW = layout.maxWidth;
                        final totalH = layout.maxHeight;
                        const gap = 12.0;
                        final leftW = (totalW * 0.19).clamp(178.0, 220.0);
                        final desiredRightW = (totalW * 0.27).clamp(210.0, 320.0);
                        final maxBoardW = max(200.0, totalW - leftW - desiredRightW - gap * 2);
                        final boardSize = min(totalH, maxBoardW);
                        final extraW = max(0.0, totalW - leftW - boardSize - gap * 2 - desiredRightW);
                        final rightW = (desiredRightW + extraW * 0.72).clamp(210.0, 360.0);
                        final boardCellSize = boardSize / BlockEngine.gridSize;
                        _boardCellSize = boardCellSize;

                        return Row(
                          children: [
                            // LEFT PANEL: Mode, Score, Goal, Combo, Controls
                            SizedBox(
                              width: leftW,
                              child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _BbCard(
                                border: skin.primary,
                                child: Column(
                                  children: [
                                    Text(
                                      widget.level.isClassic
                                          ? 'KLASSIK'
                                          : 'LEVEL ${widget.level.number}',
                                      style: TextStyle(
                                        color: skin.primary,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 1.2,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${_engine.score}',
                                      style: const TextStyle(
                                        color: AppColors.neonGold,
                                        fontSize: 32,
                                        fontWeight: FontWeight.w900,
                                        height: 1.05,
                                      ),
                                    ),
                                    if (widget.level.isClassic)
                                      Text(
                                        'Rekord: ${max(widget.appState.blockClassicHighScore, _engine.score)}',
                                        style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w700),
                                      )
                                    else ...[
                                      const SizedBox(height: 4),
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            widget.level.goalType == BlockGoalType.collectGems
                                                ? Icons.star_rounded
                                                : Icons.workspace_premium_rounded,
                                            color: AppColors.neonGold,
                                            size: 20,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            '${_engine.goalProgress} / ${widget.level.target}',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 16,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                    const SizedBox(height: 6),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: List.generate(3, (i) {
                                        return Icon(
                                          Icons.star_rounded,
                                          size: 22,
                                          color: _engine.currentStars() > i ? AppColors.neonGold : Colors.white24,
                                        );
                                      }),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 8),
                              if (_engine.streak >= 2)
                                Container(
                                  padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 10),
                                  margin: const EdgeInsets.only(bottom: 8),
                                  decoration: BoxDecoration(
                                    color: AppColors.neonPink.withValues(alpha: 0.25),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: AppColors.neonPink, width: 1.8),
                                  ),
                                  child: Text(
                                    '🔥 COMBO ×${_engine.streak}',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                              if (stuckHint)
                                Container(
                                  padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
                                  margin: const EdgeInsets.only(bottom: 8),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFF9800).withValues(alpha: 0.22),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: const Color(0xFFFF9800), width: 1.5),
                                  ),
                                  child: const Text(
                                    'Nutze Bombe\noder Tausch!',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(color: AppColors.neonGold, fontSize: 12, fontWeight: FontWeight.w900),
                                  ),
                                ),
                              const Spacer(),
                              // Next free bomb meter
                              _BbCard(
                                border: Colors.white24,
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                                child: Column(
                                  children: [
                                    Text(
                                      'Nächste Bombe: ${_engine.linesUntilNextBomb} Reihen',
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(color: Colors.white70, fontSize: 10.5, fontWeight: FontWeight.w700),
                                    ),
                                    const SizedBox(height: 4),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(6),
                                      child: LinearProgressIndicator(
                                        minHeight: 6,
                                        value: ((10 - _engine.linesUntilNextBomb) / 10).clamp(0.0, 1.0),
                                        backgroundColor: Colors.white12,
                                        valueColor: const AlwaysStoppedAnimation(Color(0xFFFF9800)),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Expanded(
                                    child: _BbBtn(
                                      icon: Icons.refresh_rounded,
                                      label: 'Neu',
                                      color: AppColors.neonCyan,
                                      onTap: _restart,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: _BbBtn(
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
                        const SizedBox(width: gap),
                        // CENTER: 8x8 Board
                        Expanded(
                          child: Center(
                            child: Transform.translate(
                              offset: Offset(shakeX, shakeY),
                              child: Stack(
                                alignment: Alignment.topCenter,
                                children: [
                                  GestureDetector(
                                    onTapUp: _bombArmed
                                        ? (d) => _onBoardTapForBomb(d.localPosition, boardSize)
                                        : null,
                                    onPanDown: _bombArmed
                                        ? (d) {
                                            final cell = boardSize / BlockEngine.gridSize;
                                            setState(() => _bombHover = (
                                                  (d.localPosition.dy / cell).floor().clamp(0, 7),
                                                  (d.localPosition.dx / cell).floor().clamp(0, 7),
                                                ));
                                          }
                                        : null,
                                    child: SizedBox(
                                      key: _boardKey,
                                      width: boardSize,
                                      height: boardSize,
                                      child: CustomPaint(
                                        painter: BlockBoardPainter(
                                          engine: _engine,
                                          skin: skin,
                                          time: _time,
                                          hoverPiece: activeDragPiece,
                                          hoverR: _hoverR,
                                          hoverC: _hoverC,
                                          preview: _preview,
                                          bombArmed: _bombArmed,
                                          bombHover: _bombHover,
                                          flashes: _flashes,
                                          shockwaves: _shockwaves,
                                          particles: _particles,
                                          callouts: _callouts,
                                        ),
                                      ),
                                    ),
                                  ),
                                  if (_bombArmed)
                                    Positioned(
                                      top: 8,
                                      child: IgnorePointer(
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                          decoration: BoxDecoration(
                                            color: const Color(0xEC0E132B),
                                            borderRadius: BorderRadius.circular(18),
                                            border: Border.all(color: const Color(0xFFFF9800), width: 2),
                                          ),
                                          child: const Text(
                                            'Tippe aufs Brett für 3×3 Bombe!',
                                            style: TextStyle(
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
                            ),
                          ),
                        ),
                        const SizedBox(width: gap),
                        // RIGHT PANEL: 3-Piece Tray + Bomb & Reroll helpers
                        SizedBox(
                          width: rightW,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                child: _BbCard(
                                  border: Colors.white24,
                                  padding: const EdgeInsets.all(8),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: List.generate(3, (i) {
                                      final piece = _engine.tray[i];
                                      final isDraggingThis = _draggingIndex == i;
                                      final canFit = piece != null && _engine.canPlaceAnywhere(piece);
                                      return Expanded(
                                        child: Listener(
                                          behavior: HitTestBehavior.opaque,
                                          onPointerDown: piece != null && !_bombArmed
                                              ? (e) => _onStartDrag(i, e.position)
                                              : null,
                                          child: Container(
                                            margin: const EdgeInsets.symmetric(vertical: 4),
                                            decoration: BoxDecoration(
                                              color: Colors.white.withValues(alpha: piece != null ? 0.06 : 0.02),
                                              borderRadius: BorderRadius.circular(14),
                                              border: Border.all(
                                                color: (piece != null && !canFit)
                                                    ? const Color(0xFFFF5E73).withValues(alpha: 0.65)
                                                    : Colors.white12,
                                                width: 1.4,
                                              ),
                                            ),
                                            child: (piece == null || isDraggingThis)
                                                ? const SizedBox.expand()
                                                : Padding(
                                                    padding: const EdgeInsets.all(6),
                                                    child: SizedBox.expand(
                                                      child: CustomPaint(
                                                        painter: BlockPiecePreviewPainter(
                                                          piece: piece,
                                                          skin: skin,
                                                          maxCellSize: boardCellSize * 0.92,
                                                          alpha: canFit ? 1.0 : 0.42,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                          ),
                                        ),
                                      );
                                    }),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Expanded(
                                    child: _HelperBtn(
                                      icon: Icons.local_fire_department_rounded,
                                      label: 'Bombe',
                                      count: _engine.bombsLeft,
                                      color: const Color(0xFFFF7A2E),
                                      active: _bombArmed,
                                      pulse: stuckHint && _engine.bombsLeft > 0,
                                      onTap: () {
                                        if (_engine.bombsLeft <= 0) {
                                          widget.sound.playInvalid();
                                          return;
                                        }
                                        widget.sound.playTap();
                                        setState(() {
                                          _bombArmed = !_bombArmed;
                                          _bombHover = null;
                                        });
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: _HelperBtn(
                                      icon: Icons.shuffle_rounded,
                                      label: 'Tausch',
                                      count: _engine.rerollsLeft,
                                      color: AppColors.neonCyan,
                                      active: false,
                                      pulse: stuckHint && _engine.rerollsLeft > 0,
                                      onTap: () {
                                        if (_engine.useReroll()) {
                                          widget.sound.playPowerUp();
                                          widget.sound.hapticMedium();
                                          setState(() => _bombArmed = false);
                                        } else {
                                          widget.sound.playInvalid();
                                        }
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                      },
                    ),
                  ),
                ),

                // Floating Dragged Piece Overlay (crosses tray -> board smoothly!)
                if (activeDragPiece != null && dragLocalInStack != null)
                  Positioned(
                    left: dragLocalInStack.dx - (activeDragPiece.cols * _boardCellSize) / 2,
                    top: dragLocalInStack.dy - (activeDragPiece.rows * _boardCellSize) / 2,
                    child: IgnorePointer(
                      child: SizedBox(
                        width: activeDragPiece.cols * _boardCellSize,
                        height: activeDragPiece.rows * _boardCellSize,
                        child: CustomPaint(
                          painter: BlockPiecePreviewPainter(
                            piece: activeDragPiece,
                            skin: skin,
                            fixedCellSize: _boardCellSize,
                          ),
                        ),
                      ),
                    ),
                  ),

                if (_showWin) _buildWinOverlay(context),
                if (_showGameOver) _buildGameOverOverlay(context),
                if (widget.appState.timerExpired) PlayTimerOverlay(appState: widget.appState),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildWinOverlay(BuildContext context) {
    final nextNum = widget.level.number + 1;
    final hasNext = !widget.level.isClassic && nextNum <= BlockLevels.all.length;
    return Material(
      color: const Color(0xC8140B29),
      child: Center(
        child: Container(
          width: 440,
          padding: const EdgeInsets.all(26),
          decoration: BoxDecoration(
            color: AppColors.cardDark,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: AppColors.neonGold, width: 3),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'GESCHAFFT!',
                style: TextStyle(color: AppColors.neonGold, fontSize: 32, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(3, (i) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    child: Icon(
                      Icons.star_rounded,
                      size: 52,
                      color: i < _earnedStars ? AppColors.neonGold : Colors.white12,
                    ),
                  );
                }),
              ),
              const SizedBox(height: 8),
              Text(
                'Punkte: ${_engine.score}${_newlyGainedStars > 0 ? '  (+$_newlyGainedStars ★)' : ''}',
                style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white38, width: 2),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      onPressed: _restart,
                      child: const Text('Nochmal', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                    ),
                  ),
                  if (hasNext) ...[
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.neonGreen,
                          foregroundColor: AppColors.bgDeep,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        onPressed: () {
                          widget.sound.playTap();
                          Navigator.of(context).pushReplacement(
                            MaterialPageRoute(
                              builder: (_) => BlockBlastGameScreen(
                                appState: widget.appState,
                                sound: widget.sound,
                                level: BlockLevels.all[nextNum - 1],
                              ),
                            ),
                          );
                        },
                        child: const Text('Nächstes!', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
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

  Widget _buildGameOverOverlay(BuildContext context) {
    return Material(
      color: const Color(0xC8140B29),
      child: Center(
        child: Container(
          width: 420,
          padding: const EdgeInsets.all(26),
          decoration: BoxDecoration(
            color: AppColors.cardDark,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: AppColors.neonOrange, width: 2.5),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Kein Platz mehr!',
                style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 10),
              Text(
                widget.level.isClassic
                    ? 'Punkte: ${_engine.score}\nRekord: ${widget.appState.blockClassicHighScore}'
                    : 'Stark gespielt! ${_engine.score} Punkte.\nGleich nochmal?',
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
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Karte', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.neonOrange,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      onPressed: _restart,
                      child: const Text('Nochmal!', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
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

class _BbCard extends StatelessWidget {
  final Color border;
  final Widget child;
  final EdgeInsetsGeometry padding;

  const _BbCard({
    required this.border,
    required this.child,
    this.padding = const EdgeInsets.all(12),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.34),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border, width: 2),
      ),
      child: child,
    );
  }
}

class _BbBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _BbBtn({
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
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color.withValues(alpha: 0.6), width: 1.5),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: color, size: 17),
                const SizedBox(width: 4),
                Text(label, style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w800)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HelperBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final int count;
  final Color color;
  final bool active;
  final bool pulse;
  final VoidCallback onTap;

  const _HelperBtn({
    required this.icon,
    required this.label,
    required this.count,
    required this.color,
    required this.active,
    required this.pulse,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = count > 0;
    return Material(
      color: active
          ? color.withValues(alpha: 0.38)
          : (enabled ? color.withValues(alpha: 0.16) : Colors.white.withValues(alpha: 0.04)),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: (active || pulse) ? AppColors.neonGold : (enabled ? color.withValues(alpha: 0.72) : Colors.white12),
              width: (active || pulse) ? 2.4 : 1.5,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, color: enabled ? color : Colors.white24, size: 19),
                  const SizedBox(width: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(
                      color: enabled ? color : Colors.white12,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '$count',
                      style: TextStyle(
                        color: enabled ? AppColors.bgDeep : Colors.white38,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 1),
              Text(
                label,
                style: TextStyle(
                  color: enabled ? Colors.white : Colors.white30,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
