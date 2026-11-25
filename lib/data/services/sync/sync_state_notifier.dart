import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/domain/models/sync/sync_state.dart';

/// Provides the synchronisation state observed by the screens.
final syncStateProvider = NotifierProvider<SyncStateNotifier, SyncState>(
  SyncStateNotifier.new,
);

/// Holds the synchronisation state. Only the synchronisation use case updates it.
class SyncStateNotifier extends Notifier<SyncState> {
  @override
  SyncState build() {
    return const SyncState(status: SyncStatus.disabled);
  }

  /// The state shown in the screens right now.
  SyncState get current => state;

  void update(SyncState newState) {
    state = newState;
  }
}
