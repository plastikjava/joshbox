import 'dart:math';
import 'package:flutter/material.dart';
import 'zot_brush.dart';

/// White glove that shows where to tap. The finger points at [tip];
/// [press] from 0 to 1 pushes down.
void drawHand(Canvas canvas, Offset tip, double size, double press) {
  if (press > 0.5) {
    final k = (press - 0.5) * 2;
    canvas.drawCircle(tip, size * (0.25 + k * 0.45), line(Colors.white.withValues(alpha: 1 - k * 0.6), size * 0.09));
  }
  canvas.save();
  canvas.translate(tip.dx + (1 - press) * size * 0.25, tip.dy + (1 - press) * size * 0.3);
  canvas.rotate(-0.42);
  canvas.scale(size);
  final glove = Path()
    ..moveTo(-0.13, 0.14)
    ..cubicTo(-0.13, -0.04, 0.15, -0.04, 0.15, 0.14)
    ..lineTo(0.16, 0.6)
    ..cubicTo(0.2, 0.5, 0.42, 0.5, 0.43, 0.66)
    ..cubicTo(0.48, 0.58, 0.68, 0.6, 0.68, 0.76)
    ..cubicTo(0.74, 0.7, 0.9, 0.74, 0.9, 0.9)
    ..cubicTo(0.92, 1.25, 0.8, 1.35, 0.72, 1.5)
    ..lineTo(0.02, 1.5)
    ..cubicTo(-0.1, 1.3, -0.4, 1.12, -0.44, 0.94)
    ..cubicTo(-0.44, 0.78, -0.26, 0.76, -0.13, 0.94)
    ..close();
  canvas.drawPath(glove.shift(const Offset(0.05, 0.08)), fill(const Color(0x55201038)));
  canvas.drawPath(glove, fill(Colors.white));
  canvas.drawPath(glove, line(kInk, 0.075));
  for (final (x, y) in const [(0.16, 0.6), (0.43, 0.66), (0.68, 0.78)]) {
    canvas.drawLine(Offset(x, y), Offset(x, y + 0.24), line(kInk, 0.055));
  }
  bar(canvas, const Rect.fromLTRB(-0.04, 1.46, 0.78, 1.74), 0.08, const Color(0xFF3E9BF0), edge: 0.07);
  canvas.restore();
}

/// Movement of the hand over time: down, hold, up.
double handPress(double time) {
  final t = time % 1.3;
  return t < 0.35 ? 0 : (t < 0.6 ? Curves.easeIn.transform((t - 0.35) / 0.25) : (t < 0.9 ? 1 : max(0, 1 - (t - 0.9) / 0.25)));
}
