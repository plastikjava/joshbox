import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../../../core/app_state.dart';
import '../../../core/sound_service.dart';
import '../../../core/widgets/play_timer_overlay.dart';
import '../logic/dash_engine.dart';
import '../logic/dash_track.dart';
import '../models/dash_types.dart';
import '../rendering/dash_hero.dart';
import '../rendering/dash_painter.dart';
import '../rendering/dash_sprites.dart';
import 'dash_widgets.dart';

class DashGameScreen extends StatefulWidget {
  final AppState appState;
  final SoundService sound;
  final DashLevel level;

  const DashGameScreen({super.key, required this.appState, required this.sound, required this.level});

  @override
  State<DashGameScreen> createState() => _DashGameScreenState();
}

class _DashGameScreenState extends State<DashGameScreen> with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static const double _countdownSeconds = 2.8;

  /// The arrows help in the first levels, where the moves are still new.
  static const int _levelsWithHints = 6;

  late DashEngine _engine;
  late final Ticker _ticker;
  late final DashSprites _sprites;
  final Random _rng = Random();
  final List<DashFx> _fx = [];

  /// Drives the painter; the widgets only rebuild when the HUD changes.
  final ValueNotifier<double> _clock = ValueNotifier(0);
  Duration _lastElapsed = Duration.zero;
  Object? _lastHud;

  double _countdown = _countdownSeconds;
  bool _paused = false;
  double _overSince = 0; // seconds since the run ended
  bool _showResult = false;
  int _newStars = 0;
  bool _newRecord = false;
  int _coinStreak = 0;
  double _lastCoinAt = 0;
  double _shake = 0;

  // Swipe detection works on raw pointers, so that a move starts immediately.
  int? _pointer;
  Offset _swipeStart = Offset.zero;
  bool _swiped = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _engine = _newEngine();
    _sprites = DashSprites(widget.level.world);
    _ticker = createTicker(_onTick)..start();
  }

  DashEngine _newEngine() => DashEngine(widget.level, seed: widget.level.isEndless ? _rng.nextInt(1 << 30) : null);

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    // Leaving an endless run still counts.
    if (widget.level.isEndless && !_engine.over && _engine.score > widget.appState.dashEndlessHighScore) {
      final state = widget.appState;
      final score = _engine.score;
      WidgetsBinding.instance.addPostFrameCallback((_) => state.recordDashEndlessScore(score));
    }
    _ticker.dispose();
    _clock.dispose();
    _sprites.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && !_engine.over && mounted) setState(() => _paused = true);
  }

  bool get _running => !_paused && !_showResult && !widget.appState.timerExpired;

  void _onTick(Duration elapsed) {
    final dt = _lastElapsed == Duration.zero ? 0.016 : ((elapsed - _lastElapsed).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _lastElapsed = elapsed;
    if (!_running) return;

    if (_countdown > 0) {
      final before = _countdown.ceil();
      _countdown -= dt;
      if (_countdown <= 0) {
        widget.sound.playPowerUp();
      } else if (_countdown.ceil() < before) {
        widget.sound.playTap();
      }
    } else if (!_engine.over) {
      for (final ev in _engine.update(dt)) {
        _handle(ev);
      }
    } else {
      _overSince += dt;
      if (_overSince > (_engine.won ? 1.6 : 1.1)) _showResult = true;
    }
    _shake = max(0, _shake - dt * 2.5);
    _fx.removeWhere((f) => _clock.value - f.born > DashFx.life);
    _clock.value += dt;

    final hud = (
      _engine.hearts,
      _engine.coinsCollected,
      widget.level.isEndless ? _engine.score : (_engine.progress * 100).floor(),
      _engine.magnetTimer.ceil(),
      _engine.turboTimer.ceil(),
      _engine.shield,
      _countdown.ceil(),
      _showResult,
    );
    if (hud != _lastHud) setState(() => _lastHud = hud);
  }

  void _handle(DashEvent ev) {
    final s = widget.sound;
    switch (ev.type) {
      case DashEventType.coin:
        _coinStreak = _clock.value - _lastCoinAt < 0.6 ? _coinStreak + 1 : 1;
        _lastCoinAt = _clock.value;
        s.playPop((_coinStreak - 1) % 6 + 1);
      case DashEventType.jump:
        s.playSwap();
      case DashEventType.slide:
        s.playPaddle();
      case DashEventType.move:
        s.hapticLight();
      case DashEventType.bump:
        s.playMetal();
        s.hapticMedium();
      case DashEventType.hit:
        s.playLoseBall();
        s.hapticHeavy();
        _shake = 1;
      case DashEventType.smash:
        s.playExplosion();
        s.hapticMedium();
        _shake = 0.5;
      case DashEventType.shieldBreak:
        s.playShield();
        s.hapticMedium();
      case DashEventType.powerUp:
        s.playPowerUp();
        s.hapticMedium();
      case DashEventType.land:
        s.hapticLight();
      case DashEventType.won:
        s.playWin();
        s.hapticHeavy();
        _newStars = widget.appState.recordDashResult(widget.level.number, _engine.stars, _engine.coinsCollected);
      case DashEventType.lost:
        s.playFail();
        if (widget.level.isEndless) {
          _newRecord = _engine.score > widget.appState.dashEndlessHighScore;
          widget.appState.recordDashEndlessScore(_engine.score);
        }
    }
    _fx.add(DashFx(ev.type, ev.x, ev.y, ev.z, _clock.value));
  }

  // --- Input --------------------------------------------------------------

  void _onDown(PointerDownEvent e) {
    if (_pointer != null) return;
    _pointer = e.pointer;
    _swipeStart = e.localPosition;
    _swiped = false;
  }

  void _onMove(PointerMoveEvent e) {
    if (e.pointer != _pointer) return;
    final d = e.localPosition - _swipeStart;
    // A second move without lifting the finger needs a longer swipe.
    if (d.distance < (_swiped ? 70 : 26)) return;
    _swipeStart = e.localPosition;
    _swiped = true;
    if (d.dx.abs() > d.dy.abs()) {
      _act(() => _engine.move(d.dx > 0 ? 1 : -1));
    } else {
      _act(d.dy < 0 ? _engine.jump : _engine.slide);
    }
  }

  void _onUp(PointerEvent e, double width) {
    if (e.pointer != _pointer) return;
    _pointer = null;
    if (_swiped || e is PointerCancelEvent) return;
    // Tapping works too: left and right side change lanes, the middle jumps.
    final x = e.localPosition.dx / width;
    _act(x < 0.33 ? () => _engine.move(-1) : (x > 0.67 ? () => _engine.move(1) : _engine.jump));
  }

  void _act(VoidCallback action) {
    if (_running && _countdown <= 0) action();
  }

  void _restart() {
    widget.sound.playTap();
    setState(() {
      _engine = _newEngine();
      _fx.clear();
      _countdown = _countdownSeconds;
      _overSince = 0;
      _showResult = false;
      _paused = false;
      _newStars = 0;
      _newRecord = false;
      _shake = 0;
    });
  }

  void _exit() {
    widget.sound.playTap();
    Navigator.of(context).pop();
  }

  // --- Widgets ------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.appState,
      builder: (context, _) => Scaffold(
        backgroundColor: DashLook.of(widget.level.world).fog,
        body: Stack(
          fit: StackFit.expand,
          children: [
            LayoutBuilder(
              builder: (context, box) => Listener(
                behavior: HitTestBehavior.opaque,
                onPointerDown: _onDown,
                onPointerMove: _onMove,
                onPointerUp: (e) => _onUp(e, box.maxWidth),
                onPointerCancel: (e) => _onUp(e, box.maxWidth),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    RepaintBoundary(child: CustomPaint(painter: DashSkyPainter(widget.level.world))),
                    AnimatedBuilder(
                      animation: _clock,
                      builder: (_, child) => Transform.translate(
                        offset: _shake <= 0
                            ? Offset.zero
                            : Offset(sin(_clock.value * 70), cos(_clock.value * 57)) * 9 * _shake,
                        child: child,
                      ),
                      child: RepaintBoundary(
                        child: CustomPaint(
                          painter: DashPainter(
                            engine: _engine,
                            skin: widget.appState.selectedDashSkin,
                            sprites: _sprites,
                            clock: _clock,
                            fx: _fx,
                            countdown: () => _countdown,
                            showHints: !widget.level.isEndless && widget.level.number <= _levelsWithHints,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Align(alignment: Alignment.topCenter, child: _hud()),
              ),
            ),
            if (_countdown > 0) IgnorePointer(child: _countdownText()),
            if (_paused && !_engine.over) _pauseCard(),
            if (_showResult) _engine.won ? _winCard() : _failCard(),
            if (widget.appState.timerExpired) PlayTimerOverlay(appState: widget.appState),
          ],
        ),
      ),
    );
  }

  Widget _hud() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DashButton(
          icon: Icons.pause_rounded,
          onTap: () {
            widget.sound.playTap();
            if (!_engine.over) setState(() => _paused = true);
          },
        ),
        const SizedBox(width: 10),
        DashPill(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < DashEngine.maxHearts; i++)
                AnimatedScale(
                  scale: i < _engine.hearts ? 1 : 0.8,
                  duration: const Duration(milliseconds: 250),
                  child: Icon(
                    Icons.favorite_rounded,
                    size: 28,
                    color: i < _engine.hearts ? const Color(0xFFFF4668) : const Color(0xFFD5CEE2),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Wrap(
            spacing: 8,
            runSpacing: 6,
            alignment: WrapAlignment.center,
            children: [
              if (!widget.level.isEndless) _progressBar(),
              if (_engine.magnetTimer > 0)
                _powerPill(DashSprite.magnet, _engine.magnetTimer / DashEngine.magnetSeconds, const Color(0xFFFF5A7A)),
              if (_engine.turboTimer > 0)
                _powerPill(DashSprite.turbo, _engine.turboTimer / DashEngine.turboSeconds, const Color(0xFFFFB02E)),
            ],
          ),
        ),
        const SizedBox(width: 10),
        DashPill(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!widget.level.isEndless) ...[
                DashCoinBar(
                  value: _engine.coinShare,
                  twoStars: DashEngine.twoStarShare,
                  threeStars: DashEngine.threeStarShare,
                ),
                const SizedBox(width: 8),
              ],
              SizedBox(width: 24, height: 24, child: CustomPaint(painter: _SpriteIconPainter(_sprites, DashSprite.coin))),
              const SizedBox(width: 6),
              Text(
                '${widget.level.isEndless ? _engine.score : _engine.coinsCollected}',
                style: const TextStyle(color: kDashInk, fontSize: 22, fontWeight: FontWeight.w900),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Way to the finish line with the dino's head as marker.
  Widget _progressBar() {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 300),
      child: LayoutBuilder(
        builder: (context, box) {
          final w = box.maxWidth;
          return SizedBox(
            height: 42,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  top: 12,
                  height: 18,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(color: kDashInk, width: 3),
                    ),
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: _engine.progress,
                      heightFactor: 1,
                      child: Container(
                        decoration: BoxDecoration(color: kDashGreen, borderRadius: BorderRadius.circular(6)),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: _engine.progress * max(0, w - 40),
                  top: -4,
                  width: 40,
                  height: 46,
                  child: CustomPaint(painter: DashHeroPainter(widget.appState.selectedDashSkin)),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _powerPill(DashSprite sprite, double left, Color color) {
    return DashPill(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(width: 26, height: 26, child: CustomPaint(painter: _SpriteIconPainter(_sprites, sprite))),
          const SizedBox(width: 6),
          Container(
            width: 58,
            height: 10,
            decoration: BoxDecoration(color: const Color(0xFFD9D2E6), borderRadius: BorderRadius.circular(5)),
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: left.clamp(0.0, 1.0),
              child: Container(decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(5))),
            ),
          ),
        ],
      ),
    );
  }

  Widget _countdownText() {
    final n = _countdown.ceil();
    final size = min(110.0, MediaQuery.sizeOf(context).height * 0.2);
    return Align(
      alignment: const Alignment(0, -0.6),
      child: TweenAnimationBuilder<double>(
        key: ValueKey(n),
        tween: Tween(begin: 1.7, end: 1),
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutBack,
        builder: (_, v, child) => Transform.scale(scale: v, child: child),
        child: Stack(
          children: [
            for (final stroke in const [true, false])
              Text(
                '$n',
                style: TextStyle(
                  fontSize: size,
                  height: 1,
                  fontWeight: FontWeight.w900,
                  foreground: Paint()
                    ..color = stroke ? kDashInk : kDashYellow
                    ..style = stroke ? PaintingStyle.stroke : PaintingStyle.fill
                    ..strokeJoin = StrokeJoin.round
                    ..strokeWidth = size * 0.15,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _card({required Color border, required List<Widget> children}) {
    return ColoredBox(
      color: const Color(0x802B2140),
      child: SafeArea(
        minimum: const EdgeInsets.all(8),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Container(
              width: 470,
              padding: const EdgeInsets.fromLTRB(26, 18, 26, 20),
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

  Widget _hero({bool happy = false, bool sad = false}) => SizedBox(
        width: 130,
        height: 130,
        child: CustomPaint(
          painter: DashHeroPainter(
            widget.appState.selectedDashSkin,
            pose: DashPose(standing: true, time: 1, happy: happy, sad: sad),
          ),
        ),
      );

  Widget _buttons(List<Widget> buttons) => Row(
        children: [
          for (final (i, b) in buttons.indexed) ...[if (i > 0) const SizedBox(width: 12), Expanded(child: b)],
        ],
      );

  Widget _pauseCard() => _card(
        border: kDashYellow,
        children: [
          _hero(),
          _title('Pause'),
          const SizedBox(height: 16),
          _buttons([
            DashButton(icon: Icons.map_rounded, label: 'Karte', color: Colors.white, onTap: _exit),
            DashButton(icon: Icons.refresh_rounded, label: 'Nochmal', color: Colors.white, onTap: _restart),
            DashButton(
              icon: Icons.play_arrow_rounded,
              label: 'Weiter',
              color: kDashGreen,
              onTap: () {
                widget.sound.playTap();
                setState(() => _paused = false);
              },
            ),
          ]),
        ],
      );

  Widget _winCard() {
    final next = widget.level.number + 1;
    return _card(
      border: kDashGreen,
      children: [
        _hero(happy: true),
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
                  color: i < _engine.stars ? const Color(0xFFFFB51E) : const Color(0xFFDDD6E8),
                ),
              ),
          ],
        ),
        _subtitle(
          _newStars > 0
              ? '${_engine.coinsCollected} Münzen · +$_newStars ${_newStars == 1 ? 'Stern' : 'Sterne'}'
              : '${_engine.coinsCollected} von ${_engine.totalCoins} Münzen',
        ),
        const SizedBox(height: 16),
        _buttons([
          DashButton(icon: Icons.map_rounded, label: 'Karte', color: Colors.white, onTap: _exit),
          DashButton(icon: Icons.refresh_rounded, label: 'Nochmal', color: Colors.white, onTap: _restart),
          if (next <= DashLevels.count)
            DashButton(
              icon: Icons.play_arrow_rounded,
              label: 'Weiter',
              color: kDashGreen,
              onTap: () {
                widget.sound.playTap();
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute<void>(
                    builder: (_) => DashGameScreen(
                      appState: widget.appState,
                      sound: widget.sound,
                      level: DashLevels.all[next - 1],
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
    final endless = widget.level.isEndless;
    return _card(
      border: _newRecord ? kDashYellow : const Color(0xFFFF8FA8),
      children: [
        _hero(sad: !endless, happy: endless),
        _title(endless ? (_newRecord ? 'Neuer Rekord!' : 'Toll gelaufen!') : 'Autsch!'),
        const SizedBox(height: 4),
        _subtitle(
          endless
              ? '${_engine.score} Punkte · ${_engine.z.floor()} Meter'
              : 'Du hast schon ${(_engine.progress * 100).floor()} % geschafft!',
        ),
        const SizedBox(height: 16),
        _buttons([
          DashButton(icon: Icons.map_rounded, label: 'Karte', color: Colors.white, onTap: _exit),
          DashButton(icon: Icons.refresh_rounded, label: 'Nochmal!', color: kDashGreen, onTap: _restart),
        ]),
      ],
    );
  }
}

class _SpriteIconPainter extends CustomPainter {
  final DashSprites sprites;
  final DashSprite sprite;
  const _SpriteIconPainter(this.sprites, this.sprite);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    if (sprite == DashSprite.coin) {
      canvas.translate(size.width / 2, size.height / 2);
      canvas.scale(size.shortestSide / 0.72);
    } else {
      // Bubbles float 0.85 m above their origin
      final s = size.shortestSide / 1.05;
      canvas.translate(size.width / 2, size.height / 2 + 0.85 * s);
      canvas.scale(s);
    }
    canvas.drawPicture(sprites.get(sprite, 0));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SpriteIconPainter oldDelegate) => oldDelegate.sprite != sprite;
}
