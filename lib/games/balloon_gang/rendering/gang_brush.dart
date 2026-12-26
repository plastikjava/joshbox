import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';

/// Shared drawing tools: everything looks round and lit from the upper left.
///
/// Paints are kept because creating a gradient for every part in every frame
/// is slow. Animations therefore move the canvas and not the coordinates.
final Map<Object, Paint> _paints = {};

Paint _keep(Object key, Paint Function() create) {
  if (_paints.length > 4000) _paints.clear();
  return _paints[key] ??= create();
}

const kGangInk = Color(0xFF3A2A55);

Color shade(Color c, double k) => Color.lerp(c, const Color(0xFF2B1546), k)!.withValues(alpha: c.a);
Color tint(Color c, double k) => Color.lerp(c, const Color(0xFFFFFBEA), k)!.withValues(alpha: c.a);

Paint fill(Color c) => _keep(c, () => Paint()..color = c);

Paint line(Color c, double w) => _keep((c, w), () => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round);

/// Light from the upper left on a round body.
Paint glossy(Rect r, Color c) => _keep((r, c), () => Paint()
  ..shader = ui.Gradient.radial(
    Offset(r.left + r.width * 0.34, r.top + r.height * 0.26),
    max(r.width, r.height) * 0.82,
    [tint(c, 0.5), c, shade(c, 0.34)],
    const [0, 0.45, 1],
  ));

Paint vertical(Rect r, Color top, Color bottom) => _keep((r, top, bottom), () => Paint()
  ..shader = ui.Gradient.linear(r.topCenter, r.bottomCenter, [top, bottom]));

/// Soft spot that fades out, used for glows and shadows.
void glow(Canvas canvas, Offset o, double rx, double ry, Color c) {
  canvas.save();
  canvas.translate(o.dx, o.dy);
  canvas.scale(rx, ry);
  canvas.drawCircle(
    Offset.zero, 1,
    _keep(('glow', c), () => Paint()
      ..shader = ui.Gradient.radial(Offset.zero, 1, [c, c.withValues(alpha: c.a * 0.55), c.withValues(alpha: 0)], const [0, 0.5, 1])),
  );
  canvas.restore();
}

void ball(Canvas canvas, double x, double y, double rx, double ry, Color c, {double edge = 0.06}) {
  final r = Rect.fromCenter(center: Offset(x, y), width: rx * 2, height: ry * 2);
  canvas.drawOval(r, glossy(r, c));
  if (edge > 0) canvas.drawOval(r, line(shade(c, 0.62), edge));
}

void solid(Canvas canvas, Path path, Color c, {double edge = 0.06}) {
  canvas.drawPath(path, glossy(path.getBounds(), c));
  if (edge > 0) canvas.drawPath(path, line(shade(c, 0.62), edge));
}

void bar(Canvas canvas, Rect r, double radius, Color c, {double edge = 0.06}) =>
    solid(canvas, Path()..addRRect(RRect.fromRectAndRadius(r, Radius.circular(radius))), c, edge: edge);

/// White spot of light on something shiny.
void shine(Canvas canvas, double x, double y, double rx, double ry, [double angle = -0.6, double alpha = 0.75]) {
  canvas.save();
  canvas.translate(x, y);
  canvas.rotate(angle);
  canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: rx * 2, height: ry * 2), fill(Colors.white.withValues(alpha: alpha)));
  canvas.restore();
}

Path polygon(List<Offset> points) => Path()..addPolygon(points, true);

Path starPath(Offset c, double r, {int points = 5, double inner = 0.5, double turn = 0}) => polygon([
      for (var i = 0; i < points * 2; i++) c + Offset.fromDirection(-pi / 2 + turn + i * pi / points, i.isEven ? r : r * inner),
    ]);

/// Draws around a turned and scaled origin.
void at(Canvas canvas, double x, double y, void Function() draw, {double turn = 0, double sx = 1, double? sy}) {
  canvas.save();
  canvas.translate(x, y);
  if (turn != 0) canvas.rotate(turn);
  if (sx != 1 || sy != null) canvas.scale(sx, sy ?? sx);
  draw();
  canvas.restore();
}

/// Six-armed ice crystal around the origin.
void snowflake(Canvas canvas, double r, Color c, double w) {
  for (var i = 0; i < 6; i++) {
    final d = Offset.fromDirection(i * pi / 3, r);
    canvas.drawLine(Offset.zero, d, line(c, w));
    for (final side in const [-0.7, 0.7]) {
      canvas.drawLine(d * 0.6, d * 0.6 + Offset.fromDirection(i * pi / 3 + side, r * 0.32), line(c, w));
    }
  }
}

void iceShard(Canvas canvas, double x, double y, double h, double lean, [Color c = const Color(0xFF8FE3FF)]) {
  final w = h * 0.26;
  final tip = Offset(x + lean, y - h);
  canvas.drawPath(polygon([Offset(x - w, y), tip, Offset(x, y)]), fill(tint(c, 0.75)));
  canvas.drawPath(polygon([Offset(x, y), tip, Offset(x + w, y)]), fill(shade(c, 0.18)));
  canvas.drawPath(polygon([Offset(x - w, y), tip, Offset(x + w, y)]), line(shade(c, 0.55), 0.035));
}
