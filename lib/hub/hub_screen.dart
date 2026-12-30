import 'dart:math';
import 'package:flutter/material.dart';
import '../core/app_state.dart';
import '../core/app_theme.dart';
import '../core/game_registry.dart';
import '../core/sound_service.dart';
import '../core/update_service.dart';
import '../core/widgets/avatar_widget.dart';
import '../core/widgets/parental_gate_dialog.dart';
import '../core/widgets/play_timer_overlay.dart';
import '../core/widgets/update_dialog.dart';
import '../games/balloon_gang/models/gang_levels.dart';
import '../games/balloon_gang/models/gang_types.dart';
import '../games/balloon_gang/rendering/gang_art.dart';
import '../games/balloon_gang/ui/gang_level_map.dart';
import '../games/block_blast/rendering/block_blast_painter.dart';
import '../games/block_blast/ui/block_blast_level_map.dart';
import '../games/candy_pop/models/candy_types.dart';
import '../games/candy_pop/rendering/candy_painter.dart';
import '../games/candy_pop/ui/candy_level_map.dart';
import '../games/dino_dash/logic/dash_track.dart';
import '../games/dino_dash/models/dash_types.dart';
import '../games/dino_dash/rendering/dash_hero.dart';
import '../games/dino_dash/rendering/dash_sprites.dart';
import '../games/dino_dash/ui/dash_level_map.dart';
import '../games/meowdoku/models/meowdoku_types.dart';
import '../games/meowdoku/rendering/meowdoku_painter.dart';
import '../games/meowdoku/ui/meowdoku_level_map.dart';
import '../games/monster_blast/models/monster_levels.dart';
import '../games/monster_blast/models/monster_types.dart';
import '../games/monster_blast/rendering/monster_art.dart';
import '../games/monster_blast/ui/monster_level_map.dart';
import '../games/neon_breaker/ui/breaker_level_map.dart';
import '../games/zottel_island/models/zot_save.dart';
import '../games/zottel_island/models/zot_species.dart';
import '../games/zottel_island/rendering/zot_figures.dart';
import '../games/zottel_island/ui/zot_world_screen.dart';
import 'skin_shop_dialog.dart';

class HubScreen extends StatefulWidget {
  final AppState appState;
  final SoundService sound;
  final UpdateService updater;

  const HubScreen({
    super.key,
    required this.appState,
    required this.sound,
    required this.updater,
  });

  @override
  State<HubScreen> createState() => _HubScreenState();
}

