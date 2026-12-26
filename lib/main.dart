import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'core/app_state.dart';
import 'core/app_theme.dart';
import 'core/orientation_controller.dart';
import 'core/sound_service.dart';
import 'core/update_service.dart';
import 'hub/hub_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await OrientationController.instance.applyOsOrientation();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

  final appState = AppState();
  await appState.init();

  final soundService = SoundService(appState);
  unawaited(soundService.init());

  final updateService = UpdateService();
  unawaited(updateService.init());

  runApp(JoshboxApp(appState: appState, sound: soundService, updater: updateService));
}

class JoshboxApp extends StatefulWidget {
  final AppState appState;
  final SoundService sound;
  final UpdateService updater;

  const JoshboxApp({
    super.key,
    required this.appState,
    required this.sound,
    required this.updater,
  });

  @override
  State<JoshboxApp> createState() => _JoshboxAppState();
}

class _JoshboxAppState extends State<JoshboxApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.updater.dispose();
    widget.sound.dispose();
    widget.appState.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
      unawaited(OrientationController.instance.applyOsOrientation());
      unawaited(widget.updater.checkAndApplyAllUpdates(silent: true));
    }
  }

  @override
  void didChangeMetrics() {
    unawaited(OrientationController.instance.applyOsOrientation());
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Joshbox',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true).copyWith(
        scaffoldBackgroundColor: AppColors.bgDeep,
        colorScheme: const ColorScheme.dark(
          primary: AppColors.neonCyan,
          secondary: AppColors.neonPink,
          surface: AppColors.cardDark,
        ),
      ),
      builder: (context, child) => OrientationEnforcer(
        child: child ?? const SizedBox.shrink(),
      ),
      home: HubScreen(
        appState: widget.appState,
        sound: widget.sound,
        updater: widget.updater,
      ),
    );
  }
}
