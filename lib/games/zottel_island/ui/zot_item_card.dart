import 'dart:math';
import 'package:flutter/material.dart';
import '../../../core/app_state.dart';
import '../../../core/sound_service.dart';
import '../models/zot_species.dart';
import '../rendering/zot_brush.dart';
import '../rendering/zot_figures.dart';
import '../rendering/zot_symbols.dart';
import 'zot_ui.dart';

String itemName(Object item) => switch (item) { final ZotCharm c => c.label, final ZotTreasure t => t.label, _ => '' };
String itemText(Object item) => switch (item) { final ZotCharm c => c.text, final ZotTreasure t => t.text, _ => '' };

/// The item, an arrow and little pictures of what it does, inside [r].
void paintEffect(Canvas c, Object item, Rect r, double time, {bool withItem = true}) {
  final signs = effectSigns(item), n = signs.length + (withItem ? 2 : 0), w = min(r.width / n, r.height * 1.12), d = w * 0.4;
  var x = r.center.dx - w * n / 2 + w / 2;
  if (withItem) {
    at(c, x, r.center.dy, () => itemSign(c, item), sx: d);
    at(c, x + w, r.center.dy, () => solid(c, polygon(const [Offset(-0.75, -0.26), Offset(0.05, -0.26), Offset(0.05, -0.72), Offset(0.85, 0), Offset(0.05, 0.72), Offset(0.05, 0.26), Offset(-0.75, 0.26)]), const Color(0xFFFFB82E), edge: 0.1), sx: d * 0.7);
    x += w * 2;
  }
  for (final (i, s) in signs.indexed) {
    at(c, x, r.center.dy, () => s(c), sx: d * 0.86 * (1 + max(0, sin(time * 3 - i * 0.9)) * 0.12));
    x += w;
  }
}

/// A card over the screen: this is what you found, and this is what it does.
/// Comes back with true if the charm should be put on or taken off.
class ZotItemCard extends StatefulWidget {
  final AppState appState;
  final SoundService sound;
  final Object item; // ZotCharm or ZotTreasure
  final bool found; // just found, not only looked at
  final ZotKind? wearer; // who wears it now
  final ZotKind? candidate; // who could wear it
  const ZotItemCard({super.key, required this.appState, required this.sound, required this.item, this.found = false, this.wearer, this.candidate});

  static Route<bool> route(ZotItemCard card) => PageRouteBuilder<bool>(
        opaque: false,
        transitionDuration: const Duration(milliseconds: 260),
        reverseTransitionDuration: const Duration(milliseconds: 160),
        pageBuilder: (_, _, _) => card,
        transitionsBuilder: (_, a, _, child) => FadeTransition(opacity: a, child: ScaleTransition(scale: Tween(begin: 0.7, end: 1.0).animate(CurvedAnimation(parent: a, curve: Curves.easeOutBack)), child: child)),
      );

  @override
  State<ZotItemCard> createState() => ZotItemCardState();
}

class ZotItemCardState extends ZotState<ZotItemCard> {
  @override
  AppState get app => widget.appState;
  @override
  SoundService get sound => widget.sound;

  void _close(bool wear) {
    widget.sound.playTap();
    Navigator.of(context).pop(wear);
  }

  Rect _card(Size size) {
    final s = size.height / 800;
    return Rect.fromCenter(center: size.center(Offset.zero), width: min(820 * s, size.width * 0.94), height: 700 * s);
  }

