import 'dart:math';
import 'package:flutter/material.dart';
import '../../../core/app_state.dart';
import '../../../core/sound_service.dart';
import '../../../core/widgets/play_timer_overlay.dart';
import '../../dino_dash/ui/dash_widgets.dart';
import '../models/gang_matchups.dart';
import '../models/gang_perks.dart';
import '../models/gang_types.dart';
import '../rendering/gang_art.dart';
import '../rendering/gang_brush.dart';
import '../rendering/gang_perk_icons.dart';
import 'gang_upgrade_help.dart';
import 'gang_widgets.dart';

/// Two pages: which hero is good against which balloons, and all upgrades.
class GangHelpScreen extends StatefulWidget {
  final AppState appState;
  final SoundService sound;
  const GangHelpScreen({super.key, required this.appState, required this.sound});

  @override
  State<GangHelpScreen> createState() => _GangHelpScreenState();
}

class _GangHelpScreenState extends State<GangHelpScreen> {
  bool _upgrades = false;

  AppState get appState => widget.appState;
  SoundService get sound => widget.sound;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: appState,
        builder: (context, _) => Scaffold(
          body: Stack(
            fit: StackFit.expand,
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
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                    child: Column(
                      children: [
                        _header(context),
                        const SizedBox(height: 8),
                        Expanded(child: _upgrades ? GangUpgradeHelp(appState: appState, onTap: sound.playTap) : _table()),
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

  Widget _header(BuildContext context) => Row(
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
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(
                children: [
                  _tab(false, const MatchPainter(Match.great), 'Wer hilft?'),
                  const SizedBox(width: 8),
                  _tab(true, const PerkPainter(Perk.stronger), 'Upgrades'),
                ],
              ),
            ),
          ),
          const SizedBox(width: 10),
          if (!_upgrades) for (final match in Match.values.reversed) ...[
            DashPill(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              child: Row(
                children: [
                  SizedBox.square(dimension: 28, child: CustomPaint(painter: MatchPainter(match))),
                  const SizedBox(width: 5),
                  Text(match.label, style: const TextStyle(color: kDashInk, fontSize: 15, fontWeight: FontWeight.w900)),
                ],
              ),
            ),
            if (match != Match.bad) const SizedBox(width: 6),
          ],
        ],
      );

  Widget _tab(bool upgrades, CustomPainter picture, String label) => SizedBox(
        height: 52,
        child: GangButton(
          color: _upgrades == upgrades ? kDashYellow : Colors.white,
          onTap: () {
            sound.playTap();
            setState(() => _upgrades = upgrades);
          },
          child: Row(
            children: [
              SizedBox.square(dimension: 34, child: CustomPaint(painter: picture)),
              const SizedBox(width: 6),
              Text(label, style: const TextStyle(color: kDashInk, fontSize: 20, fontWeight: FontWeight.w900)),
            ],
          ),
        ),
      );

  Widget _table() => Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22)),
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: kDashInk, width: 4),
        ),
        padding: const EdgeInsets.all(4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: 13,
              child: _column(
                const SizedBox(),
                [
                  for (final group in BalloonGroup.values)
                    Semantics(label: group.label, child: CustomPaint(painter: BalloonGroupPainter(group), size: Size.infinite)),
                ],
                const Color(0xFFE3F4FF),
              ),
            ),
            for (final kind in GuardKind.values)
              Expanded(
                flex: 10,
                child: _column(
                  _hero(kind),
                  [for (final group in BalloonGroup.values) _cell(kind, group)],
                  kind.index.isEven ? Colors.white : const Color(0xFFF3EFF9),
                ),
              ),
          ],
        ),
      );

  Widget _column(Widget head, List<Widget> cells, Color color) => ColoredBox(
        color: color,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(flex: 14, child: head),
            for (final cell in cells)
              Expanded(
                flex: 10,
                child: DecoratedBox(
                  decoration: const BoxDecoration(border: Border(top: BorderSide(color: Color(0x333A2A55), width: 2))),
                  child: Padding(padding: const EdgeInsets.all(3), child: cell),
                ),
              ),
          ],
        ),
      );

  Widget _hero(GuardKind kind) => Padding(
        padding: const EdgeInsets.all(2),
        child: FittedBox(
          child: Column(
            children: [
              SizedBox.square(dimension: 80, child: CustomPaint(painter: GuardPainter(kind, level: appState.guardLevel(kind)))),
              Text(kind.label, style: const TextStyle(color: kDashInk, fontSize: 21, height: 1.1, fontWeight: FontWeight.w900)),
            ],
          ),
        ),
      );

  Widget _cell(GuardKind kind, BalloonGroup group) {
    final match = matchOf(kind, group);
    // Berta does not fight, she earns coins
    return Semantics(
      label: match == null ? '${kind.label} macht Münzen' : '${kind.label} gegen ${group.label}: ${match.label}',
      child: CustomPaint(
        painter: match == null ? const GangIconPainter(GangIcon.coin) : MatchPainter(match),
        size: Size.infinite,
      ),
    );
  }
}

