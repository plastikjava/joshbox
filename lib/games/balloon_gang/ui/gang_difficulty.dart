import 'dart:math';
import 'package:flutter/material.dart';
import '../../../core/app_state.dart';
import '../../../core/app_theme.dart';
import '../../../core/sound_service.dart';
import '../../dino_dash/ui/dash_widgets.dart';
import '../rendering/gang_brush.dart';

extension DifficultyLook on BalloonDifficulty {
  Color get color => const [Color(0xFF4CCB5F), Color(0xFFFFA62B), Color(0xFFE8414F)][index];
}

/// Smiling, determined or wild balloon.
class DifficultyPainter extends CustomPainter {
  final BalloonDifficulty difficulty;
  const DifficultyPainter(this.difficulty);

  @override
  void paint(Canvas canvas, Size size) {
    final c = difficulty.color;
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(size.shortestSide / 2.35);
    if (difficulty == BalloonDifficulty.hard) {
      for (final side in const [-1.0, 1.0]) {
        solid(canvas, polygon([Offset(side * 0.75, -0.45), Offset(side * 0.95, -1.12), Offset(side * 0.25, -0.75)]), const Color(0xFFFFE3A6));
      }
    }
    solid(canvas, polygon(const [Offset(-0.2, 1.1), Offset(0.2, 1.1), Offset(0, 0.8)]), c);
    ball(canvas, 0, 0, 0.92, 0.94, c, edge: 0.09);
    shine(canvas, -0.45, -0.58, 0.2, 0.1);
    for (final side in const [-1.0, 1.0]) {
      canvas.drawOval(Rect.fromCenter(center: Offset(side * 0.34, -0.08), width: 0.36, height: 0.44), fill(Colors.white));
      canvas.drawOval(Rect.fromCenter(center: Offset(side * 0.3, -0.04), width: 0.2, height: 0.27), fill(kGangInk));
      if (difficulty != BalloonDifficulty.easy) {
        // Eyebrows get steeper
        final steep = difficulty == BalloonDifficulty.hard ? 0.3 : 0.1;
        canvas.drawLine(Offset(side * 0.62, -0.36 - steep / 2), Offset(side * 0.12, -0.36 + steep / 2), line(kGangInk, 0.13));
      }
    }
    switch (difficulty) {
      case BalloonDifficulty.easy:
        canvas.drawArc(const Rect.fromLTRB(-0.42, 0, 0.42, 0.62), 0.15 * pi, 0.7 * pi, false, line(kGangInk, 0.12));
      case BalloonDifficulty.medium:
        canvas.drawLine(const Offset(-0.28, 0.46), const Offset(0.3, 0.38), line(kGangInk, 0.12));
      case BalloonDifficulty.hard:
        final mouth = RRect.fromLTRBR(-0.46, 0.3, 0.46, 0.64, const Radius.circular(0.14));
        canvas.drawRRect(mouth, fill(Colors.white));
        for (final x in const [-0.23, 0.0, 0.23]) {
          canvas.drawLine(Offset(x, 0.32), Offset(x, 0.62), line(kGangInk, 0.06));
        }
        canvas.drawLine(const Offset(-0.44, 0.47), const Offset(0.44, 0.47), line(kGangInk, 0.06));
        canvas.drawRRect(mouth, line(kGangInk, 0.1));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant DifficultyPainter old) => old.difficulty != difficulty;
}

/// Choice in the upper right corner of the level map.
class DifficultyPicker extends StatelessWidget {
  final AppState appState;
  final SoundService sound;

  /// Pictures only, for phones.
  final bool small;
  const DifficultyPicker({super.key, required this.appState, required this.sound, required this.small});

  void _choose(BuildContext context, BalloonDifficulty d) {
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    if (appState.balloonDifficultyUnlocked(d)) {
      sound.playTap();
      appState.setBalloonDifficulty(d);
      return;
    }
    sound.playInvalid();
    final before = BalloonDifficulty.values[d.index - 1];
    messenger.showSnackBar(SnackBar(
      duration: const Duration(seconds: 3),
      backgroundColor: kDashInk,
      content: Text(
        '${d.label} geht auf, wenn du Level ${AppState.balloonLevelsForNext} auf ${before.label} schaffst!',
        textAlign: TextAlign.center,
        style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800),
      ),
    ));
  }

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.93),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: kDashInk, width: 3),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [for (final d in BalloonDifficulty.values) _chip(context, d)],
        ),
      );

  Widget _chip(BuildContext context, BalloonDifficulty d) {
    final open = appState.balloonDifficultyUnlocked(d);
    final active = appState.balloonDifficulty == d;
    return Semantics(
      button: true,
      selected: active,
      label: open ? d.label : '${d.label}, gesperrt',
      excludeSemantics: true,
      child: GestureDetector(
        key: ValueKey('difficulty_${d.id}'),
        behavior: HitTestBehavior.opaque,
        onTap: () => _choose(context, d),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: small ? 4 : 9, vertical: 2),
          decoration: BoxDecoration(
            color: active ? Color.lerp(d.color, Colors.white, 0.45) : Colors.transparent,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: active ? d.color : Colors.transparent, width: 2.5),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox.square(
                dimension: 34,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Opacity(opacity: open ? 1 : 0.35, child: CustomPaint(painter: DifficultyPainter(d))),
                    if (!open) const Icon(Icons.lock_rounded, color: kDashInk, size: 22),
                  ],
                ),
              ),
              if (!small) ...[
                const SizedBox(width: 5),
                Text(
                  d.label,
                  style: TextStyle(color: open ? kDashInk : const Color(0xFF9A8FB0), fontSize: 16, fontWeight: FontWeight.w900),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
