import 'package:flutter/material.dart';
import '../../../core/app_state.dart';
import '../../../core/app_theme.dart';
import '../../../core/sound_service.dart';
import '../logic/meowdoku_generator.dart';
import '../models/meowdoku_types.dart';
import 'meowdoku_game_screen.dart';

class MeowdokuLevelMapScreen extends StatelessWidget {
  final AppState appState;
  final SoundService sound;

  const MeowdokuLevelMapScreen({super.key, required this.appState, required this.sound});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final skin = appState.selectedMeowSkin;
        final highest = appState.meowHighestUnlocked;
        final levels = MeowdokuLevels.all;

        return Scaffold(
          backgroundColor: const Color(0xFF0A2422),
          body: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF092324), Color(0xFF0D3A37), Color(0xFF14354F)],
              ),
            ),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Material(
                          color: Colors.white.withValues(alpha: 0.14),
                          shape: const CircleBorder(),
                          child: InkWell(
                            onTap: () {
                              sound.playTap();
                              Navigator.of(context).pop();
                            },
                            customBorder: const CircleBorder(),
                            child: const Padding(
                              padding: EdgeInsets.all(10),
                              child: Icon(Icons.arrow_back_rounded, color: Colors.white, size: 24),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Meowdoku',
                              style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900),
                            ),
                            Text(
                              'Katze: ${skin.label} · ${appState.totalMeowStars}/90 Sterne',
                              style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                        const Spacer(),
                        // Quick random puzzle buttons
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.28),
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(color: Colors.white24),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.shuffle_rounded, color: AppColors.neonGold, size: 18),
                              const SizedBox(width: 6),
                              const Text(
                                'Zufall:',
                                style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(width: 6),
                              for (final sz in [4, 5, 6, 7])
                                Padding(
                                  padding: const EdgeInsets.only(left: 4),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(14),
                                    onTap: () {
                                      sound.playMeowHappy();
                                      final rnd = MeowdokuLevels.randomLevel(sz);
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) => MeowdokuGameScreen(
                                            appState: appState,
                                            sound: sound,
                                            level: rnd,
                                          ),
                                        ),
                                      );
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF1ED796).withValues(alpha: 0.25),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(color: const Color(0xFF1ED796), width: 1.2),
                                      ),
                                      child: Text(
                                        '$sz×$sz',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Expanded(
                      child: GridView.builder(
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 6,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 1.32,
                        ),
                        itemCount: levels.length,
                        itemBuilder: (context, idx) {
                          final lvl = levels[idx];
                          final prog = appState.meowLevelProgress(lvl.number);
                          final unlocked = lvl.number <= highest;
                          return _MeowLevelTile(
                            level: lvl,
                            stars: prog.stars,
                            unlocked: unlocked,
                            onTap: unlocked
                                ? () {
                                    sound.playTap();
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => MeowdokuGameScreen(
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

class _MeowLevelTile extends StatelessWidget {
  final MeowLevel level;
  final int stars;
  final bool unlocked;
  final VoidCallback onTap;

  const _MeowLevelTile({
    required this.level,
    required this.stars,
    required this.unlocked,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final badgeColor = switch (level.size) {
      4 => const Color(0xFF42F58D),
      5 => const Color(0xFF2CF5FF),
      6 => const Color(0xFFFFD147),
      _ => const Color(0xFFFF5E9C),
    };
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            color: unlocked
                ? Colors.white.withValues(alpha: stars > 0 ? 0.16 : 0.1)
                : Colors.black.withValues(alpha: 0.25),
            border: Border.all(
              color: unlocked ? badgeColor.withValues(alpha: stars > 0 ? 1.0 : 0.65) : Colors.white12,
              width: unlocked ? 2.2 : 1.4,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (unlocked) ...[
                Text(
                  '${level.number}',
                  style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900, height: 1.05),
                ),
                const SizedBox(height: 2),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                    color: badgeColor.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${level.size}×${level.size}',
                    style: TextStyle(color: badgeColor, fontSize: 10, fontWeight: FontWeight.w900),
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(3, (i) {
                    return Icon(
                      Icons.star_rounded,
                      size: 16,
                      color: i < stars ? AppColors.neonGold : Colors.white24,
                    );
                  }),
                ),
              ] else ...[
                const Icon(Icons.lock_rounded, color: Colors.white30, size: 24),
                Text(
                  '${level.number} · ${level.size}×${level.size}',
                  style: const TextStyle(color: Colors.white30, fontSize: 11, fontWeight: FontWeight.w700),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
