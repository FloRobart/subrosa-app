import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/data/services/vault/vault_session_manager.dart';
import 'package:subrosa_app/domain/models/vault/vault_session.dart';
import 'package:subrosa_app/domain/use_cases/sync/sync_usecase.dart';

/// Keeps the vault of this device up to date with the other devices of the user,
/// without waiting for a change on this one:
/// - while the vault is locked, at startup and after each lock, the server is asked
///   whether another device sent a newer version, downloaded at once and still sealed
///   (see [SyncUseCase.checkRemoteVersion]);
/// - once the vault is unlocked, it is synchronised at once: the version downloaded
///   before the unlock is merged without being downloaded again;
/// - at each return to the foreground, the same happens again: a phone rarely starts
///   the application anew, it brings it back from the background.
///
/// Nothing is sent nor asked while the synchronisation is off or the user is logged out.
class AutoSyncObserver extends ConsumerStatefulWidget {
  const AutoSyncObserver({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<AutoSyncObserver> createState() => _AutoSyncObserverState();
}

class _AutoSyncObserverState extends ConsumerState<AutoSyncObserver>
    with WidgetsBindingObserver {
  bool _isInBackground = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ref.listenManual(
      vaultSessionProvider.select((session) => session.status),
      (_, status) => _keepUpToDate(status),
    );

    /* The listener only sees the changes: the vault may already be locked or unlocked */
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _keepUpToDate(ref.read(vaultSessionProvider).status);
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Like the automatic lock, only a return from hidden or paused is a return to the
  /// foreground: a window of a computer that merely got the focus back, for example
  /// after pasting a password in a browser, does not ask the server again.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);

    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
        _isInBackground = true;
      case AppLifecycleState.resumed:
        _onForeground();
      case AppLifecycleState.inactive:
      case AppLifecycleState.detached:
        /* Focus lost or process ending: nothing to synchronise */
        break;
    }
  }

  void _onForeground() {
    if (!_isInBackground) {
      return;
    }

    _isInBackground = false;
    _keepUpToDate(ref.read(vaultSessionProvider).status);
  }

  /// Asks the server for a newer version while the vault is locked, and synchronises
  /// once it is unlocked. Nothing is asked from the background, for example when the
  /// automatic lock happens there: the return to the foreground asks, with the user in
  /// front of the screen.
  void _keepUpToDate(VaultStatus status) {
    if (_isInBackground) {
      return;
    }

    final syncUseCase = ref.read(syncUseCaseProvider);
    switch (status) {
      case VaultStatus.locked:
        unawaited(syncUseCase.checkRemoteVersion());
      case VaultStatus.unlocked:
        unawaited(syncUseCase.synchronizeInBackground());
      case VaultStatus.loading:
      case VaultStatus.missing:
        /* No vault to keep up to date yet */
        break;
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
