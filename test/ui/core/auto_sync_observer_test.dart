import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subrosa_app/domain/models/sync/remote_version_check.dart';
import 'package:subrosa_app/domain/use_cases/sync/sync_usecase.dart';
import 'package:subrosa_app/domain/use_cases/vault/vault_usecase.dart';
import 'package:subrosa_app/ui/core/ui/widgets/auto_sync_observer.dart';

import '../../helpers/test_container.dart';

/// Records what the observer asks, instead of talking to a server.
class RecordingSyncUseCase implements SyncUseCase {
  final List<String> calls = [];

  @override
  Future<RemoteVersionCheck> checkRemoteVersion() async {
    calls.add('check');
    return RemoteVersionCheck.upToDate;
  }

  @override
  Future<void> synchronizeInBackground() async {
    calls.add('synchronize');
  }

  /* Used by the vault use case when it creates a vault or saves it */
  @override
  Future<void> stopSynchronisation() async {}

  @override
  Future<void> setAsideCurrentLink() async {}

  @override
  void showLocalChanges() {}

  @override
  void scheduleSynchronisation() {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  const masterPassword = 'correct horse battery staple';

  /// An unlocked vault with the synchronisation observer around the screens.
  Future<(ProviderContainer, RecordingSyncUseCase)> pumpObservedVault(
    WidgetTester tester,
  ) async {
    final recorder = RecordingSyncUseCase();
    final container = createTestContainer(
      overrides: [syncUseCaseProvider.overrideWithValue(recorder)],
    );
    await container
        .read(vaultUseCaseProvider)
        .createVault(masterPassword: masterPassword, security: fastSecurity);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: AutoSyncObserver(child: SizedBox())),
      ),
    );
    await tester.pump();

    return (container, recorder);
  }

  void sendLifecycle(WidgetTester tester, List<AppLifecycleState> states) {
    for (final state in states) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
  }

  testWidgets(
    'synchronises an open vault, checks the server once it locks, synchronises at the unlock',
    (tester) async {
      final (container, recorder) = await pumpObservedVault(tester);
      expect(recorder.calls, ['synchronize']);

      await container.read(vaultUseCaseProvider).lock();
      await tester.pump();
      expect(recorder.calls, ['synchronize', 'check']);

      await container.read(vaultUseCaseProvider).unlock(masterPassword);
      await tester.pump();
      expect(recorder.calls, ['synchronize', 'check', 'synchronize']);
    },
  );

  testWidgets(
    'asks again at the return to the foreground, not when a window gets the focus back',
    (tester) async {
      final (_, recorder) = await pumpObservedVault(tester);
      recorder.calls.clear();

      /* A computer window loses the focus, then gets it back: the user never left */
      sendLifecycle(tester, [
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]);
      await tester.pump();
      expect(recorder.calls, isEmpty);

      /* A phone leaves the application, then comes back to it */
      sendLifecycle(tester, [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]);
      await tester.pump();
      expect(recorder.calls, ['synchronize']);
    },
  );

  testWidgets('checks a vault locked in the background once the user is back', (
    tester,
  ) async {
    final (container, recorder) = await pumpObservedVault(tester);
    recorder.calls.clear();

    sendLifecycle(tester, [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]);
    await container.read(vaultUseCaseProvider).lock();
    await tester.pump();
    expect(
      recorder.calls,
      isEmpty,
      reason: 'nothing is asked from the background',
    );

    sendLifecycle(tester, [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]);
    await tester.pump();
    expect(recorder.calls, ['check']);
  });
}
