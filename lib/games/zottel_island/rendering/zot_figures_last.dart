import 'dart:math';
import 'package:flutter/material.dart';
import '../models/zot_species.dart';
import 'zot_brush.dart';
import 'zot_figures_storm.dart' show boltShape;
import 'zot_pen.dart';

/// The last step of every figure: the grown one with everything it dreams of.
/// [body] draws the grown one.
void drawLast(ZotPen p, ZotKind kind, void Function() body) {
  final c = p.canvas, t = p.time, beat = p.punch;
  glow(c, const Offset(0, -0.2), 1.75, 1.75, tint(kind.element.color, 0.45).withValues(alpha: 0.55 + p.wave(2) * 0.08));
  switch (kind) {
    case ZotKind.sturmloewe:
      for (final s in const [-1.0, 1.0]) {
        _wing(c, 0.1 + s * 0.35, -0.15, s, 1.35, const [Color(0xFFE9FBFF), Color(0xFFBDE9F5), Color(0xFF8CCBE8)], p.wave(4) * 0.1 + beat * 0.35);
      }
      body();
      _swirl(c, const Offset(-0.95, 0.62), 0.42, t, const Color(0xFFBFF0FF));
      _swirl(c, const Offset(1.15, 0.72), 0.34, t + 1, const Color(0xFFBFF0FF));
      _bolt(c, -1.15, -1.25, 0.5, -0.3, sin(t * 6) > -0.2);
      _bolt(c, 1.45, -1.3, 0.45, 0.35, sin(t * 6 + 2) > -0.2);
      _crown(c, 0.27, -1.0, 0.44, const Color(0xFF6FE0C0), turn: 0.06);
    case ZotKind.erbsenkoenig:
      _cape(c, p, 0, -0.4, 1.3, const Color(0xFFD8344A));
      body();
      _crown(c, 0, -1.02, 0.5, const Color(0xFF7FD63F));
      _staff(c, p, 1.32, 0.95, 1.75, () => ball(c, 0, 0, 0.2, 0.2, const Color(0xFF9BE35C), edge: 0.05));
    case ZotKind.waldfuerst:
      for (final s in const [-1.0, 1.0]) {
        _antler(c, 0.42 + s * 0.4, -0.85, s, p.wave(2) * 0.03);
      }
      body();
      for (final (i, x) in const [-0.75, -0.35, 0.05].indexed) {
        mushroom(c, x, -0.42 - i * 0.12, 0.24, const [Color(0xFFF0483F), Color(0xFFFFB82E), Color(0xFF9B6BFF)][i], -0.3 + i * 0.15);
      }
      for (var i = 0; i < 7; i++) {
        final a = -pi + i * pi / 6;
        daisy(c, 0.42 + cos(a) * 0.6, -0.72 + sin(a) * 0.3, 0.15, const [Colors.white, Color(0xFFFFB3D1), Color(0xFFFFE25E)][i % 3]);
      }
      _fireflies(c, p, const Color(0xFFE8FF8A));
    case ZotKind.sonnenfalter:
      at(c, 0, -0.35, () {
        for (var i = 0; i < 16; i++) {
          at(c, 0, 0, () => solid(c, polygon([const Offset(-0.16, -0.95), const Offset(0.16, -0.95), Offset(0, i.isEven ? -1.62 : -1.36)]), i.isEven ? const Color(0xFFFFC62E) : const Color(0xFFFF8A2E), edge: 0.04), turn: i * pi / 8);
        }
        c.drawCircle(Offset.zero, 1.05, fill(const Color(0xFFFFE98A)));
        c.drawCircle(Offset.zero, 1.05, line(const Color(0xFFE08A1E), 0.05));
      }, turn: p.wave(2) * 0.08);
      body();
      _crown(c, 0.02, -0.82, 0.36, const Color(0xFFFF5A3A));
      _embers(c, p);
    case ZotKind.wolkenkoenig:
      for (final (i, col) in const [Color(0xFFFF6B6B), Color(0xFFFFB84D), Color(0xFFFFE25E), Color(0xFF7FD657), Color(0xFF55B8FF), Color(0xFFB07BFF)].indexed) {
        c.drawArc(Rect.fromCircle(center: const Offset(0, 0.2), radius: 1.68 - i * 0.12), pi + 0.12, pi - 0.24, false, line(col, 0.13));
      }
      body();
      _bolt(c, -1.25, 0.1, 0.6, -0.15, sin(t * 6) > -0.4);
      _bolt(c, 1.35, 0.15, 0.6, 0.15, sin(t * 6 + 3) > -0.4);
      _crown(c, 0.06, -1.22, 0.52, const Color(0xFF55B8FF));
    case ZotKind.vulkanbaer:
      for (final (x, h, a) in const [(-0.95, 0.75, -0.75), (-0.75, 1.0, -0.45), (0.95, 0.75, 0.75), (0.78, 1.0, 0.45)]) {
        at(c, x * 0.75, -0.25, () => solid(c, polygon([const Offset(-0.24, 0.1), const Offset(0.24, 0.1), Offset(0.05, -h)]), const Color(0xFF5A4660), edge: 0.06), turn: a);
        flame(c, x * 0.75 + sin(a) * h, -0.25 - cos(a) * h + 0.12, 0.5, t + x, turn: a * 0.4);
      }
      body();
      _cracks(c, const [Offset(-0.45, 0.25), Offset(0.5, 0.35)], p);
      for (final (x, h) in const [(-0.18, 0.5), (0.12, 0.72), (0.4, 0.5)]) {
        flame(c, x, -1.2, h, t + x * 4, turn: (x - 0.1) * 0.5);
      }
    case ZotKind.himmelswal:
      for (final s in const [-1.0, 1.0]) {
        _wing(c, -0.1 + s * 0.25, -0.1, s, 1.4, const [Color(0xFFFFFFFF), Color(0xFFD9E4FF), Color(0xFFB3B8FF)], p.wave(2) * 0.14 + beat * 0.3);
      }
      body();
      for (final (i, (x, y)) in const [(-0.75, 0.05), (-0.4, 0.42), (-0.55, -0.3), (0.05, 0.62)].indexed) {
        solid(c, starPath(Offset(x, y), 0.11 + sin(t * 4 + i) * 0.02), const Color(0xFFFFE98A), edge: 0.025);
      }
      final moon = Path.combine(PathOperation.difference, Path()..addOval(Rect.fromCircle(center: const Offset(0.8, -1.12), radius: 0.36)), Path()..addOval(Rect.fromCircle(center: const Offset(0.97, -1.22), radius: 0.32)));
      solid(c, moon, const Color(0xFFFFE25E), edge: 0.05);
      _orbit(c, p, (i) => c.drawPath(starPath(Offset.zero, 0.13), fill(const Color(0xFFFFF3A8))));
    case ZotKind.schlosskrabbe:
      for (final (x, h, col) in const [(-0.82, 1.45, Color(0xFFFF7AA8)), (0.9, 1.45, Color(0xFF6FB8FF)), (0.04, 1.9, Color(0xFFFFC62E))]) {
        _tower(c, x, 0.1, h, col, p.wave(4, x));
      }
      body();
      for (final (x, col) in const [(-0.5, Color(0xFFFF5A7A)), (0.05, Color(0xFF55C8FF)), (0.6, Color(0xFF7BE05A))]) {
        _gem(c, x, 0.82, 0.13, col);
      }
    case ZotKind.admiral:
      at(c, 0.1, -0.35, () {
        for (var i = 0; i < 8; i++) {
          at(c, 0, 0, () => bar(c, const Rect.fromLTRB(-0.08, -1.55, 0.08, -0.4), 0.08, const Color(0xFFB5703A), edge: 0.05), turn: i * pi / 4);
        }
        c.drawCircle(Offset.zero, 1.15, line(const Color(0xFF6B3F1E), 0.26));
        c.drawCircle(Offset.zero, 1.15, line(const Color(0xFFD9924E), 0.16));
      }, turn: p.wave(2) * 0.15 + beat * 0.8);
      body();
      for (final s in const [-1.0, 1.0]) {
        final x = 0.05 + s * 0.62;
        for (var i = 0; i < 4; i++) {
          c.drawLine(Offset(x - 0.15 + i * 0.1, 0.3), Offset(x - 0.17 + i * 0.11, 0.48), line(const Color(0xFFE0A21E), 0.07));
        }
        bar(c, Rect.fromLTRB(x - 0.24, 0.16, x + 0.24, 0.32), 0.08, const Color(0xFFFFD23E), edge: 0.04);
      }
      for (final (i, x) in const [-0.12, 0.14].indexed) {
        bar(c, Rect.fromLTRB(x - 0.06, 0.4, x + 0.06, 0.56), 0.01, i == 0 ? const Color(0xFFF0483F) : const Color(0xFF3E9BF0), edge: 0.02);
        solid(c, starPath(Offset(x, 0.64), 0.13), const Color(0xFFFFD23E), edge: 0.03);
      }
      _crown(c, 0.33, -1.32, 0.3, const Color(0xFF3E9BF0));
    case ZotKind.goldhorn:
      _rays(c, const Offset(0, -0.1), 1.8, const Color(0x99FFE98A), t);
      c.saveLayer(const Rect.fromLTRB(-2, -2.1, 2.4, 1.4), Paint()..colorFilter = const ColorFilter.mode(Color(0xFFFFDC72), BlendMode.modulate));
      body();
      c.restore();
      for (final (i, a) in const [-0.9, -0.55, -0.2, 0.15, 0.5].indexed) {
        leaf(c, -0.15 + i * 0.14, -0.62, 0.72 - (i - 2).abs() * 0.08, a, i.isEven ? const Color(0xFF3F9E45) : const Color(0xFF6FCB4F), wide: 0.3);
      }
      for (final (x, y, col) in const [(-0.7, 0.05, Color(0xFFFF5A7A)), (-0.35, 0.2, Color(0xFF55C8FF)), (-0.75, 0.42, Color(0xFFB07BFF))]) {
        _gem(c, x, y, 0.13, col);
      }
      _sparkle(c, p, const Color(0xFFFFF6C0));
    case ZotKind.popcornado:
      for (var i = 0; i < 6; i++) {
        final w = 1.75 - i * 0.24, y = -0.9 + i * 0.36, dx = sin(t * 4 + i * 0.8) * 0.12;
        c.drawOval(Rect.fromCenter(center: Offset(dx, y), width: w * 2, height: 0.44), fill(i.isEven ? const Color(0xAAFFB56B) : const Color(0xAAFFE0A0)));
        c.drawArc(Rect.fromCenter(center: Offset(dx, y), width: w * 2, height: 0.44), 0.2, 2.6, false, line(const Color(0xDDFFFFFF), 0.06));
      }
      body();
      for (var i = 0; i < 9; i++) {
        final a = t * 2 + i * 2 * pi / 9;
        final side = cos(a);
        if (side.abs() < 0.62) continue; // never in front of the face
        _corn(c, side * (1.25 + (i % 3) * 0.2 + beat * 0.3), -1.0 + (i % 5) * 0.4 + sin(a) * 0.16, 0.17);
      }
      _crown(c, 0.06, -0.95, 0.42, const Color(0xFFF0483F));
    case ZotKind.glutgigant:
      for (final (x, y, h, a) in const [(-0.85, -0.45, 0.95, -0.5), (-0.5, -0.6, 0.75, -0.2), (0.9, -0.45, 0.95, 0.5), (0.6, -0.6, 0.75, 0.2)]) {
        at(c, x, y, () => _crystal(c, h, const Color(0xFFFF7A2E)), turn: a);
      }
      body();
      _cracks(c, const [Offset(-0.5, 0.5), Offset(0.55, 0.5)], p);
      glow(c, const Offset(0.05, 0.12), 0.55 + beat * 0.3, 0.55 + beat * 0.3, const Color(0xDDFFD25A));
      solid(c, starPath(const Offset(0.05, 0.12), 0.26, points: 8, inner: 0.6), const Color(0xFFFFF0A0), edge: 0.04);
      flame(c, 0.08, -1.1, 0.75, t);
    case ZotKind.feuerkaiserin:
      for (final s in const [-1.0, 1.0]) {
        _wing(c, -0.1 + s * 0.12, -0.05, s, 1.35, const [Color(0xFFFFE98A), Color(0xFFFFAE3A), Color(0xFFFF5A2E)], p.wave(8) * 0.14 + beat * 0.3);
      }
      _cape(c, p, -0.35, -0.1, 0.85, const Color(0xFF8A2A8F));
      body();
      _crown(c, 0.38, -1.12, 0.46, const Color(0xFFFF2E4A), tall: true);
      _orbit(c, p, (i) => flame(c, 0, 0.15, 0.34, t + i, halo: false));
    case ZotKind.primaradi:
      at(c, 0.05, -0.3, () {
        for (final (r, n, col) in const [(1.5, 13, Color(0xFFFF9CC8)), (1.25, 11, Color(0xFFFFC2DE)), (1.0, 9, Color(0xFFFFE3F0))]) {
          for (var i = 0; i < n; i++) {
            at(c, 0, 0, () => solid(c, Path()..moveTo(0, 0)..cubicTo(-0.34, -r * 0.5, -0.26, -r, 0, -r)..cubicTo(0.26, -r, 0.34, -r * 0.5, 0, 0)..close(), col, edge: 0.035), turn: i * 2 * pi / n);
          }
        }
      }, turn: p.wave(2) * 0.1 + beat * 1.2, sx: 1, sy: 0.86);
      body();
      _ribbon(c, p, -0.9, const Color(0xFFFF5A9A));
      _ribbon(c, p, 1.05, const Color(0xFF9B6BFF));
      _crown(c, 0.06, -0.98, 0.4, const Color(0xFFFF6FB0));
      _sparkle(c, p, Colors.white);
    case ZotKind.quallissima:
      _rays(c, const Offset(0, -0.3), 1.8, const Color(0x88F5C8FF), t);
      final wave = Path()..moveTo(-1.75, -0.2);
      for (var x = -1.75; x < 1.75; x += 0.5) {
        wave.quadraticBezierTo(x + 0.25, -0.2 + sin(t * 2 + x * 2) * 0.35, x + 0.5, -0.2);
      }
      for (final (i, col) in const [Color(0xFFFF8AC4), Color(0xFFFFE25E), Color(0xFF7FE0FF)].indexed) {
        c.drawPath(wave.shift(Offset(0, i * 0.18 - 0.7)), line(col, 0.07));
      }
      body();
      _crown(c, 0.05, -1.08, 0.5, const Color(0xFFB07BFF), pearls: true);
      _orbit(c, p, (i) => _note(c, const [Color(0xFFFF6FB0), Color(0xFF6C7BE8), Color(0xFFFFB82E)][i % 3]));
    case ZotKind.leuchtturmo:
      // The light turns around him
      for (final s in const [-1.0, 1.0]) {
        at(c, 0, -1.2, () => c.drawPath(polygon([Offset.zero, Offset(s * 1.7, -0.42), Offset(s * 1.7, 0.42)]), fill(Color.fromRGBO(255, 243, 150, 0.45 + p.wave(2, s) * 0.25))), turn: p.wave(2) * 0.2);
      }
      for (var i = 0; i < 5; i++) {
        solid(c, polygon([Offset(-1.15 + i * 0.02, 0.98 - i * 0.2), Offset(1.15 - i * 0.02, 0.98 - i * 0.2), Offset(1.1 - i * 0.03, 0.78 - i * 0.2), Offset(-1.1 + i * 0.03, 0.78 - i * 0.2)]), i.isEven ? const Color(0xFFF0483F) : Colors.white, edge: 0.05);
      }
      body();
      _swirl(c, const Offset(-1.2, 0.86), 0.36, t, const Color(0xFF8FE0FF));
      _swirl(c, const Offset(1.25, 0.86), 0.36, t + 1, const Color(0xFF8FE0FF));
      _crown(c, 0, -1.3, 0.42, const Color(0xFF55B8FF));
    case ZotKind.gewitterich:
      for (final (i, (x, y, r)) in const [(-1.15, -0.75, 0.5), (1.15, -0.75, 0.5), (0.0, -1.3, 0.6)].indexed) {
        solid(c, fluff(r, r * 0.7, 8, bump: 0.22).shift(Offset(x + p.wave(2, i * 2.0) * 0.06, y)), const Color(0xFF4F5894), edge: 0.06);
      }
      body();
      for (final (x, y, h, a) in const [(-1.5, -0.1, 0.72, 0.3), (1.5, -0.1, 0.72, -0.3), (-0.95, -1.45, 0.5, -0.4), (0.95, -1.45, 0.5, 0.4)]) {
        _bolt(c, x, y, h, a, sin(t * 6 + x * 3) > -0.5);
      }
      _crown(c, 0.06, -1.2, 0.5, const Color(0xFFFFE25E), tall: true);
    case ZotKind.donneraal:
      _rays(c, const Offset(0.2, -0.3), 1.8, const Color(0x77FFF3A0), t);
      for (final s in const [-1.0, 1.0]) {
        _wing(c, 0.25 + s * 0.3, -0.05, s, 1.35, const [Color(0xFFFFF6B0), Color(0xFF7FF0DC), Color(0xFF2FB8C8)], p.wave(4) * 0.12 + beat * 0.35);
      }
      body();
      _orbit(c, p, (i) => at(c, 0, 0, () => boltShape(c), sx: 0.18, turn: i * 0.7));
      _crown(c, 0.32, -1.2, 0.42, const Color(0xFFFF6B6B));
    case ZotKind.blitzkoenigin:
      _cape(c, p, 0.0, 0.0, 1.05, const Color(0xFF7A3FB0));
      body();
      // A comb of honey as a halo
      for (var i = 0; i < 5; i++) {
        final a = -pi * 0.86 + i * pi * 0.18, o = Offset(0.42 + cos(a) * 1.05, -0.5 + sin(a) * 0.98);
        solid(c, polygon([for (var k = 0; k < 6; k++) o + Offset.fromDirection(k * pi / 3 + pi / 6, 0.2)]), const Color(0xFFFFB82E), edge: 0.045);
      }
      _crown(c, 0.46, -1.1, 0.46, const Color(0xFFB07BFF), pearls: true);
      _staff(c, p, 1.3, 0.95, 1.35, () => at(c, 0, 0, () => boltShape(c), sx: 0.32));
      _sparkle(c, p, const Color(0xFFFFF3A8));
    case ZotKind.gewitterdrache:
      for (final (i, col) in const [Color(0xFFFF6B6B), Color(0xFFFFC62E), Color(0xFF7FD657), Color(0xFF55B8FF)].indexed) {
        c.drawPath(Path()..moveTo(-1.8, 0.6 + i * 0.11)..cubicTo(-1.0, -0.2 + i * 0.11 + p.wave(2) * 0.1, -0.6, 1.0 + i * 0.09, 0.2, 0.62 + i * 0.08), line(col, 0.12));
      }
      for (final s in const [-1.0, 1.0]) {
        _wing(c, s * 0.3, -0.1, s, 1.6, const [Color(0xFFFFF0A0), Color(0xFFFFB12E), Color(0xFFF0603A)], p.wave(4) * 0.1 + beat * 0.3);
      }
      body();
      _bolt(c, -1.3, 0.35, 0.6, -0.3, sin(t * 6) > -0.4);
      _bolt(c, 1.35, 0.35, 0.6, 0.3, sin(t * 6 + 3) > -0.4);
      _crown(c, 0.16, -1.0, 0.42, const Color(0xFF55C8FF));
    case ZotKind.palastschneck:
      for (final (x, h, col) in const [(-1.15, 1.35, Color(0xFFB07BFF)), (0.24, 1.35, Color(0xFF6FC0FF)), (-0.44, 1.75, Color(0xFFFF7AB8))]) {
        _tower(c, x, 0.05, h, col, p.wave(4, x));
      }
      body();
      for (final (x, col) in const [(-1.0, Color(0xFFFF5A7A)), (-0.2, Color(0xFF55C8FF))]) {
        _gem(c, x, 0.88, 0.13, col);
      }
      _crown(c, 0.7, -0.68, 0.36, const Color(0xFFB07BFF));
      _sparkle(c, p, Colors.white);
    case ZotKind.tunnelkoenig:
      _cape(c, p, 0, -0.3, 1.25, const Color(0xFFB0432E));
      for (final (x, h, a, col) in const [(-0.9, 0.8, -0.5, Color(0xFFFFC62E)), (0.95, 0.8, 0.5, Color(0xFF7FC8FF)), (-0.6, 1.0, -0.25, Color(0xFFFF8AB8))]) {
        at(c, x, -0.5, () => _crystal(c, h, col), turn: a);
      }
      body();
      _crown(c, 0.02, -1.22, 0.44, const Color(0xFFF0483F));
      for (final (x, col) in const [(-0.5, Color(0xFFFF5A7A)), (0.56, Color(0xFF7BE05A))]) {
        _gem(c, x, 0.52, 0.11, col);
      }
    case ZotKind.gipfelbock:
      // Snowy peaks on his back
      for (final (x, y, h) in const [(-1.05, 0.05, 0.95), (-0.12, 0.0, 0.9), (-0.6, 0.0, 1.45)]) {
        solid(c, polygon([Offset(x - h * 0.45, y), Offset(x, y - h), Offset(x + h * 0.45, y)]), const Color(0xFF7F88A8), edge: 0.06);
        solid(c, polygon([Offset(x - h * 0.17, y - h * 0.62), Offset(x, y - h), Offset(x + h * 0.17, y - h * 0.62), Offset(x + h * 0.05, y - h * 0.52), Offset(x - h * 0.06, y - h * 0.6)]), Colors.white, edge: 0.035);
      }
      body();
      for (var i = 0; i < 7; i++) {
        final k = (t / kZotLoop + i / 7) % 1;
        c.drawCircle(Offset(sin(i * 2.3) * 1.5 + sin(k * 6) * 0.1, -1.5 + k * 2.3), 0.055, fill(Colors.white));
      }
      _crown(c, 0.54, -1.08, 0.36, const Color(0xFF7FC8FF));
    case ZotKind.koenigsosaurus:
      _cape(c, p, -0.2, -0.2, 1.3, const Color(0xFFD8344A));
      for (final (x, h, a) in const [(-1.15, 0.7, -0.6), (-0.8, 0.95, -0.35), (-0.4, 0.8, -0.1)]) {
        at(c, x, -0.1, () => _crystal(c, h, const Color(0xFFFF9A3A)), turn: a);
      }
      body();
      _crown(c, 0.46, -1.24, 0.5, const Color(0xFF58B947), tall: true);
      _cracks(c, const [Offset(-0.7, 0.3)], p);
    case ZotKind.schatzwaechter:
      _rays(c, const Offset(0, -0.2), 1.8, const Color(0x88FFF0A0), t);
      for (final (x, h, a, col) in const [(-0.85, 1.05, -0.6, Color(0xFFFFC62E)), (0.85, 1.05, 0.6, Color(0xFFFFC62E)), (-0.5, 1.2, -0.3, Color(0xFF7BE0A8)), (0.5, 1.2, 0.3, Color(0xFF7BE0A8))]) {
        at(c, x, -0.3, () => _crystal(c, h, col), turn: a);
      }
      body();
      _crown(c, 0.08, -1.14, 0.48, const Color(0xFFFF4F7A), pearls: true);
      _orbit(c, p, (i) => _gem(c, 0, 0, 0.13, const [Color(0xFFFF5A7A), Color(0xFF55C8FF), Color(0xFF7BE05A), Color(0xFFFFC62E), Color(0xFFB07BFF)][i]));
    default:
      body();
  }
}

