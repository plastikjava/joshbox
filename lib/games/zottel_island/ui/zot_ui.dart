import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../../../core/app_state.dart';
import '../../../core/sound_service.dart';
import '../../../core/widgets/play_timer_overlay.dart';
import '../logic/zot_voice.dart';
import '../models/zot_species.dart';
import '../rendering/zot_brush.dart';
import '../rendering/zot_sprites.dart';
import '../rendering/zot_symbols.dart';

/// Clock, pictures and the break of the play timer for every screen of the game.
abstract class ZotState<T extends StatefulWidget> extends State<T> with SingleTickerProviderStateMixin {
  AppState get app;
  SoundService get sound;

  late final Ticker _ticker;
  final ValueNotifier<double> clock = ValueNotifier(0);
  Duration _last = Duration.zero;
  ZotSprites sprites = ZotSprites.direct();
  Object? _spriteKey;

  bool get running => !app.timerExpired && (ModalRoute.of(context)?.isCurrent ?? true);

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((now) {
      final dt = ((now - _last).inMicroseconds / 1e6).clamp(0.0, 0.05);
      _last = now;
      if (!running) return;
      tick(dt);
      clock.value += dt;
    })
      ..start();
  }

  /// Moves everything on, right before the next picture.
  void tick(double dt) {}

  /// Pictures for a canvas with [scale] logical pixels per unit.
  ZotSprites spritesFor(double scale, [Object? size]) {
    final k = scale * MediaQuery.devicePixelRatioOf(context), key = (k, size);
    if (key != _spriteKey) {
      _spriteKey = key;
      sprites.dispose();
      sprites = ZotSprites(k);
    }
    return sprites;
  }

  void voice(ZotKind k) => sound.playMade('zot_${k.id}', () => zotVoice(k));

  @override
  void dispose() {
    _ticker.dispose();
    clock.dispose();
    sprites.dispose();
    super.dispose();
  }

  Widget page(Widget Function(BuildContext) build) => Scaffold(
        backgroundColor: const Color(0xFF6FBF52),
        body: ListenableBuilder(
          listenable: app,
          builder: (context, _) => Stack(
            fit: StackFit.expand,
            children: [
              build(context),
              if (app.timerExpired) PlayTimerOverlay(appState: app),
            ],
          ),
        ),
      );
}

/// Paints again with every tick of the clock.
class ZotPainter extends CustomPainter {
  final void Function(Canvas, Size) draw;
  ZotPainter(Listenable clock, this.draw) : super(repaint: clock);

  @override
  void paint(Canvas canvas, Size size) => draw(canvas, size);

  @override
  bool shouldRepaint(ZotPainter old) => true;
}

/// Picture button. [sign] draws into a circle of radius 1; the label is only
/// for screen readers.
class ZotButton extends StatefulWidget {
  final double size;
  final Color color;
  final String label;
  final void Function(Canvas) sign;
  final int? count;
  final bool glowing;
  final VoidCallback onTap;
  const ZotButton({super.key, required this.size, required this.color, required this.label, required this.sign, required this.onTap, this.count, this.glowing = false});

  @override
  State<ZotButton> createState() => _ZotButtonState();
}

class _ZotButtonState extends State<ZotButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: widget.label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => setState(() => _down = true),
          onTapCancel: () => setState(() => _down = false),
          onTapUp: (_) => setState(() => _down = false),
          onTap: widget.onTap,
          child: SizedBox.square(
            dimension: widget.size,
            child: CustomPaint(painter: _ButtonPainter(widget, _down)),
          ),
        ),
      );
}

class _ButtonPainter extends CustomPainter {
  final ZotButton b;
  final bool down;
  _ButtonPainter(this.b, this.down);

