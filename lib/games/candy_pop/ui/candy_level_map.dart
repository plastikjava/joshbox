import 'package:flutter/material.dart';
import '../../../core/app_state.dart';
import '../../../core/app_theme.dart';
import '../../../core/sound_service.dart';
import '../models/candy_levels.dart';
import '../models/candy_types.dart';
import 'candy_game_screen.dart';

class CandyLevelMapScreen extends StatelessWidget {
  final AppState appState;
  final SoundService sound;

  const CandyLevelMapScreen({super.key, required this.appState, required this.sound});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final theme = appState.selectedCandyTheme;
        final highest = appState.candyHighestUnlocked;
        return Scaffold(
          backgroundColor: theme.bg,
          body: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [theme.bg, Color.lerp(theme.bg, theme.accent, 0.25)!],
              ),
            ),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                child: Column(
                  children: [
                    // Header
                    Row(
                      children: [
                        _RoundIconButton(
                          icon: Icons.arrow_back_rounded,
                          onTap: () {
                            sound.playTap();
                            Navigator.of(context).pop();
                          },
                        ),
                        const SizedBox(width: 14),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Candy Pop',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 28,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Text(
                              'Welt: ${theme.label} · ${appState.totalCandyStars}/90 Sterne',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const Spacer(),
                        // Endless Mode button
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.neonGold,
                            foregroundColor: AppColors.bgDeep,
                            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                          ),
                          onPressed: () {
                            sound.playTap();
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => CandyGameScreen(
                                  appState: appState,
                                  sound: sound,
                                  level: CandyLevel.endless(),
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.all_inclusive_rounded, size: 22),
                          label: Text(
                            'Endlos-Modus${appState.candyEndlessHighScore > 0 ? ' (${appState.candyEndlessHighScore})' : ''}',
                            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    // 30 Levels Grid
                    Expanded(
                      child: GridView.builder(
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 6,
                          crossAxisSpacing: 14,
                          mainAxisSpacing: 14,
                          childAspectRatio: 1.25,
                        ),
                        itemCount: CandyLevels.all.length,
                        itemBuilder: (context, index) {
                          final level = CandyLevels.all[index];
                          final prog = appState.candyLevelProgress(level.number);
                          final unlocked = level.number <= highest;
                          final isMilestone = level.number % 5 == 0;
                          return _LevelTile(
                            level: level,
                            stars: prog.stars,
                            unlocked: unlocked,
                            accent: isMilestone ? AppColors.neonGold : theme.accent,
                            onTap: unlocked
                                ? () {
                                    sound.playTap();
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => CandyGameScreen(
                                          appState: appState,
                                          sound: sound,
                                          level: level,
                                        ),
                                      ),
                                    );
                                  }
                                : () => sound.playInvalid(),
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

class _LevelTile extends StatelessWidget {
  final CandyLevel level;
  final int stars;
  final bool unlocked;
  final Color accent;
  final VoidCallback onTap;

  const _LevelTile({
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
                ? Colors.white.withValues(alpha: stars > 0 ? 0.16 : 0.11)
                : Colors.black.withValues(alpha: 0.25),
            border: Border.all(
              color: unlocked ? accent.withValues(alpha: stars > 0 ? 0.95 : 0.6) : Colors.white12,
              width: unlocked ? 2.2 : 1.5,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (unlocked) ...[
                Text(
                  '${level.number}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(3, (i) {
                    return Icon(
                      Icons.star_rounded,
                      size: 18,
                      color: i < stars ? AppColors.neonGold : Colors.white24,
                    );
                  }),
                ),
              ] else ...[
                const Icon(Icons.lock_rounded, color: Colors.white30, size: 28),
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

class _RoundIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _RoundIconButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.14),
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Icon(icon, color: Colors.white, size: 26),
        ),
      ),
    );
  }
}