/// The highest step: the strong one with the night sky in its fur, a ring of
/// light and a big star behind it.
void drawStar(ZotPen p, ZotKind kind, void Function() body) {
  final c = p.canvas, t = p.time, col = kind.element.color, all = const Rect.fromLTRB(-2, -2.3, 2.4, 1.4);
  glow(c, const Offset(0, -0.3), 1.9, 1.9, const Color(0xBB4A3FB0));
  at(c, 0, -0.35, () {
    solid(c, starPath(Offset.zero, 1.85 + p.punch * 0.1, inner: 0.62), const Color(0xFFFFD84A), edge: 0.07);
    final sky = starPath(Offset.zero, 1.56, inner: 0.62);
    c.drawPath(sky, vertical(sky.getBounds(), const Color(0xFF2B2A7A), Color.lerp(const Color(0xFF6A4FD0), col, 0.35)!));
    for (var i = 0; i < 16; i++) {
      final o = Offset.fromDirection(i * 2.4, 0.5 + i * 0.05);
      c.drawPath(starPath(o, 0.07 + 0.05 * p.wave(4, i * 1.3).abs(), points: 4, inner: 0.35), fill(Colors.white));
    }
  }, turn: p.wave(2) * 0.06);
  void ring(bool front) => at(c, 0, 0.35, () {
        final r = Rect.fromCenter(center: Offset.zero, width: 3.5, height: 0.95);
        c.drawArc(r, front ? 0 : pi, pi, false, line(shade(col, 0.45), 0.2));
        c.drawArc(r, front ? 0 : pi, pi, false, line(const Color(0xFFFFE98A), 0.12));
        for (var i = 0; i < 6; i++) {
          final a = t + i * pi / 3, y = sin(a);
          if (front != (y > 0)) continue;
          c.drawPath(starPath(Offset(cos(a) * 1.75, y * 0.475), 0.15), fill(Colors.white));
        }
      }, turn: -0.12);
  ring(false);
  c.saveLayer(all, Paint());
  body();
  c.drawRect(all, Paint()
    ..blendMode = BlendMode.srcATop
    ..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x004A3FD0), Color(0x334A3FD0), Color(0xB03A2FB0)], stops: [0.5, 0.72, 0.95]).createShader(all));
  for (var i = 0; i < 18; i++) {
    final o = Offset(sin(i * 2.4) * 1.5, 0.95 - (i * 0.37 % 1) * 0.6), k = 0.035 + 0.03 * p.wave(4, i * 1.3).abs();
    c.drawPath(starPath(o, k * 2, points: 4, inner: 0.35), Paint()..color = Colors.white..blendMode = BlendMode.srcATop);
  }
  c.restore();
  ring(true);
  _sparkle(c, p, const Color(0xFFFFF6C0));
}

