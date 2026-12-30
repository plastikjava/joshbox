import 'dart:math';
import 'package:flutter/material.dart';
import '../models/zot_species.dart';
import 'zot_brush.dart';
import 'zot_figures_beach.dart';
import 'zot_figures_last.dart';
import 'zot_figures_meadow.dart';
import 'zot_figures_stone.dart';
import 'zot_figures_storm.dart';
import 'zot_figures_volcano.dart';
import 'zot_pen.dart';

/// Draws a figure that stands on [foot]. [size] is about half its height.
/// [attack] runs from 0 to 1 during an attack (0 = resting).
void drawZot(
  Canvas canvas,
  ZotKind kind,
  Offset foot,
  double size, {
  double time = 0.5,
  double attack = 0,
  ZotMood mood = ZotMood.normal,
  bool faceLeft = false,
  bool shadow = true,
}) {
  final p = ZotPen(canvas, time, attack, mood);
  canvas.save();
  canvas.translate(foot.dx, foot.dy);
  canvas.scale(size);
  final flies = const [ZotKind.fackelfalter, ZotKind.blubbi, ZotKind.quallala, ZotKind.sumsi, ZotKind.wolki, ZotKind.flatti].contains(kind) ||
      const [ZotKind.fackli, ZotKind.qualli, ZotKind.wolki, ZotKind.sumsi, ZotKind.flatti].contains(kind.small) && kind.grown;
  if (shadow) glow(canvas, Offset(0, flies ? 0.1 : -0.02), kind.grown ? 1.2 : 0.95, 0.24, const Color(0x77201038));
  final breathe = p.wave(4) * (mood == ZotMood.tired ? 0.03 : 0.012);
  canvas.scale(faceLeft ? -1 : 1, 1);
  if (mood == ZotMood.tired) {
    canvas.rotate(0.07);
    canvas.scale(1.04, 0.92);
  }
  if (mood == ZotMood.hurt) canvas.rotate(-0.12);
  if (mood == ZotMood.scared) canvas.translate(sin(time * 40) * 0.02, 0);
  if (mood == ZotMood.joy) canvas.translate(0, -p.wave(8).abs() * 0.16);
  if (flies && mood != ZotMood.tired) canvas.translate(0, -0.28 + p.wave(2) * 0.06);
  canvas.scale(1 - breathe, 1 + breathe);
  canvas.translate(0, -1);
  final grown = kind.small.next, strong = grown.next;
  switch (kind.stage) {
    case 3:
      drawStar(p, kind, () => drawLast(p, strong, () => _body(p, grown)));
    case 2:
      drawLast(p, kind, () => _body(p, grown));
    default:
      _body(p, kind);
  }
  canvas.restore();
  if (mood == ZotMood.tired) {
    for (var i = 0; i < 3; i++) {
      final t = (time / kZotLoop + i / 3) % 1;
      _snore(canvas, foot + Offset((faceLeft ? -1 : 1) * size * (0.5 + t * 0.5), -size * (1.9 + t * 0.7)), size * (0.12 + t * 0.1), sin(t * pi));
    }
  }
}

