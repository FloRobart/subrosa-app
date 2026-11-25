import 'package:subrosa_app/ui/core/settings/sync_activation.dart';

/// Records how the screens pause and resume the synchronisation, instead of changing
/// the settings and talking to a server.
class RecordingSyncActivation implements SyncActivation {
  final List<String> calls = [];

  @override
  Future<void> pauseUntilNextLogin() async {
    calls.add('pauseUntilNextLogin');
  }

  @override
  Future<void> resumeAfterLogin() async {
    calls.add('resumeAfterLogin');
  }

  @override
  Future<void> setEnabled(bool enabled) async {
    calls.add('setEnabled($enabled)');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
