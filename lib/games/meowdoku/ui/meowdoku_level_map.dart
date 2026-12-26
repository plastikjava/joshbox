import 'package:flutter/material.dart';
import '../../../core/app_state.dart';
import '../../../core/app_theme.dart';
import '../../../core/sound_service.dart';
import '../logic/meowdoku_generator.dart';
import '../models/meowdoku_types.dart';
import '../rendering/meowdoku_painter.dart';
import 'meow_widgets.dart';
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
          backgroundColor: MeowColors.night,
          body: CustomPaint(
            painter: const MeowBackdropPainter(),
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
                              style: TextStyle(color: MeowColors.cream, fontSize: 26, fontWeight: FontWeight.w900),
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
                            color: MeowColors.plum.withValues(alpha: 0.94),
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(color: MeowColors.plumLight, width: 2),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.shuffle_rounded, color: MeowColors.honey, size: 20),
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
                                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                                      margin: const EdgeInsets.only(bottom: 4),
                                      decoration: meowPlush(_sizeColor(sz), radius: 12),
                                      child: Text(
                                        '$sz×$sz',
                                        style: const TextStyle(
                                          color: MeowColors.ink,
                                          fontSize: 13,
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
                            catSkin: lvl.number == highest && prog.stars == 0 ? skin : null,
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

Color _sizeColor(int size) => switch (size) {
      4 => MeowColors.mint,
      5 => MeowColors.sky,
      6 => MeowColors.honey,
      _ => MeowColors.rose,
    };

class _MeowLevelTile extends StatelessWidget {
  final MeowLevel level;
  final int stars;
  final bool unlocked;

  /// Set on the next level to play: the player's cat waits there.
  final MeowSkinId? catSkin;
  final VoidCallback onTap;

  const _MeowLevelTile({
    required this.level,
    required this.stars,
    required this.unlocked,
    required this.catSkin,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = _sizeColor(level.size);
    final cat = catSkin;
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: DecoratedBox(
        decoration: unlocked
            ? meowPlush(color, radius: 22)
            : BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                color: MeowColors.plum.withValues(alpha: 0.9),
              ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(22),
            child: CustomPaint(
              painter: MeowStitchPainter(Colors.white.withValues(alpha: unlocked ? 0.75 : 0.12)),
              child: unlocked ? _unlocked(cat) : _locked(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _locked() => Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_rounded, color: Colors.white38, size: 24),
              Text(
                '${level.number} · ${level.size}×${level.size}',
                style: const TextStyle(color: Colors.white54, fontSize: 13, fontWeight: FontWeight.w800),
              ),
            ],
          ),
        ),
      );

  Widget _unlocked(MeowSkinId? cat) => Padding(
        padding: const EdgeInsets.all(10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (cat != null)
              Expanded(
                child: SizedBox.expand(child: CustomPaint(painter: MeowCatIconPainter(cat, body: true))),
              ),
            if (cat != null) const SizedBox(width: 10),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${level.number}',
                      style: const TextStyle(color: MeowColors.ink, fontSize: 34, fontWeight: FontWeight.w900, height: 1.05),
                    ),
                    Text(
                      '${level.size}×${level.size}',
                      style: const TextStyle(color: MeowColors.ink, fontSize: 13, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: List.generate(3, (i) {
                        return Icon(
                          Icons.star_rounded,
                          size: 22,
                          color: i < stars ? Colors.white : MeowColors.ink.withValues(alpha: 0.22),
                          shadows: i < stars ? const [Shadow(color: Color(0x8033203F), offset: Offset(0, 1.5))] : null,
                        );
                      }),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
}