/// Feathers or flames in three rows. [s] is the side it grows to.
void _wing(Canvas c, double x, double y, double s, double r, List<Color> cols, double lift) => at(c, x, y, () {
      for (final (row, col) in cols.reversed.indexed) {
        final n = 6 - row, len = r * (1 - row * 0.24);
        for (var i = 0; i < n; i++) {
          final a = 0.35 + i * (1.5 / n) + row * 0.08, l = len * (1 - i * 0.09);
          at(c, 0, 0, () => solid(c, Path()..moveTo(-0.04, 0)..cubicTo(-0.2, -l * 0.5, -0.16, -l * 0.95, 0.02, -l)..cubicTo(0.2, -l * 0.8, 0.16, -l * 0.35, 0.05, 0)..close(), col, edge: 0.035), turn: a);
        }
      }
    }, turn: -lift * s, sx: s, sy: 1);

void _crown(Canvas c, double x, double y, double r, Color gem, {double turn = 0, bool tall = false, bool pearls = false}) => at(c, x, y, () {
      final h = tall ? 1.5 : 1.05;
      solid(c, Path()..moveTo(-0.95, 0.35)..lineTo(-1.1, -h * 0.55)..lineTo(-0.5, -0.08)..lineTo(0, -h)..lineTo(0.5, -0.08)..lineTo(1.1, -h * 0.55)..lineTo(0.95, 0.35)..quadraticBezierTo(0, 0.58, -0.95, 0.35)..close(), const Color(0xFFFFCB24), edge: 0.1);
      c.drawPath(Path()..moveTo(-0.9, 0.14)..quadraticBezierTo(0, 0.36, 0.9, 0.14), line(const Color(0xFFE09A1E), 0.09));
      for (final (dx, dy) in [(-1.1, -h * 0.55), (0.0, -h), (1.1, -h * 0.55)]) {
        ball(c, dx, dy, 0.17, 0.17, pearls ? const Color(0xFFFFF6FF) : gem, edge: 0.06);
      }
      ball(c, 0, 0, 0.2, 0.22, gem, edge: 0.06);
      shine(c, -0.62, 0.02, 0.1, 0.05);
    }, sx: r, turn: turn);

