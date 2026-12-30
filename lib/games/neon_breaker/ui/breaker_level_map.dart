import 'dart:math';
import 'package:flutter/material.dart';
import '../../../core/app_state.dart';
import '../../../core/app_theme.dart';
import '../../../core/sound_service.dart';
import '../models/breaker_levels.dart';
import '../models/breaker_types.dart';
import 'breaker_game_screen.dart';

class BreakerLevelMapScreen extends StatefulWidget {
  final AppState appState;
  final SoundService sound;

  const BreakerLevelMapScreen({super.key, required this.appState, required this.sound});

  @override
  State<BreakerLevelMapScreen> createState() => _BreakerLevelMapScreenState();
}

class _BreakerLevelMapScreenState extends State<BreakerLevelMapScreen> {
  ScrollController? _scroll;

  AppState get appState => widget.appState;
  SoundService get sound => widget.sound;

  @override
  void dispose() {
    _scroll?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final skin = appState.selectedBreakerSkin;
        final highest = appState.breakerHighestUnlocked;
        final diff = appState.breakerDifficulty;
        return Scaffold(
          backgroundColor: AppColors.bgDeep,
          body: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  const Color(0xFF090D24),
                  Color.lerp(const Color(0xFF0F1A42), skin.primary, 0.18)!,
                ],
              ),
            ),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Material(
                          color: Colors.white.withValues(alpha: 0.12),
                          shape: const CircleBorder(),
                          child: InkWell(
                            onTap: () {
                              sound.playTap();
                              Navigator.of(context).pop();
                            },
                            customBorder: const CircleBorder(),
                            child: const Padding(
                              padding: EdgeInsets.all(10),
                              child: Icon(Icons.arrow_back_rounded, color: Colors.white, size: 26),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Neon Breaker',
                              style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900),
                            ),
                            Text(
                              'Skin: ${skin.label} · ${appState.totalBreakerStars}/${BreakerLevels.all.length * 3} Sterne',
                              style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                        const Spacer(),
                        // Difficulty pills
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: Colors.white24),
                          ),
                          child: Row(
                            children: BreakerDifficulty.values.map((d) {
                              final active = diff == d;
                              return Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 2),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(20),
                                  onTap: () {
                                    sound.playTap();
                                    appState.setBreakerDifficulty(d);
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: active ? skin.primary : Colors.transparent,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      d.label,
                                      style: TextStyle(
                                        color: active ? AppColors.bgDeep : Colors.white70,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, box) {
                          // Opens at the row with the current level
                          final row = (box.maxWidth - 4 * 14) / 5 / 1.45 + 14;
                          final controller = _scroll ??= ScrollController(
                            initialScrollOffset: min(
                              max(0, (highest - 1) ~/ 5 - 1) * row,
                              max(0.0, (BreakerLevels.all.length / 5).ceil() * row - 14 - box.maxHeight),
                            ),
                          );
                          return GridView.builder(
                            controller: controller,
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 5,
                              crossAxisSpacing: 14,
                              mainAxisSpacing: 14,
                              childAspectRatio: 1.45,
                            ),
                            itemCount: BreakerLevels.all.length,
                            itemBuilder: (context, index) {
                              final lvl = BreakerLevels.all[index];
                              final prog = appState.breakerLevelProgress(lvl.number);
                              final unlocked = lvl.number <= highest;
                              return _BreakerLevelTile(
                                level: lvl,
                                stars: prog.stars,
                                unlocked: unlocked,
                                accent: lvl.isBoss ? AppColors.neonPink : skin.primary,
                                onTap: unlocked
                                    ? () {
                                        sound.playTap();
                                        Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) => BreakerGameScreen(
                                              appState: appState,
                                              sound: sound,
                                              level: lvl,
                                            ),
                                          ),
                                        );
                                      }
                                    : () => sound.playInvalid(),
                              );
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _BreakerLevelTile extends StatelessWidget {
  final BreakerLevel level;
  final int stars;
  final bool unlocked;
  final Color accent;
  final VoidCallback onTap;

  const _BreakerLevelTile({
    required this.level,
    required this.stars,
    required this.unlocked,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: unlocked
                ? (level.isBoss ? accent.withValues(alpha: 0.22) : Colors.white.withValues(alpha: 0.1))
                : Colors.black.withValues(alpha: 0.25),
            border: Border.all(
              color: unlocked ? accent.withValues(alpha: stars > 0 ? 1.0 : 0.65) : Colors.white12,
              width: level.isBoss && unlocked ? 2.8 : 2.0,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (unlocked) ...[
                if (level.isBoss)
                  const Icon(Icons.smart_toy_rounded, color: AppColors.neonGold, size: 22),
                Text(
                  level.isBoss ? 'BOSS ${level.number}' : '${level.number}',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: level.isBoss ? 19 : 26,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(3, (i) {
                    return Icon(
                      Icons.star_rounded,
                      size: 17,
                      color: i < stars ? AppColors.neonGold : Colors.white24,
                    );
                  }),
                ),
              ] else ...[
                Icon(
                  level.isBoss ? Icons.smart_toy_outlined : Icons.lock_rounded,
                  color: Colors.white30,
                  size: 26,
                ),
                const SizedBox(height: 2),
                Text(
                  '${level.number}',
                  style: const TextStyle(color: Colors.white30, fontSize: 13, fontWeight: FontWeight.w700),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
