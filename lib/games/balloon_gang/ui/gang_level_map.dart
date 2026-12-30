import 'dart:math';
import 'package:flutter/material.dart';
import '../../../core/app_state.dart';
import '../../../core/app_theme.dart';
import '../../../core/sound_service.dart';
import '../../dino_dash/ui/dash_widgets.dart';
import '../models/gang_levels.dart';
import '../models/gang_types.dart';
import '../rendering/gang_art.dart';
import '../rendering/gang_ground.dart';
import 'gang_difficulty.dart';
import 'gang_game_screen.dart';
import 'gang_help_screen.dart';
import 'gang_team_screen.dart';
import 'gang_widgets.dart';

class GangLevelMapScreen extends StatefulWidget {
  final AppState appState;
  final SoundService sound;
  const GangLevelMapScreen({super.key, required this.appState, required this.sound});

  @override
  State<GangLevelMapScreen> createState() => _GangLevelMapScreenState();
}

class _GangLevelMapScreenState extends State<GangLevelMapScreen> {
  final Map<BalloonDifficulty, ScrollController> _scroll = {};

  @override
  void dispose() {
    for (final s in _scroll.values) {
      s.dispose();
    }
    super.dispose();
  }

  void _push(Widget screen) {
    widget.sound.playTap();
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.appState;
    // Phones have no room for words in the header
    final small = MediaQuery.sizeOf(context).width < 1100;
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final mode = state.balloonDifficulty;
        final highest = state.balloonHighestOf(mode);
        return Scaffold(
          body: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF2E9BD6), Color(0xFF9BE3F2)],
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
                        const Expanded(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'Ballon Bande',
                              style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        DashButton(
                          icon: Icons.help_outline_rounded,
                          color: kDashYellow,
                          onTap: () => _push(GangHelpScreen(appState: state, sound: widget.sound)),
                        ),
                        const SizedBox(width: 10),
                        DashButton(
                          icon: Icons.auto_awesome_rounded,
                          label: small ? null : 'Helden',
                          color: state.gangUpgradeReady ? kDashGreen : Colors.white,
                          onTap: () => _push(GangTeamScreen(appState: state, sound: widget.sound)),
                        ),
                        const SizedBox(width: 10),
                        DashPill(child: GangCount(GangIcon.gem, '${state.balloonGems}', size: 17)),
                        const SizedBox(width: 10),
                        DashPill(
                          child: Row(
                            children: [
                              const Icon(Icons.star_rounded, color: Color(0xFFFFA91E), size: 24),
                              const SizedBox(width: 4),
                              Text(
                                '${state.balloonStars(mode)}/${GangLevels.count * 3}',
                                style: const TextStyle(color: kDashInk, fontSize: 17, fontWeight: FontWeight.w900),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        DifficultyPicker(appState: state, sound: widget.sound, small: small),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, box) {
                          final height = max(136.0, box.maxHeight / GangWorld.values.length - 12);
                          final controller = _scroll[mode] ??= ScrollController(
                            initialScrollOffset: height > 136 ? 0 : (highest - 1) ~/ GangLevels.perWorld * (height + 10),
                          );
                          return ListView(
                            key: ValueKey(mode),
                            controller: controller,
                            padding: const EdgeInsets.only(bottom: 12),
                            children: [
                              for (final world in GangWorld.values)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: SizedBox(height: height, child: _worldBand(mode, world, highest)),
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

  Widget _worldBand(BalloonDifficulty mode, GangWorld world, int highest) {
    final first = world.index * GangLevels.perWorld + 1;
    final colors = GangWorldColors.of(world);
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colors.light, colors.dark],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: colors.frame, width: 4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(left: 5, bottom: 5),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 1),
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.92), borderRadius: BorderRadius.circular(12)),
            child: Text(world.label, style: const TextStyle(color: kDashInk, fontSize: 15, fontWeight: FontWeight.w900)),
          ),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var n = first; n < first + GangLevels.perWorld; n++)
                  Expanded(
                    child: Padding(padding: const EdgeInsets.symmetric(horizontal: 5), child: _tile(mode, n, highest)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tile(BalloonDifficulty mode, int n, int highest) {
    final level = GangLevels.of(mode)[n - 1];
    final stars = widget.appState.balloonLevelProgress(n, mode).stars;
    final unlocked = n <= highest;
    final current = n == highest && stars == 0;
    return Semantics(
      button: true,
      label: unlocked ? 'Level $n, $stars Sterne' : 'Level $n gesperrt',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: unlocked
            ? () => _push(GangGameScreen(appState: widget.appState, sound: widget.sound, level: level))
            : widget.sound.playInvalid,
        child: Container(
          decoration: BoxDecoration(
            color: unlocked ? Colors.white.withValues(alpha: 0.95) : const Color(0x702B2140),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: current ? const Color(0xFFFF8A1E) : Colors.transparent, width: 4),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (!unlocked) const Icon(Icons.lock_rounded, color: Colors.white70, size: 22),
                      Text(
                        '$n',
                        style: TextStyle(
                          color: unlocked ? kDashInk : Colors.white70,
                          fontSize: unlocked ? 30 : 20,
                          height: 1.1,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      // The last level of a world has a big blimp
                      if (level.hasBoss)
                        const SizedBox(width: 56, height: 36, child: CustomPaint(painter: _BlimpPainter())),
                    ],
                  ),
                  if (unlocked)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var i = 0; i < 3; i++)
                          Icon(Icons.star_rounded, size: 22, color: i < stars ? const Color(0xFFFFA91E) : const Color(0xFFD5CEE2)),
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

class _BlimpPainter extends CustomPainter {
  const _BlimpPainter();

  @override
  void paint(Canvas canvas, Size size) =>
      drawBalloon(canvas, BalloonKind.blimp, size.center(const Offset(2, -2)), size.height * 0.46);

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