void _body(ZotPen p, ZotKind kind) {
  switch (kind) {
    case ZotKind.loewi:
      drawLoewi(p);
    case ZotKind.pusteloew:
      drawPusteloew(p);
    case ZotKind.erbsi:
      drawErbsi(p);
    case ZotKind.erbsenbande:
      drawErbsenbande(p);
    case ZotKind.moosel:
      drawMoosel(p);
    case ZotKind.moosbart:
      drawMoosbart(p);
    case ZotKind.fackli:
      drawFackli(p);
    case ZotKind.fackelfalter:
      drawFackelfalter(p);
    case ZotKind.pfuetzel:
      drawPfuetzel(p);
    case ZotKind.regenriese:
      drawRegenriese(p);
    case ZotKind.russel:
      drawRussel(p);
    case ZotKind.rauchbaer:
      drawRauchbaer(p);
    case ZotKind.blubbi:
      drawBlubbi(p);
    case ZotKind.blubberwal:
      drawBlubberwal(p);
    case ZotKind.eimerich:
      drawEimerich(p);
    case ZotKind.burgkrabbe:
      drawBurgkrabbe(p);
    case ZotKind.quietschi:
      drawQuietschi(p);
    case ZotKind.kaeptn:
      drawKaeptn(p);
    case ZotKind.ananasel:
      drawAnanasel(p);
    case ZotKind.ananashorn:
      drawAnanashorn(p);
    case ZotKind.poppel:
      drawPoppel(p);
    case ZotKind.popcorno:
      drawPopcorno(p);
    case ZotKind.glimmi:
      drawGlimmi(p);
    case ZotKind.glutbrocken:
      drawGlutbrocken(p);
    case ZotKind.zuendli:
      drawZuendli(p);
    case ZotKind.flammeise:
      drawFlammeise(p);
    case ZotKind.radi:
      drawRadi(p);
    case ZotKind.radieska:
      drawRadieska(p);
    case ZotKind.qualli:
      drawQualli(p);
    case ZotKind.quallala:
      drawQuallala(p);
    case ZotKind.birni:
      drawBirni(p);
    case ZotKind.laterno:
      drawLaterno(p);
    case ZotKind.wolki:
      drawWolki(p);
    case ZotKind.grummelwolk:
      drawGrummelwolk(p);
    case ZotKind.kribbli:
      drawKribbli(p);
    case ZotKind.kribbelaal:
      drawKribbelaal(p);
    case ZotKind.sumsi:
      drawSumsi(p);
    case ZotKind.brummblitz:
      drawBrummblitz(p);
    case ZotKind.flatti:
      drawFlatti(p);
    case ZotKind.sturmdrachen:
      drawSturmdrachen(p);
    case ZotKind.schnecki:
      drawSchnecki(p);
    case ZotKind.kristallschneck:
      drawKristallschneck(p);
    case ZotKind.buddli:
      drawBuddli(p);
    case ZotKind.bohrwurf:
      drawBohrwurf(p);
    case ZotKind.boeckli:
      drawBoeckli(p);
    case ZotKind.steinbock:
      drawSteinbock(p);
    case ZotKind.schluepfi:
      drawSchluepfi(p);
    case ZotKind.stampfosaurus:
      drawStampfosaurus(p);
    case ZotKind.juwelchen:
      drawJuwelchen(p);
    case ZotKind.diamanto:
      drawDiamanto(p);
    default:
      break; // the last ones are drawn from these
  }
}

void _snore(Canvas canvas, Offset o, double r, double alpha) {
  final z = Path()..moveTo(o.dx - r, o.dy - r)..lineTo(o.dx + r, o.dy - r)..lineTo(o.dx - r, o.dy + r)..lineTo(o.dx + r, o.dy + r);
  canvas.drawPath(z, line(kInk.withValues(alpha: alpha), r * 0.9));
  canvas.drawPath(z, line(Colors.white.withValues(alpha: alpha), r * 0.42));
}

