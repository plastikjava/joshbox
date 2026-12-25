import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

/// Supported screen orientation policies for Joshbox and individual games.
enum AppOrientationMode {
  landscape,
  portrait,
  any,
}

/// Manages the active orientation mode with a stack so individual future games
/// can override the default landscape lock via [OrientationScope] without
/// breaking the rest of the app.
class OrientationController extends ValueNotifier<AppOrientationMode> {
  static final OrientationController instance = OrientationController._();

  OrientationController._() : super(AppOrientationMode.landscape);

  /// Creates an isolated controller instance (useful for widget tests).
  OrientationController.custom({AppOrientationMode initial = AppOrientationMode.landscape})
      : super(initial);

  final List<({Object token, AppOrientationMode mode})> _stack = [];
  bool _scheduledSync = false;
  bool _disposed = false;

  AppOrientationMode get _effectiveMode =>
      _stack.isEmpty ? AppOrientationMode.landscape : _stack.last.mode;

  void _syncValue() {
    if (_disposed) return;
    final target = _effectiveMode;
    final phase = SchedulerBinding.instance.schedulerPhase;
    if (phase == SchedulerPhase.persistentCallbacks ||
        phase == SchedulerPhase.midFrameMicrotasks) {
      if (!_scheduledSync) {
        _scheduledSync = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _scheduledSync = false;
          if (_disposed) return;
          final latest = _effectiveMode;
          if (latest != value) {
            value = latest;
          }
          unawaited(applyOsOrientation());
        });
      }
      return;
    }
    if (target != value) {
      value = target;
    }
    unawaited(applyOsOrientation());
  }

  void pushMode(Object token, AppOrientationMode mode) {
    _stack.removeWhere((e) => identical(e.token, token));
    _stack.add((token: token, mode: mode));
    _syncValue();
  }

  void popMode(Object token) {
    _stack.removeWhere((e) => identical(e.token, token));
    _syncValue();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  /// Requests the matching orientation from the host OS.
  Future<void> applyOsOrientation() {
    switch (value) {
      case AppOrientationMode.landscape:
        return SystemChrome.setPreferredOrientations(const [
          DeviceOrientation.landscapeLeft,
          DeviceOrientation.landscapeRight,
        ]);
      case AppOrientationMode.portrait:
        return SystemChrome.setPreferredOrientations(const [
          DeviceOrientation.portraitUp,
          DeviceOrientation.portraitDown,
        ]);
      case AppOrientationMode.any:
        return SystemChrome.setPreferredOrientations(const [
          DeviceOrientation.portraitUp,
          DeviceOrientation.portraitDown,
          DeviceOrientation.landscapeLeft,
          DeviceOrientation.landscapeRight,
        ]);
    }
  }
}

/// Wrap any future game screen with [OrientationScope] to override the global
/// landscape lock while that screen is mounted.
class OrientationScope extends StatefulWidget {
  final AppOrientationMode mode;
  final OrientationController? controller;
  final Widget child;

  const OrientationScope({
    super.key,
    required this.mode,
    this.controller,
    required this.child,
  });

  @override
  State<OrientationScope> createState() => _OrientationScopeState();
}

class _OrientationScopeState extends State<OrientationScope> {
  OrientationController get _ctrl => widget.controller ?? OrientationController.instance;

  @override
  void initState() {
    super.initState();
    _ctrl.pushMode(this, widget.mode);
  }

  @override
  void didUpdateWidget(covariant OrientationScope oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      (oldWidget.controller ?? OrientationController.instance).popMode(this);
      _ctrl.pushMode(this, widget.mode);
    } else if (oldWidget.mode != widget.mode) {
      _ctrl.pushMode(this, widget.mode);
    }
  }

  @override
  void dispose() {
    _ctrl.popMode(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Enforces the active [AppOrientationMode] in Flutter even when the OS
/// (e.g. Android 16 / Honor MagicOS on large screens) ignores manifest and
/// [SystemChrome.setPreferredOrientations] locks.
class OrientationEnforcer extends StatelessWidget {
  final Widget child;
  final OrientationController? controller;

  const OrientationEnforcer({
    super.key,
    required this.child,
    this.controller,
  });

  EdgeInsets _rotateInsets(EdgeInsets e, int turns) {
    if (turns == 1) {
      // 90° CW: child's left edge sits at screen top, top at right, etc.
      return EdgeInsets.fromLTRB(e.top, e.right, e.bottom, e.left);
    }
    // 90° CCW
    return EdgeInsets.fromLTRB(e.bottom, e.left, e.top, e.right);
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = controller ?? OrientationController.instance;
    return ValueListenableBuilder<AppOrientationMode>(
      valueListenable: ctrl,
      builder: (context, mode, _) {
        final mq = MediaQuery.of(context);
        int quarterTurns = 0;
        if (mode == AppOrientationMode.landscape && mq.size.height > mq.size.width) {
          quarterTurns = 1;
        } else if (mode == AppOrientationMode.portrait && mq.size.width > mq.size.height) {
          quarterTurns = 3;
        }

        if (quarterTurns == 0) {
          return child;
        }

        final rotatedMq = mq.copyWith(
          size: Size(mq.size.height, mq.size.width),
          padding: _rotateInsets(mq.padding, quarterTurns),
          viewPadding: _rotateInsets(mq.viewPadding, quarterTurns),
          viewInsets: _rotateInsets(mq.viewInsets, quarterTurns),
          systemGestureInsets: _rotateInsets(mq.systemGestureInsets, quarterTurns),
        );

        return RotatedBox(
          quarterTurns: quarterTurns,
          child: MediaQuery(
            data: rotatedMq,
            child: child,
          ),
        );
      },
    );
  }
}
