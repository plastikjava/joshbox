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
  double _time = 0;

  bool _catMode = true; // true = tap places Cat, false = tap/swipe places X
  MeowHint? _activeHint;
  bool _showWin = false;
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
      _time += dt;
      if (mounted) setState(() {});
    })..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  MeowPos? _hitCell(Offset localPos, double boardSize) {
    final cell = boardSize / _engine.size;
    final c = (localPos.dx / cell).floor();
    final r = (localPos.dy / cell).floor();
    if (!_engine.inBounds(r, c)) return null;
    return MeowPos(r, c);
  }

  void _onCellTap(MeowPos pos) {
    if (_showWin) return;
    _activeHint = null;
    if (_catMode) {
      final hadCat = _engine.grid[pos.r][pos.c] == CellMark.cat;
      final conflict = _engine.toggleCat(pos.r, pos.c);
      if (conflict) {
        widget.sound.playMeowOops();
        widget.sound.hapticHeavy();
      } else if (!hadCat) {
        widget.sound.playMeowHappy();
        widget.sound.hapticLight();
      } else {
        widget.sound.playTap();
      }
    } else {
      _engine.toggleCross(pos.r, pos.c);
      widget.sound.playTap();
      widget.sound.hapticLight();
    }
    _checkWin();
    setState(() {});
  }

  void _onCellDrag(MeowPos pos) {
    if (_showWin || _catMode || _lastSwipedCell == pos) return;
    _lastSwipedCell = pos;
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
      widget.sound.playWin();
      widget.sound.hapticHeavy();
    }
  }

  void _showRulesDialog() {
    widget.sound.playTap();
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: AppColors.cardDark,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: Color(0xFF1ED796), width: 2),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'So geht Meowdoku',
                  style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 14),
                const _RuleRow(Icons.swap_horiz_rounded, Color(0xFF2CF5FF), 'In jeder Zeile genau 1 Katze'),
                const _RuleRow(Icons.swap_vert_rounded, Color(0xFFFFD147), 'In jeder Spalte genau 1 Katze'),
                const _RuleRow(Icons.palette_rounded, Color(0xFFFF6B9D), 'In jeder Farbe genau 1 Katze'),
                const _RuleRow(Icons.block_rounded, Color(0xFFFF5E73), 'Katzen dürfen sich nicht berühren\n(auch nicht diagonal!)'),
                const SizedBox(height: 16),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1ED796),
                    foregroundColor: AppColors.bgDeep,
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
      _activeHint = null;
      _showWin = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final skin = widget.appState.selectedMeowSkin;

    return ListenableBuilder(
      listenable: widget.appState,
      builder: (context, _) {
        final conflicts = _engine.getConflicts();
        return Scaffold(
          backgroundColor: const Color(0xFF092324),
          body: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF092324), Color(0xFF0D3A37), Color(0xFF14354F)],
              ),
            ),
            child: Stack(
              children: [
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
                              _MeowCard(
                                border: const Color(0xFF1ED796),
                                child: Column(
                                  children: [
                                    Text(
                                      widget.level.isRandom
                                          ? 'ZUFALL ${widget.level.size}×${widget.level.size}'
                                          : 'LEVEL ${widget.level.number} · ${widget.level.size}×${widget.level.size}',
                                      style: const TextStyle(
                                        color: Color(0xFF42F58D),
                                        fontSize: 13,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        SizedBox(
                                          width: 34,
                                          height: 34,
                                          child: CustomPaint(painter: _MiniCatPainter(skin)),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          '${_engine.catsPlaced} / ${_engine.size}',
                                          style: TextStyle(
                                            color: conflicts.isNotEmpty ? const Color(0xFFFF5E73) : Colors.white,
                                            fontSize: 28,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 10),
                              // Tool Selector: Cat vs X
                              Expanded(
                                child: _MeowCard(
                                  border: Colors.white24,
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      _ToolBtn(
                                        active: _catMode,
                                        color: AppColors.neonGold,
                                        label: 'Katze setzen',
                                        leading: SizedBox(
                                          width: 28,
                                          height: 28,
                                          child: CustomPaint(painter: _MiniCatPainter(skin)),
                                        ),
                                        onTap: () {
                                          widget.sound.playTap();
                                          setState(() => _catMode = true);
                                        },
                                      ),
                                      const SizedBox(height: 8),
                                      _ToolBtn(
                                        active: !_catMode,
                                        color: AppColors.neonCyan,
                                        label: 'Kreuz (✕)',
                                        leading: const Icon(Icons.close_rounded, color: Colors.white, size: 26),
                                        onTap: () {
                                          widget.sound.playTap();
                                          setState(() => _catMode = false);
                                        },
                                      ),
                                      const SizedBox(height: 6),
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          const Text(
                                            'Auto-✕',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 13,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                          Transform.scale(
                                            scale: 0.85,
                                            child: Switch(
                                              value: _engine.autoX,
                                              activeThumbColor: const Color(0xFF42F58D),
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
                                final size = min(constraints.maxWidth, constraints.maxHeight);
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
                                        child: CustomPaint(
                                          painter: MeowdokuPainter(
                                            engine: _engine,
                                            skin: skin,
                                            time: _time,
                                            activeHint: _activeHint,
                                          ),
                                        ),
                                      ),
                                    ),
                                    if (_activeHint != null || conflicts.isNotEmpty)
                                      Positioned(
                                        bottom: 8,
                                        child: IgnorePointer(
                                          child: Container(
                                            constraints: BoxConstraints(maxWidth: size - 16),
                                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                            decoration: BoxDecoration(
                                              color: const Color(0xEC0B1026),
                                              borderRadius: BorderRadius.circular(18),
                                              border: Border.all(
                                                color: (conflicts.isNotEmpty || (_activeHint?.isCorrection ?? false))
                                                    ? const Color(0xFFFF5E73)
                                                    : AppColors.neonGold,
                                                width: 2,
                                              ),
                                            ),
                                            child: Text(
                                              _activeHint?.message ?? _conflictLabel(conflicts.first.reason),
                                              textAlign: TextAlign.center,
                                              style: TextStyle(
                                                color: (conflicts.isNotEmpty || (_activeHint?.isCorrection ?? false))
                                                    ? const Color(0xFFFF92A1)
                                                    : AppColors.neonGold,
                                                fontSize: 12,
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
                              _MeowActionBtn(
                                icon: Icons.lightbulb_rounded,
                                label: 'Tipp',
                                color: AppColors.neonGold,
                                onTap: () {
                                  if (_showWin) return;
                                  final h = _engine.getHint();
                                  widget.sound.playPowerUp();
                                  setState(() => _activeHint = h);
                                },
                              ),
                              const SizedBox(height: 8),
                              _MeowActionBtn(
                                icon: Icons.undo_rounded,
                                label: 'Zurück',
                                color: AppColors.neonCyan,
                                enabled: _engine.canUndo,
                                onTap: () {
                                  if (_engine.undo()) {
                                    widget.sound.playTap();
                                    setState(() => _activeHint = null);
                                  }
                                },
                              ),
                              const SizedBox(height: 8),
                              _MeowActionBtn(
                                icon: Icons.help_outline_rounded,
                                label: 'Regeln',
                                color: AppColors.neonPurple,
                                onTap: _showRulesDialog,
                              ),
                              const Spacer(),
                              _MeowActionBtn(
                                icon: Icons.refresh_rounded,
                                label: 'Neu starten',
                                color: const Color(0xFF42F58D),
                                onTap: _restart,
                              ),
                              const SizedBox(height: 8),
                              _MeowActionBtn(
                                icon: Icons.map_rounded,
                                label: 'Level-Karte',
                                color: Colors.white70,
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
                if (widget.appState.timerExpired) PlayTimerOverlay(appState: widget.appState),
              ],
            ),
          ),
        );
      },
    );
  }

  String _conflictLabel(ConflictReason r) {
    switch (r) {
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

  Widget _buildWinOverlay(BuildContext context, MeowSkinId skin) {
    final nextNum = widget.level.number + 1;
    final hasNext = !widget.level.isRandom && nextNum <= MeowdokuLevels.all.length;
    return Material(
      color: const Color(0xC8092324),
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
              SizedBox(
                width: 68,
                height: 68,
                child: CustomPaint(painter: _MiniCatPainter(skin, happy: true)),
              ),
              const SizedBox(height: 6),
              const Text(
                'MIAU! GELÖST!',
                style: TextStyle(color: AppColors.neonGold, fontSize: 32, fontWeight: FontWeight.w900),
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
                      color: i < _earnedStars ? AppColors.neonGold : Colors.white12,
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
                          backgroundColor: const Color(0xFF1ED796),
                          foregroundColor: AppColors.bgDeep,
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
    );
  }
}

class _MeowCard extends StatelessWidget {
  final Color border;
  final Widget child;
  const _MeowCard({required this.border, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.34),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border, width: 2),
      ),
      child: child,
    );
  }
}

class _ToolBtn extends StatelessWidget {
  final bool active;
  final Color color;
  final String label;
  final Widget leading;
  final VoidCallback onTap;

  const _ToolBtn({
    required this.active,
    required this.color,
    required this.label,
    required this.leading,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: active ? color.withValues(alpha: 0.28) : Colors.white.withValues(alpha: 0.06),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: active ? color : Colors.white24, width: active ? 2.5 : 1.4),
          ),
          child: Row(
            children: [
              leading,
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    color: active ? Colors.white : Colors.white70,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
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

class _MeowActionBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final bool enabled;
  final VoidCallback onTap;

  const _MeowActionBtn({
    required this.icon,
    required this.label,
    required this.color,
    this.enabled = true,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = enabled ? color : Colors.white24;
    return Material(
      color: Colors.black.withValues(alpha: 0.34),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: c.withValues(alpha: 0.65), width: 1.8),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: c, size: 20),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(color: c, fontSize: 14, fontWeight: FontWeight.w800),
              ),
            ],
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

class _MiniCatPainter extends CustomPainter {
  final MeowSkinId skin;
  final bool happy;
  _MiniCatPainter(this.skin, {this.happy = false});

  @override
  void paint(Canvas canvas, Size size) {
    drawMeowCat(
      canvas,
      center: Offset(size.width / 2, size.height / 2),
      radius: size.width * 0.45,
      skin: skin,
      happy: happy,
    );
  }

  @override
  bool shouldRepaint(covariant _MiniCatPainter oldDelegate) =>
      oldDelegate.skin != skin || oldDelegate.happy != happy;
}
