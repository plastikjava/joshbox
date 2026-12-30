import 'dart:math';
import 'package:flutter/material.dart';
import '../../../core/app_state.dart';
import '../../../core/sound_service.dart';
import '../models/zot_area.dart';
import '../models/zot_secrets.dart';
import '../rendering/zot_brush.dart';
import '../rendering/zot_hand.dart';
import '../rendering/zot_symbols.dart';
import 'zot_ui.dart';

/// The whole island from above. Comes back with the number of the area.
class ZotMapScreen extends StatefulWidget {
  final AppState appState;
  final SoundService sound;
  const ZotMapScreen({super.key, required this.appState, required this.sound});

  @override
  State<ZotMapScreen> createState() => ZotMapScreenState();
}

bool zotAreaOpen(AppState app, int i) => i == 0 || app.allLevelsUnlocked || app.zottel.winsOver(ZotArea.all[i - 1].guard) > 0;

class ZotMapScreenState extends ZotState<ZotMapScreen> {
  @override
  AppState get app => widget.appState;
  @override
  SoundService get sound => widget.sound;
  double _no = -9;
  int _noAt = 0;

  Rect spot(int i, Size size) {
    final s = size.height / 800, r = min(112 * s, size.width * 0.098);
    return Rect.fromCircle(center: Offset(size.width * const [0.2, 0.42, 0.66, 0.85, 0.62, 0.38][i], const [565.0, 600.0, 575.0, 370.0, 205.0, 235.0][i] * s), radius: r);
  }

  void _tap(Offset p, Size size) {
    for (var i = 0; i < ZotArea.all.length; i++) {
      if (!spot(i, size).inflate(20).contains(p)) continue;
      if (zotAreaOpen(app, i)) {
        sound.playSpecial();
        Navigator.of(context).pop(i);
      } else {
        sound.playInvalid();
        _no = clock.value;
        _noAt = i;
      }
    }
  }

