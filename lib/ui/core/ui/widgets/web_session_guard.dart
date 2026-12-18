import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/data/services/auth/auth_manager.dart';
import 'package:subrosa_app/data/services/sync/sync_state_notifier.dart';
import 'package:subrosa_app/data/services/vault/vault_session_manager.dart';
import 'package:subrosa_app/domain/use_cases/vault/vault_usecase.dart';
import 'package:subrosa_app/utils/page_leave_warning.dart'
    if (dart.library.js_interop) 'package:subrosa_app/utils/page_leave_warning_web.dart';

/// Protects the vault of the web version, which only lives in the memory of the page:
/// - the browser warns before the page closes or reloads while a change is not on the
///   server yet: it would be lost with the page;
/// - the vault locks when the session of the account ends without a logout (token
///   expired, or logout of every device from another one): whoever logs in next in this
///   browser needs the master password to see it again.
class WebSessionGuard extends ConsumerStatefulWidget {
  const WebSessionGuard({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<WebSessionGuard> createState() => _WebSessionGuardState();
}

class _WebSessionGuardState extends ConsumerState<WebSessionGuard> {
  late final void Function() _stopPageLeaveWarning;

  @override
  void initState() {
    super.initState();
    _stopPageLeaveWarning = warnBeforePageLeave(_hasUnsentChanges);
    ref.listenManual(authNotifierProvider, (_, status) {
      if (status == AuthStatus.unauthenticated) {
        _lockOpenVault();
      }
    });
  }

  @override
  void dispose() {
    _stopPageLeaveWarning();
    super.dispose();
  }

  bool _hasUnsentChanges() => ref.read(syncStateProvider).hasLocalChanges;

  /// The encrypted vault stays in the page, with the changes not sent yet: they reach
  /// the server once the user logs in again and unlocks it.
  void _lockOpenVault() {
    if (!ref.read(vaultSessionProvider.notifier).isUnlocked) {
      return;
    }

    unawaited(ref.read(vaultUseCaseProvider).lock());
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
