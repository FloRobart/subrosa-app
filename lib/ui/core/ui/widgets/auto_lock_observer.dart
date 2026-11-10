import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/config/constantes.dart';
import 'package:subrosa_app/data/services/vault/vault_session_manager.dart';
import 'package:subrosa_app/domain/models/vault/vault_session.dart';
import 'package:subrosa_app/domain/use_cases/vault/vault_usecase.dart';
import 'package:subrosa_app/ui/core/settings/app_settings_controller.dart';

/// Locks the vault when the application stays in the background or without any
/// interaction longer than the delays chosen in the settings. The background lock runs
/// on a timer while the process lives, so that the decrypted vault does not stay in
/// memory for hours; when the system froze the process, the elapsed time is checked
/// again at the return to the foreground.
class AutoLockObserver extends ConsumerStatefulWidget {
  const AutoLockObserver({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<AutoLockObserver> createState() => _AutoLockObserverState();
}

class _AutoLockObserverState extends ConsumerState<AutoLockObserver>
    with WidgetsBindingObserver {
  DateTime? _backgroundSince;
  Timer? _backgroundTimer;
  Timer? _inactivityTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _restartInactivityTimer();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _inactivityTimer?.cancel();
    _backgroundTimer?.cancel();
    super.dispose();
  }

  bool get _isUnlocked =>
      ref.read(vaultSessionProvider).status == VaultStatus.unlocked;

  int _lockAfterBackgroundSeconds() {
    return ref.read(appSettingsProvider).value?.lockAfterBackgroundSeconds ??
        Constantes.defaultLockAfterBackgroundSeconds;
  }

  int _lockAfterInactivitySeconds() {
    return ref.read(appSettingsProvider).value?.lockAfterInactivitySeconds ??
        Constantes.defaultLockAfterInactivitySeconds;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);

    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      _onBackground();
      return;
    }
    if (state == AppLifecycleState.resumed) {
      _onForeground();
    }
  }

  void _onBackground() {
    _backgroundSince ??= DateTime.now();
    final delay = _lockAfterBackgroundSeconds();
    if (delay == Constantes.lockImmediately) {
      _lock();
      return;
    }
    if (delay == Constantes.lockNever || _backgroundTimer != null) {
      return;
    }

    _backgroundTimer = Timer(Duration(seconds: delay), _lock);
  }

  void _onForeground() {
    _backgroundTimer?.cancel();
    _backgroundTimer = null;
    final since = _backgroundSince;
    _backgroundSince = null;
    _restartInactivityTimer();

    final delay = _lockAfterBackgroundSeconds();
    if (since == null || delay == Constantes.lockNever) {
      return;
    }

    if (DateTime.now().difference(since).inSeconds >= delay) {
      _lock();
    }
  }

  void _restartInactivityTimer() {
    _inactivityTimer?.cancel();
    final delay = _lockAfterInactivitySeconds();
    if (delay == Constantes.lockNever) {
      return;
    }

    _inactivityTimer = Timer(Duration(seconds: delay), _lock);
  }

  void _lock() {
    if (!_isUnlocked) {
      return;
    }

    unawaited(ref.read(vaultUseCaseProvider).lock());
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _restartInactivityTimer(),
      child: widget.child,
    );
  }
}
