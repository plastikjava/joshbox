import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../app_state.dart';
import '../app_theme.dart';
import '../sound_service.dart';
import '../update_service.dart';
import 'update_dialog.dart';

/// A button that must be held for 3 seconds before firing [onUnlocked].
class HoldToOpenParentButton extends StatefulWidget {
  final VoidCallback onUnlocked;
  const HoldToOpenParentButton({super.key, required this.onUnlocked});

  @override
  State<HoldToOpenParentButton> createState() => _HoldToOpenParentButtonState();
}

class _HoldToOpenParentButtonState extends State<HoldToOpenParentButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          _ctrl.reset();
          widget.onUnlocked();
        }
      });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _ctrl.forward(),
      onTapUp: (_) {
        if (_ctrl.status != AnimationStatus.completed) _ctrl.reverse();
      },
      onTapCancel: () {
        if (_ctrl.status != AnimationStatus.completed) _ctrl.reverse();
      },
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, child) {
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: _ctrl.value > 0
                    ? AppColors.neonCyan
                    : Colors.white.withValues(alpha: 0.2),
                width: 1.5,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 24,
                  height: 24,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CircularProgressIndicator(
                        value: _ctrl.value,
                        strokeWidth: 2.8,
                        backgroundColor: Colors.transparent,
                        valueColor: const AlwaysStoppedAnimation(AppColors.neonCyan),
                      ),
                      const Icon(Icons.lock_outline_rounded, size: 16, color: AppColors.textSecondary),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  _ctrl.value > 0.02 ? 'Halten...' : 'Eltern',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Shows a multiplication challenge; returns true if solved.
Future<bool> showParentMathGate(BuildContext context) async {
  final rng = Random();
  const pairs = [
    [7, 4],
    [8, 6],
    [9, 7],
    [6, 8],
    [7, 8],
    [9, 6],
    [8, 9],
  ];
  final pair = pairs[rng.nextInt(pairs.length)];
  final answer = pair[0] * pair[1];
  final options = <int>{answer};
  while (options.length < 4) {
    final offset = (rng.nextInt(5) + 1) * (rng.nextBool() ? 1 : -1) * (rng.nextBool() ? 2 : 1);
    final cand = answer + offset;
    if (cand > 10) options.add(cand);
  }
  final shuffled = options.toList()..shuffle(rng);

  final res = await showDialog<bool>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => Dialog(
      backgroundColor: AppColors.cardDark,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: AppColors.neonCyan, width: 2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Eltern-Check',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 15, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              'Was ist ${pair[0]} × ${pair[1]} ?',
              style: const TextStyle(color: AppColors.textPrimary, fontSize: 28, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: shuffled.map((val) {
                return SizedBox(
                  width: 90,
                  height: 54,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.bgLight,
                      foregroundColor: AppColors.textPrimary,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: () => Navigator.of(ctx).pop(val == answer),
                    child: Text('$val', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Abbrechen', style: TextStyle(color: AppColors.textSecondary)),
            ),
          ],
        ),
      ),
    ),
  );
  return res == true;
}

Future<void> showParentSettingsDialog(
  BuildContext context,
  AppState appState,
  SoundService sound,
  UpdateService updater,
) async {
  final passed = await showParentMathGate(context);
  if (!passed || !context.mounted) return;

  String? updateStatusMsg;
  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialogState) => ListenableBuilder(
        listenable: Listenable.merge([appState, updater]),
        builder: (ctx, _) {
        const timerOptions = [0, 15, 20, 30, 45];
        return Dialog(
          backgroundColor: AppColors.cardDark,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: const BorderSide(color: AppColors.cardBorder, width: 2),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.shield_outlined, color: AppColors.neonCyan, size: 28),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'Elternbereich',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        icon: const Icon(Icons.close_rounded, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Sound-Effekte', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
                    value: appState.soundEnabled,
                    activeThumbColor: AppColors.neonCyan,
                    onChanged: (v) {
                      appState.setSoundEnabled(v);
                      if (v) sound.playTap();
                    },
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Vibration', style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
                    value: appState.hapticsEnabled,
                    activeThumbColor: AppColors.neonCyan,
                    onChanged: appState.setHapticsEnabled,
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Spielzeit-Limit pro Runde',
                    style: TextStyle(color: AppColors.textPrimary, fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: timerOptions.map((m) {
                      final active = appState.playTimerMinutes == m;
                      return ChoiceChip(
                        label: Text(m == 0 ? 'Aus' : '$m Min.'),
                        selected: active,
                        selectedColor: AppColors.neonCyan,
                        backgroundColor: AppColors.bgLight,
                        labelStyle: TextStyle(
                          color: active ? AppColors.bgDeep : AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                        onSelected: (_) => appState.setPlayTimerMinutes(m),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Neon Breaker Schwierigkeit',
                    style: TextStyle(color: AppColors.textPrimary, fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: BreakerDifficulty.values.map((d) {
                      final active = appState.breakerDifficulty == d;
                      return ChoiceChip(
                        label: Text(d.label),
                        selected: active,
                        selectedColor: AppColors.neonPink,
                        backgroundColor: AppColors.bgLight,
                        labelStyle: TextStyle(
                          color: active ? Colors.white : AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                        onSelected: (_) => appState.setBreakerDifficulty(d),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  const Divider(color: AppColors.cardBorder),
                  const SizedBox(height: 10),
                  // App Update Row
                  Row(
                    children: [
                      const Icon(Icons.system_update_rounded, color: AppColors.neonGreen, size: 22),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Version ${updater.localVersionName} (Build ${updater.localVersionCode})${updater.currentPatchNumber != null ? ' · Patch #${updater.currentPatchNumber}' : ''}',
                              style: const TextStyle(color: AppColors.textPrimary, fontSize: 14, fontWeight: FontWeight.w700),
                            ),
                            if (updateStatusMsg != null)
                              Text(
                                updateStatusMsg!,
                                style: TextStyle(
                                  color: updater.lastError != null
                                      ? const Color(0xFFFF7A8A)
                                      : AppColors.neonGreen,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                          ],
                        ),
                      ),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.bgLight,
                          foregroundColor: AppColors.neonGreen,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: const BorderSide(color: AppColors.neonGreen, width: 1.2),
                          ),
                        ),
                        onPressed: (updater.checking || updater.patchDownloading)
                            ? null
                            : () async {
                                sound.playTap();
                                await updater.checkAndApplyAllUpdates(silent: false);
                                if (!ctx.mounted) return;
                                if (updater.patchReadyToRestart) {
                                  setDialogState(() => updateStatusMsg = 'Update bereit zum Neustart!');
                                  await showRestartToApplyUpdateDialog(ctx, updater, sound);
                                } else if (updater.availableUpdate != null) {
                                  setDialogState(() => updateStatusMsg = 'Neue Version v${updater.availableUpdate!.versionName}!');
                                  await showUpdateDialog(ctx, updater, sound);
                                } else if (updater.lastError != null) {
                                  setDialogState(() => updateStatusMsg = updater.lastError);
                                } else {
                                  setDialogState(() => updateStatusMsg = 'Joshbox ist aktuell!');
                                }
                              },
                        icon: (updater.checking || updater.patchDownloading)
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.neonGreen),
                              )
                            : const Icon(Icons.refresh_rounded, size: 18),
                        label: Text(
                          updater.patchDownloading
                              ? 'Lädt Patch...'
                              : (updater.checking ? 'Prüfe...' : 'Nach Updates suchen'),
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Divider(color: AppColors.cardBorder),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.neonGreen,
                            foregroundColor: AppColors.bgDeep,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          onPressed: () {
                            appState.unlockAll();
                            sound.playWin();
                          },
                          icon: const Icon(Icons.lock_open_rounded),
                          label: const Text('Alles freischalten', style: TextStyle(fontWeight: FontWeight.w800)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFFFF6B81),
                            side: const BorderSide(color: Color(0xFFFF6B81)),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          onPressed: () async {
                            final confirm = await showDialog<bool>(
                              context: ctx,
                              builder: (c2) => AlertDialog(
                                backgroundColor: AppColors.cardDark,
                                title: const Text('Wirklich zurücksetzen?', style: TextStyle(color: AppColors.textPrimary)),
                                content: const Text(
                                  'Alle Level, Sterne und freigeschalteten Skins werden gelöscht.',
                                  style: TextStyle(color: AppColors.textSecondary),
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.of(c2).pop(false),
                                    child: const Text('Abbrechen'),
                                  ),
                                  ElevatedButton(
                                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFF4D6D)),
                                    onPressed: () => Navigator.of(c2).pop(true),
                                    child: const Text('Löschen', style: TextStyle(color: Colors.white)),
                                  ),
                                ],
                              ),
                            );
                            if (confirm == true) {
                              appState.resetProgress();
                            }
                          },
                          icon: const Icon(Icons.restart_alt_rounded),
                          label: const Text('Zurücksetzen', style: TextStyle(fontWeight: FontWeight.w700)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
      ),
    ),
  );
}
