import 'dart:math';
import 'package:flutter/material.dart';
import '../../../core/app_theme.dart';

const _ink = Color(0xFF33203F);
const _sticker = Color(0xFFFFFDF8);

class _Fur {
  final Color base;
  final Color light;
  final Color shade;
  final Color leftEar;
  final Color rightEar;
  final Color iris;
  const _Fur(this.base, this.light, this.shade, this.leftEar, this.rightEar, this.iris);

  static _Fur of(MeowSkinId skin) => switch (skin) {
        MeowSkinId.calico => const _Fur(Color(0xFFFFF1DF), Color(0xFFFFFFFF), Color(0xFFEBCDB2), Color(0xFFF79B3E),
            Color(0xFF6E4B3C), Color(0xFF6FB6FF)),
        MeowSkinId.spaceCat => const _Fur(Color(0xFF9BDDF7), Color(0xFFDDF6FF), Color(0xFF5FA9D6), Color(0xFF84CDEB),
            Color(0xFF84CDEB), Color(0xFFB08BFF)),
        MeowSkinId.tiger => const _Fur(Color(0xFFFF9D3F), Color(0xFFFFC988), Color(0xFFDF6F1C), Color(0xFFF58C2C),
            Color(0xFFF58C2C), Color(0xFF6BE08B)),
        MeowSkinId.ninjaCat => const _Fur(Color(0xFF6FE3A4), Color(0xFFC3F9DA), Color(0xFF35AE78), Color(0xFF58D093),
            Color(0xFF58D093), Color(0xFFFFC94D)),
      };
}

// All shapes live in unit space (head half-width = 1) and are scaled when drawn,
// so paths and gradients are built only once.
final Path _head = Path()
  ..moveTo(0, -0.80)
  ..cubicTo(0.52, -0.80, 0.90, -0.50, 0.97, 0.02)
  ..cubicTo(1.06, 0.52, 0.62, 0.80, 0, 0.80)
  ..cubicTo(-0.62, 0.80, -1.06, 0.52, -0.97, 0.02)
  ..cubicTo(-0.90, -0.50, -0.52, -0.80, 0, -0.80)
  ..close();

final Path _ear = Path()
  ..moveTo(-0.95, -0.02)
  ..cubicTo(-0.98, -0.45, -0.96, -0.92, -0.86, -1.10)
  ..cubicTo(-0.80, -1.20, -0.70, -1.18, -0.62, -1.10)
  ..cubicTo(-0.45, -0.96, -0.28, -0.82, -0.12, -0.72)
  ..close();

final Path _innerEar = Path()
  ..moveTo(-0.80, -0.38)
  ..cubicTo(-0.84, -0.62, -0.82, -0.84, -0.77, -0.94)
  ..cubicTo(-0.62, -0.86, -0.48, -0.74, -0.38, -0.66)
  ..close();

final Path _body = Path()
  ..moveTo(0, -0.30)
  ..cubicTo(0.52, -0.30, 0.86, 0.22, 0.90, 0.66)
  ..cubicTo(0.92, 0.94, 0.70, 1.0, 0.40, 1.0)
  ..lineTo(-0.40, 1.0)
  ..cubicTo(-0.70, 1.0, -0.92, 0.94, -0.90, 0.66)
  ..cubicTo(-0.86, 0.22, -0.52, -0.30, 0, -0.30)
  ..close();

final Path _tail = Path()
  ..moveTo(-0.10, 0.02)
  ..cubicTo(0.42, 0.06, 0.62, -0.22, 0.46, -0.56)
  ..cubicTo(0.38, -0.74, 0.48, -0.88, 0.62, -0.88);

final Path _nose = Path()
  ..moveTo(-0.10, 0.14)
  ..quadraticBezierTo(0, 0.10, 0.10, 0.14)
  ..quadraticBezierTo(0.09, 0.22, 0, 0.26)
  ..quadraticBezierTo(-0.09, 0.22, -0.10, 0.14)
  ..close();

final Path _helmetShine = Path()..addArc(const Rect.fromLTRB(-1.12, -1.12, 1.12, 0.94), -pi * 0.92, pi * 0.3);

final Map<(MeowSkinId, bool), Paint> _furPaints = {};

Paint _furPaint(MeowSkinId skin, {required bool head}) => _furPaints[(skin, head)] ??= () {
      final f = _Fur.of(skin);
      return Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.25, -0.55),
          radius: 0.95,
          colors: [f.light, f.base, f.base, f.shade],
          stops: const [0.0, 0.34, 0.66, 1.0],
        ).createShader(head ? const Rect.fromLTRB(-1, -0.8, 1, 0.8) : const Rect.fromLTRB(-0.9, -0.3, 0.9, 1.0));
    }();