/// Laughing, neutral or sad face. Size and mouth differ too, not only the colour.
class MatchPainter extends CustomPainter {
  final Match match;
  const MatchPainter(this.match);

  @override
  void paint(Canvas canvas, Size size) {
    final great = match == Match.great;
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(min(size.shortestSide / 2, 44) * (great ? 0.94 : 0.76));
    ball(canvas, 0, 0, 0.94, 0.94, switch (match) {
      Match.great => const Color(0xFF4CCB5F),
      Match.okay => const Color(0xFFFFC93C),
      Match.bad => const Color(0xFFF2605F),
    }, edge: 0.1);
    for (final side in const [-1.0, 1.0]) {
      if (great) {
        // Laughing eyes
        canvas.drawArc(Rect.fromCenter(center: Offset(side * 0.36, -0.16), width: 0.36, height: 0.4), pi, pi, false, line(kGangInk, 0.13));
      } else {
        canvas.drawOval(Rect.fromCenter(center: Offset(side * 0.33, -0.2), width: 0.2, height: 0.3), fill(kGangInk));
      }
    }
    switch (match) {
      case Match.great:
        final mouth = Path()
          ..moveTo(-0.5, 0.12)
          ..quadraticBezierTo(0, 0.3, 0.5, 0.12)
          ..quadraticBezierTo(0.42, 0.72, 0, 0.72)
          ..quadraticBezierTo(-0.42, 0.72, -0.5, 0.12)
          ..close();
        canvas.drawPath(mouth, fill(kGangInk));
        canvas.drawOval(const Rect.fromLTRB(-0.24, 0.44, 0.24, 0.68), fill(const Color(0xFFFF7D93)));
      case Match.okay:
        canvas.drawLine(const Offset(-0.34, 0.4), const Offset(0.34, 0.4), line(kGangInk, 0.13));
      case Match.bad:
        canvas.drawArc(const Rect.fromLTRB(-0.4, 0.26, 0.4, 0.9), pi * 1.12, pi * 0.76, false, line(kGangInk, 0.13));
        ball(canvas, 0.58, 0.22, 0.11, 0.17, const Color(0xFF7FD3FF), edge: 0.04);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant MatchPainter old) => old.match != match;
}

class BalloonGroupPainter extends CustomPainter {
  final BalloonGroup group;
  const BalloonGroupPainter(this.group);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    // Everything fits into 3.2 x 2.4
    canvas.scale(min(size.width / 3.2, size.height / 2.4));
    switch (group) {
      case BalloonGroup.colorful:
        for (final (i, kind) in group.kinds.indexed) {
          drawBalloon(canvas, kind, Offset((i - 1) * 0.95, i == 1 ? -0.42 : -0.12), 0.56);
        }
      case BalloonGroup.fast:
        for (final (x, y) in const [(-1.45, -0.55), (-1.55, -0.1), (-1.4, 0.35)]) {
          canvas.drawLine(Offset(x, y), Offset(x + 0.5, y), line(const Color(0xFF4A9BE0), 0.12));
        }
        for (final (i, kind) in group.kinds.indexed) {
          drawBalloon(canvas, kind, Offset(-0.25 + i * 1.12, -0.25 + i * 0.08), 0.6);
        }
      case BalloonGroup.stone:
        drawBalloon(canvas, BalloonKind.stone, const Offset(0, -0.05), 0.85);
      case BalloonGroup.blimp:
        drawBalloon(canvas, BalloonKind.blimp, const Offset(0, 0), 0.95);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant BalloonGroupPainter old) => old.group != group;
}
