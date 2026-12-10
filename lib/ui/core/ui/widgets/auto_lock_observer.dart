import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/config/constantes.dart';
import 'package:subrosa_app/data/services/security/platform_channel_service.dart';
import 'package:subrosa_app/data/services/vault/vault_session_manager.dart';
import 'package:subrosa_app/domain/models/vault/vault_session.dart';
import 'package:subrosa_app/domain/use_cases/vault/vault_usecase.dart';
import 'package:subrosa_app/ui/core/activity/user_activity_notifier.dart';
import 'package:subrosa_app/ui/core/settings/app_settings_controller.dart';

/// Locks the vault when the application stays in the background or without any
/// interaction longer than the delays chosen in the settings. The background lock runs
/// on a timer while the process runs, so that the decrypted vault does not stay in
/// memory for hours. Android freezes a process a few seconds after it left the screen:
/// the timer then stops, so an alarm of Android doubles it, wakes the process and locks
/// the vault. The elapsed time is checked again at the return to the foreground.
///
/// An interaction is a touch or a click, a scroll, a key of a physical keyboard, or a
/// change in a form (the soft keyboard of a phone touches nothing of the application).
/// The inactivity delay starts again at each unlock: a vault unlocked with the keyboard
/// alone is locked like any other.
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
  late final PlatformChannelService _platform;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    HardwareKeyboard.instance.addHandler(_onKeyEvent);
    _platform = ref.read(platformChannelServiceProvider);
    _platform.setBackgroundLockHandler(_lockAfterBackgroundAlarm);
    _restartInactivityTimer();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    HardwareKeyboard.instance.removeHandler(_onKeyEvent);
    _platform.setBackgroundLockHandler(null);
    _inactivityTimer?.cancel();
    _backgroundTimer?.cancel();
    super.dispose();
  }

  /// A key of a physical keyboard: the user is there. The event is never consumed.
  bool _onKeyEvent(KeyEvent event) {
    _restartInactivityTimer();
    return false;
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

  /// The lifecycle differs between a phone and a computer:
  /// - on Android, leaving the application gives inactive, hidden then paused, and the
  ///   return gives hidden, inactive then resumed;
  /// - on Linux and Windows, paused never happens: the window is hidden when it is
  ///   minimised, and inactive every time it loses the focus, for example while the
  ///   user pastes a copied password in a browser.
  ///
  /// The background lock therefore starts on hidden or paused and never on inactive: a
  /// window that merely lost the focus is still on the screen, in front of the user. A
  /// hidden state met on the way back to the foreground is harmless, the timer already
  /// runs, and only resumed cancels it, when the user is back for real.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);

    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
        _onBackground();
      case AppLifecycleState.resumed:
        _onForeground();
      case AppLifecycleState.inactive:
      case AppLifecycleState.detached:
        /* Focus lost or process ending: nothing to lock yet */
        break;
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
    unawaited(_platform.scheduleBackgroundLock(Duration(seconds: delay)));
  }

  /// The alarm of Android fired: the delay elapsed while the timer could not run. Back
  /// in the foreground, the user is there and the alarm is outdated.
  Future<void> _lockAfterBackgroundAlarm() async {
    if (_backgroundSince == null || !_isUnlocked) {
      return;
    }

    await ref.read(vaultUseCaseProvider).lock();
  }

  void _onForeground() {
    _backgroundTimer?.cancel();
    _backgroundTimer = null;
    unawaited(_platform.cancelBackgroundLock());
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
    ref.listen(userActivityProvider, (_, _) => _restartInactivityTimer());
    ref.listen(vaultSessionProvider.select((session) => session.status), (
      _,
      status,
    ) {
      if (status == VaultStatus.unlocked) {
        _restartInactivityTimer();
      }
    });

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _restartInactivityTimer(),
      onPointerSignal: (_) => _restartInactivityTimer(),
      onPointerPanZoomStart: (_) => _restartInactivityTimer(),
      child: widget.child,
    );
  }
}
