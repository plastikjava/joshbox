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
import '../games/candy_pop/ui/candy_level_map.dart';
import '../games/meowdoku/rendering/meowdoku_painter.dart';
import '../games/meowdoku/ui/meowdoku_level_map.dart';
import '../games/neon_breaker/ui/breaker_level_map.dart';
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
        maxStars: 75,
        progressBadge: (state) => 'Level ${state.breakerHighestUnlocked}/25',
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
    ];
  }

  @override
  void dispose() {
    _bgCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([widget.appState, widget.updater]),
      builder: (context, _) {
        final s = widget.appState;
        final hasUpdate = widget.updater.availableUpdate != null;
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
                          if (hasUpdate) ...[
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
                      // Game Cards Grid (balanced 3-column layout)
                      Expanded(
                        child: Row(
                          children: [
                            for (var i = 0; i < _games.length; i++)
                              Expanded(
                                child: Padding(
                                  padding: EdgeInsets.only(right: i < _games.length - 1 ? 14 : 0),
                                  child: _GameCard(
                                    module: _games[i],
                                    appState: s,
                                    onTap: () {
                                      widget.sound.playTap();
                                      widget.sound.hapticMedium();
                                      Navigator.of(context).push(
                                        PageRouteBuilder(
                                          pageBuilder: (_, _, _) =>
                                              _games[i].screenBuilder(context, s, widget.sound),
                                          transitionsBuilder: (_, anim, _, child) =>
                                              FadeTransition(opacity: anim, child: child),
                                          transitionDuration: const Duration(milliseconds: 220),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ),
                          ],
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
                Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.25),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Text(
                              m.progressBadge(widget.appState),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.25),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.star_rounded, color: AppColors.neonGold, size: 16),
                                const SizedBox(width: 3),
                                Text(
                                  '$stars/${m.maxStars}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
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
                            child: m.previewBuilder(126),
                          ),
                        ),
                      ),
                      Text(
                        m.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 25,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.4,
                          shadows: [
                            Shadow(color: Colors.black38, blurRadius: 8, offset: Offset(0, 3)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        m.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.92),
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.play_arrow_rounded, color: m.gradientColors.last, size: 24),
                            const SizedBox(width: 4),
                            Text(
                              'SPIELEN',
                              style: TextStyle(
                                color: m.gradientColors.last,
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.1,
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
          ),
        ),
      ),
    );
  }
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
    final colors = [
      const Color(0xFFFF4D6D),
      const Color(0xFFFFD147),
      const Color(0xFF42F58D),
      const Color(0xFF4ECBFF),
    ];
    final offsets = [
      Offset(-size.width * 0.24, -size.height * 0.18),
      Offset(size.width * 0.22, -size.height * 0.15),
      Offset(-size.width * 0.18, size.height * 0.22),
      Offset(size.width * 0.24, size.height * 0.2),
    ];
    for (var i = 0; i < 4; i++) {
      final pos = Offset(cx, cy) + offsets[i];
      canvas.drawCircle(
        pos + const Offset(0, 4),
        size.width * 0.17,
        Paint()..color = Colors.black.withValues(alpha: 0.22),
      );
      canvas.drawCircle(pos, size.width * 0.17, Paint()..color = colors[i]);
      canvas.drawCircle(
        pos + Offset(-size.width * 0.05, -size.width * 0.05),
        size.width * 0.06,
        Paint()..color = Colors.white.withValues(alpha: 0.55),
      );
    }
    // Center rainbow star badge
    canvas.drawCircle(Offset(cx, cy), size.width * 0.14, Paint()..color = Colors.white);
    canvas.drawCircle(Offset(cx, cy), size.width * 0.09, Paint()..color = AppColors.neonGold);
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
      const Color(0xFFFF4D9E),
      const Color(0xFFFFD147),
      const Color(0xFF42F58D),
    ];
    final bw = size.width * 0.28;
    final bh = size.height * 0.14;
    for (var row = 0; row < 2; row++) {
      for (var col = 0; col < 3; col++) {
        final x = size.width * 0.06 + col * (bw + size.width * 0.03);
        final y = size.height * 0.12 + row * (bh + size.height * 0.06);
        final rect = RRect.fromRectAndRadius(Rect.fromLTWH(x, y, bw, bh), const Radius.circular(6));
        canvas.drawRRect(rect, Paint()..color = brickColors[(row + col) % 3]);
      }
    }
    // Trail & ball
    final ballPos = Offset(size.width * 0.58, size.height * 0.58);
    canvas.drawCircle(ballPos + const Offset(-16, 14), 5, Paint()..color = Colors.white.withValues(alpha: 0.3));
    canvas.drawCircle(ballPos + const Offset(-8, 7), 7, Paint()..color = Colors.white.withValues(alpha: 0.55));
    canvas.drawCircle(ballPos, 11, Paint()..color = Colors.white);
    // Paddle
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(size.width * 0.5, size.height * 0.84), width: size.width * 0.54, height: 14),
        const Radius.circular(7),
      ),
      Paint()..color = AppColors.neonCyan,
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
  @override
  void paint(Canvas canvas, Size size) {
    final s = min(size.width, size.height) * 0.88;
    final left = (size.width - s) / 2;
    final top = (size.height - s) / 2;
    final cell = s / 2;
    final colors = [
      const Color(0xFFFFA5B8),
      const Color(0xFF7FD7FF),
      const Color(0xFFFFE57F),
      const Color(0xFFCFA6FF),
    ];
    final boardRRect = RRect.fromRectAndRadius(Rect.fromLTWH(left, top, s, s), const Radius.circular(14));
    canvas.save();
    canvas.clipRRect(boardRRect);
    for (var r = 0; r < 2; r++) {
      for (var c = 0; c < 2; c++) {
        canvas.drawRect(
          Rect.fromLTWH(left + c * cell, top + r * cell, cell, cell),
          Paint()..color = colors[r * 2 + c],
        );
      }
    }
    final line = Paint()
      ..color = const Color(0xFF181E3A)
      ..strokeWidth = 3;
    canvas.drawLine(Offset(left + cell, top), Offset(left + cell, top + s), line);
    canvas.drawLine(Offset(left, top + cell), Offset(left + s, top + cell), line);
    // Cute cat in top-left
    drawMeowCat(
      canvas,
      center: Offset(left + cell * 0.5, top + cell * 0.5),
      radius: cell * 0.4,
      skin: MeowSkinId.calico,
      happy: true,
    );
    // X marks in other 3 cells
    final xp = Paint()
      ..color = const Color(0xFF1D2342).withValues(alpha: 0.72)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (final pt in [
      Offset(left + cell * 1.5, top + cell * 0.5),
      Offset(left + cell * 0.5, top + cell * 1.5),
      Offset(left + cell * 1.5, top + cell * 1.5),
    ]) {
      final h = cell * 0.16;
      canvas.drawLine(pt + Offset(-h, -h), pt + Offset(h, h), xp);
      canvas.drawLine(pt + Offset(h, -h), pt + Offset(-h, h), xp);
    }
    canvas.restore();
    canvas.drawRRect(
      boardRRect,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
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

    // Twinkling stars
    final p = Paint();
    for (var i = 0; i < _stars.length; i++) {
      final st = _stars[i];
      final twinkle = 0.3 + 0.7 * (0.5 + 0.5 * sin(phase * 2 * pi * (1 + (i % 3)) + i));
      p.color = Colors.white.withValues(alpha: twinkle * 0.85);
      final r = (i % 5 == 0) ? 2.4 : 1.4;
      canvas.drawCircle(Offset(st.dx * size.width, st.dy * size.height), r, p);
    }
  }

  @override
  bool shouldRepaint(covariant _StarfieldPainter oldDelegate) => oldDelegate.phase != phase;
}