void _cape(Canvas c, ZotPen p, double x, double y, double w, Color col) {
  final sway = p.wave(2) * 0.12 + p.punch * 0.3;
  solid(c, Path()..moveTo(x - 0.4, y)..cubicTo(x - w * 0.9, y + 0.4, x - w - sway, y + 1.0, x - w * 1.05 - sway, 0.98)
    ..quadraticBezierTo(x - w * 0.5, 0.8, x, 0.98)..quadraticBezierTo(x + w * 0.5, 0.8, x + w * 1.05 - sway, 0.98)
    ..cubicTo(x + w - sway, y + 1.0, x + w * 0.9, y + 0.4, x + 0.4, y)..close(), col, edge: 0.06);
  c.drawPath(Path()..moveTo(x - w * 1.0 - sway, 0.94)..quadraticBezierTo(x - w * 0.5, 0.76, x, 0.94)..quadraticBezierTo(x + w * 0.5, 0.76, x + w - sway, 0.94), line(const Color(0xFFFFF6E0), 0.12));
}

void _staff(Canvas c, ZotPen p, double x, double y, double h, void Function() top) => at(c, x, y, () {
      c.drawLine(Offset.zero, Offset(0, -h), line(const Color(0xFF8A5A1E), 0.14));
      c.drawLine(Offset.zero, Offset(0, -h), line(const Color(0xFFFFCB24), 0.08));
      at(c, 0, -h - 0.1, top);
    }, turn: p.wave(4) * 0.04 + p.punch * 0.5);

