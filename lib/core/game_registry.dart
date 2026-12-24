import 'package:flutter/material.dart';
import 'app_state.dart';
import 'sound_service.dart';

class GameModule {
  final String id;
  final String title;
  final String subtitle;
  final List<Color> gradientColors;
  final Color glowColor;
  final Widget Function(double size) previewBuilder;
  final Widget Function(BuildContext context, AppState state, SoundService sound) screenBuilder;
  final int Function(AppState state) starsEarned;
  final int maxStars;
  final String Function(AppState state) progressBadge;

  const GameModule({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.gradientColors,
    required this.glowColor,
    required this.previewBuilder,
    required this.screenBuilder,
    required this.starsEarned,
    required this.maxStars,
    required this.progressBadge,
  });
}