  void _paint(Canvas c, Size size) {
    final z = spritesFor(1, size), s = size.height / 800, time = clock.value;
    z.still(c, 'sea', Offset.zero & size, (c) {
      c.drawRect(Offset.zero & size, vertical(Offset.zero & size, const Color(0xFF5CC8F0), const Color(0xFF1F7FCB)));
      final rng = Random(2);
      for (var i = 0; i < 70; i++) {
        final o = Offset(rng.nextDouble() * size.width, rng.nextDouble() * size.height), w = (16 + rng.nextDouble() * 26) * s;
        c.drawPath(Path()..moveTo(o.dx, o.dy)..quadraticBezierTo(o.dx + w / 2, o.dy - 9 * s, o.dx + w, o.dy), line(const Color(0x77FFFFFF), 4 * s));
      }
      final mid = Offset(size.width * 0.52, 415 * s);
      Path island(double k) => fluff(size.width * 0.475 * k, 372 * s * k, 15, bump: 0.07).shift(mid);
      c.drawPath(island(1.05), fill(const Color(0x88FFFFFF)));
      c.drawPath(island(1), fill(const Color(0xFFF7DFA2)));
      c.drawPath(island(0.93), fill(const Color(0xFF9ADB62)));
      final way = Path()..moveTo(spot(0, size).center.dx, spot(0, size).center.dy);
      for (var i = 1; i < ZotArea.all.length; i++) {
        final a = spot(i - 1, size).center, b = spot(i, size).center;
        way.quadraticBezierTo((a.dx + b.dx) / 2, a.dy + 60 * s, b.dx, b.dy);
      }
      c.drawPath(way, line(const Color(0xFFB98B52), 44 * s));
      c.drawPath(way, line(const Color(0xFFFAE6B8), 34 * s));
    });
    for (final a in ZotArea.all) {
      final i = a.index, r = spot(i, size), open = zotAreaOpen(app, i), here = app.zottel.area == i;
      final o = r.center + Offset(i == _noAt && time - _no < 0.4 ? sin(time * 50) * 8 * s : 0, 0);
      if (here) glow(c, o, r.width * 0.78, r.width * 0.78, const Color(0xEEFFF3A0));
      if (open) {
        z.sign(c, a.theme, o, r.width / 2, (c) => areaSign(c, a.theme));
      } else {
        z.sign(c, ('shut', a.theme), o, r.width / 2, (c) {
          c.saveLayer(const Rect.fromLTRB(-1.1, -1.1, 1.1, 1.1), Paint()..colorFilter = const ColorFilter.mode(Color(0xDD5A6480), BlendMode.srcATop));
          areaSign(c, a.theme);
          c.restore();
        });
      }
      // The one who guards the way on, with a star for every victory
      final g = a.guard, wins = app.zottel.winsOver(g), at_ = o + Offset(r.width * 0.42, r.width * 0.4);
      z.bossFace(c, g, at_, r.width * 0.2, dark: !app.zottel.known.contains('boss:${g.name}'));
      for (var n = 0; n < 3; n++) {
        solid(c, starPath(o + Offset((n - 1) * r.width * 0.22, -r.width * 0.62), r.width * 0.1), n < wins ? const Color(0xFFFFD23E) : const Color(0xFF8A8FA8), edge: 3 * s);
      }
      if (here) z.hero(c, o + Offset(-r.width * 0.3, r.width * 0.52), r.width * 0.24, time: time);
      final t = numberText(open ? a.label : '?', max(15, 34 * s), Colors.white);
      final box = Rect.fromCenter(center: o + Offset(-r.width * 0.06, r.width * 0.72), width: t.width + 40 * s, height: t.height + 10 * s);
      c.drawRRect(RRect.fromRectAndRadius(box, Radius.circular(box.height / 2)), fill(const Color(0xCC2B2348)));
      t.paint(c, box.center - Offset(t.width / 2, t.height / 2));
      if (!open) continue;
      // Hidden things: found and all
      final (have, all) = ZotSecret.progress(app.zottel, i);
      final n = numberText('$have/$all', max(13, 30 * s), have == all ? const Color(0xFF2F7A2A) : kInk);
      final tag = Rect.fromCenter(center: o + Offset(-r.width * 0.5, -r.width * 0.36), width: n.width + 74 * s, height: 50 * s);
      c.drawRRect(RRect.fromRectAndRadius(tag, Radius.circular(25 * s)), fill(have == all ? const Color(0xFFC9F5B0) : const Color(0xFFFFF6D8)));
      c.drawRRect(RRect.fromRectAndRadius(tag, Radius.circular(25 * s)), line(const Color(0xFFB98B52), 4 * s));
      z.sign(c, 'secrets', Offset(tag.left + 30 * s, tag.center.dy), 20 * s, chestSign);
      n.paint(c, Offset(tag.left + 58 * s, tag.center.dy - n.height / 2));
    }
    // A new area nobody has seen yet
    for (final a in ZotArea.all) {
      if (time > 0.8 && zotAreaOpen(app, a.index) && !app.zottel.known.contains('area:${a.theme.name}')) {
        drawHand(c, spot(a.index, size).center, 84 * s, handPress(time));
        break;
      }
    }
  }

  @override
  Widget build(BuildContext context) => page((context) => LayoutBuilder(builder: (context, box) {
        final size = box.biggest, s = size.height / 800;
        return Stack(fit: StackFit.expand, children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) => _tap(d.localPosition, size),
            child: RepaintBoundary(child: CustomPaint(painter: ZotPainter(clock, _paint), size: Size.infinite)),
          ),
          Positioned(left: 24 * s, top: 20 * s, child: ZotButton(key: const ValueKey('back'), size: 104 * s, color: const Color(0xFF7A8AA8), label: 'Zurück', sign: backSign, onTap: () {
            sound.playTap();
            Navigator.of(context).pop();
          })),
        ]);
      }));
}