void _antler(Canvas c, double x, double y, double s, double sway) => at(c, x, y, () {
      final p = Path()..moveTo(0, 0.2)..cubicTo(0.3, -0.2, 0.75, -0.2, 0.9, -0.9)..moveTo(0.42, -0.16)..quadraticBezierTo(0.42, -0.6, 0.3, -0.85)..moveTo(0.72, -0.4)..quadraticBezierTo(1.0, -0.42, 1.2, -0.62);
      c.drawPath(p, line(const Color(0xFF5A3A20), 0.2));
      c.drawPath(p, line(const Color(0xFFA8743F), 0.12));
      for (final (lx, ly, a) in const [(0.9, -0.9, 0.3), (0.88, -0.75, -0.7), (0.3, -0.85, -0.2), (0.35, -0.65, 0.9), (1.2, -0.62, 1.1), (1.1, -0.55, 0.2)]) {
        leaf(c, lx, ly, 0.34, a, const Color(0xFF7FD657), wide: 0.45);
      }
    }, sx: s, sy: 1, turn: sway * s);

void _bolt(Canvas c, double x, double y, double h, double turn, bool on) {
  if (!on) return;
  at(c, x, y, () {
    glow(c, Offset.zero, 1.1, 1.3, const Color(0x99FFF3A0));
    solid(c, polygon(const [Offset(0.1, -1), Offset(-0.5, 0.1), Offset(-0.05, 0.1), Offset(-0.25, 1), Offset(0.5, -0.25), Offset(0.06, -0.25), Offset(0.42, -1)]), const Color(0xFFFFE25E), edge: 0.1);
  }, sx: h * 0.7, turn: turn);
}