Paint _fill(Color c) => Paint()..color = c;

Paint _line(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

void _mirrored(Canvas canvas, void Function(bool left) draw) {
  draw(true);
  canvas.save();
  canvas.scale(-1, 1);
  draw(false);
  canvas.restore();
}

/// Draws a storybook cat customized for [skin].
///
/// Small icons show only the head; with [body] the cat sits on its cushion and
/// [tailSwing] (-1..1) wags the tail.
void drawMeowCat(
  Canvas canvas, {
  required Offset center,
  required double radius,
  required MeowSkinId skin,
  bool isConflict = false,
  bool happy = false,
  bool blink = false,
  bool body = false,
  double tailSwing = 0,
}) {
  canvas.save();
  canvas.translate(center.dx, center.dy);
  if (body) {
    canvas.save();
    canvas.translate(0, radius * 0.18);
    canvas.scale(radius * 0.80);
    _drawBody(canvas, skin, tailSwing);
    canvas.restore();
    canvas.translate(0, -radius * 0.16);
    canvas.scale(radius * 0.68);
  } else {
    canvas.translate(0, radius * 0.14);
    canvas.scale(radius * (skin == MeowSkinId.spaceCat ? 0.76 : 0.84));
  }
  _drawHead(canvas, skin, worried: isConflict, happy: happy, blink: blink);
  canvas.restore();
}

void _drawBody(Canvas canvas, MeowSkinId skin, double tailSwing) {
  final fur = _Fur.of(skin);
  final suit = skin == MeowSkinId.spaceCat;

  // Soft contact shadow on the cushion
  canvas.drawOval(const Rect.fromLTRB(-1.05, 0.76, 1.05, 1.12), _fill(_ink.withValues(alpha: 0.24)));

  // Tail
  canvas.save();
  canvas.translate(0.62, 0.78);
  canvas.rotate(tailSwing * 0.16);
  canvas.drawPath(_tail, _line(_sticker, 0.40));
  canvas.drawPath(_tail, _line(suit ? fur.base : fur.leftEar, 0.25));
  if (skin == MeowSkinId.tiger) {
    for (final (a, b) in const [
      (Offset(0.40, -0.18), Offset(0.62, -0.10)),
      (Offset(0.34, -0.46), Offset(0.58, -0.46)),
      (Offset(0.40, -0.76), Offset(0.58, -0.68)),
    ]) {
      canvas.drawLine(a, b, _line(const Color(0xFF7A3410), 0.08));
    }
  }
  canvas.restore();

  canvas.drawPath(_body, _line(_sticker, 0.16));
  if (suit) {
    canvas.drawPath(_body, _fill(const Color(0xFFF3F1FB)));
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTRB(-0.30, 0.36, 0.30, 0.66), const Radius.circular(0.08)),
      _fill(const Color(0xFF7B61D9)),
    );
    canvas.drawCircle(const Offset(-0.14, 0.51), 0.07, _fill(const Color(0xFFFF7D9C)));
    canvas.drawCircle(const Offset(0.12, 0.51), 0.07, _fill(const Color(0xFFFFD766)));
  } else {
    canvas.drawPath(_body, _furPaint(skin, head: false));
    canvas.save();
    canvas.clipPath(_body);
    switch (skin) {
      case MeowSkinId.calico:
        canvas.drawOval(const Rect.fromLTRB(0.34, 0.10, 1.10, 0.78), _fill(const Color(0xFFF79B3E)));
        canvas.drawOval(const Rect.fromLTRB(-1.10, 0.34, -0.48, 0.92), _fill(const Color(0xFF6E4B3C)));
      case MeowSkinId.tiger:
        for (final y in const [0.30, 0.52, 0.74]) {
          _mirrored(canvas, (_) {
            canvas.drawLine(Offset(-0.92, y), Offset(-0.56, y + 0.05), _line(const Color(0xFF7A3410), 0.09));
          });
        }
        canvas.drawOval(const Rect.fromLTRB(-0.40, 0.20, 0.40, 1.10), _fill(const Color(0xFFFFEBD0)));
      case MeowSkinId.ninjaCat:
        canvas.drawOval(const Rect.fromLTRB(-0.38, 0.24, 0.38, 1.10), _fill(const Color(0xFFE4FFF0)));
        canvas.drawLine(const Offset(-0.9, 0.60), const Offset(0.9, 0.60), _line(const Color(0xFF24305C), 0.16));
      case MeowSkinId.spaceCat:
        break;
    }
    canvas.restore();
  }

  // Front paws
  final paw = _fill(switch (skin) {
    MeowSkinId.tiger => const Color(0xFFFFEBD0),
    MeowSkinId.spaceCat => fur.base,
    _ => fur.light,
  });
  _mirrored(canvas, (_) {
    const r = Rect.fromLTRB(-0.50, 0.80, -0.06, 1.08);
    canvas.drawOval(r, _line(fur.shade, 0.07));
    canvas.drawOval(r, paw);
    canvas.drawLine(const Offset(-0.34, 0.97), const Offset(-0.34, 1.04), _line(fur.shade, 0.045));
    canvas.drawLine(const Offset(-0.22, 0.97), const Offset(-0.22, 1.04), _line(fur.shade, 0.045));
  });
}

