import 'dart:math';
import 'package:flutter/material.dart';
import 'zot_brush.dart';

/// Picture buttons and signs. All fit into a circle of radius 1 around the origin.
void pawSign(Canvas c) {
  solid(c, starPath(const Offset(0.02, 0), 1.02, points: 9, inner: 0.72), const Color(0xFFFFD23E), edge: 0.06);
  const pad = Color(0xFF7A4323);
  ball(c, 0, 0.2, 0.36, 0.29, pad, edge: 0);
  for (final (x, y) in const [(-0.4, -0.08), (-0.15, -0.34), (0.15, -0.34), (0.4, -0.08)]) {
    ball(c, x, y, 0.13, 0.17, pad, edge: 0);
  }
}

void soapBubble(Canvas c, Offset o, double r, double time) => at(c, o.dx, o.dy, () {
      final wob = sin(time * 4) * 0.03;
      final rect = Rect.fromCenter(center: Offset.zero, width: 2 + wob, height: 2 - wob);
      c.drawOval(rect, Paint()..shader = const RadialGradient(colors: [Color(0x22FFFFFF), Color(0x33BFEFFF), Color(0xAA7FD4FF), Color(0xCCE59CFF)], stops: [0, 0.6, 0.88, 1]).createShader(rect));
      c.drawArc(rect.deflate(0.1), 0.3, 1.1, false, line(const Color(0xAAFFE27A), 0.08));
      c.drawArc(rect.deflate(0.1), 2.2, 0.9, false, line(const Color(0xAAFF9AD5), 0.08));
      c.drawOval(rect, line(const Color(0xEEFFFFFF), 0.06));
      shine(c, -0.42, -0.48, 0.3, 0.14, -0.7, 0.95);
      c.drawCircle(const Offset(0.5, 0.5), 0.09, fill(const Color(0xDDFFFFFF)));
    }, sx: r);

void heart(Canvas c, Offset o, double r, [Color col = const Color(0xFFFF4B6B)]) => at(c, o.dx, o.dy, () {
      solid(c, Path()..moveTo(0, 0.85)..cubicTo(-1.5, -0.1, -0.8, -1.15, 0, -0.4)..cubicTo(0.8, -1.15, 1.5, -0.1, 0, 0.85)..close(), col, edge: 0.13);
      shine(c, -0.42, -0.36, 0.17, 0.11);
    }, sx: r);

/// A running shoe with wind behind it: get away from here.
void shoeSign(Canvas c) {
  for (final (y, l) in const [(-0.3, 0.36), (0.02, 0.5), (0.34, 0.3)]) {
    c.drawLine(Offset(-0.95, y), Offset(-0.95 + l, y), line(Colors.white, 0.11));
  }
  at(c, 0.16, 0.05, () {
    solid(c, Path()..moveTo(-0.5, -0.5)..lineTo(-0.04, -0.52)..cubicTo(0.06, -0.2, 0.3, -0.12, 0.56, -0.06)..cubicTo(0.82, 0.02, 0.8, 0.3, 0.72, 0.34)..lineTo(-0.52, 0.34)..close(), const Color(0xFFF0483F), edge: 0.08);
    bar(c, const Rect.fromLTRB(-0.58, 0.26, 0.8, 0.46), 0.1, Colors.white, edge: 0.07);
    for (final x in const [0.02, 0.18]) {
      c.drawLine(Offset(x, -0.24 + x * 0.6), Offset(x + 0.18, -0.36 + x * 0.6), line(Colors.white, 0.08));
    }
  }, turn: -0.18);
}

/// Thick rounded button with a dark lower edge. [press] from 0 to 1.
void paintButton(Canvas c, Rect r, Color col, {double press = 0, bool enabled = true}) {
  final base = enabled ? col : const Color(0xFF9AA0AE), rad = Radius.circular(r.shortestSide * 0.26), h = r.height * 0.075;
  c.drawRRect(RRect.fromRectAndRadius(r.shift(Offset(0, h)), rad), fill(shade(base, 0.55)));
  final top = r.shift(Offset(0, h * press));
  c.drawRRect(RRect.fromRectAndRadius(top, rad), vertical(top, tint(base, 0.42), base));
  c.drawRRect(RRect.fromRectAndRadius(top.deflate(r.width * 0.035), rad * 0.86), line(tint(base, 0.6), r.width * 0.028));
}

void paintButtonGlow(Canvas c, Rect r) => c.drawRRect(
      RRect.fromRectAndRadius(r.inflate(r.width * 0.05), Radius.circular(r.shortestSide * 0.26)),
      Paint()
        ..color = const Color(0xFFFFF3A0)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r.width * 0.09),
    );
