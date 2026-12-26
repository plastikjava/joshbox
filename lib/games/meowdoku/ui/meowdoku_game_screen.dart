import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../../../core/app_state.dart';
import '../../../core/app_theme.dart';
import '../../../core/sound_service.dart';
import '../../../core/widgets/play_timer_overlay.dart';
import '../logic/meowdoku_engine.dart';
import '../logic/meowdoku_generator.dart';
import '../models/meowdoku_types.dart';
import '../rendering/meowdoku_painter.dart';
import 'meow_widgets.dart';

class MeowdokuGameScreen extends StatefulWidget {
  final AppState appState;
  final SoundService sound;
  final MeowLevel level;

  const MeowdokuGameScreen({
    super.key,
    required this.appState,
    required this.sound,
    required this.level,
  });

  @override
  State<MeowdokuGameScreen> createState() => _MeowdokuGameScreenState();
}

class _MeowdokuGameScreenState extends State<MeowdokuGameScreen>
    with SingleTickerProviderStateMixin {
  late MeowdokuEngine _engine;
  late final Ticker _ticker;
  Duration _lastElapsed = Duration.zero;

  /// Drives all animations; widgets themselves only rebuild after player input.
  final ValueNotifier<double> _clock = ValueNotifier(0);
  final Map<MeowPos, double> _placedAt = {};
  double _wonAt = 0;
  double _wrongAt = 0;

  /// How long a wrong cat stays before it becomes a cross.
  static const double _wrongCatSeconds = 1.8;

  /// Two taps on the same cell within this many seconds count as a double tap.
  static const double _doubleTapSeconds = 0.4;

  bool _catMode = false; // true = tap places Cat, false = tap/swipe places X, double tap a Cat
  MeowPos? _lastTapCell;
  double _lastTapAt = 0;
  bool _lastTapChangedCross = false;
  MeowHint? _activeHint;
  bool _showWin = false;
  bool _showFail = false;
  int _earnedStars = 0;
  int _newlyGainedStars = 0;
  MeowPos? _lastSwipedCell;

  @override
  void initState() {
    super.initState();
    _engine = MeowdokuEngine(widget.level, autoX: widget.appState.meowAutoX);
    _ticker = createTicker((elapsed) {
      final dt = (_lastElapsed == Duration.zero)
          ? 0.016
          : ((elapsed - _lastElapsed).inMicroseconds / 1e6).clamp(0.0, 0.05);
      _lastElapsed = elapsed;
      _clock.value += dt;
      if (_engine.wrongCat != null && _clock.value - _wrongAt >= _wrongCatSeconds) {
        setState(_resolveWrongCat);
      }
    })..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _clock.dispose();
    super.dispose();
  }

  MeowPos? _hitCell(Offset localPos, double boardSize) {
    final cell = boardSize / _engine.size;
    final c = (localPos.dx / cell).floor();
    final r = (localPos.dy / cell).floor();
    if (!_engine.inBounds(r, c)) return null;
    return MeowPos(r, c);
  }

  void _resolveWrongCat() {
    _engine.clearWrongCat();
    if (_engine.lost && !_showFail) {
      _showFail = true;
      widget.sound.playFail();
    }
  }

  void _onCellTap(MeowPos pos) {
    if (_showWin || _engine.lost || _engine.wrongCat == pos) return;
    _activeHint = null;

    // Handled by hand, because onDoubleTap would delay every single tap.
    final isDoubleTap = _lastTapCell == pos && _clock.value - _lastTapAt <= _doubleTapSeconds;
    _lastTapCell = isDoubleTap ? null : pos;
    _lastTapAt = _clock.value;
    if (isDoubleTap) {
      // With the cat tool the first tap already did the job.
      if (_catMode) return;
      // Take back the cross of the first tap, so that "Zurück" sees one single move.
      if (_lastTapChangedCross) _engine.undo();
    }

    _resolveWrongCat();

    if (_catMode || isDoubleTap) {
      switch (_engine.tryCat(pos.r, pos.c)) {
        case MeowCatResult.placed:
          _placedAt[pos] = _clock.value;
          widget.sound.playMeowHappy();
          widget.sound.hapticLight();
        case MeowCatResult.wrong:
          _placedAt[pos] = _wrongAt = _clock.value;
          widget.sound.playInvalid();
          widget.sound.playMeowOops();
          widget.sound.hapticHeavy();
        case MeowCatResult.removed:
          widget.sound.playTap();
        case MeowCatResult.ignored:
          break;
      }
    } else {
      _lastTapChangedCross = _engine.grid[pos.r][pos.c] != CellMark.cat;
      _engine.toggleCross(pos.r, pos.c);
      widget.sound.playTap();
      widget.sound.hapticLight();
    }
    _checkWin();
    setState(() {});
  }

  void _onCellDrag(MeowPos pos) {
    if (_showWin || _engine.lost || _catMode || _lastSwipedCell == pos) return;
    _resolveWrongCat();
    _lastSwipedCell = pos;
    _lastTapCell = null;
    _activeHint = null;
    _engine.paintCross(pos.r, pos.c);
    widget.sound.playTap();
    setState(() {});
  }

  void _checkWin() {
    if (_engine.won && !_showWin) {
      _earnedStars = _engine.currentStars();
      if (!widget.level.isRandom) {
        _newlyGainedStars = widget.appState.recordMeowResult(
          widget.level.number,
          _earnedStars,
          _engine.size * 300 + _earnedStars * 200,
        );
      }
      _showWin = true;
      _wonAt = _clock.value;
      widget.sound.playWin();
      widget.sound.hapticHeavy();
    }
  }

  void _showRulesDialog() {
    widget.sound.playTap();
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: MeowColors.plum,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: MeowColors.honey, width: 3),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'So geht Meowdoku',
                  style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 14),
                const _RuleRow(Icons.swap_horiz_rounded, MeowColors.sky, 'In jeder Zeile genau 1 Katze'),
                const _RuleRow(Icons.swap_vert_rounded, MeowColors.honey, 'In jeder Spalte genau 1 Katze'),
                const _RuleRow(Icons.palette_rounded, MeowColors.lilac, 'In jeder Farbe genau 1 Katze'),
                const _RuleRow(Icons.block_rounded, MeowColors.rose, 'Katzen dürfen sich nicht berühren\n(auch nicht diagonal!)'),
                const _RuleRow(Icons.close_rounded, MeowColors.mint, 'Tippen = Kreuz\nDoppelt tippen = Katze'),
                const _RuleRow(Icons.favorite_rounded, MeowColors.rose, 'Falsches Feld = 1 Herz weg\nDu hast 3 Herzen'),
                const SizedBox(height: 16),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: MeowColors.mint,
                    foregroundColor: MeowColors.ink,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 10),
                  ),
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Verstanden!', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _restart() {
    widget.sound.playTap();
    setState(() {
      _engine.reset();
      _placedAt.clear();
      _lastTapCell = null;
      _activeHint = null;
      _showWin = false;
      _showFail = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final skin = widget.appState.selectedMeowSkin;

    return ListenableBuilder(
      listenable: widget.appState,
      builder: (context, _) {
        final conflicts = _engine.getConflicts();
        final wrong = _engine.wrongCat;
        return Scaffold(
          backgroundColor: MeowColors.night,
          body: Stack(
            children: [
              const Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: MeowBackdropPainter()))),
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                height: 32,
                child: RepaintBoundary(child: CustomPaint(painter: MeowLightsPainter(_clock))),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: Row(
                      children: [
                        // Left Panel: Level, Cat counter, Tool toggle, Auto-X
                        SizedBox(
                          width: 186,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              MeowPanel(
                                child: Column(
                                  children: [
                                    Text(
                                      widget.level.isRandom
                                          ? 'Zufall · ${widget.level.size}×${widget.level.size}'
                                          : 'Level ${widget.level.number} · ${widget.level.size}×${widget.level.size}',
                                      style: const TextStyle(
                                        color: MeowColors.honey,
                                        fontSize: 15,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Semantics(
                                      label: '${_engine.hearts} von ${MeowdokuEngine.maxHearts} Herzen',
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          for (var i = 0; i < MeowdokuEngine.maxHearts; i++)
                                            MeowHeart(full: i < _engine.hearts),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    // One paw per cat that still has to be found
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        for (var i = 0; i < _engine.size; i++)
                                          SizedBox(
                                            width: 22,
                                            height: 24,
                                            child: CustomPaint(
                                              painter: MeowPawPainter(
                                                i >= _engine.catsPlaced
                                                    ? Colors.white.withValues(alpha: 0.18)
                                                    : (wrong != null ? MeowColors.rose : MeowColors.honey),
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${_engine.catsPlaced} von ${_engine.size} Katzen',
                                      style: const TextStyle(
                                        color: MeowColors.cream,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 10),
                              // Tool Selector: Cat vs X
                              Expanded(
                                child: MeowPanel(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      Expanded(
                                        child: MeowToolTile(
                                          active: _catMode,
                                          color: MeowColors.honey,
                                          label: 'Katze',
                                          painter: MeowCatIconPainter(skin),
                                          onTap: () {
                                            widget.sound.playTap();
                                            setState(() => _catMode = true);
                                          },
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      Expanded(
                                        child: MeowToolTile(
                                          active: !_catMode,
                                          color: MeowColors.sky,
                                          label: 'Kreuz',
                                          painter: const MeowCrossIconPainter(),
                                          onTap: () {
                                            widget.sound.playTap();
                                            setState(() => _catMode = false);
                                          },
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          const Flexible(
                                            child: FittedBox(
                                              fit: BoxFit.scaleDown,
                                              child: Text(
                                                'Pfoten-Hilfe',
                                                style: TextStyle(
                                                  color: MeowColors.cream,
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                            ),
                                          ),
                                          Transform.scale(
                                            scale: 0.8,
                                            alignment: Alignment.centerRight,
                                            child: Switch(
                                              value: _engine.autoX,
                                              activeThumbColor: Colors.white,
                                              activeTrackColor: const Color(0xFF49B883),
                                              onChanged: (v) {
                                                widget.sound.playTap();
                                                widget.appState.setMeowAutoX(v);
                                                setState(() => _engine.autoX = v);
                                              },
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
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
                                final size = min(constraints.maxWidth, constraints.maxHeight) - MeowBoardPainter.frame * 2;
                                return Stack(
                                  alignment: Alignment.bottomCenter,
                                  children: [
                                    GestureDetector(
                                      onTapUp: (d) {
                                        final pos = _hitCell(d.localPosition, size);
                                        if (pos != null) _onCellTap(pos);
                                      },
                                      onPanStart: (d) {
                                        _lastSwipedCell = null;
                                        final pos = _hitCell(d.localPosition, size);
                                        if (pos != null && !_catMode) _onCellDrag(pos);
                                      },
                                      onPanUpdate: (d) {
                                        final pos = _hitCell(d.localPosition, size);
                                        if (pos != null) _onCellDrag(pos);
                                      },
                                      onPanEnd: (_) => _lastSwipedCell = null,
                                      child: SizedBox(
                                        width: size,
                                        height: size,
                                        child: Stack(
                                          fit: StackFit.expand,
                                          children: [
                                            RepaintBoundary(child: CustomPaint(painter: MeowBoardPainter(widget.level))),
                                            RepaintBoundary(
                                              child: CustomPaint(
                                                painter: MeowdokuPainter(
                                                  engine: _engine,
                                                  skin: skin,
                                                  clock: _clock,
                                                  activeHint: _activeHint,
                                                  placedAt: _placedAt,
                                                  wonAt: _wonAt,
                                                  wrongAt: _wrongAt,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    if (_activeHint != null || wrong != null)
                                      Positioned(
                                        top: _messageOnTop ? 8 : null,
                                        bottom: _messageOnTop ? null : 8,
                                        child: IgnorePointer(
                                          child: Container(
                                            constraints: BoxConstraints(maxWidth: size - 16),
                                            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
                                            decoration: BoxDecoration(
                                              color: MeowColors.cream,
                                              borderRadius: BorderRadius.circular(22),
                                              border: Border.all(
                                                color: (wrong != null || (_activeHint?.isCorrection ?? false))
                                                    ? MeowColors.alert
                                                    : const Color(0xFFE0A21F),
                                                width: 3,
                                              ),
                                              boxShadow: const [
                                                BoxShadow(color: Color(0x66120820), blurRadius: 10, offset: Offset(0, 4)),
                                              ],
                                            ),
                                            child: Text(
                                              _activeHint?.message ?? _wrongLabel(conflicts),
                                              textAlign: TextAlign.center,
                                              style: TextStyle(
                                                color: (wrong != null || (_activeHint?.isCorrection ?? false))
                                                    ? const Color(0xFFB71F43)
                                                    : MeowColors.ink,
                                                fontSize: 15,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                );
                              },
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        // Right Panel: Hint, Undo, Rules, Restart, Map
                        SizedBox(
                          width: 176,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              MeowButton(
                                icon: Icons.lightbulb_rounded,
                                label: 'Tipp',
                                color: MeowColors.honey,
                                onTap: () {
                                  if (_showWin || _engine.lost) return;
                                  _resolveWrongCat();
                                  final h = _engine.getHint();
                                  widget.sound.playPowerUp();
                                  setState(() => _activeHint = h);
                                },
                              ),
                              const SizedBox(height: 8),
                              MeowButton(
                                icon: Icons.undo_rounded,
                                label: 'Zurück',
                                color: MeowColors.sky,
                                enabled: _engine.canUndo,
                                onTap: () {
                                  if (_engine.lost) return;
                                  _lastTapCell = null;
                                  _resolveWrongCat();
                                  if (_engine.undo()) {
                                    widget.sound.playTap();
                                    setState(() => _activeHint = null);
                                  }
                                },
                              ),
                              const SizedBox(height: 8),
                              MeowButton(
                                icon: Icons.help_outline_rounded,
                                label: 'Regeln',
                                color: MeowColors.lilac,
                                onTap: _showRulesDialog,
                              ),
                              Expanded(
                                child: LayoutBuilder(
                                  builder: (context, box) {
                                    if (box.maxHeight < 170) return const SizedBox.shrink();
                                    return Center(
                                      child: RepaintBoundary(
                                        child: SizedBox(
                                          width: box.maxWidth,
                                          height: min(box.maxHeight - 28, 250),
                                          child: CustomPaint(
                                            painter: MeowWindowPainter(
                                              skin: skin,
                                              clock: _clock,
                                              worried: wrong != null || _engine.lost,
                                              happy: _engine.won,
                                            ),
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                              MeowButton(
                                icon: Icons.refresh_rounded,
                                label: 'Neu starten',
                                color: MeowColors.mint,
                                onTap: _restart,
                              ),
                              const SizedBox(height: 8),
                              MeowButton(
                                icon: Icons.map_rounded,
                                label: 'Level-Karte',
                                color: MeowColors.cream,
                                onTap: () {
                                  widget.sound.playTap();
                                  Navigator.of(context).pop();
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (_showWin) _buildWinOverlay(context, skin),
                if (_showFail) _buildFailOverlay(skin),
                if (widget.appState.timerExpired) PlayTimerOverlay(appState: widget.appState),
              ],
            ),
        );
      },
    );
  }

  /// Keeps the speech bubble away from the cells it talks about.
  bool get _messageOnTop => (_activeHint?.target ?? _engine.wrongCat)?.r == _engine.size - 1;

  String _wrongLabel(List<MeowConflict> conflicts) {
    if (conflicts.isEmpty) return 'Hier wohnt keine Katze!';
    switch (conflicts.first.reason) {
      case ConflictReason.sameRow:
        return '2 Katzen in derselben Zeile!';
      case ConflictReason.sameCol:
        return '2 Katzen in derselben Spalte!';
      case ConflictReason.sameRegion:
        return '2 Katzen in derselben Farbe!';
      case ConflictReason.touching:
        return 'Katzen dürfen sich nicht berühren!';
    }
  }

  Widget _buildFailOverlay(MeowSkinId skin) {
    return ColoredBox(
      color: const Color(0x99120820),
      child: SafeArea(
        minimum: const EdgeInsets.all(8),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Container(
              width: 440,
              padding: const EdgeInsets.fromLTRB(26, 18, 26, 24),
              decoration: BoxDecoration(
                color: MeowColors.plum,
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: MeowColors.rose, width: 4),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 96,
                    height: 96,
                    child: CustomPaint(painter: MeowCatIconPainter(skin, sad: true, body: true)),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Alle Herzen weg!',
                    style: TextStyle(color: MeowColors.rose, fontSize: 32, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Macht nichts – gleich klappt es!',
                    style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: MeowButton(
                          icon: Icons.map_rounded,
                          label: 'Level-Karte',
                          color: MeowColors.cream,
                          onTap: () {
                            widget.sound.playTap();
                            Navigator.of(context).pop();
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: MeowButton(
                          icon: Icons.refresh_rounded,
                          label: 'Nochmal!',
                          color: MeowColors.mint,
                          onTap: _restart,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWinOverlay(BuildContext context, MeowSkinId skin) {
    final nextNum = widget.level.number + 1;
    final hasNext = !widget.level.isRandom && nextNum <= MeowdokuLevels.all.length;
    // Let the cats celebrate for a moment before the card covers the board.
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 1900),
      builder: (context, t, child) {
        final v = const Interval(0.72, 1).transform(t);
        return IgnorePointer(
          ignoring: v < 0.5,
          child: Opacity(
            opacity: v,
            child: Transform.scale(scale: 0.85 + 0.15 * Curves.easeOutBack.transform(v), child: child),
          ),
        );
      },
      child: SafeArea(
        minimum: const EdgeInsets.all(8),
        // Shrinks the card on small phones
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Container(
              width: 440,
              padding: const EdgeInsets.fromLTRB(26, 18, 26, 24),
              decoration: BoxDecoration(
                color: MeowColors.plum,
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: MeowColors.honey, width: 4),
                boxShadow: const [BoxShadow(color: Color(0xB3120820), blurRadius: 40, spreadRadius: 12)],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 96,
                    height: 96,
                    child: CustomPaint(painter: MeowCatIconPainter(skin, happy: true, body: true)),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Miau! Gelöst!',
                    style: TextStyle(color: MeowColors.honey, fontSize: 32, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(3, (i) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        child: Icon(
                          Icons.star_rounded,
                          size: 50,
                          color: i < _earnedStars ? MeowColors.honey : Colors.white12,
                        ),
                      );
                    }),
                  ),
                  if (_newlyGainedStars > 0) ...[
                    const SizedBox(height: 6),
                    Text(
                      '+$_newlyGainedStars ★ gesammelt!',
                      style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800),
                    ),
                  ],
                  const SizedBox(height: 20),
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
                          onPressed: widget.level.isRandom
                              ? () {
                                  widget.sound.playMeowHappy();
                                  Navigator.of(context).pushReplacement(
                                    MaterialPageRoute(
                                      builder: (_) => MeowdokuGameScreen(
                                        appState: widget.appState,
                                        sound: widget.sound,
                                        level: MeowdokuLevels.randomLevel(widget.level.size),
                                      ),
                                    ),
                                  );
                                }
                              : _restart,
                          child: Text(
                            widget.level.isRandom ? 'Neues Rätsel' : 'Nochmal',
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                      if (hasNext) ...[
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: MeowColors.mint,
                              foregroundColor: MeowColors.ink,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            ),
                            onPressed: () {
                              widget.sound.playMeowHappy();
                              Navigator.of(context).pushReplacement(
                                MaterialPageRoute(
                                  builder: (_) => MeowdokuGameScreen(
                                    appState: widget.appState,
                                    sound: widget.sound,
                                    level: MeowdokuLevels.all[nextNum - 1],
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
        ),
      ),
    );
  }
}

class _RuleRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String text;
  const _RuleRow(this.icon, this.color, this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
