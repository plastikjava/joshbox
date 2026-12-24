import 'package:flutter/material.dart';
import '../app_state.dart';
import '../app_theme.dart';
import 'parental_gate_dialog.dart';

class PlayTimerOverlay extends StatelessWidget {
  final AppState appState;

  const PlayTimerOverlay({super.key, required this.appState});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xEB0B1026),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 460),
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: AppColors.cardDark,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: AppColors.neonGold, width: 2.5),
            boxShadow: [
              BoxShadow(
                color: AppColors.neonGold.withValues(alpha: 0.28),
                blurRadius: 32,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.bedtime_rounded, size: 68, color: AppColors.neonGold),
              const SizedBox(height: 14),
              const Text(
                'Zeit für eine kurze Pause!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Du hast schon ${appState.playTimerMinutes} Minuten gespielt.\nTrink kurz etwas oder beweg dich!',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 16, height: 1.4),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.neonCyan,
                  foregroundColor: AppColors.bgDeep,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                onPressed: () async {
                  final ok = await showParentMathGate(context);
                  if (ok) appState.restartPlayTimer();
                },
                icon: const Icon(Icons.lock_open_rounded),
                label: const Text(
                  'Weiter spielen (Eltern)',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