  void _paint(Canvas c, Size size) {
    final s = size.height / 800, r = _card(size), time = clock.value, item = widget.item, z = spritesFor(1, size);
    c.drawRect((Offset.zero & size).inflate(size.width), fill(const Color(0x992B2348)));
    final box = RRect.fromRectAndRadius(r, Radius.circular(46 * s));
    c.drawRRect(box.shift(Offset(0, 10 * s)), fill(const Color(0x66102848)));
    c.drawRRect(box, vertical(r, const Color(0xFFFFFBEA), const Color(0xFFFFEBB8)));
    c.drawRRect(box, line(const Color(0xFFFFB82E), 9 * s));
    c.save();
    c.clipRRect(box.deflate(6 * s));
    final o = Offset(r.center.dx, r.top + 168 * s);
    at(c, o.dx, o.dy, () {
      for (var i = 0; i < 12; i++) {
        at(c, 0, 0, () => c.drawPath(polygon(const [Offset.zero, Offset(-0.14, -1), Offset(0.14, -1)]), fill(const Color(0x66FFD25A))), turn: i * pi / 6);
      }
    }, sx: 330 * s, turn: time * 0.4);
    c.restore();
    final pop = 1 + sin(time * 3) * 0.04 + (widget.found && time < 0.5 ? (0.5 - time) * 0.8 : 0);
    at(c, o.dx, o.dy, () => itemSign(c, item), sx: 122 * s * pop);
    final name = numberText(itemName(item), max(18, 48 * s));
    name.paint(c, Offset(r.center.dx - name.width / 2, r.top + 312 * s));
    final strip = Rect.fromLTRB(r.left + 50 * s, r.top + 378 * s, r.right - 50 * s, r.top + 500 * s);
    c.drawRRect(RRect.fromRectAndRadius(strip, Radius.circular(34 * s)), fill(Colors.white));
    c.drawRRect(RRect.fromRectAndRadius(strip, Radius.circular(34 * s)), line(const Color(0xFFFFD98A), 5 * s));
    paintEffect(c, item, strip, time);
    final t = TextPainter(
      text: TextSpan(text: itemText(item), style: TextStyle(color: const Color(0xFF5A4A66), fontSize: max(13, 29 * s), height: 1.15, fontWeight: FontWeight.w600, fontFamily: 'Roboto')),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    )..layout(minWidth: r.width - 80 * s, maxWidth: r.width - 80 * s);
    t.paint(c, Offset(r.left + 40 * s, r.top + 512 * s));
    if (widget.wearer case final k?) {
      z.face(c, k, Offset(r.right - 92 * s, r.top + 250 * s), 58 * s, time: time, mood: ZotMood.joy);
    }
  }

  @override
  Widget build(BuildContext context) => Material(
        type: MaterialType.transparency,
        child: LayoutBuilder(builder: (context, box) {
          final size = box.biggest, s = size.height / 800, r = _card(size), who = widget.candidate, on = who != null && who == widget.wearer;
          return Stack(fit: StackFit.expand, children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                if (clock.value > 0.7) _close(false);
              },
              child: RepaintBoundary(child: CustomPaint(painter: ZotPainter(clock, _paint), size: Size.infinite)),
            ),
            Positioned(
              left: r.left, width: r.width, top: r.bottom - 112 * s,
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                if (who != null) ...[
                  ZotButton(
                    key: const ValueKey('item_wear'), size: 124 * s, color: on ? const Color(0xFFE8927A) : const Color(0xFFFFC24A), label: on ? 'Ablegen' : '${who.label} trägt es',
                    sign: (c) {
                      drawZotFace(c, who, const Offset(-0.1, 0), 0.8);
                      at(c, 0.62, 0.5, () => itemSign(c, widget.item), sx: 0.5);
                      if (on) {
                        for (final turn in const [0.785, -0.785]) {
                          at(c, 0, 0, () => bar(c, const Rect.fromLTRB(-1, -0.13, 1, 0.13), 0.1, const Color(0xFFF0433F), edge: 0.06), turn: turn);
                        }
                      }
                    },
                    onTap: () => _close(true),
                  ),
                  SizedBox(width: 40 * s),
                ],
                ZotButton(key: const ValueKey('item_ok'), size: 124 * s, color: const Color(0xFF6CCB5F), label: 'Weiter', sign: okSign, onTap: () => _close(false)),
              ]),
            ),
          ]);
        }),
      );
}