class _HubScreenState extends State<HubScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _bgCtrl;
  late final List<GameModule> _games;

  @override
  void initState() {
    super.initState();
    _bgCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 18))
      ..repeat();

    _games = [
      GameModule(
        id: 'candy_pop',
        title: 'Candy Pop',
        subtitle: 'Kombinieren & Sprengen',
        gradientColors: const [Color(0xFFFF4D9E), Color(0xFF7B2FF7)],
        glowColor: const Color(0xFFFF4D9E),
        previewBuilder: (size) => _CandyPreview(size: size),
        screenBuilder: (_, state, sound) => CandyLevelMapScreen(appState: state, sound: sound),
        starsEarned: (state) => state.totalCandyStars,
        maxStars: 90,
        progressBadge: (state) => 'Level ${state.candyHighestUnlocked}/30',
      ),
      GameModule(
        id: 'neon_breaker',
        title: 'Neon Breaker',
        subtitle: 'Power-Ups & Boss-Roboter',
        gradientColors: const [Color(0xFF00C2FF), Color(0xFF2855FF)],
        glowColor: const Color(0xFF2CF5FF),
        previewBuilder: (size) => _BreakerPreview(size: size),
        screenBuilder: (_, state, sound) => BreakerLevelMapScreen(appState: state, sound: sound),
        starsEarned: (state) => state.totalBreakerStars,
        maxStars: 150,
        progressBadge: (state) => 'Level ${state.breakerHighestUnlocked}/50',
      ),
      GameModule(
        id: 'meowdoku',
        title: 'Meowdoku',
        subtitle: 'Schlaue Katzen-Rätsel',
        gradientColors: const [Color(0xFF1ED796), Color(0xFF0A8F7A)],
        glowColor: const Color(0xFF1ED796),
        previewBuilder: (size) => _MeowPreview(size: size),
        screenBuilder: (_, state, sound) => MeowdokuLevelMapScreen(appState: state, sound: sound),
        starsEarned: (state) => state.totalMeowStars,
        maxStars: 90,
        progressBadge: (state) => 'Level ${state.meowHighestUnlocked}/30',
      ),
      GameModule(
        id: 'block_blast',
        title: 'Block Blast',
        subtitle: 'Blöcke & Mega-Kombos',
        gradientColors: const [Color(0xFFFF8C2B), Color(0xFFE53955)],
        glowColor: const Color(0xFFFF8C2B),
        previewBuilder: (size) => _BlockBlastPreview(size: size),
        screenBuilder: (_, state, sound) => BlockBlastLevelMapScreen(appState: state, sound: sound),
        starsEarned: (state) => state.totalBlockStars,
        maxStars: 75,
        progressBadge: (state) => 'Level ${state.blockHighestUnlocked}/25',
      ),
      GameModule(
        id: 'dino_dash',
        title: 'Dino Dash',
        subtitle: 'Rennen, Springen, Rutschen',
        gradientColors: const [Color(0xFFFFC83C), Color(0xFFE0762B)],
        glowColor: const Color(0xFFFFC83C),
        previewBuilder: (size) => _DashPreview(size: size),
        screenBuilder: (_, state, sound) => DashLevelMapScreen(appState: state, sound: sound),
        starsEarned: (state) => state.totalDashStars,
        maxStars: DashLevels.count * 3,
        progressBadge: (state) => 'Level ${state.dashHighestUnlocked}/${DashLevels.count}',
      ),
      GameModule(
        id: 'monster_blast',
        title: 'Monster Blast',
        subtitle: 'Antippen & Wegsprengen',
        gradientColors: const [Color(0xFF9B6BFF), Color(0xFF5B34C9)],
        glowColor: const Color(0xFF9B6BFF),
        previewBuilder: (size) => _MonsterPreview(size: size),
        screenBuilder: (_, state, sound) => MonsterLevelMapScreen(appState: state, sound: sound),
        starsEarned: (state) => state.totalMonsterStars,
        maxStars: MonsterLevels.all.length * 3,
        progressBadge: (state) => 'Level ${state.monsterHighestUnlocked}/${MonsterLevels.all.length}',
      ),
      GameModule(
        id: 'balloon_gang',
        title: 'Ballon Bande',
        subtitle: 'Helden bauen, Torte retten',
        gradientColors: const [Color(0xFF55C9F5), Color(0xFF2379C9)],
        glowColor: const Color(0xFF55C9F5),
        previewBuilder: (size) => _GangPreview(size: size),
        screenBuilder: (_, state, sound) => GangLevelMapScreen(appState: state, sound: sound),
        starsEarned: (state) => state.totalBalloonStars,
        maxStars: GangLevels.count * 3 * BalloonDifficulty.values.length,
        progressBadge: (state) => 'Level ${state.balloonHighestOf(state.balloonDifficulty)}/${GangLevels.count}',
      ),
      GameModule(
        id: 'zottel_island',
        title: 'Zottel Insel',
        subtitle: 'Entdecken, fangen, stark machen',
        gradientColors: const [Color(0xFF8BD94F), Color(0xFF2F9E5B)],
        glowColor: const Color(0xFF8BD94F),
        previewBuilder: (size) => _ZottelPreview(size: size),
        screenBuilder: (_, state, sound) => ZotWorldScreen(appState: state, sound: sound),
        starsEarned: (state) => state.zottel.stars,
        maxStars: ZotSave.maxStars,
        progressBadge: (state) => '${state.zottel.mons.length}/${ZotKind.smallOnes.length} Zottel',
      ),
    ];
  }

  @override
  void dispose() {
    _bgCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Rebuilds when a game or dialog above the hub is opened or closed.
    final hubVisible = ModalRoute.isCurrentOf(context) ?? true;
    return ListenableBuilder(
      listenable: Listenable.merge([widget.appState, widget.updater]),
      builder: (context, _) {
        final s = widget.appState;
        final patchReady = widget.updater.patchReadyToRestart;
        final hasUpdate = widget.updater.availableUpdate != null;

        // Never interrupt a running game: wait until the player is back in the hub.
        if (hubVisible && !s.timerExpired && widget.updater.shouldAutoPromptRestart) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted || !widget.updater.shouldAutoPromptRestart) return;
            if (!(ModalRoute.of(this.context)?.isCurrent ?? true)) return;
            widget.sound.playPowerUp();
            showRestartToApplyUpdateDialog(this.context, widget.updater, widget.sound);
          });
        }
        return Scaffold(
          backgroundColor: AppColors.bgDeep,
          body: Stack(
            children: [
              // Animated cosmic starfield
              Positioned.fill(
                child: AnimatedBuilder(
                  animation: _bgCtrl,
                  builder: (_, _) => CustomPaint(
                    painter: _StarfieldPainter(_bgCtrl.value),
                  ),
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 18),
                  child: Column(
                    children: [
                      // Top Bar
                      Row(
                        children: [
                          GestureDetector(
                            onTap: () {
                              widget.sound.playTap();
                              showSkinShopDialog(context, s, widget.sound);
                            },
                            child: AvatarWidget(avatar: s.selectedAvatar, size: 58),
                          ),
                          const SizedBox(width: 14),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ShaderMask(
                                shaderCallback: (bounds) => const LinearGradient(
                                  colors: [AppColors.neonCyan, AppColors.neonGold, AppColors.neonPink],
                                ).createShader(bounds),
                                child: const Text(
                                  'JOSHBOX',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 32,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 2.2,
                                  ),
                                ),
                              ),
                              const Text(
                                'Ohne Werbung · 100 % Offline',
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          const Spacer(),
                          // Stars balance
                          InkWell(
                            borderRadius: BorderRadius.circular(24),
                            onTap: () {
                              widget.sound.playTap();
                              showSkinShopDialog(context, s, widget.sound);
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              decoration: BoxDecoration(
                                color: AppColors.cardDark.withValues(alpha: 0.9),
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(color: AppColors.neonGold, width: 2),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.neonGold.withValues(alpha: 0.28),
                                    blurRadius: 12,
                                  ),
                                ],
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.star_rounded, color: AppColors.neonGold, size: 24),
                                  const SizedBox(width: 6),
                                  Text(
                                    '${s.availableStars}',
                                    style: const TextStyle(
                                      color: AppColors.neonGold,
                                      fontSize: 20,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          // Shop Button
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.neonPurple,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                              elevation: 6,
                            ),
                            onPressed: () {
                              widget.sound.playTap();
                              showSkinShopDialog(context, s, widget.sound);
                            },
                            icon: const Icon(Icons.auto_awesome_rounded, size: 20),
                            label: const Text(
                              'Skins',
                              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                            ),
                          ),
                          const SizedBox(width: 12),
                          if (patchReady) ...[
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.neonGreen,
                                foregroundColor: AppColors.bgDeep,
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                                elevation: 8,
                              ),
                              onPressed: () {
                                widget.sound.playTap();
                                showRestartToApplyUpdateDialog(context, widget.updater, widget.sound);
                              },
                              icon: const Icon(Icons.restart_alt_rounded, size: 20),
                              label: const Text(
                                'Neu starten!',
                                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
                              ),
                            ),
                            const SizedBox(width: 10),
                          ] else if (hasUpdate) ...[
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.neonGreen,
                                foregroundColor: AppColors.bgDeep,
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                                elevation: 8,
                              ),
                              onPressed: () {
                                widget.sound.playTap();
                                showUpdateDialog(context, widget.updater, widget.sound);
                              },
                              icon: const Icon(Icons.system_update_rounded, size: 20),
                              label: const Text(
                                'Update!',
                                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
                              ),
                            ),
                            const SizedBox(width: 10),
                          ],
                          // Parent hold button
                          HoldToOpenParentButton(
                            onUnlocked: () {
                              widget.sound.playTap();
                              showParentSettingsDialog(context, s, widget.sound, widget.updater);
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      // Game cards
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, box) {
                            const gap = 14.0;
                            Widget card(GameModule game) => _GameCard(
                                  module: game,
                                  appState: s,
                                  onTap: () {
                                    widget.sound.playTap();
                                    widget.sound.hapticMedium();
                                    Navigator.of(context).push(
                                      PageRouteBuilder(
                                        pageBuilder: (_, _, _) => game.screenBuilder(context, s, widget.sound),
                                        transitionsBuilder: (_, anim, _, child) =>
                                            FadeTransition(opacity: anim, child: child),
                                        transitionDuration: const Duration(milliseconds: 220),
                                      ),
                                    );
                                  },
                                );

                            // Tablets: two rows; with an odd number the lower cards are wider
                            if (box.maxHeight >= 480) {
                              final perRow = (_games.length / 2).ceil();
                              return Column(
                                children: [
                                  for (final (row, games) in [_games.take(perRow), _games.skip(perRow)].indexed) ...[
                                    if (row > 0) const SizedBox(height: 18),
                                    Expanded(
                                      child: Row(
                                        children: [
                                          for (final (i, game) in games.indexed) ...[
                                            if (i > 0) const SizedBox(width: 18),
                                            Expanded(child: card(game)),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ],
                                ],
                              );
                            }
                            var width = (box.maxWidth - gap * (_games.length - 1)) / _games.length;
                            // Small screens scroll; half a card peeks out to show that there is more.
                            if (width < 135) width = (box.maxWidth - gap * 4) / 4.5;
                            return ListView.separated(
                              scrollDirection: Axis.horizontal,
                              clipBehavior: Clip.none,
                              itemCount: _games.length,
                              separatorBuilder: (_, _) => const SizedBox(width: gap),
                              itemBuilder: (_, i) => SizedBox(width: width, child: card(_games[i])),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (s.timerExpired) PlayTimerOverlay(appState: s),
            ],
          ),
        );
      },
    );
  }
}

class _GameCard extends StatefulWidget {
  final GameModule module;
  final AppState appState;
  final VoidCallback onTap;

  const _GameCard({
    required this.module,
    required this.appState,
    required this.onTap,
  });

  @override
  State<_GameCard> createState() => _GameCardState();
}

class _GameCardState extends State<_GameCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final m = widget.module;
    final stars = m.starsEarned(widget.appState);
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.965 : 1.0,
        duration: const Duration(milliseconds: 110),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(32),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: m.gradientColors,
            ),
            boxShadow: [
              BoxShadow(
                color: m.glowColor.withValues(alpha: 0.42),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(32),
            child: Stack(
              children: [
                // Glossy top sheen
                Positioned(
                  top: -40,
                  left: -40,
                  right: -40,
                  height: 180,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.white.withValues(alpha: 0.28),
                          Colors.white.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final compact = constraints.maxWidth < 210;
                    final pad = compact ? 12.0 : 18.0;
                    final titleSize = compact ? 19.0 : 25.0;
                    final subSize = compact ? 11.0 : 13.0;
                    final badgeSize = compact ? 10.0 : 12.0;
                    return Padding(
                      padding: EdgeInsets.all(pad),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Container(
                                  padding: EdgeInsets.symmetric(horizontal: compact ? 6 : 10, vertical: compact ? 3 : 5),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.25),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      m.progressBadge(widget.appState),
                                      maxLines: 1,
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: badgeSize,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              Container(
                                padding: EdgeInsets.symmetric(horizontal: compact ? 6 : 8, vertical: compact ? 3 : 4),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.25),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.star_rounded, color: AppColors.neonGold, size: compact ? 13 : 16),
                                    const SizedBox(width: 2),
                                    Text(
                                      '$stars/${m.maxStars}',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: badgeSize,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          Expanded(
                            child: Center(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: m.previewBuilder(compact ? 104 : 126),
                              ),
                            ),
                          ),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              m.title,
                              maxLines: 1,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: titleSize,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.3,
                                shadows: const [
                                  Shadow(color: Colors.black38, blurRadius: 8, offset: Offset(0, 3)),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            m.subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.92),
                              fontSize: subSize,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(height: compact ? 7 : 10),
                          Container(
                            width: double.infinity,
                            padding: EdgeInsets.symmetric(vertical: compact ? 7 : 9),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.play_arrow_rounded, color: m.gradientColors.last, size: compact ? 20 : 24),
                                const SizedBox(width: 3),
                                Text(
                                  'SPIELEN',
                                  style: TextStyle(
                                    color: m.gradientColors.last,
                                    fontSize: compact ? 13 : 16,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.9,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Four monsters around a bomb and a rocket.
class _MonsterPreview extends StatelessWidget {
  final double size;
  const _MonsterPreview({required this.size});

  @override
  Widget build(BuildContext context) {
    const pieces = [
      (PieceKind.cube, 0),
      (PieceKind.cube, 1),
      (PieceKind.rocketV, 0),
      (PieceKind.cube, 2),
      (PieceKind.bomb, 0),
      (PieceKind.cube, 3),
      (PieceKind.rainbow, 1),
      (PieceKind.cube, 4),
      (PieceKind.cube, 0),
    ];
    return SizedBox.square(
      dimension: size,
      child: Column(
        children: [
          for (var r = 0; r < 3; r++)
            Expanded(
              child: Row(
                children: [
                  for (final (kind, color) in pieces.skip(r * 3).take(3))
                    Expanded(child: SizedBox.expand(child: CustomPaint(painter: MonsterPiecePainter(kind, color: color)))),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _DashPreview extends StatelessWidget {
  final double size;
  const _DashPreview({required this.size});

  @override
  Widget build(BuildContext context) {
    return SizedBox(width: size, height: size, child: const CustomPaint(painter: _DashPreviewPainter()));
  }
}

/// Rexi running towards the player on a sunny jungle track.
class _DashPreviewPainter extends CustomPainter {
  const _DashPreviewPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final look = DashLook.of(DashWorld.jungle);
    final w = size.width, h = size.height;
    final frame = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(w * 0.2));
    canvas.save();
    canvas.clipRRect(frame);
    canvas.drawRect(Offset.zero & size, Paint()..color = look.skyTop);
    canvas.drawCircle(Offset(w * 0.8, h * 0.2), w * 0.1, Paint()..color = const Color(0xFFFFF3B0));
    canvas.drawOval(Rect.fromLTWH(-w * 0.3, h * 0.36, w * 1.6, h), Paint()..color = look.groundA);
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.42, h * 0.37)
        ..lineTo(w * 0.58, h * 0.37)
        ..lineTo(w * 1.05, h)
        ..lineTo(-w * 0.05, h)
        ..close(),
      Paint()..color = look.pathA,
    );
    final sprites = DashSprites(DashWorld.jungle);
    void sprite(DashSprite s, double x, double y, double scale) {
      canvas.save();
      canvas.translate(w * x, h * y);
      canvas.scale(w * scale);
      canvas.drawPicture(sprites.get(s, 0));
      canvas.restore();
    }

    sprite(DashSprite.decoA, 0.13, 0.62, 0.13);
    sprite(DashSprite.decoB, 0.88, 0.62, 0.11);
    sprite(DashSprite.coin, 0.84, 0.78, 0.2);
    canvas.translate(w * 0.46, h * 0.95);
    canvas.scale(w * 0.4);
    drawDashHero(canvas, DashSkinId.rexi, const DashPose(run: 1.1, time: 0.5, happy: true), front: true);
    canvas.restore();
    sprites.dispose();
    canvas.drawRRect(
      frame.deflate(1.5),
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _CandyPreview extends StatelessWidget {
  final double size;
  const _CandyPreview({required this.size});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size * 0.85,
      child: CustomPaint(painter: _CandyPreviewPainter()),
    );
  }
}

class _CandyPreviewPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = size.width * 0.2;
    drawGemShape(
      canvas,
      center: Offset(cx - r * 1.15, cy - r * 0.72),
      radius: r,
      gemColor: GemColor.red,
      theme: CandyThemeId.sweets,
    );
    drawGemShape(
      canvas,
      center: Offset(cx + r * 1.15, cy - r * 0.72),
      radius: r,
      gemColor: GemColor.blue,
      theme: CandyThemeId.sweets,
      special: SpecialType.stripedH,
    );
    drawGemShape(
      canvas,
      center: Offset(cx - r * 1.15, cy + r * 0.85),
      radius: r,
      gemColor: GemColor.yellow,
      theme: CandyThemeId.sweets,
    );
    drawGemShape(
      canvas,
      center: Offset(cx + r * 1.15, cy + r * 0.85),
      radius: r,
      gemColor: GemColor.purple,
      theme: CandyThemeId.sweets,
      special: SpecialType.bomb,
      time: 0.4,
    );
    drawGemShape(
      canvas,
      center: Offset(cx, cy + r * 0.05),
      radius: r * 0.92,
      gemColor: GemColor.green,
      theme: CandyThemeId.sweets,
      special: SpecialType.rainbow,
      time: 0.3,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _BreakerPreview extends StatelessWidget {
  final double size;
  const _BreakerPreview({required this.size});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size * 0.85,
      child: CustomPaint(painter: _BreakerPreviewPainter()),
    );
  }
}

class _BreakerPreviewPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final brickColors = [
      const Color(0xFFFF3D8B),
      const Color(0xFFFFCF36),
      const Color(0xFF33F084),
    ];
    final bw = size.width * 0.28;
    final bh = size.height * 0.155;
    for (var row = 0; row < 2; row++) {
      for (var col = 0; col < 3; col++) {
        final x = size.width * 0.055 + col * (bw + size.width * 0.028);
        final y = size.height * 0.1 + row * (bh + size.height * 0.065);
        final rect = Rect.fromLTWH(x, y, bw, bh);
        final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(6));
        final base = brickColors[(row + col) % 3];
        canvas.drawRRect(rrect.shift(const Offset(0, 2.5)), Paint()..color = Colors.black.withValues(alpha: 0.3));
        canvas.drawRRect(
          rrect,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color.lerp(base, Colors.white, 0.38)!, base, Color.lerp(base, Colors.black, 0.32)!],
            ).createShader(rect),
        );
        canvas.drawRRect(
          rrect,
          Paint()
            ..color = Colors.white.withValues(alpha: 0.65)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2,
        );
      }
    }
    // Fiery comet trail & glossy ball
    final ballPos = Offset(size.width * 0.6, size.height * 0.56);
    for (var i = 4; i >= 1; i--) {
      final t = 1 - i / 5;
      canvas.drawCircle(
        ballPos + Offset(-i * 6.5, i * 5.2),
        10.5 * t,
        Paint()..color = Color.lerp(const Color(0xFFFF6D00), const Color(0xFFFFF59D), t)!.withValues(alpha: 0.55 * t),
      );
    }
    canvas.drawCircle(
      ballPos,
      11.5,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.3, -0.3),
          colors: [Colors.white, Color(0xFFFFEB3B), Color(0xFFFF5722)],
        ).createShader(Rect.fromCircle(center: ballPos, radius: 11.5)),
    );
    // Futuristic hover-craft paddle
    final pRect = Rect.fromCenter(center: Offset(size.width * 0.5, size.height * 0.84), width: size.width * 0.62, height: 16);
    final pRRect = RRect.fromRectAndRadius(pRect, const Radius.circular(8));
    canvas.drawOval(
      Rect.fromCenter(center: Offset(size.width * 0.5, size.height * 0.91), width: size.width * 0.45, height: 12),
      Paint()..color = AppColors.neonCyan.withValues(alpha: 0.45),
    );
    canvas.drawRRect(
      pRRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white, AppColors.neonCyan, Color(0xFF0A4E7A)],
        ).createShader(pRect),
    );
    canvas.drawRRect(
      pRRect,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _MeowPreview extends StatelessWidget {
  final double size;
  const _MeowPreview({required this.size});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size * 0.85,
      child: CustomPaint(painter: _MeowPreviewPainter()),
    );
  }
}

class _MeowPreviewPainter extends CustomPainter {
  static const _level = MeowLevel(
    number: 0,
    size: 3,
    title: '',
    regions: [
      [0, 1, 1],
      [0, 0, 1],
      [2, 2, 2],
    ],
    solution: [0, 2, 1],
  );

  @override
  void paint(Canvas canvas, Size size) {
    final side = min(size.width, size.height) - 8;
    final cell = side / 3;
    canvas.save();
    canvas.translate((size.width - side) / 2, (size.height - side) / 2);
    const MeowBoardPainter(_level).paint(canvas, Size.square(side));
    for (final (r, c) in const [(0, 1), (1, 0), (2, 2)]) {
      drawMeowPaw(canvas, Offset((c + 0.5) * cell, (r + 0.5) * cell), cell * 0.18, MeowColors.ink.withValues(alpha: 0.32));
    }
    for (final (r, c, skin) in const [
      (0, 0, MeowSkinId.calico),
      (1, 2, MeowSkinId.tiger),
      (2, 1, MeowSkinId.spaceCat),
    ]) {
      drawMeowCat(
        canvas,
        center: Offset((c + 0.5) * cell, (r + 0.47) * cell),
        radius: cell * 0.46,
        skin: skin,
        body: true,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _BlockBlastPreview extends StatelessWidget {
  final double size;
  const _BlockBlastPreview({required this.size});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size * 0.85,
      child: CustomPaint(painter: _BlockBlastPreviewPainter()),
    );
  }
}

class _BlockBlastPreviewPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cell = min(size.width / 4.2, size.height / 3.4);
    final left = (size.width - cell * 4) / 2;
    final top = (size.height - cell * 3) / 2;
    // Glowing golden cleared line hint across bottom row
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(left - 3, top + cell * 2 - 2, cell * 4 + 6, cell + 4),
        const Radius.circular(8),
      ),
      Paint()..color = AppColors.neonGold.withValues(alpha: 0.35),
    );
    // 2x2 blue block
    for (final (r, c) in [(0, 0), (0, 1), (1, 0), (1, 1)]) {
      drawBlockCell(canvas, Rect.fromLTWH(left + c * cell, top + r * cell, cell, cell), 4, BlockSkinId.neonCube);
    }
    // L-shaped orange/gold block with a star gem
    drawBlockCell(canvas, Rect.fromLTWH(left + 2.15 * cell, top + 0.05 * cell, cell, cell), 2, BlockSkinId.neonCube, hasGem: true);
    drawBlockCell(canvas, Rect.fromLTWH(left + 2.15 * cell, top + 1.05 * cell, cell, cell), 1, BlockSkinId.neonCube);
    drawBlockCell(canvas, Rect.fromLTWH(left + 3.15 * cell, top + 1.05 * cell, cell, cell), 1, BlockSkinId.neonCube);
    // Bottom glowing completed row preview
    for (var c = 0; c < 4; c++) {
      drawBlockCell(
        canvas,
        Rect.fromLTWH(left + c * cell, top + cell * 2, cell, cell),
        c == 2 ? 3 : 6,
        BlockSkinId.neonCube,
        willClearGlow: true,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _GangPreview extends StatelessWidget {
  final double size;
  const _GangPreview({required this.size});

  @override
  Widget build(BuildContext context) =>
      SizedBox(width: size, height: size * 0.85, child: CustomPaint(painter: _GangPreviewPainter()));
}

class _GangPreviewPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    drawBalloon(canvas, BalloonKind.red, Offset(w * 0.16, h * 0.24), w * 0.12);
    drawBalloon(canvas, BalloonKind.yellow, Offset(w * 0.5, h * 0.17), w * 0.12);
    drawBalloon(canvas, BalloonKind.blue, Offset(w * 0.84, h * 0.26), w * 0.12);
    drawGuard(canvas, GuardKind.octopus, Offset(w * 0.77, h * 0.72), w * 0.21);
    drawGuard(canvas, GuardKind.hedgehog, Offset(w * 0.3, h * 0.7), w * 0.24);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ZottelPreview extends StatelessWidget {
  final double size;
  const _ZottelPreview({required this.size});

  @override
  Widget build(BuildContext context) =>
      SizedBox(width: size, height: size * 0.85, child: CustomPaint(painter: _ZottelPreviewPainter()));
}

class _ZottelPreviewPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    drawZot(canvas, ZotKind.russel, Offset(w * 0.76, h * 0.8), w * 0.2, faceLeft: true);
    drawZot(canvas, ZotKind.pfuetzel, Offset(w * 0.24, h * 0.8), w * 0.2);
    drawZot(canvas, ZotKind.loewi, Offset(w * 0.5, h * 0.98), w * 0.25);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _StarfieldPainter extends CustomPainter {
  final double phase;
  static final List<Offset> _stars = List.generate(
    75,
    (i) => Offset(
      ((i * 197.3) % 1000) / 1000,
      ((i * 353.7) % 1000) / 1000,
    ),
  );

  _StarfieldPainter(this.phase);

  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF0A0E24), Color(0xFF151E44), Color(0xFF1C1642)],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, bg);

    // Soft nebula blobs
    final blob1 = Paint()
      ..shader = RadialGradient(
        colors: [AppColors.neonPink.withValues(alpha: 0.16), Colors.transparent],
      ).createShader(Rect.fromCircle(center: Offset(size.width * 0.2, size.height * 0.25), radius: size.width * 0.35));
    canvas.drawRect(Offset.zero & size, blob1);

    final blob2 = Paint()
      ..shader = RadialGradient(
        colors: [AppColors.neonCyan.withValues(alpha: 0.16), Colors.transparent],
      ).createShader(Rect.fromCircle(center: Offset(size.width * 0.8, size.height * 0.72), radius: size.width * 0.38));
    canvas.drawRect(Offset.zero & size, blob2);

    // Twinkling stars + occasional shooting star
    final p = Paint();
    for (var i = 0; i < _stars.length; i++) {
      final st = _stars[i];
      final twinkle = 0.3 + 0.7 * (0.5 + 0.5 * sin(phase * 2 * pi * (1 + (i % 3)) + i));
      p.color = Colors.white.withValues(alpha: twinkle * 0.88);
      final r = (i % 5 == 0) ? 2.6 : 1.4;
      canvas.drawCircle(Offset(st.dx * size.width, st.dy * size.height), r, p);
    }
    final sT = (phase * 3.0) % 1.0;
    if (sT < 0.22) {
      final t = sT / 0.22;
      final sx = size.width * (0.1 + t * 0.55);
      final sy = size.height * (0.06 + t * 0.3);
      canvas.drawLine(
        Offset(sx - 68, sy - 38),
        Offset(sx, sy),
        Paint()
          ..shader = LinearGradient(
            colors: [Colors.white.withValues(alpha: 0.0), Colors.white.withValues(alpha: 0.75 * (1 - t))],
          ).createShader(Rect.fromPoints(Offset(sx - 68, sy - 38), Offset(sx, sy)))
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _StarfieldPainter oldDelegate) => oldDelegate.phase != phase;
}
