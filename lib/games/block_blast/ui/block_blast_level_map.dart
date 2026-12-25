import 'package:flutter/material.dart';
import '../../../core/app_state.dart';
import '../../../core/app_theme.dart';
import '../../../core/sound_service.dart';
import '../models/block_levels.dart';
import '../models/block_types.dart';
import 'block_blast_game_screen.dart';

class BlockBlastLevelMapScreen extends StatelessWidget {
  final AppState appState;
  final SoundService sound;

  const BlockBlastLevelMapScreen({super.key, required this.appState, required this.sound});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final skin = appState.selectedBlockSkin;
        final highest = appState.blockHighestUnlocked;
        final levels = BlockLevels.all;

        return Scaffold(
          backgroundColor: const Color(0xFF1A0F35),
          body: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  const Color(0xFF1B1038),
                  Color.lerp(const Color(0xFF28164D), skin.primary, 0.22)!,
                ],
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
                              'Block Blast',
                              style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900),
                            ),
                            Text(
                              'Skin: ${skin.label} · ${appState.totalBlockStars}/75 Sterne',
                              style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                        const Spacer(),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.neonGold,
                            foregroundColor: AppColors.bgDeep,
                            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                          ),
                          onPressed: () {
                            sound.playTap();
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => BlockBlastGameScreen(
                                  appState: appState,
                                  sound: sound,
                                  level: BlockLevels.classic(),
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.all_inclusive_rounded, size: 22),
                          label: Text(
                            'Klassik${appState.blockClassicHighScore > 0 ? ' (${appState.blockClassicHighScore})' : ''}',
                            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Expanded(
                      child: GridView.builder(
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 5,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 1.48,
                        ),
                        itemCount: levels.length,
                        itemBuilder: (context, idx) {
                          final lvl = levels[idx];
                          final prog = appState.blockLevelProgress(lvl.number);
                          final unlocked = lvl.number <= highest;
                          final isGem = lvl.goalType == BlockGoalType.collectGems;
                          final accent = isGem ? AppColors.neonGold : skin.primary;
                          return Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: unlocked
                                  ? () {
                                      sound.playTap();
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) => BlockBlastGameScreen(
                                            appState: appState,
                                            sound: sound,
                                            level: lvl,
                                          ),
                                        ),
                                      );
                                    }
                                  : () => sound.playInvalid(),
                              borderRadius: BorderRadius.circular(18),
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(18),
                                  color: unlocked
                                      ? Colors.white.withValues(alpha: prog.stars > 0 ? 0.16 : 0.1)
                                      : Colors.black.withValues(alpha: 0.28),
                                  border: Border.all(
                                    color: unlocked
                                        ? accent.withValues(alpha: prog.stars > 0 ? 1.0 : 0.65)
                                        : Colors.white12,
                                    width: unlocked ? 2.2 : 1.4,
                                  ),
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    if (unlocked) ...[
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Text(
                                            '${lvl.number}',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 24,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          Icon(
                                            isGem ? Icons.star_rounded : Icons.workspace_premium_rounded,
                                            size: 16,
                                            color: accent,
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 2),
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: List.generate(3, (i) {
                                          return Icon(
                                            Icons.star_rounded,
                                            size: 17,
                                            color: i < prog.stars ? AppColors.neonGold : Colors.white24,
                                          );
                                        }),
                                      ),
                                    ] else ...[
                                      const Icon(Icons.lock_rounded, color: Colors.white30, size: 24),
                                      Text(
                                        '${lvl.number}',
                                        style: const TextStyle(color: Colors.white30, fontSize: 12, fontWeight: FontWeight.w700),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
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
