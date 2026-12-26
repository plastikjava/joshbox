import 'package:flutter/material.dart';
import '../app_theme.dart';
import '../sound_service.dart';
import '../update_service.dart';

Future<void> showRestartToApplyUpdateDialog(
  BuildContext context,
  UpdateService updater,
  SoundService sound,
) async {
  updater.markRestartPromptShown();
  await showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => Dialog(
      backgroundColor: AppColors.cardDark,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(26),
        side: const BorderSide(color: AppColors.neonGreen, width: 2.8),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.neonGreen.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.auto_awesome_rounded, color: AppColors.neonGreen, size: 38),
              ),
              const SizedBox(height: 12),
              const Text(
                'Update bereit!',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Neue Inhalte für Joshbox wurden still im Hintergrund geladen.\nTippe auf „Jetzt neu starten“, um das Update sofort zu aktivieren!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 14.5,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textSecondary,
                        side: const BorderSide(color: Colors.white24),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: () {
                        sound.playTap();
                        Navigator.of(ctx).pop();
                      },
                      child: const Text('Später', style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.neonGreen,
                        foregroundColor: AppColors.bgDeep,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: () async {
                        sound.playPowerUp();
                        await updater.restartApp();
                      },
                      icon: const Icon(Icons.restart_alt_rounded, size: 22),
                      label: const Text(
                        'Jetzt neu starten',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

Future<void> showUpdateDialog(
  BuildContext context,
  UpdateService updater,
  SoundService sound,
) async {
  final info = updater.availableUpdate;
  if (info == null) return;

  await showDialog<void>(
    context: context,
    barrierDismissible: !updater.downloading,
    builder: (ctx) => _UpdateDialogContent(updater: updater, info: info, sound: sound),
  );
}

class _UpdateDialogContent extends StatefulWidget {
  final UpdateService updater;
  final UpdateInfo info;
  final SoundService sound;

  const _UpdateDialogContent({
    required this.updater,
    required this.info,
    required this.sound,
  });

  @override
  State<_UpdateDialogContent> createState() => _UpdateDialogContentState();
}

class _UpdateDialogContentState extends State<_UpdateDialogContent> {
  bool _needsPermission = false;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.updater,
      builder: (ctx, _) {
        final u = widget.updater;
        final pct = (u.downloadProgress * 100).round();
        final cached = u.hasDownloadedFileFor(widget.info);

        return Dialog(
          backgroundColor: AppColors.cardDark,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(26),
            side: const BorderSide(color: AppColors.neonGreen, width: 2.5),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.neonGreen.withValues(alpha: 0.2),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.system_update_rounded, color: AppColors.neonGreen, size: 28),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Neue Version verfügbar!',
                              style: TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Text(
                              'v${u.localVersionName}  →  v${widget.info.versionName}',
                              style: const TextStyle(
                                color: AppColors.neonGreen,
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.bgDeep.withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: Text(
                      widget.info.changelog,
                      style: const TextStyle(color: AppColors.textPrimary, fontSize: 14, height: 1.4),
                    ),
                  ),
                  if (u.downloading) ...[
                    const SizedBox(height: 18),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        minHeight: 12,
                        value: u.downloadProgress > 0 ? u.downloadProgress : null,
                        backgroundColor: Colors.white12,
                        valueColor: const AlwaysStoppedAnimation(AppColors.neonGreen),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      u.downloadProgress > 0 ? 'Lädt herunter... $pct %' : 'Verbinde...',
                      style: const TextStyle(
                        color: AppColors.neonGreen,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                  if (_needsPermission && !u.downloading) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.neonGold.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.neonGold.withValues(alpha: 0.7)),
                      ),
                      child: const Text(
                        "Bitte einmalig 'Aus dieser Quelle zulassen' aktivieren und danach hier erneut auf 'Installieren' tippen.",
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.neonGold, fontSize: 13, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                  if (u.lastError != null && !u.downloading) ...[
                    const SizedBox(height: 12),
                    Text(
                      u.lastError!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Color(0xFFFF7A8A), fontSize: 13, fontWeight: FontWeight.w700),
                    ),
                  ],
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      if (!u.downloading)
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.textSecondary,
                              side: const BorderSide(color: Colors.white24),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                            onPressed: () {
                              widget.sound.playTap();
                              Navigator.of(ctx).pop();
                            },
                            child: const Text('Später', style: TextStyle(fontWeight: FontWeight.w700)),
                          ),
                        ),
                      if (!u.downloading) const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.neonGreen,
                            foregroundColor: AppColors.bgDeep,
                            disabledBackgroundColor: AppColors.neonGreen.withValues(alpha: 0.4),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          onPressed: u.downloading
                              ? null
                              : () async {
                                  widget.sound.playTap();
                                  final res = await u.downloadAndInstall(widget.info);
                                  if (!mounted) return;
                                  if (res == InstallLaunchResult.needsPermission) {
                                    setState(() => _needsPermission = true);
                                  } else if (res == InstallLaunchResult.launched && ctx.mounted) {
                                    Navigator.of(ctx).pop();
                                  }
                                },
                          icon: Icon(cached ? Icons.install_mobile_rounded : Icons.download_rounded),
                          label: Text(
                            u.downloading
                                ? 'Bitte warten...'
                                : (cached ? 'Installieren' : 'Jetzt aktualisieren'),
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
                          ),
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
    );
  }
}
