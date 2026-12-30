import 'dart:math';
import 'package:flutter/material.dart';
import '../../../core/app_state.dart';
import '../../../core/sound_service.dart';
import '../models/zot_species.dart';
import '../rendering/zot_brush.dart';
import '../rendering/zot_sprites.dart';
import 'zot_ui.dart';

/// All figures. Those still missing are only a shadow.
class ZotAlbumScreen extends StatefulWidget {
  final AppState appState;
  final SoundService sound;
  const ZotAlbumScreen({super.key, required this.appState, required this.sound});

  @override
  State<ZotAlbumScreen> createState() => _ZotAlbumScreenState();
}

class _ZotAlbumScreenState extends ZotState<ZotAlbumScreen> {
  @override
  AppState get app => widget.appState;
  @override
  SoundService get sound => widget.sound;

  int? _touched;
  double _touchedAt = -9;
  static final int _stump = ZotKind.values.length + 1;

  bool _have(ZotKind k) {
    final m = app.zottel.mons[k.small];
    return m != null && (!k.grown || m.kind.grown);
  }

  Rect _cell(int i, Size size) {
    final s = size.height / 800, left = 150 * s, w = (size.width - left - 40 * s) / 7, h = (size.height - 90 * s) / 2;
    return Rect.fromLTWH(left + i ~/ 2 * w, 45 * s + i % 2 * h, w, h);
  }

  void _tap(Offset p, Size size) {
    for (var i = 0; i <= _stump; i++) {
      if (i == ZotKind.values.length || !_cell(i, size).contains(p)) continue;
      if (i == _stump ? app.zottel.stumpWins == 0 : !_have(ZotKind.values[i])) {
        sound.playInvalid();
      } else {
        i == _stump ? sound.playMeowOops() : voice(ZotKind.values[i]);
      }
      _touched = i;
      _touchedAt = clock.value;
    }
  }

  void _paint(Canvas c, Size size) {
    final z = spritesFor(1, size), s = size.height / 800, time = clock.value;
    z.still(c, 'paper', Offset.zero & size, (c) {
      c.drawRect(Offset.zero & size, fill(const Color(0xFF2A6DB8)));
      final book = Rect.fromLTRB(130 * s, 24 * s, size.width - 20 * s, size.height - 24 * s);
      c.drawRRect(RRect.fromRectAndRadius(book, Radius.circular(30 * s)), fill(const Color(0xFFFFF8E4)));
      c.drawRRect(RRect.fromRectAndRadius(book, Radius.circular(30 * s)), line(const Color(0xFFE8D5A0), 6 * s));
      for (var i = 0; i <= _stump; i++) {
        if (i == ZotKind.values.length) continue;
        final r = _cell(i, size).deflate(7 * s), col = i == _stump ? const Color(0xFF9A6A3F) : ZotKind.values[i].element.color;
        c.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(24 * s)), fill(tint(col, 0.78)));
        c.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(24 * s)), line(tint(col, 0.35), 4 * s));
        if (i < ZotKind.values.length) elementSign(c, ZotKind.values[i].element, r.topLeft + Offset(28 * s, 28 * s), 19 * s);
      }
    });
    for (var i = 0; i <= _stump; i++) {
      if (i == ZotKind.values.length) continue;
      final r = _cell(i, size), k = min(r.width * 0.37, r.height * 0.31), foot = Offset(r.center.dx, r.center.dy + k * 1.15);
      final t = i == _touched ? (time - _touchedAt) / 1.3 : 9.0;
      if (i == _stump) {
        final wins = app.zottel.stumpWins;
        if (wins > 0) {
          z.brummstumpf(c, foot, k * 0.8, time: time, attack: t < 1 ? t : 0, mood: ZotMood.joy);
        } else {
          z.still(c, 'darkstump', r, (c) {
            c.saveLayer(r, Paint()..colorFilter = const ColorFilter.mode(ZotSprites.unknown, BlendMode.srcIn));
            ZotSprites.direct().brummstumpf(c, foot, k * 0.8);
            c.restore();
          });
        }
        for (var n = 0; n < 3; n++) {
          solid(c, starPath(Offset(r.center.dx + (n - 1) * 42 * s, r.top + 44 * s), 20 * s), n < wins ? const Color(0xFFFFD23E) : const Color(0xFFCFC6B4), edge: 3 * s);
        }
        continue;
      }
      final kind = ZotKind.values[i];
      if (_have(kind)) {
        z.zot(c, kind, foot, kind.grown ? k * 0.8 : k * 0.95, time: time + i, attack: t < 1 ? t : 0);
      } else {
        z.shadowOf(c, kind, foot + Offset(t < 0.4 ? sin(t * 50) * 6 * s : 0, 0), kind.grown ? k * 0.8 : k * 0.95);
      }
    }
  }

  @override
  Widget build(BuildContext context) => page((context) => LayoutBuilder(builder: (context, box) {
        final size = box.biggest, s = size.height / 800;
        return Stack(fit: StackFit.expand, children: [
          GestureDetector(
            onTapDown: (d) => _tap(d.localPosition, size),
            child: RepaintBoundary(child: CustomPaint(painter: ZotPainter(clock, _paint), size: Size.infinite)),
          ),
          Positioned(left: 14 * s, top: 24 * s, child: ZotButton(key: const ValueKey('back'), size: 104 * s, color: const Color(0xFF7A8AA8), label: 'Zurück', sign: backSign, onTap: () {
            sound.playTap();
            Navigator.of(context).pop();
          })),
        ]);
      }));
}