void _drawHead(Canvas canvas, MeowSkinId skin, {required bool worried, required bool happy, required bool blink}) {
  final fur = _Fur.of(skin);

  // White sticker outline keeps the cat readable on every cushion color
  final outline = _line(_sticker, 0.18);
  _mirrored(canvas, (_) => canvas.drawPath(_ear, outline));
  if (skin == MeowSkinId.ninjaCat) {
    for (final (dy, len) in const [(-0.30, 0.42), (-0.14, 0.34)]) {
      final ribbon = Path()
        ..moveTo(0.84, -0.30)
        ..quadraticBezierTo(1.05, dy - 0.24, 0.92 + len, dy)
        ..quadraticBezierTo(1.05, dy + 0.02, 0.84, -0.14)
        ..close();
      canvas.drawPath(ribbon, _fill(const Color(0xFF24305C)));
    }
  }
  canvas.drawPath(_head, outline);

  _mirrored(canvas, (left) {
    canvas.drawPath(_ear, _fill(left ? fur.leftEar : fur.rightEar));
    canvas.drawPath(_innerEar, _fill(const Color(0xFFFFA9BE)));
  });

  canvas.drawPath(_head, _furPaint(skin, head: true));

  // Fur markings
  canvas.save();
  canvas.clipPath(_head);
  switch (skin) {
    case MeowSkinId.calico:
      canvas.drawOval(const Rect.fromLTRB(-1.10, -1.00, -0.14, 0.02), _fill(const Color(0xFFF79B3E)));
      canvas.drawOval(const Rect.fromLTRB(0.24, -1.05, 1.15, -0.12), _fill(const Color(0xFF6E4B3C)));
    case MeowSkinId.tiger:
      final s = _line(const Color(0xFF7A3410), 0.11);
      canvas.drawLine(const Offset(0, -0.82), const Offset(0, -0.44), s);
      _mirrored(canvas, (_) {
        canvas.drawLine(const Offset(-0.27, -0.80), const Offset(-0.20, -0.50), s);
        canvas.drawLine(const Offset(-1.0, 0.06), const Offset(-0.78, 0.10), s);
        canvas.drawLine(const Offset(-1.0, 0.32), const Offset(-0.78, 0.30), s);
      });
      canvas.drawOval(const Rect.fromLTRB(-0.46, 0.10, 0.46, 0.76), _fill(const Color(0xFFFFEBD0)));
    case MeowSkinId.ninjaCat:
      canvas.drawOval(const Rect.fromLTRB(-0.42, 0.10, 0.42, 0.76), _fill(const Color(0xFFE4FFF0)));
      canvas.drawRect(const Rect.fromLTRB(-1.1, -0.48, 1.1, -0.22), _fill(const Color(0xFF24305C)));
      canvas.drawCircle(const Offset(0, -0.35), 0.17, _fill(const Color(0xFFFFD766)));
      canvas.drawCircle(const Offset(0, -0.35), 0.08, _fill(const Color(0xFF24305C)));
    case MeowSkinId.spaceCat:
      canvas.drawOval(const Rect.fromLTRB(-0.42, 0.10, 0.42, 0.76), _fill(const Color(0xFFE9FAFF)));
      canvas.drawPath(_star(const Offset(0, -0.50), 0.18), _fill(const Color(0xFFFFE28A)));
  }
  canvas.restore();

  // Blush
  _mirrored(canvas, (_) {
    canvas.drawOval(const Rect.fromLTRB(-0.82, 0.22, -0.48, 0.42), _fill(const Color(0xFFFF7E9F).withValues(alpha: 0.55)));
  });

  // Eyes
  if (happy) {
    _mirrored(canvas, (_) {
      canvas.drawArc(const Rect.fromLTRB(-0.60, -0.10, -0.22, 0.26), pi * 1.05, pi * 0.9, false, _line(_ink, 0.11));
    });
  } else if (blink) {
    _mirrored(canvas, (_) {
      canvas.drawArc(const Rect.fromLTRB(-0.60, -0.14, -0.22, 0.14), pi * 0.1, pi * 0.8, false, _line(_ink, 0.10));
    });
  } else {
    for (final x in const [-0.41, 0.41]) {
      canvas.drawOval(Rect.fromCenter(center: Offset(x, 0.03), width: 0.42, height: 0.48), _fill(_ink));
      canvas.drawOval(Rect.fromCenter(center: Offset(x, 0.13), width: 0.30, height: 0.22), _fill(fur.iris));
      canvas.drawOval(Rect.fromCenter(center: Offset(x, 0.07), width: 0.22, height: 0.22), _fill(_ink));
      canvas.drawCircle(Offset(x - 0.07, -0.08), 0.085, _fill(Colors.white));
      canvas.drawCircle(Offset(x + 0.08, 0.13), 0.04, _fill(Colors.white));
    }
    if (worried) {
      _mirrored(canvas, (_) {
        canvas.drawLine(const Offset(-0.62, -0.26), const Offset(-0.28, -0.38), _line(_ink, 0.085));
      });
    }
  }

  // Nose and mouth
  canvas.drawPath(_nose, _fill(const Color(0xFFFF6F91)));
  if (worried) {
    canvas.drawArc(const Rect.fromLTRB(-0.16, 0.38, 0.16, 0.62), pi, pi, false, _line(_ink, 0.075));
    // Drop of sweat
    final drop = Path()
      ..moveTo(0.92, -0.66)
      ..quadraticBezierTo(1.10, -0.38, 0.92, -0.32)
      ..quadraticBezierTo(0.74, -0.38, 0.92, -0.66)
      ..close();
    canvas.drawPath(drop, _line(Colors.white, 0.09));
    canvas.drawPath(drop, _fill(const Color(0xFF63C7FF)));
  } else {
    if (happy) {
      canvas.drawArc(const Rect.fromLTRB(-0.15, 0.24, 0.15, 0.62), 0, pi, true, _fill(const Color(0xFFC93B62)));
    }
    final m = _line(_ink, 0.07);
    canvas.drawArc(const Rect.fromLTRB(-0.28, 0.22, 0.0, 0.46), 0.1, pi * 0.85, false, m);
    canvas.drawArc(const Rect.fromLTRB(0.0, 0.22, 0.28, 0.46), pi * 0.05, pi * 0.85, false, m);
  }

  // Whiskers
  _mirrored(canvas, (_) {
    final w = _line(_ink.withValues(alpha: 0.45), 0.04);
    canvas.drawLine(const Offset(-0.76, 0.26), const Offset(-1.14, 0.18), w);
    canvas.drawLine(const Offset(-0.76, 0.40), const Offset(-1.12, 0.44), w);
  });

  if (skin == MeowSkinId.calico) {
    canvas.drawArc(const Rect.fromLTRB(-0.72, 0.18, 0.72, 0.86), pi * 0.22, pi * 0.56, false, _line(const Color(0xFFF2476A), 0.13));
    canvas.drawCircle(const Offset(0, 0.90), 0.16, _fill(const Color(0xFFE0A21F)));
    canvas.drawCircle(const Offset(0, 0.88), 0.14, _fill(const Color(0xFFFFD766)));
    canvas.drawCircle(const Offset(-0.05, 0.84), 0.04, _fill(Colors.white));
  } else if (skin == MeowSkinId.spaceCat) {
    const glass = Rect.fromLTRB(-1.24, -1.26, 1.24, 1.02);
    canvas.drawOval(glass, _fill(const Color(0xFFBDEBFF).withValues(alpha: 0.18)));
    canvas.drawOval(glass, _line(Colors.white.withValues(alpha: 0.9), 0.08));
    canvas.drawPath(_helmetShine, _line(Colors.white.withValues(alpha: 0.85), 0.09));
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTRB(-0.62, 0.88, 0.62, 1.08), const Radius.circular(0.1)),
      _fill(const Color(0xFFD9D3F2)),
    );
  }
}

Path _star(Offset c, double r) {
  final p = Path();
  for (var i = 0; i < 10; i++) {
    final a = -pi / 2 + i * pi / 5;
    final rr = i.isEven ? r : r * 0.48;
    final o = c + Offset(cos(a) * rr, sin(a) * rr);
    i == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
  }
  return p..close();
}

/// Five-pointed star, also used for confetti and the night sky.
Path meowStarPath(Offset center, double radius) => _star(center, radius);
