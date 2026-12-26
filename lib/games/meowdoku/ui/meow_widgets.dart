import 'dart:math';
import 'package:flutter/material.dart';
import '../../../core/app_theme.dart';
import '../rendering/meowdoku_painter.dart';

/// Plum colored panel with a soft light rim.
class MeowPanel extends StatelessWidget {
  final Widget child;
  const MeowPanel({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: MeowColors.plum.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: MeowColors.plumLight, width: 2),
        boxShadow: const [BoxShadow(color: Color(0x59120820), blurRadius: 10, offset: Offset(0, 5))],
      ),
      child: child,
    );
  }
}

/// Pastel surface with a darker lower edge, like a soft toy button.
BoxDecoration meowPlush(Color color, {double radius = 18}) => BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color.lerp(color, Colors.white, 0.32)!, color],
      ),
      boxShadow: [BoxShadow(color: Color.lerp(color, MeowColors.ink, 0.5)!, offset: const Offset(0, 4))],
    );

class MeowButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final bool enabled;
  final VoidCallback onTap;

  const MeowButton({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
    this.enabled = true,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fg = enabled ? MeowColors.ink : Colors.white38;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: DecoratedBox(
        decoration: enabled ? meowPlush(color) : meowPlush(MeowColors.plumLight),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: enabled ? onTap : null,
            borderRadius: BorderRadius.circular(18),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, color: fg, size: 21),
                  const SizedBox(width: 7),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(label, style: TextStyle(color: fg, fontSize: 15, fontWeight: FontWeight.w900)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Big tool button; the icon moves next to the label when there is little height.
class MeowToolTile extends StatelessWidget {
  final bool active;
  final Color color;
  final String label;
  final CustomPainter painter;
  final VoidCallback onTap;

  const MeowToolTile({
    super.key,
    required this.active,
    required this.color,
    required this.label,
    required this.painter,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final text = Flexible(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          label,
          style: TextStyle(color: active ? MeowColors.ink : MeowColors.cream, fontSize: 16, fontWeight: FontWeight.w900),
        ),
      ),
    );
    return Semantics(
      button: true,
      selected: active,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          decoration: active
              ? meowPlush(color, radius: 20)
              : BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  color: MeowColors.night.withValues(alpha: 0.55),
                  boxShadow: const [BoxShadow(color: Colors.transparent, offset: Offset(0, 4))],
                ),
          child: LayoutBuilder(
            builder: (context, box) {
              final tall = box.maxHeight > 120;
              final iconSize = tall ? min(112.0, box.maxHeight - 56) : min(48.0, box.maxHeight - 12);
              final icon = AnimatedOpacity(
                duration: const Duration(milliseconds: 160),
                opacity: active ? 1 : 0.6,
                child: SizedBox(width: iconSize, height: iconSize, child: CustomPaint(painter: painter)),
              );
              return tall
                  ? Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [icon, const SizedBox(height: 8), text],
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [icon, const SizedBox(width: 10), text],
                    );
            },
          ),
        ),
      ),
    );
  }
}

class MeowCatIconPainter extends CustomPainter {
  final MeowSkinId skin;
  final bool happy;
  final bool sad;
  final bool body;
  const MeowCatIconPainter(this.skin, {this.happy = false, this.sad = false, this.body = false});

  @override
  void paint(Canvas canvas, Size size) => drawMeowCat(
        canvas,
        center: size.center(Offset.zero),
        radius: size.shortestSide * 0.48,
        skin: skin,
        happy: happy,
        isConflict: sad,
        body: body,
      );

  @override
  bool shouldRepaint(covariant MeowCatIconPainter oldDelegate) =>
      oldDelegate.skin != skin || oldDelegate.happy != happy || oldDelegate.sad != sad || oldDelegate.body != body;
}

class MeowCrossIconPainter extends CustomPainter {
  const MeowCrossIconPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final h = size.shortestSide * 0.26;
    for (final (color, width) in [(MeowColors.cream, 0.24), (MeowColors.ink, 0.12)]) {
      final p = Paint()
        ..color = color
        ..strokeWidth = size.shortestSide * width
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(c + Offset(-h, -h), c + Offset(h, h), p);
      canvas.drawLine(c + Offset(h, -h), c + Offset(-h, h), p);
    }
  }

  @override
  bool shouldRepaint(covariant MeowCrossIconPainter oldDelegate) => false;
}

/// One life. Shrinks away with a crack when it gets lost.
class MeowHeart extends StatelessWidget {
  final bool full;
  const MeowHeart({super.key, required this.full});

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(end: full ? 1 : 0),
        duration: const Duration(milliseconds: 900),
        builder: (_, v, _) => SizedBox(width: 32, height: 26, child: CustomPaint(painter: _HeartPainter(v))),
      );
}

class _HeartPainter extends CustomPainter {
  final double life;
  const _HeartPainter(this.life);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    drawMeowHeart(canvas, c, 11, Colors.white.withValues(alpha: 0.18));
    if (life <= 0) return;
    final losing = life < 1;
    drawMeowHeart(
      canvas,
      c,
      losing ? 11 + 8 * sin(life * pi) : 11,
      const Color(0xFFFF4F6F).withValues(alpha: losing ? life : 1),
      broken: losing,
    );
  }

  @override
  bool shouldRepaint(covariant _HeartPainter oldDelegate) => oldDelegate.life != life;
}

class MeowPawPainter extends CustomPainter {
  final Color color;
  const MeowPawPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) =>
      drawMeowPaw(canvas, size.center(Offset.zero), size.shortestSide * 0.44, color);

  @override
  bool shouldRepaint(covariant MeowPawPainter oldDelegate) => oldDelegate.color != color;
}
