import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../../../core/app_state.dart';
import '../../../core/app_theme.dart';
import '../../../core/sound_service.dart';
import '../../../core/widgets/play_timer_overlay.dart';
import '../logic/breaker_engine.dart';
import '../models/breaker_levels.dart';
import '../models/breaker_types.dart';
import '../rendering/breaker_painter.dart';

class BreakerGameScreen extends StatefulWidget {
  final AppState appState;
  final SoundService sound;
  final BreakerLevel level;

  const BreakerGameScreen({
    super.key,
    required this.appState,
    required this.sound,
    required this.level,
  });

  @override
  State<BreakerGameScreen> createState() => _BreakerGameScreenState();
}

class _BreakerGameScreenState extends State<BreakerGameScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late BreakerEngine _engine;
  late final Ticker _ticker;
  final Random _rng = Random();

  Duration _lastElapsed = Duration.zero;

  /// Drives the arena painter; the widget tree itself only rebuilds when the HUD changes.
  final ValueNotifier<double> _clock = ValueNotifier(0);
  Object? _lastHud;

  bool _paused = false;
  bool _showWin = false;
  bool _showFail = false;
  int _earnedStars = 0;
  int _newlyGainedStars = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _engine = BreakerEngine(widget.level, widget.appState.breakerDifficulty);
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    _clock.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      if (!_showWin && !_showFail && mounted) {
        setState(() => _paused = true);
      }
    }
  }

  void _onTick(Duration elapsed) {
    final dt = (_lastElapsed == Duration.zero)
        ? 0.016
        : ((elapsed - _lastElapsed).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _lastElapsed = elapsed;
    if (!_running) return;

    final events = _engine.update(dt);
    for (final ev in events) {
      _handleEvent(ev);
    }
    _clock.value += dt;

    final hud = _hudState();
    if (hud != _lastHud) setState(() => _lastHud = hud);
  }

  bool get _running => !_paused && !_showWin && !_showFail && !widget.appState.timerExpired;

  /// Everything shown outside the arena.
  Object _hudState() => (
        _engine.lives,
        _engine.score,
        _engine.currentStars(),
        _engine.shieldActive,
        _engine.hasDockedBall,
        (
          _engine.wideTimer.ceil(),
          _engine.fireballTimer.ceil(),
          _engine.laserTimer.ceil(),
          _engine.magnetTimer.ceil(),
          _engine.slowTimer.ceil(),
          _engine.zapTimer.ceil(),
        ),
        _showWin,
        _showFail,
      );

  Offset _shakeOffset() {
    final mag = _engine.shakeMag;
    if (mag <= 0 || !_running) return Offset.zero;
    return Offset((_rng.nextDouble() * 2 - 1) * mag, (_rng.nextDouble() * 2 - 1) * mag);
  }

  void _handleEvent(BreakerEvent ev) {
    switch (ev.type) {
      case BreakerEventType.paddleHit:
        widget.sound.playPaddle();
        widget.sound.hapticLight();
        break;
      case BreakerEventType.brickHit:
        widget.sound.playBrick(ev.combo);
        break;
      case BreakerEventType.brickBreak:
        widget.sound.playBrick(ev.combo);
        widget.sound.hapticLight();
        break;
      case BreakerEventType.metalHit:
        widget.sound.playMetal();
        break;
      case BreakerEventType.explosion:
        widget.sound.playExplosion();
        widget.sound.hapticHeavy();
        break;
      case BreakerEventType.powerUp:
        widget.sound.playPowerUp();
        widget.sound.hapticMedium();
        break;
      case BreakerEventType.laser:
        widget.sound.playLaser();
        break;
      case BreakerEventType.shieldSave:
        widget.sound.playShield();
        widget.sound.hapticMedium();
        break;
      case BreakerEventType.loseBall:
        widget.sound.playLoseBall();
        widget.sound.hapticHeavy();
        break;
      case BreakerEventType.bossHit:
        widget.sound.playBrick(5);
        widget.sound.hapticMedium();
        break;
      case BreakerEventType.bossShot:
        widget.sound.playLaser();
        break;
      case BreakerEventType.paddleZap:
        widget.sound.playExplosion();
        widget.sound.hapticHeavy();
        break;
      case BreakerEventType.win:
        final stars = max(1, _engine.currentStars());
        final gained = widget.appState.recordBreakerResult(widget.level.number, stars, _engine.score);
        _earnedStars = stars;
        _newlyGainedStars = gained;
        _showWin = true;
        widget.sound.playWin();
        widget.sound.hapticHeavy();
        break;
      case BreakerEventType.fail:
        _showFail = true;
        widget.sound.playFail();
        break;
    }
  }

  void _restart() {
    widget.sound.playTap();
    setState(() {
      _engine.reset();
      _paused = false;
      _showWin = false;
      _showFail = false;
    });
  }

  void _handleTouchX(double localX, double width) {
    if (width <= 0) return;
    final normX = (localX / width).clamp(0.0, 1.0) * BreakerEngine.worldW;
    _engine.setPaddleTarget(normX);
  }

  @override
  Widget build(BuildContext context) {
    final skin = widget.appState.selectedBreakerSkin;

    return ListenableBuilder(
      listenable: widget.appState,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: const Color(0xFF070B1E),
          body: Stack(
            children: [
              SafeArea(
                child: Column(
                  children: [
                    // Compact Top HUD
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                      child: Row(
                        children: [
                          _HudIconBtn(
                            icon: Icons.arrow_back_rounded,
                            onTap: () {
                              widget.sound.playTap();
                              Navigator.of(context).pop();
                            },
                          ),
                          const SizedBox(width: 10),
                          Text(
                            widget.level.isBoss
                                ? 'BOSS ${widget.level.number}'
                                : 'LEVEL ${widget.level.number}',
                            style: TextStyle(
                              color: widget.level.isBoss ? AppColors.neonPink : skin.primary,
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(width: 16),
                          // Lives
                          Row(
                            children: List.generate(max(_engine.lives, 0), (_) {
                              return const Padding(
                                padding: EdgeInsets.only(right: 3),
                                child: Icon(Icons.favorite_rounded, color: Color(0xFFFF4D6D), size: 22),
                              );
                            }),
                          ),
                          const SizedBox(width: 14),
                          // Active power-up pills
                          Expanded(
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  if (_engine.zapTimer > 0)
                                    _PowerPill('💥 ${_engine.zapTimer.ceil()}s', const Color(0xFFFF5252)),
                                  if (_engine.shieldActive) _PowerPill('🛡 Schild', AppColors.neonCyan),
                                  if (_engine.wideTimer > 0)
                                    _PowerPill('↔ ${_engine.wideTimer.ceil()}s', AppColors.neonGreen),
                                  if (_engine.fireballTimer > 0)
                                    _PowerPill('🔥 ${_engine.fireballTimer.ceil()}s', const Color(0xFFFF8C2B)),
                                  if (_engine.laserTimer > 0)
                                    _PowerPill('⚡ ${_engine.laserTimer.ceil()}s', AppColors.neonGold),
                                  if (_engine.magnetTimer > 0)
                                    _PowerPill('🧲 ${_engine.magnetTimer.ceil()}s', AppColors.neonPink),
                                  if (_engine.slowTimer > 0)
                                    _PowerPill('⏱ ${_engine.slowTimer.ceil()}s', AppColors.neonPurple),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          // Score & stars
                          Row(
                            children: [
                              ...List.generate(3, (i) {
                                return Icon(
                                  Icons.star_rounded,
                                  size: 20,
                                  color: _engine.currentStars() > i ? AppColors.neonGold : Colors.white24,
                                );
                              }),
                              const SizedBox(width: 8),
                              Text(
                                '${_engine.score}',
                                style: const TextStyle(
                                  color: AppColors.neonGold,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(width: 12),
                          _HudIconBtn(
                            icon: Icons.pause_rounded,
                            onTap: () {
                              widget.sound.playTap();
                              setState(() => _paused = true);
                            },
                          ),
                        ],
                      ),
                    ),
                    // Arena
                    Expanded(
                      child: Center(
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            const aspect = BreakerEngine.worldW / BreakerEngine.worldH;
                            var w = constraints.maxWidth - 16;
                            var h = w / aspect;
                            if (h > constraints.maxHeight) {
                              h = constraints.maxHeight;
                              w = h * aspect;
                            }
                            return GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => _engine.launchDockedBalls(),
                              onPanDown: (d) => _handleTouchX(d.localPosition.dx, w),
                              onPanUpdate: (d) => _handleTouchX(d.localPosition.dx, w),
                              onPanEnd: (_) => _engine.launchDockedBalls(),
                              child: AnimatedBuilder(
                                animation: _clock,
                                builder: (_, child) => Transform.translate(offset: _shakeOffset(), child: child),
                                child: RepaintBoundary(
                                  child: SizedBox(
                                    width: w,
                                    height: h,
                                    child: CustomPaint(
                                      painter: BreakerPainter(
                                        engine: _engine,
                                        skin: skin,
                                        clock: _clock,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    // Dedicated finger control strip below paddle so hand never obscures playfield
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final stripW = constraints.maxWidth;
                        return GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _engine.launchDockedBalls(),
                          onPanDown: (d) => _handleTouchX(d.localPosition.dx, stripW),
                          onPanUpdate: (d) => _handleTouchX(d.localPosition.dx, stripW),
                          onPanEnd: (_) => _engine.launchDockedBalls(),
                          child: Container(
                            width: double.infinity,
                            height: 54,
                            margin: const EdgeInsets.fromLTRB(22, 6, 22, 10),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.06),
                              borderRadius: BorderRadius.circular(28),
                              border: Border.all(color: skin.primary.withValues(alpha: 0.38), width: 1.5),
                            ),
                            child: Center(
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.swipe_rounded, color: skin.primary.withValues(alpha: 0.8), size: 22),
                                  const SizedBox(width: 8),
                                  Text(
                                    _engine.hasDockedBall
                                        ? 'Hier schieben · Tippen zum Starten'
                                        : 'Hier gleiten zum Steuern',
                                    style: TextStyle(
                                      color: Colors.white.withValues(alpha: 0.7),
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),

              if (_paused && !_showWin && !_showFail) _buildPauseOverlay(context),
              if (_showWin) _buildWinOverlay(context),
              if (_showFail) _buildFailOverlay(context),
              if (widget.appState.timerExpired) PlayTimerOverlay(appState: widget.appState),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPauseOverlay(BuildContext context) {
    return Material(
      color: const Color(0xC8070B1E),
      child: Center(
        child: Container(
          width: 360,
          padding: const EdgeInsets.all(26),
          decoration: BoxDecoration(
            color: AppColors.cardDark,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: AppColors.neonCyan, width: 2),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Pause',
                style: TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.neonCyan,
                    foregroundColor: AppColors.bgDeep,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: () => setState(() => _paused = false),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('Weiter', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white30),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: _restart,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Neu starten', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                ),
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Zur Level-Karte', style: TextStyle(color: AppColors.textSecondary, fontSize: 15)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWinOverlay(BuildContext context) {
    final nextNum = widget.level.number + 1;
    final hasNext = nextNum <= BreakerLevels.all.length;
    return Material(
      color: const Color(0xC8070B1E),
      child: Center(
        child: Container(
          width: 440,
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: AppColors.cardDark,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: AppColors.neonGold, width: 3),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.level.isBoss ? 'BOSS BESIEGT!' : 'LEVEL GESCHAFFT!',
                style: const TextStyle(
                  color: AppColors.neonGold,
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(3, (i) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Icon(
                      Icons.star_rounded,
                      size: 54,
                      color: i < _earnedStars ? AppColors.neonGold : Colors.white12,
                    ),
                  );
                }),
              ),
              const SizedBox(height: 10),
              Text(
                'Punkte: ${_engine.score}${_newlyGainedStars > 0 ? '  (+$_newlyGainedStars ★)' : ''}',
                style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800),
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
                              builder: (_) => BreakerGameScreen(
                                appState: widget.appState,
                                sound: widget.sound,
                                level: BreakerLevels.all[nextNum - 1],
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
      color: const Color(0xC8070B1E),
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
                'Alle Herzen weg!',
                style: TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 10),
              Text(
                'Stark gekämpft! ${_engine.score} Punkte.\nGleich nochmal probieren?',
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

class _HudIconBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _HudIconBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.12),
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Icon(icon, color: Colors.white, size: 22),
        ),
      ),
    );
  }
}

class _PowerPill extends StatelessWidget {
  final String text;
  final Color color;
  const _PowerPill(this.text, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(right: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color, width: 1.4),
      ),
      child: Text(
        text,
        style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w900),
      ),
    );
  }
}
