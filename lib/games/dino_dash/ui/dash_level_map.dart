import 'dart:math';
import 'package:flutter/material.dart';
import '../../../core/app_state.dart';
import '../../../core/app_theme.dart';
import '../../../core/sound_service.dart';
import '../logic/dash_track.dart';
import '../models/dash_types.dart';
import '../rendering/dash_hero.dart';
import '../rendering/dash_sprites.dart';
import 'dash_game_screen.dart';
import 'dash_widgets.dart';

class DashLevelMapScreen extends StatelessWidget {
  final AppState appState;
  final SoundService sound;

  const DashLevelMapScreen({super.key, required this.appState, required this.sound});

  void _open(BuildContext context, DashLevel level) {
    sound.playTap();
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => DashGameScreen(appState: appState, sound: sound, level: level)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final highest = appState.dashHighestUnlocked;
        return Scaffold(
          backgroundColor: const Color(0xFF3AA8F5),
          body: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF3AA8F5), Color(0xFFA8E6F5)],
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
                            sound.playTap();
                            Navigator.of(context).pop();
                          },
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Dino Dash',
                                style: TextStyle(color: Colors.white, fontSize: 28, height: 1.1, fontWeight: FontWeight.w900),
                              ),
                              Text(
                                '${appState.selectedDashSkin.label} · ${appState.totalDashStars}/${DashLevels.count * 3} Sterne',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: kDashInk, fontSize: 13, fontWeight: FontWeight.w800),
                              ),
                            ],
                          ),
                        ),
                        if (appState.dashEndlessHighScore > 0) ...[
                          Text(
                            'Rekord: ${appState.dashEndlessHighScore}',
                            style: const TextStyle(color: kDashInk, fontSize: 15, fontWeight: FontWeight.w900),
                          ),
                          const SizedBox(width: 12),
                        ],
                        DashButton(
                          icon: Icons.all_inclusive_rounded,
                          label: 'Endlos-Lauf',
                          onTap: () => _open(
                            context,
                            DashLevels.endless(DashWorld.values[Random().nextInt((highest - 1) ~/ DashLevels.perWorld + 1)]),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, box) {
                          // All four worlds fit on a tablet; phones scroll.
                          final height = max(104.0, box.maxHeight / DashWorld.values.length - 12);
                          return ListView(
                            padding: const EdgeInsets.only(bottom: 12),
                            children: [
                              for (final world in DashWorld.values)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: SizedBox(
                                    height: height,
                                    child: _WorldRow(
                                      world: world,
                                      highest: highest,
                                      appState: appState,
                                      onLevel: (level) => _open(context, level),
                                      onLocked: sound.playInvalid,
                                    ),
                                  ),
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
}

class _WorldRow extends StatelessWidget {
  final DashWorld world;
  final int highest;
  final AppState appState;
  final void Function(DashLevel) onLevel;
  final VoidCallback onLocked;

  const _WorldRow({
    required this.world,
    required this.highest,
    required this.appState,
    required this.onLevel,
    required this.onLocked,
  });

  @override
  Widget build(BuildContext context) {
    final first = world.index * DashLevels.perWorld + 1;
    return ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: CustomPaint(
        painter: _WorldBandPainter(world, dimmed: highest < first),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 12, 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: 112,
                child: Align(
                  alignment: Alignment.topLeft,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.9), borderRadius: BorderRadius.circular(12)),
                      child: Text(
                        world.label,
                        style: const TextStyle(color: kDashInk, fontSize: 16, fontWeight: FontWeight.w900),
                      ),
                    ),
                  ),
                ),
              ),
              for (var n = first; n < first + DashLevels.perWorld; n++)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    child: _LevelTile(
                      number: n,
                      stars: appState.dashLevelProgress(n).stars,
                      unlocked: n <= highest,
                      accent: DashLook.of(world).accent,
                      hero: n == highest && appState.dashLevelProgress(n).stars == 0 ? appState.selectedDashSkin : null,
                      onTap: n <= highest ? () => onLevel(DashLevels.all[n - 1]) : onLocked,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LevelTile extends StatelessWidget {
  final int number;
  final int stars;
  final bool unlocked;
  final Color accent;

  /// The player's dino waits on the next level.
  final DashSkinId? hero;
  final VoidCallback onTap;

  const _LevelTile({
    required this.number,
    required this.stars,
    required this.unlocked,
    required this.accent,
    required this.hero,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final skin = hero;
    return Semantics(
      button: true,
      label: unlocked ? 'Level $number, $stars Sterne' : 'Level $number gesperrt',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            color: unlocked ? Colors.white.withValues(alpha: 0.95) : const Color(0x7A2B2140),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: skin != null ? kDashYellow : (unlocked ? accent : Colors.transparent), width: 4),
          ),
          child: Row(
            children: [
              if (skin != null)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(left: 4),
                    child: SizedBox.expand(
                      child: CustomPaint(painter: DashHeroPainter(skin, pose: const DashPose(standing: true, time: 1, waving: true))),
                    ),
                  ),
                ),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: unlocked
                        ? Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '$number',
                                style: const TextStyle(color: kDashInk, fontSize: 32, height: 1.1, fontWeight: FontWeight.w900),
                              ),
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
                          )
                        : Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.lock_rounded, color: Colors.white70, size: 26),
                              Text(
                                '$number',
                                style: const TextStyle(color: Colors.white70, fontSize: 16, fontWeight: FontWeight.w900),
                              ),
                            ],
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Little landscape of the world behind its five levels.
class _WorldBandPainter extends CustomPainter {
  final DashWorld world;
  final bool dimmed;
  const _WorldBandPainter(this.world, {required this.dimmed});

  @override
  void paint(Canvas canvas, Size size) {
    final look = DashLook.of(world);
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [look.skyTop, look.skyBottom],
        ).createShader(rect),
    );
    final h = size.height;
    final hills = Path()..moveTo(0, h);
    for (var i = 0; i <= 40; i++) {
      hills.lineTo(size.width * i / 40, h * (0.62 + 0.12 * sin(i * 0.55 + world.index * 2)));
    }
    canvas.drawPath(hills..lineTo(size.width, h), Paint()..color = look.hillNear);
    canvas.drawRect(Rect.fromLTRB(0, h * 0.8, size.width, h), Paint()..color = look.groundA);
    final sprites = DashSprites(world);
    for (final (sprite, x, scale) in const [(DashSprite.decoA, 44.0, 0.2), (DashSprite.decoB, 98.0, 0.2)]) {
      canvas.save();
      canvas.translate(x, h * 0.92);
      canvas.scale(h * scale);
      canvas.drawPicture(sprites.get(sprite, 0));
      canvas.restore();
    }
    sprites.dispose();
    if (dimmed) canvas.drawRect(rect, Paint()..color = const Color(0x552B2140));
  }

  @override
  bool shouldRepaint(covariant _WorldBandPainter oldDelegate) =>
      oldDelegate.world != world || oldDelegate.dimmed != dimmed;
}
