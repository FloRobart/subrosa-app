import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/domain/models/sync/remote_version_check.dart';

/// Provides what the device learnt from the server while the vault was locked.
final remoteVersionCheckProvider =
    NotifierProvider<RemoteVersionCheckNotifier, RemoteVersionCheck>(
      RemoteVersionCheckNotifier.new,
    );

/// Holds the result of the last check of the server. Only the synchronisation use case
/// updates it.
class RemoteVersionCheckNotifier extends Notifier<RemoteVersionCheck> {
  @override
  RemoteVersionCheck build() {
    return RemoteVersionCheck.notChecked;
  }

  void update(RemoteVersionCheck newCheck) {
    state = newCheck;
  }
}
