import 'dart:math';
import 'package:flutter/material.dart';
import '../../../core/app_state.dart';
import '../../../core/app_theme.dart';
import '../../../core/sound_service.dart';
import '../../dino_dash/ui/dash_widgets.dart';
import '../models/monster_levels.dart';
import '../models/monster_types.dart';
import '../rendering/monster_art.dart';
import '../rendering/monster_painter.dart';
import 'monster_game_screen.dart';

class MonsterLevelMapScreen extends StatefulWidget {
  final AppState appState;
  final SoundService sound;

  const MonsterLevelMapScreen({super.key, required this.appState, required this.sound});

  @override
  State<MonsterLevelMapScreen> createState() => _MonsterLevelMapScreenState();
}

class _MonsterLevelMapScreenState extends State<MonsterLevelMapScreen> {
  ScrollController? _scroll;

  @override
  void dispose() {
    _scroll?.dispose();
    super.dispose();
  }

  void _open(MonsterLevel level) {
    widget.sound.playTap();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MonsterGameScreen(appState: widget.appState, sound: widget.sound, level: level),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.appState;
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final highest = state.monsterHighestUnlocked;
        return Scaffold(
          backgroundColor: const Color(0xFF7A4FD0),
          body: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF6C46C8), Color(0xFFC08CF5)],
              ),
            ),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: Column(
                  children: [
                    Row(
                      children: [
                        DashButton(
                          icon: Icons.arrow_back_rounded,
                          color: Colors.white,
                          onTap: () {
                            widget.sound.playTap();
                            Navigator.of(context).pop();
                          },
                        ),
                        const SizedBox(width: 14),
                        const Text(
                          'Monster Blast',
                          style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900),
                        ),
                        const Spacer(),
                        DashPill(
                          child: Row(
                            children: [
                              const Icon(Icons.star_rounded, color: Color(0xFFFFA91E), size: 24),
                              const SizedBox(width: 4),
                              Text(
                                '${state.totalMonsterStars}/${MonsterLevels.all.length * 3}',
                                style: const TextStyle(color: kDashInk, fontSize: 17, fontWeight: FontWeight.w900),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, box) {
                          // Tablets show everything at once; phones scroll to the current world.
                          final perRow = box.maxWidth > 900 ? 10 : 5;
                          final height = perRow == 10 ? max(150.0, box.maxHeight / 3 - 12) : 210.0;
                          final controller = _scroll ??= ScrollController(
                            initialScrollOffset: perRow == 10 ? 0 : MonsterWorld.ofLevel(highest).index * (height + 10),
                          );
                          return ListView(
                            controller: controller,
                            padding: const EdgeInsets.only(bottom: 12),
                            children: [
                              for (final world in MonsterWorld.values)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: SizedBox(height: height, child: _worldBand(world, highest, perRow)),
                                ),
                            ],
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

  Widget _worldBand(MonsterWorld world, int highest, int perRow) {
    final first = world.index * MonsterLevels.perWorld + 1;
    final state = widget.appState;
    return ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(child: CustomPaint(painter: MonsterBackdropPainter(world))),
          if (highest < first) const ColoredBox(color: Color(0x662B2140)),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  margin: const EdgeInsets.only(left: 5, bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.92), borderRadius: BorderRadius.circular(12)),
                  child: Text(
                    world.label,
                    style: const TextStyle(color: kDashInk, fontSize: 16, fontWeight: FontWeight.w900),
                  ),
                ),
                for (var row = 0; row < MonsterLevels.perWorld ~/ perRow; row++)
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var n = first + row * perRow; n < first + (row + 1) * perRow; n++)
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
                              child: _LevelTile(
                                number: n,
                                stars: state.monsterLevelProgress(n).stars,
                                unlocked: n <= highest,
                                skin: state.selectedMonsterSkin,
                                current: n == highest && state.monsterLevelProgress(n).stars == 0,
                                onTap: n <= highest ? () => _open(MonsterLevels.all[n - 1]) : widget.sound.playInvalid,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LevelTile extends StatelessWidget {
  final int number;
  final int stars;
  final bool unlocked;
  final bool current;
  final MonsterSkinId skin;
  final VoidCallback onTap;

  const _LevelTile({
    required this.number,
    required this.stars,
    required this.unlocked,
    required this.current,
    required this.skin,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = kMonsterColors[(number - 1) % kMonsterColors.length];
    return Semantics(
      button: true,
      label: unlocked ? 'Level $number, $stars Sterne' : 'Level $number gesperrt',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            color: unlocked ? Colors.white.withValues(alpha: 0.95) : const Color(0x8A2B2140),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: current ? kDashYellow : (unlocked ? color : Colors.transparent), width: 4),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: const EdgeInsets.all(5),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (current)
                    SizedBox.square(
                      dimension: 52,
                      child: CustomPaint(
                        painter: MonsterPiecePainter(PieceKind.cube, color: (number - 1) % kMonsterColors.length, skin: skin),
                      ),
                    )
                  else if (!unlocked)
                    const Icon(Icons.lock_rounded, color: Colors.white70, size: 26),
                  Text(
                    '$number',
                    style: TextStyle(
                      color: unlocked ? kDashInk : Colors.white70,
                      fontSize: unlocked ? 30 : 17,
                      height: 1.1,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  if (unlocked && !current)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var i = 0; i < 3; i++)
                          Icon(
                            Icons.star_rounded,
                            size: 22,
                            color: i < stars ? const Color(0xFFFFA91E) : const Color(0xFFD5CEE2),
                          ),
                      ],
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
