import 'package:flutter/material.dart';
import '../../../core/app_state.dart';
import '../../dino_dash/ui/dash_widgets.dart';
import '../models/gang_perk_text.dart';
import '../models/gang_perks.dart';
import '../models/gang_types.dart';
import '../rendering/gang_art.dart';
import '../rendering/gang_perk_icons.dart';
import 'gang_widgets.dart';

/// All upgrades of one hero, as pictures and in words. The heroes are chosen on the left.
class GangUpgradeHelp extends StatefulWidget {
  final AppState appState;
  final VoidCallback onTap;
  const GangUpgradeHelp({super.key, required this.appState, required this.onTap});

  @override
  State<GangUpgradeHelp> createState() => _GangUpgradeHelpState();
}

class _GangUpgradeHelpState extends State<GangUpgradeHelp> {
  /// Null shows the upgrades of the team.
  GuardKind? _kind = GuardKind.hedgehog;

  static const _ink = TextStyle(color: kDashInk, fontSize: 16, height: 1.2, fontWeight: FontWeight.w700);
  static const _title = TextStyle(color: kDashInk, fontSize: 19, height: 1.15, fontWeight: FontWeight.w900);

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) {
          final kind = _kind;
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(width: (box.maxWidth * 0.25).clamp(150, 270), child: _choice()),
              const SizedBox(width: 10),
              Expanded(
                child: ListView(
                  key: ValueKey(kind),
                  padding: EdgeInsets.zero,
                  children: kind == null ? _team() : _hero(kind),
                ),
              ),
            ],
          );
        },
      );

  Widget _choice() {
    final entries = <GuardKind?>[...GuardKind.values, null];
    return Column(
      children: [
        for (var i = 0; i < entries.length; i += 3)
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var j = i; j < i + 3; j++) Expanded(child: j < entries.length ? _choiceTile(entries[j]) : const SizedBox()),
              ],
            ),
          ),
      ],
    );
  }

  Widget _choiceTile(GuardKind? kind) {
    final active = kind == _kind;
    return Semantics(
      button: true,
      selected: active,
      child: GestureDetector(
        key: ValueKey('help_${kind?.id ?? 'team'}'),
        onTap: () {
          widget.onTap();
          setState(() => _kind = kind);
        },
        child: Container(
          margin: const EdgeInsets.all(2),
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: active ? const Color(0xFFFFE9A6) : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: active ? const Color(0xFFFF9A1E) : kDashInk, width: active ? 4 : 2),
          ),
          child: FittedBox(
            child: Column(
              children: [
                SizedBox.square(
                  dimension: 66,
                  child: CustomPaint(painter: kind == null ? const GangIconPainter(GangIcon.cake) : GuardPainter(kind)),
                ),
                Text(kind?.label ?? 'Team', style: const TextStyle(color: kDashInk, fontSize: 17, height: 1.1, fontWeight: FontWeight.w900)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _hero(GuardKind kind) {
    final level = widget.appState.guardLevel(kind);
    GuardStats tier(int t) => GuardStats.of(kind, t, level);
    GuardStats forever(int l) => GuardStats.of(kind, 0, l);
    return [
      _card(
        color: const Color(0xFFFFF6DD),
        picture: GuardPainter(kind, level: level),
        title: '${kind.label}: ${kind.description}',
        price: GangCount(GangIcon.coin, '${kind.cost}', size: 17),
        lines: [
          _line(
            PerkPainter(Perk.signature(kind), kind: kind),
            widget.appState.guardUnlocked(kind) ? 'Das kann ${kind.label} am besten.' : 'Kommt dazu, wenn du Level ${kind.unlockAfter} schaffst.',
          ),
        ],
      ),
      for (var t = 0; t < GuardKind.maxTier; t++)
        _card(
          color: Colors.white,
          picture: GuardPainter(kind, tier: t + 1, level: level),
          stars: t + 1,
          title: kind.tierNames[t],
          price: GangCount(GangIcon.coin, '${kind.tierCost(t)}', size: 17),
          lines: [for (final p in perksBetween(tier(t), tier(t + 1))) _perk(p, kind, tier(t), tier(t + 1))],
        ),
      if (level < GuardStats.maxLevel)
        _card(
          color: const Color(0xFFE3F4FF),
          picture: const GangIconPainter(GangIcon.gem),
          title: 'Für immer: Stufe ${level + 1}',
          price: GangCount(GangIcon.gem, '${GuardStats.gemCost(level)}', size: 17),
          lines: [
            for (final p in perksBetween(forever(level), forever(level + 1))) _perk(p, kind, forever(level), forever(level + 1)),
          ],
        ),
      _card(
        color: const Color(0xFFE3F4FF),
        picture: GuardPainter(kind, level: GuardStats.maxLevel),
        title: 'Für immer: von Stufe 1 bis ${GuardStats.maxLevel}',
        lines: [
          for (final p in perksBetween(forever(1), forever(GuardStats.maxLevel))) _perk(p, kind, forever(1), forever(GuardStats.maxLevel)),
        ],
      ),
      const Padding(
        padding: EdgeInsets.fromLTRB(8, 2, 8, 8),
        child: Text(
          '1 Schaden lässt eine Ballonfarbe platzen. Steinballons und Zeppeline halten viel mehr aus. '
          'Upgrades mit Münzen gelten nur im Level, Upgrades mit Diamanten für immer.',
          style: _ink,
        ),
      ),
    ];
  }

  List<Widget> _team() {
    const none = Loadout();
    const one = Loadout(coins: 1, hearts: 1, confetti: 1);
    const full = Loadout(coins: TeamUpgrade.maxLevel, hearts: TeamUpgrade.maxLevel, confetti: TeamUpgrade.maxLevel);
    return [
      for (final upgrade in TeamUpgrade.values)
        _card(
          color: const Color(0xFFFFF6DD),
          picture: GangIconPainter(switch (upgrade) {
            TeamUpgrade.coins => GangIcon.piggy,
            TeamUpgrade.hearts => GangIcon.cake,
            TeamUpgrade.confetti => GangIcon.confetti,
          }),
          title: '${upgrade.label}: ${upgrade.description}',
          lines: switch (upgrade) {
            TeamUpgrade.coins => [
                _line(
                  const PerkPainter(Perk.coins),
                  'Jede Stufe gibt ${one.startCoins - none.startCoins} Münzen mehr am Anfang vom Level. Auf der höchsten Stufe sind es ${full.startCoins} statt ${none.startCoins}.',
                ),
              ],
            TeamUpgrade.hearts => [
                _line(
                  const PerkPainter(Perk.hearts),
                  'Jede Stufe gibt ${one.startHearts - none.startHearts} Herzen mehr. Auf der höchsten Stufe sind es ${full.startHearts} statt ${none.startHearts}.',
                ),
              ],
            TeamUpgrade.confetti => [
                _line(
                  const PerkPainter(Perk.stronger),
                  'Jede Stufe macht 1 Schaden mehr an allen Ballons. Auf der höchsten Stufe sind es ${full.confettiDamage} statt ${none.confettiDamage}.',
                ),
                _line(
                  const PerkPainter(Perk.faster),
                  'Die Kanone ist schneller voll: auf der höchsten Stufe schon nach halb so vielen geplatzten Ballons.',
                ),
              ],
          },
        ),
    ];
  }

  Widget _perk(Perk perk, GuardKind kind, GuardStats before, GuardStats after) =>
      _line(PerkPainter(perk, kind: kind, grows: true), perkText(perk, kind, before, after));

  Widget _line(CustomPainter icon, String text) => Padding(
        padding: const EdgeInsets.only(top: 5),
        child: Row(
          children: [
            SizedBox.square(dimension: 40, child: CustomPaint(painter: icon)),
            const SizedBox(width: 9),
            Expanded(child: Text(text, style: _ink)),
          ],
        ),
      );

  Widget _card({required Color color, required CustomPainter picture, required String title, int stars = 0, Widget? price, required List<Widget> lines}) => Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.fromLTRB(8, 8, 12, 8),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: kDashInk, width: 3),
        ),
        child: Row(
          children: [
            SizedBox.square(dimension: 84, child: CustomPaint(painter: picture)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      for (var i = 0; i < stars; i++) const Icon(Icons.star_rounded, color: Color(0xFFFFA91E), size: 24),
                      if (stars > 0) const SizedBox(width: 5),
                      Expanded(child: Text(title, style: _title)),
                      if (price != null) ...[const SizedBox(width: 8), price],
                    ],
                  ),
                  ...lines,
                ],
              ),
            ),
          ],
        ),
      );
}
