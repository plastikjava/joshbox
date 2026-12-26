import 'package:flutter/material.dart';
import '../../../core/app_state.dart';
import '../../../core/sound_service.dart';
import '../../../core/widgets/play_timer_overlay.dart';
import '../../dino_dash/ui/dash_widgets.dart';
import '../models/gang_types.dart';
import '../rendering/gang_art.dart';
import 'gang_widgets.dart';

/// Permanent upgrades: gems make heroes and the team stronger for every level.
class GangTeamScreen extends StatelessWidget {
  final AppState appState;
  final SoundService sound;
  const GangTeamScreen({super.key, required this.appState, required this.sound});

  void _buy(String id, int cost) {
    if (appState.buyBalloonUpgrade(id, cost)) {
      sound.playPowerUp();
      sound.hapticMedium();
    } else {
      sound.playInvalid();
    }
  }

  static String _nextGuardStep(GuardKind kind, int level) {
    if (level >= GuardStats.maxLevel) return 'Super-Held!';
    if (kind == GuardKind.chicken) return 'Nächste Stufe: mehr Münzen';
    if (level + 1 == 5 || level + 1 == GuardStats.maxLevel) return 'Nächste Stufe: extra stark!';
    return kind == GuardKind.penguin ? 'Nächste Stufe: länger kalt' : 'Nächste Stufe: schneller und weiter';
  }

  static String _teamValue(TeamUpgrade upgrade, int level) {
    final loadout = Loadout(coins: level, hearts: level, confetti: level);
    return switch (upgrade) {
      TeamUpgrade.coins => '${loadout.startCoins} Münzen',
      TeamUpgrade.hearts => '${loadout.startHearts} Herzen',
      TeamUpgrade.confetti => 'Kraft ${loadout.confettiDamage}',
    };
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) => Scaffold(
        body: Stack(
          children: [
            DecoratedBox(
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
                              sound.playTap();
                              Navigator.of(context).pop();
                            },
                          ),
                          const SizedBox(width: 14),
                          const Text(
                            'Meine Helden',
                            style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900),
                          ),
                          const Spacer(),
                          DashPill(child: GangCount(GangIcon.gem, '${appState.balloonGems}')),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, box) {
                            final height = ((box.maxHeight - 42) / 3).clamp(158.0, 230.0);
                            return ListView(
                              padding: const EdgeInsets.only(bottom: 12),
                              children: [
                                for (final row in [
                                  [for (final k in GuardKind.values.take(3)) _guard(k)],
                                  [for (final k in GuardKind.values.skip(3)) _guard(k)],
                                  [for (final t in TeamUpgrade.values) _team(t)],
                                ])
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 10),
                                    child: SizedBox(
                                      height: height,
                                      child: Row(
                                        crossAxisAlignment: CrossAxisAlignment.stretch,
                                        children: [
                                          for (final (i, card) in row.indexed) ...[
                                            if (i > 0) const SizedBox(width: 10),
                                            Expanded(child: card),
                                          ],
                                        ],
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
            if (appState.timerExpired) PlayTimerOverlay(appState: appState),
          ],
        ),
      ),
    );
  }

  Widget _guard(GuardKind kind) {
    final level = appState.guardLevel(kind);
    if (!appState.guardUnlocked(kind)) {
      return _card(
        color: const Color(0xFFD9E6EE),
        picture: Opacity(opacity: 0.35, child: CustomPaint(painter: GuardPainter(kind))),
        title: kind.label,
        text: kind.description,
        steps: 0,
        maxSteps: 0,
        action: FittedBox(fit: BoxFit.scaleDown, child: GangCount(GangIcon.cake, 'Schaffe Level ${kind.unlockAfter}', size: 16)),
      );
    }
    final cost = level < GuardStats.maxLevel ? GuardStats.gemCost(level) : null;
    return _card(
      color: Colors.white,
      picture: CustomPaint(painter: GuardPainter(kind, level: level)),
      title: '${kind.label} · Stufe $level',
      text: '${kind.description}\n${_nextGuardStep(kind, level)}',
      steps: level,
      maxSteps: GuardStats.maxLevel,
      action: _buyButton(kind.id, kind.label, cost),
    );
  }

  Widget _team(TeamUpgrade upgrade) {
    final level = appState.teamLevel(upgrade);
    final cost = level < TeamUpgrade.maxLevel ? TeamUpgrade.gemCost(level) : null;
    final now = _teamValue(upgrade, level);
    return _card(
      color: const Color(0xFFFFF6DD),
      picture: CustomPaint(
        painter: GangIconPainter(switch (upgrade) {
          TeamUpgrade.coins => GangIcon.piggy,
          TeamUpgrade.hearts => GangIcon.cake,
          TeamUpgrade.confetti => GangIcon.confetti,
        }),
      ),
      title: upgrade.label,
      text: '${upgrade.description}\n${cost == null ? now : '$now, dann ${_teamValue(upgrade, level + 1)}'}',
      steps: level,
      maxSteps: TeamUpgrade.maxLevel,
      action: _buyButton(upgrade.id, upgrade.label, cost),
    );
  }

  Widget _buyButton(String id, String name, int? cost) {
    if (cost == null) {
      return const Text('Fertig!', style: TextStyle(color: Color(0xFF2F9E45), fontSize: 20, fontWeight: FontWeight.w900));
    }
    final enough = appState.balloonGems >= cost;
    return SizedBox(
      height: 48,
      width: 150,
      child: GangButton(
        key: ValueKey('buy_$id'),
        label: '$name verbessern, $cost Diamanten',
        color: enough ? kDashGreen : const Color(0xFFD3CDDD),
        onTap: () => _buy(id, cost),
        child: GangCount(GangIcon.gem, '$cost', size: 21),
      ),
    );
  }

  Widget _card({
    required Color color,
    required Widget picture,
    required String title,
    required String text,
    required int steps,
    required int maxSteps,
    required Widget action,
  }) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: kDashInk, width: 4),
      ),
      child: FittedBox(
        child: SizedBox(
          width: 360,
          height: 160,
          child: Row(
            children: [
              SizedBox(width: 112, height: 130, child: picture),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(title, style: const TextStyle(color: kDashInk, fontSize: 22, height: 1.15, fontWeight: FontWeight.w900)),
                    ),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: SizedBox(
                            width: 232,
                            child: Text(
                              text,
                              style: const TextStyle(color: Color(0xFF6E5E8C), fontSize: 15, height: 1.2, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (maxSteps > 0)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          children: [
                            for (var i = 0; i < maxSteps; i++)
                              Expanded(
                                child: Container(
                                  height: 11,
                                  margin: const EdgeInsets.only(right: 3),
                                  decoration: BoxDecoration(
                                    color: i < steps ? const Color(0xFFFFB51E) : const Color(0xFFE0DAEA),
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    action,
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
