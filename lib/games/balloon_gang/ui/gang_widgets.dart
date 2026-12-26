import 'package:flutter/material.dart';
import '../../../core/app_state.dart';
import '../../dino_dash/ui/dash_widgets.dart';
import '../models/gang_types.dart';
import '../rendering/gang_art.dart';

/// Connects the saved upgrades with the rules of the game.
extension GangProgress on AppState {
  bool guardUnlocked(GuardKind kind) => balloonHighestUnlocked > kind.unlockAfter;

  int guardLevel(GuardKind kind) => (1 + balloonUpgrade(kind.id)).clamp(1, GuardStats.maxLevel);

  int teamLevel(TeamUpgrade upgrade) => balloonUpgrade(upgrade.id).clamp(0, TeamUpgrade.maxLevel);

  Loadout get gangLoadout => Loadout(
        guards: {for (final k in GuardKind.values) if (guardUnlocked(k)) k: guardLevel(k)},
        coins: teamLevel(TeamUpgrade.coins),
        hearts: teamLevel(TeamUpgrade.hearts),
        confetti: teamLevel(TeamUpgrade.confetti),
      );

  /// Whether the gems are enough for any permanent upgrade.
  bool get gangUpgradeReady =>
      GuardKind.values.any((k) =>
          guardUnlocked(k) && guardLevel(k) < GuardStats.maxLevel && GuardStats.gemCost(guardLevel(k)) <= balloonGems) ||
      TeamUpgrade.values.any((t) => teamLevel(t) < TeamUpgrade.maxLevel && TeamUpgrade.gemCost(teamLevel(t)) <= balloonGems);
}

/// Icon with a number, e.g. coins or hearts.
class GangCount extends StatelessWidget {
  final GangIcon icon;
  final String text;
  final double size;
  final Color color;
  const GangCount(this.icon, this.text, {super.key, this.size = 20, this.color = kDashInk});

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox.square(dimension: size * 1.25, child: CustomPaint(painter: GangIconPainter(icon))),
          SizedBox(width: size * 0.25),
          Text(text, style: TextStyle(color: color, fontSize: size, height: 1.2, fontWeight: FontWeight.w900)),
        ],
      );
}

/// Chunky button in the style of [DashButton] with free content.
class GangButton extends StatelessWidget {
  final Widget child;
  final Color color;
  final VoidCallback onTap;
  final String? label;
  const GangButton({super.key, required this.child, required this.color, required this.onTap, this.label});

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            margin: const EdgeInsets.only(bottom: 4),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: kDashInk, width: 3),
              boxShadow: const [BoxShadow(color: kDashInk, offset: Offset(0, 4))],
            ),
            alignment: Alignment.center,
            child: FittedBox(fit: BoxFit.scaleDown, child: child),
          ),
        ),
      );
}