void _swirl(Canvas c, Offset o, double r, double t, Color col) {
  for (var i = 0; i < 3; i++) {
    final k = r * (1 - i * 0.28);
    c.drawArc(Rect.fromCenter(center: o, width: k * 2, height: k * 1.1), t * 4 + i * 1.7, 3.6, false, line(col, 0.06));
  }
}

void _fireflies(Canvas c, ZotPen p, Color col) {
  for (var i = 0; i < 6; i++) {
    final o = Offset(sin(i * 2.4) * 1.4 + p.wave(2, i * 1.0) * 0.12, -0.5 + cos(i * 1.7) * 0.9 + p.wave(4, i * 2.0) * 0.08);
    glow(c, o, 0.2, 0.2, col);
    c.drawCircle(o, 0.05, fill(Colors.white));
  }
}

void _embers(Canvas c, ZotPen p) {
  for (var i = 0; i < 7; i++) {
    final t = (p.time / kZotLoop + i / 7) % 1, o = Offset(sin(i * 2.4) * 1.3, 0.9 - t * 2.4);
    c.drawCircle(o, 0.06 * sin(t * pi) + 0.01, fill(i.isEven ? const Color(0xFFFFE25E) : const Color(0xFFFF7A2E)));
  }
}

void _sparkle(Canvas c, ZotPen p, Color col) {
  for (var i = 0; i < 6; i++) {
    final k = max(0.0, p.wave(4, i * 1.05));
    if (k > 0.05) c.drawPath(starPath(Offset(sin(i * 2.6) * 1.45, -0.35 + cos(i * 1.9) * 1.1), 0.2 * k, points: 4, inner: 0.3), fill(col));
  }
}