  @override
  void paint(Canvas canvas, Size size) {
    final r = (Offset.zero & Size(size.width, size.height * 0.93)).deflate(size.width * 0.02);
    if (b.glowing) paintButtonGlow(canvas, r);
    paintButton(canvas, r, b.color, press: down ? 1 : 0);
    at(canvas, r.center.dx, r.center.dy + (down ? size.height * 0.05 : 0), () => b.sign(canvas), sx: size.width * 0.35);
    if (b.count case final n?) {
      final o = r.topRight + Offset(-size.width * 0.06, size.width * 0.06), t = numberText('$n', size.width * 0.27);
      final box = Rect.fromCenter(center: o, width: t.width + size.width * 0.2, height: size.width * 0.38);
      canvas.drawRRect(RRect.fromRectAndRadius(box, Radius.circular(size.width * 0.19)), fill(Colors.white));
      canvas.drawRRect(RRect.fromRectAndRadius(box, Radius.circular(size.width * 0.19)), line(shade(b.color, 0.4), size.width * 0.03));
      t.paint(canvas, o - Offset(t.width / 2, t.height / 2));
    }
  }

  @override
  bool shouldRepaint(_ButtonPainter old) => old.b != b || old.down != down;
}

TextPainter numberText(String text, double size, [Color color = kInk]) => TextPainter(
      text: TextSpan(text: text, style: TextStyle(color: color, fontSize: size, fontWeight: FontWeight.w900, fontFamily: 'Roboto')),
      textDirection: TextDirection.ltr,
    )..layout();

/// Fades and grows into the next screen.
Route<R> zotRoute<R>(Widget screen) => PageRouteBuilder<R>(
      transitionDuration: const Duration(milliseconds: 380),
      reverseTransitionDuration: const Duration(milliseconds: 260),
      pageBuilder: (_, _, _) => screen,
      transitionsBuilder: (_, a, _, child) => FadeTransition(
        opacity: a,
        child: ScaleTransition(scale: Tween(begin: 1.25, end: 1.0).animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)), child: child),
      ),
    );

void homeSign(Canvas c) {
  solid(c, polygon(const [Offset(-0.62, 0), Offset(0.62, 0), Offset(0.62, 0.8), Offset(-0.62, 0.8)]), const Color(0xFFFFF0D0), edge: 0.09);
  bar(c, const Rect.fromLTRB(-0.18, 0.28, 0.2, 0.8), 0.08, const Color(0xFF9A6A3F), edge: 0.08);
  solid(c, polygon(const [Offset(-0.95, 0.08), Offset(0, -0.85), Offset(0.95, 0.08)]), const Color(0xFFF0483F), edge: 0.1);
}

void arrowSign(Canvas c) => solid(
      c,
      polygon(const [Offset(-0.75, -0.26), Offset(0.05, -0.26), Offset(0.05, -0.72), Offset(0.85, 0), Offset(0.05, 0.72), Offset(0.05, 0.26), Offset(-0.75, 0.26)]),
      Colors.white,
      edge: 0.09,
    );

void backSign(Canvas c) => at(c, 0, 0, () => arrowSign(c), sx: -1, sy: 1);

void bookSign(Canvas c) {
  bar(c, const Rect.fromLTRB(-0.7, -0.88, 0.92, 0.9), 0.12, Colors.white, edge: 0.08);
  bar(c, const Rect.fromLTRB(-0.9, -0.94, 0.76, 0.84), 0.15, const Color(0xFF3E9BF0), edge: 0.08);
  c.drawLine(const Offset(-0.64, -0.9), const Offset(-0.64, 0.8), line(const Color(0xFF2A6DB8), 0.1));
  at(c, 0.08, -0.04, () => pawSign(c), sx: 0.58);
}

/// Three element signs in a circle: how the wheel works.
void helpSign(Canvas c) {
  final t = numberText('?', 2.1, Colors.white);
  t.paint(c, Offset(-t.width / 2, -t.height / 2));
}

void okSign(Canvas c) {
  final p = Path()..moveTo(-0.6, 0.05)..lineTo(-0.15, 0.5)..lineTo(0.65, -0.45);
  c.drawPath(p, line(kInk, 0.5));
  c.drawPath(p, line(Colors.white, 0.3));
}
