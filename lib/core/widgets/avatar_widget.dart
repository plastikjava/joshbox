import 'dart:math';
import 'package:flutter/material.dart';
import '../app_theme.dart';

class AvatarWidget extends StatelessWidget {
  final AvatarId avatar;
  final double size;

  const AvatarWidget({super.key, required this.avatar, this.size = 56});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            avatar.accent.withValues(alpha: 0.35),
            const Color(0xFF10183A),
          ],
        ),
        border: Border.all(color: avatar.accent, width: size * 0.055),
        boxShadow: [
          BoxShadow(
            color: avatar.accent.withValues(alpha: 0.45),
            blurRadius: size * 0.22,
          ),
        ],
      ),
      child: CustomPaint(
        painter: _AvatarPainter(avatar),
      ),
    );
  }
}

class _AvatarPainter extends CustomPainter {
  final AvatarId avatar;
  _AvatarPainter(this.avatar);

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width * 0.36;
    final p = Paint()..isAntiAlias = true;

    switch (avatar) {
      case AvatarId.astronaut:
        // Helmet
        p.color = Colors.white;
        canvas.drawCircle(c, r * 0.92, p);
        // Visor
        p.color = const Color(0xFF16285A);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: c + Offset(0, r * 0.04), width: r * 1.32, height: r * 0.92),
            Radius.circular(r * 0.4),
          ),
          p,
        );
        // Visor shine
        p.color = const Color(0xFF56ECFF);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: c + Offset(-r * 0.25, -r * 0.14), width: r * 0.46, height: r * 0.18),
            Radius.circular(r * 0.1),
          ),
          p,
        );
        // Antenna dot
        p.color = AppColors.neonGold;
        canvas.drawCircle(c + Offset(0, -r * 1.02), r * 0.14, p);
        break;

      case AvatarId.dino:
        // Head
        p.color = const Color(0xFF47E67F);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: c + Offset(0, r * 0.05), width: r * 1.55, height: r * 1.3),
            Radius.circular(r * 0.48),
          ),
          p,
        );
        // Spikes
        p.color = const Color(0xFFFFD24A);
        for (var i = -1; i <= 1; i++) {
          final sx = c.dx + i * r * 0.36;
          final path = Path()
            ..moveTo(sx - r * 0.16, c.dy - r * 0.55)
            ..lineTo(sx, c.dy - r * 0.92)
            ..lineTo(sx + r * 0.16, c.dy - r * 0.55)
            ..close();
          canvas.drawPath(path, p);
        }
        // Eyes
        p.color = const Color(0xFF0E2318);
        canvas.drawCircle(c + Offset(-r * 0.32, -r * 0.05), r * 0.15, p);
        canvas.drawCircle(c + Offset(r * 0.32, -r * 0.05), r * 0.15, p);
        p.color = Colors.white;
        canvas.drawCircle(c + Offset(-r * 0.36, -r * 0.09), r * 0.06, p);
        canvas.drawCircle(c + Offset(r * 0.28, -r * 0.09), r * 0.06, p);
        // Smile
        p
          ..color = const Color(0xFF0E2318)
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.11
          ..strokeCap = StrokeCap.round;
        canvas.drawArc(Rect.fromCenter(center: c + Offset(0, r * 0.2), width: r * 0.8, height: r * 0.48), 0.2, pi - 0.4, false, p);
        break;

      case AvatarId.robot:
        p.color = const Color(0xFFB5C7EA);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: c + Offset(0, r * 0.08), width: r * 1.48, height: r * 1.24),
            Radius.circular(r * 0.28),
          ),
          p,
        );
        // Screen face
        p.color = const Color(0xFF141E3E);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: c + Offset(0, r * 0.06), width: r * 1.12, height: r * 0.72),
            Radius.circular(r * 0.16),
          ),
          p,
        );
        // Glowing eyes
        p.color = const Color(0xFF2CF5FF);
        canvas.drawCircle(c + Offset(-r * 0.28, r * 0.02), r * 0.16, p);
        canvas.drawCircle(c + Offset(r * 0.28, r * 0.02), r * 0.16, p);
        // Antenna
        p
          ..color = const Color(0xFFFFB84D)
          ..strokeWidth = r * 0.12
          ..style = PaintingStyle.stroke;
        canvas.drawLine(c + Offset(0, -r * 0.54), c + Offset(0, -r * 0.9), p);
        p.style = PaintingStyle.fill;
        canvas.drawCircle(c + Offset(0, -r * 0.95), r * 0.16, p);
        break;

      case AvatarId.rocket:
        // Flame
        p.color = const Color(0xFFFFC13B);
        final flame = Path()
          ..moveTo(c.dx - r * 0.24, c.dy + r * 0.5)
          ..lineTo(c.dx, c.dy + r * 1.02)
          ..lineTo(c.dx + r * 0.24, c.dy + r * 0.5)
          ..close();
        canvas.drawPath(flame, p);
        // Fins
        p.color = const Color(0xFFFF4D8B);
        final leftFin = Path()
          ..moveTo(c.dx - r * 0.35, c.dy + r * 0.1)
          ..lineTo(c.dx - r * 0.72, c.dy + r * 0.65)
          ..lineTo(c.dx - r * 0.28, c.dy + r * 0.52)
          ..close();
        final rightFin = Path()
          ..moveTo(c.dx + r * 0.35, c.dy + r * 0.1)
          ..lineTo(c.dx + r * 0.72, c.dy + r * 0.65)
          ..lineTo(c.dx + r * 0.28, c.dy + r * 0.52)
          ..close();
        canvas.drawPath(leftFin, p);
        canvas.drawPath(rightFin, p);
        // Body
        p.color = Colors.white;
        canvas.drawOval(Rect.fromCenter(center: c, width: r * 0.85, height: r * 1.5), p);
        // Nose
        p.color = const Color(0xFFFF4D8B);
        final nose = Path()
          ..moveTo(c.dx - r * 0.32, c.dy - r * 0.45)
          ..lineTo(c.dx, c.dy - r * 0.95)
          ..lineTo(c.dx + r * 0.32, c.dy - r * 0.45)
          ..close();
        canvas.drawPath(nose, p);
        // Window
        p.color = const Color(0xFF2CF5FF);
        canvas.drawCircle(c + Offset(0, -r * 0.08), r * 0.22, p);
        break;

      case AvatarId.cat:
        // Ears
        p.color = const Color(0xFFB478FF);
        final lEar = Path()
          ..moveTo(c.dx - r * 0.68, c.dy - r * 0.1)
          ..lineTo(c.dx - r * 0.62, c.dy - r * 0.95)
          ..lineTo(c.dx - r * 0.1, c.dy - r * 0.55)
          ..close();
        final rEar = Path()
          ..moveTo(c.dx + r * 0.68, c.dy - r * 0.1)
          ..lineTo(c.dx + r * 0.62, c.dy - r * 0.95)
          ..lineTo(c.dx + r * 0.1, c.dy - r * 0.55)
          ..close();
        canvas.drawPath(lEar, p);
        canvas.drawPath(rEar, p);
        // Face
        canvas.drawCircle(c + Offset(0, r * 0.1), r * 0.72, p);
        // Neon visor glasses
        p.color = const Color(0xFF2CF5FF);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: c + Offset(0, r * 0.02), width: r * 1.18, height: r * 0.36),
            Radius.circular(r * 0.18),
          ),
          p,
        );
        // Nose
        p.color = const Color(0xFFFF75B5);
        canvas.drawCircle(c + Offset(0, r * 0.34), r * 0.11, p);
        break;

      case AvatarId.ninja:
        // Hood
        p.color = const Color(0xFF1F2A56);
        canvas.drawCircle(c, r * 0.88, p);
        // Headband
        p.color = const Color(0xFF2CF5FF);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: c + Offset(0, -r * 0.25), width: r * 1.72, height: r * 0.28),
            Radius.circular(r * 0.1),
          ),
          p,
        );
        // Eye slit
        p.color = const Color(0xFFFFD8B0);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: c + Offset(0, r * 0.08), width: r * 1.24, height: r * 0.38),
            Radius.circular(r * 0.16),
          ),
          p,
        );
        // Determined eyes
        p.color = const Color(0xFF0E1530);
        canvas.drawCircle(c + Offset(-r * 0.28, r * 0.08), r * 0.11, p);
        canvas.drawCircle(c + Offset(r * 0.28, r * 0.08), r * 0.11, p);
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _AvatarPainter oldDelegate) => oldDelegate.avatar != avatar;
}