/// Five small things that circle around it.
void _orbit(Canvas c, ZotPen p, void Function(int) draw) {
  for (var i = 0; i < 5; i++) {
    final a = p.time * 2 + i * 2 * pi / 5;
    at(c, cos(a) * (1.5 + p.punch * 0.25), -0.3 + sin(a) * 0.95, () => draw(i));
  }
}

void _rays(Canvas c, Offset o, double r, Color col, double t) => at(c, o.dx, o.dy, () {
      for (var i = 0; i < 12; i++) {
        at(c, 0, 0, () => c.drawPath(polygon([Offset.zero, Offset(-0.18, -r), Offset(0.18, -r)]), fill(col)), turn: i * pi / 6);
      }
    }, turn: sin(t * 2) * 0.12);

void _cracks(Canvas c, List<Offset> at_, ZotPen p) {
  for (final o in at_) {
    final path = Path()..moveTo(o.dx - 0.18, o.dy - 0.2)..lineTo(o.dx, o.dy - 0.06)..lineTo(o.dx - 0.1, o.dy + 0.08)..lineTo(o.dx + 0.14, o.dy + 0.24);
    c.drawPath(path, line(const Color(0xFFFF6A1F), 0.1 + p.wave(4).abs() * 0.03));
    c.drawPath(path, line(const Color(0xFFFFE98A), 0.04));
  }
}

