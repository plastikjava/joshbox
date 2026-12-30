import 'dart:math';
import 'package:flutter/material.dart';
import '../../../core/app_state.dart';
import '../../../core/sound_service.dart';
import '../logic/zot_battle.dart';
import '../models/zot_species.dart';
import '../rendering/zot_brush.dart';
import '../rendering/zot_hand.dart';
import '../rendering/zot_symbols.dart';
import 'zot_ui.dart';

/// Two little films without words: the wheel of elements, and what to do.
class ZotHelpScreen extends StatefulWidget {
  final AppState appState;
  final SoundService sound;
  const ZotHelpScreen({super.key, required this.appState, required this.sound});

  @override
  State<ZotHelpScreen> createState() => _ZotHelpScreenState();
}

class _ZotHelpScreenState extends ZotState<ZotHelpScreen> {
  @override
  AppState get app => widget.appState;
  @override
  SoundService get sound => widget.sound;

  static const _who = [ZotKind.russel, ZotKind.loewi, ZotKind.pfuetzel];

  void _paint(Canvas c, Size size) {
    final z = spritesFor(1, size), s = size.height / 800, time = clock.value;
    c.drawRect(Offset.zero & size, vertical(Offset.zero & size, const Color(0xFFC8F09A), const Color(0xFF7CC95E)));
    // Fire burns leaf, leaf drinks water, water puts out fire
    final mid = Offset(size.width * 0.33, 420 * s), r = min(250 * s, size.width * 0.2);
    Offset place(int i) => mid + Offset.fromDirection(-pi / 2 + i * 2 * pi / 3, r);
    final now = (time / 2.6).floor() % 3, t = time % 2.6;
    for (var i = 0; i < 3; i++) {
      final a = -pi / 2 + i * 2 * pi / 3;
      final on = i == now;
      final arc = Path()..addArc(Rect.fromCircle(center: mid, radius: r), a + 0.62, 0.72);
      c.drawPath(arc, line(Colors.white, (on ? 34 : 22) * s));
      c.drawPath(arc, line(_who[i].element.color, (on ? 20 : 11) * s));
      final tip = mid + Offset.fromDirection(a + 1.5, r), d = a + 1.5 + pi / 2;
      c.drawPath(polygon([tip + Offset.fromDirection(d, 34 * s), tip + Offset.fromDirection(d + 2.3, 34 * s), tip + Offset.fromDirection(d - 2.3, 34 * s)]), fill(_who[i].element.color));
    }
    for (var i = 0; i < 3; i++) {
      final o = place(i), attacker = i == now, victim = i == (now + 1) % 3;
      final mood = victim && t > 0.5 && t < 2.2 ? (t < 1.3 ? ZotMood.scared : ZotMood.hurt) : (attacker && t > 1.4 ? ZotMood.joy : ZotMood.normal);
      z.face(c, _who[i], o, 84 * s, time: time, mood: mood);
      c.save();
      c.translate(o.dx + 66 * s, o.dy + 60 * s);
      z.still(c, ('sign', i), Rect.fromCircle(center: Offset.zero, radius: 40 * s), (c) => elementSign(c, _who[i].element, Offset.zero, 34 * s));
      c.restore();
    }
    if (t > 0.5 && t < 1.3) {
      final a = -pi / 2 + now * 2 * pi / 3 + (t - 0.5) / 0.8 * 2 * pi / 3, o = mid + Offset.fromDirection(a, r);
      switch (_who[now].element) {
        case ZotElement.fire:
          flame(c, o.dx, o.dy + 40 * s, 90 * s, time);
        case ZotElement.leaf:
          leaf(c, o.dx, o.dy, 80 * s, time * 6, const Color(0xFF7FD657));
        case ZotElement.water:
          at(c, o.dx, o.dy, () => waterDrop(c, 0, 0, 0.6), sx: 56 * s);
        default:
          break; // the first three are enough to understand it
      }
    }

    // Walk, weaken, catch
    final step = time % 7.5;
    final box = Rect.fromLTRB(size.width * 0.6, 60 * s, size.width - 40 * s, 740 * s), rows = box.height / 3;
    for (var i = 0; i < 3; i++) {
      final row = Rect.fromLTWH(box.left, box.top + i * rows, box.width, rows - 18 * s), on = step ~/ 2.5 == i, k = on ? (step % 2.5) / 2.5 : 0.0;
      c.drawRRect(RRect.fromRectAndRadius(row, Radius.circular(34 * s)), fill(on ? const Color(0xEEFFFBE8) : const Color(0x88FFFBE8)));
      final foot = Offset(row.left + row.width * 0.24, row.bottom - 34 * s), other = Offset(row.right - row.width * 0.24, row.bottom - 34 * s);
      switch (i) {
        case 0:
          final o = Offset.lerp(foot, other, ((k - 0.3) / 0.6).clamp(0, 1))!;
          c.drawOval(Rect.fromCenter(center: other, width: 70 * s, height: 30 * s), line(const Color(0xFF55B14C), 7 * s));
          z.hero(c, o, 74 * s, time: time, walk: k > 0.3 && k < 0.9 ? time * 2.1 : null);
          if (on && k < 0.5) drawHand(c, other, 60 * s, (k / 0.2).clamp(0, 1));
        case 1:
          final hit = k > 0.5 && k < 0.85;
          z.zot(c, ZotKind.loewi, foot + Offset(on ? sin(((k - 0.3) / 0.4).clamp(0, 1) * pi) * 50 * s : 0, 0), 58 * s, time: time, attack: on ? ((k - 0.3) / 0.4).clamp(0, 1) : 0);
          z.zot(c, ZotKind.erbsi, other, 58 * s, time: time, faceLeft: true, mood: hit ? ZotMood.hurt : (k >= 0.85 ? ZotMood.tired : ZotMood.normal));
          at(c, row.center.dx, row.top + 52 * s, () => pawSign(c), sx: 38 * s);
          at(c, row.center.dx + 42 * s, row.top + 26 * s, () => thumbSign(c, ZotRating.great), sx: 17 * s);
          if (on && k < 0.35) drawHand(c, Offset(row.center.dx, row.top + 56 * s), 60 * s, (k / 0.2).clamp(0, 1));
        default:
          final body = other - Offset(0, 62 * s), fly = ((k - 0.25) / 0.25).clamp(0.0, 1.0);
          z.zot(c, ZotKind.erbsi, k > 0.5 ? other - Offset(0, 16 * s) : other, k > 0.5 ? 40 * s : 58 * s, time: time, faceLeft: true, mood: k > 0.7 ? ZotMood.joy : ZotMood.tired);
          final from = Offset(row.left + row.width * 0.25, row.center.dy);
          soapBubble(c, Offset.lerp(from, body, fly)! - Offset(0, sin(fly * pi) * 40 * s), (44 + fly * 32) * s, time);
          if (on && k < 0.3) drawHand(c, from, 60 * s, (k / 0.2).clamp(0, 1));
          if (k > 0.72) heart(c, body + Offset(76 * s, -46 * s), 22 * s);
      }
    }
  }

  @override
  Widget build(BuildContext context) => page((context) => LayoutBuilder(builder: (context, box) {
        final s = box.maxHeight / 800;
        return Stack(fit: StackFit.expand, children: [
          RepaintBoundary(child: CustomPaint(painter: ZotPainter(clock, _paint))),
          Positioned(left: 24 * s, top: 20 * s, child: ZotButton(key: const ValueKey('back'), size: 104 * s, color: const Color(0xFF7A8AA8), label: 'Zurück', sign: backSign, onTap: () {
            sound.playTap();
            Navigator.of(context).pop();
          })),
        ]);
      }));
}