/// Middle and size of the head, for faces on buttons.
const _heads = <ZotKind, (double, double, double)>{
  ZotKind.loewi: (0.16, -0.18, 0.8),
  ZotKind.pusteloew: (0.27, -0.32, 0.78),
  ZotKind.erbsi: (0.1, 0.06, 0.84),
  ZotKind.erbsenbande: (0, -0.42, 0.72),
  ZotKind.moosel: (0.22, -0.14, 0.78),
  ZotKind.moosbart: (0.42, -0.3, 0.86),
  ZotKind.fackli: (0.42, -0.06, 0.68),
  ZotKind.fackelfalter: (0.02, -0.2, 0.66),
  ZotKind.pfuetzel: (0.1, 0.06, 0.9),
  ZotKind.regenriese: (0.08, -0.5, 0.88),
  ZotKind.russel: (0.06, -0.2, 0.78),
  ZotKind.rauchbaer: (0.12, -0.62, 0.82),
  ZotKind.blubbi: (0.1, 0, 0.9),
  ZotKind.blubberwal: (0.4, 0.12, 0.86),
  ZotKind.eimerich: (0.04, 0.3, 0.84),
  ZotKind.burgkrabbe: (0.05, 0.3, 0.94),
  ZotKind.quietschi: (0.32, -0.3, 0.78),
  ZotKind.kaeptn: (0.32, -0.5, 0.92),
  ZotKind.ananasel: (0.28, -0.16, 0.8),
  ZotKind.ananashorn: (0.56, -0.12, 0.84),
  ZotKind.poppel: (0.06, 0.02, 0.86),
  ZotKind.popcorno: (0.06, -0.16, 0.86),
  ZotKind.glimmi: (0.04, 0.08, 0.86),
  ZotKind.glutbrocken: (0.08, -0.66, 0.74),
  ZotKind.zuendli: (0.42, -0.04, 0.72),
  ZotKind.flammeise: (0.38, -0.36, 0.86),
  ZotKind.radi: (0.05, -0.04, 0.82),
  ZotKind.radieska: (0.06, -0.32, 0.9),
  ZotKind.qualli: (0.04, -0.04, 0.84),
  ZotKind.quallala: (0.05, -0.2, 1.02),
  ZotKind.birni: (0.04, -0.2, 0.9),
  ZotKind.laterno: (0.05, -0.2, 0.95),
  ZotKind.wolki: (0.04, -0.1, 0.88),
  ZotKind.grummelwolk: (0.06, -0.3, 1.05),
  ZotKind.kribbli: (0.18, -0.16, 0.78),
  ZotKind.kribbelaal: (0.38, -0.5, 0.95),
  ZotKind.sumsi: (0.36, -0.08, 0.76),
  ZotKind.brummblitz: (0.5, -0.38, 0.92),
  ZotKind.flatti: (0.1, -0.12, 0.76),
  ZotKind.sturmdrachen: (0.2, -0.36, 0.84),
  ZotKind.schnecki: (0.46, 0.06, 0.72),
  ZotKind.kristallschneck: (0.68, -0.1, 0.86),
  ZotKind.buddli: (0.06, -0.14, 0.84),
  ZotKind.bohrwurf: (0.06, -0.34, 0.98),
  ZotKind.boeckli: (0.4, -0.14, 0.78),
  ZotKind.steinbock: (0.52, -0.46, 0.98),
  ZotKind.schluepfi: (0.14, -0.26, 0.82),
  ZotKind.stampfosaurus: (0.56, -0.32, 0.98),
  ZotKind.juwelchen: (0.04, -0.02, 0.9),
  ZotKind.diamanto: (0.08, -0.66, 0.8),
};

/// Only the face, inside a round frame of radius [r].
void drawZotFace(Canvas canvas, ZotKind kind, Offset o, double r, {double time = 0.5, ZotMood mood = ZotMood.normal, Color? back}) {
  final last = kind.stage >= 2;
  final (x, y0, head0) = _heads[last ? kind.small.next : kind]!;
  // Room for the crown
  final y = y0 - (last ? 0.2 : 0), head = head0 * (last ? 1.22 : 1);
  final rect = Rect.fromCircle(center: o, radius: r), c = back ?? tint(kind.element.color, 0.55);
  canvas.drawOval(rect, vertical(rect, tint(c, 0.5), c));
  canvas.save();
  canvas.clipPath(Path()..addOval(rect));
  final size = r / head * 0.96;
  drawZot(canvas, kind, o + Offset(-x * size, (1 - y) * size), size, time: time, mood: mood, shadow: false);
  canvas.restore();
  canvas.drawOval(rect, line(Colors.white, r * 0.13));
  canvas.drawOval(rect.inflate(r * 0.07), line(shade(kind.element.color, 0.4), r * 0.05));
}
