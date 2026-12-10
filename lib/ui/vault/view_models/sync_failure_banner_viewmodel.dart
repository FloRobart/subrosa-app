import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/data/services/sync/sync_state_notifier.dart';
import 'package:subrosa_app/domain/models/sync/sync_state.dart';
import 'package:subrosa_app/ui/core/settings/sync_activation.dart';

/// Provides what the synchronisation waits for from the user, shown at the top of the
/// vault, null while it waits for nothing.
final syncFailureBannerProvider =
    NotifierProvider<SyncFailureBannerNotifier, SyncState?>(
      SyncFailureBannerNotifier.new,
    );

/// Follows the state of the synchronisation, and keeps its failure shown during a new
/// attempt: the banner would otherwise vanish and come back at each unlock or return
/// to the application while its cause stays. It goes away once an attempt ends
/// otherwise: synchronised, server out of reach, synchronisation turned off, another
/// file opened.
class SyncFailureBannerNotifier extends Notifier<SyncState?> {
  @override
  SyncState? build() {
    ref.listen(syncStateProvider, (_, nextState) {
      state = _shownAfter(nextState, shownBefore: state);
    });

    return _shownAfter(ref.read(syncStateProvider), shownBefore: null);
  }

  /// The user does not want to log in again for now: the synchronisation waits for the
  /// next login, like after a logout, and the banner goes away.
  Future<void> stayLoggedOut() =>
      ref.read(syncActivationProvider).pauseUntilNextLogin();

  static SyncState? _shownAfter(
    SyncState nextState, {
    required SyncState? shownBefore,
  }) {
    if (nextState.status.waitsForUser) {
      return nextState;
    }

    /* A new attempt does not tell yet whether the failure of the previous one is gone,
       while a request to log in again is over: the account is logged in to attempt */
    final failureBefore = shownBefore != null && shownBefore.status.isFailure;
    if (nextState.status == SyncStatus.syncing && failureBefore) {
      return shownBefore;
    }

    return null;
  }
}