void _tower(Canvas c, double x, double y, double h, Color roof, double wind) {
  const wall = Color(0xFFF5D79A);
  final top = y - h * 0.72;
  bar(c, Rect.fromLTRB(x - 0.25, top, x + 0.25, y + 0.3), 0.04, wall, edge: 0.05);
  bar(c, Rect.fromLTRB(x - 0.08, top + 0.2, x + 0.08, top + 0.46), 0.08, const Color(0xFF6B4427), edge: 0.03);
  c.drawLine(Offset(x, top - 0.45), Offset(x, top - 0.8), line(const Color(0xFF6B4427), 0.05));
  solid(c, polygon([Offset(x, top - 0.8), Offset(x + 0.32, top - 0.7 + wind * 0.05), Offset(x, top - 0.58)]), Colors.white, edge: 0.03);
  solid(c, polygon([Offset(x - 0.36, top + 0.02), Offset(x, top - 0.55), Offset(x + 0.36, top + 0.02)]), roof, edge: 0.05);
}

void _gem(Canvas c, double x, double y, double r, Color col) => at(c, x, y, () {
      solid(c, polygon(const [Offset(-0.6, -0.7), Offset(0.6, -0.7), Offset(1, -0.1), Offset(0, 1), Offset(-1, -0.1)]), col, edge: 0.18);
      c.drawPath(polygon(const [Offset(-0.5, -0.55), Offset(0.1, -0.55), Offset(-0.2, -0.1), Offset(-0.75, -0.1)]), fill(const Color(0xAAFFFFFF)));
    }, sx: r);

void _crystal(Canvas c, double h, Color col) {
  glow(c, Offset(0, -h * 0.5), h * 0.6, h * 0.8, tint(col, 0.4).withValues(alpha: 0.7));
  solid(c, polygon([Offset(-0.14, 0.1), Offset(-0.2, -h * 0.6), Offset(0, -h), Offset(0.2, -h * 0.6), const Offset(0.14, 0.1)]), col, edge: 0.05);
  c.drawPath(polygon([Offset(-0.13, -h * 0.55), Offset(0, -h * 0.88), Offset(-0.02, -h * 0.1)]), fill(const Color(0x99FFF3C0)));
}

void _corn(Canvas c, double x, double y, double r) => at(c, x, y, () {
      for (final (dx, dy) in const [(-0.5, 0.1), (0.5, 0.05), (0.0, -0.5), (0.05, 0.5)]) {
        ball(c, dx, dy, 0.62, 0.58, const Color(0xFFFFF6D8), edge: 0.14);
      }
      c.drawCircle(Offset.zero, 0.36, fill(const Color(0xFFFFD25A)));
    }, sx: r);

void _ribbon(Canvas c, ZotPen p, double x, Color col) {
  final w = p.wave(4, x) * 0.18, path = Path()..moveTo(x, -0.1)..cubicTo(x + 0.5 * x.sign, 0.2 + w, x - 0.1, 0.5, x + 0.45 * x.sign, 0.85 - w);
  c.drawPath(path, line(shade(col, 0.4), 0.15));
  c.drawPath(path, line(col, 0.09));
}

void _note(Canvas c, Color col) {
  c.drawLine(const Offset(0.09, 0.08), const Offset(0.09, -0.3), line(shade(col, 0.4), 0.07));
  c.drawPath(Path()..moveTo(0.09, -0.3)..quadraticBezierTo(0.3, -0.24, 0.26, -0.04), line(shade(col, 0.4), 0.07));
  ball(c, 0, 0.1, 0.13, 0.1, col, edge: 0.035);
}
