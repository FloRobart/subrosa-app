import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subrosa_app/config/constantes.dart';
import 'package:subrosa_app/data/services/vault/vault_session_manager.dart';
import 'package:subrosa_app/domain/models/vault/vault_session.dart';
import 'package:subrosa_app/domain/use_cases/vault/vault_usecase.dart';
import 'package:subrosa_app/ui/core/ui/widgets/auto_lock_observer.dart';

import '../../helpers/test_container.dart';

void main() {
  const background = Duration(seconds: Constantes.defaultLockAfterBackgroundSeconds);

  Future<ProviderContainer> pumpUnlockedApp(WidgetTester tester) async {
    final container = createTestContainer();
    await container.read(vaultUseCaseProvider).createVault(
          masterPassword: 'correct horse battery staple',
          security: fastSecurity,
        );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: AutoLockObserver(child: SizedBox())),
      ),
    );
    await tester.pump();

    return container;
  }

  VaultStatus statusOf(ProviderContainer container) => container.read(vaultSessionProvider).status;

  testWidgets('locks while the application stays in the background', (tester) async {
    final container = await pumpUnlockedApp(tester);
    expect(statusOf(container), VaultStatus.unlocked);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump(background - const Duration(seconds: 1));
    expect(statusOf(container), VaultStatus.unlocked);

    /* The delay elapses without any return to the foreground */
    await tester.pump(const Duration(seconds: 2));
    expect(statusOf(container), VaultStatus.locked);
  });

  testWidgets('stays unlocked when the user comes back before the delay', (tester) async {
    final container = await pumpUnlockedApp(tester);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump(const Duration(seconds: 5));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(background);

    expect(statusOf(container), VaultStatus.unlocked);
  });

  /* On Linux and Windows, "inactive" means that the window lost the focus and "hidden"
     that it was minimised; "paused" never happens there */
  testWidgets('stays unlocked when the window only loses the focus (desktop)', (tester) async {
    final container = await pumpUnlockedApp(tester);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump(background + const Duration(seconds: 1));

    expect(statusOf(container), VaultStatus.unlocked);
  });

  testWidgets('locks when the window stays minimised (desktop)', (tester) async {
    final container = await pumpUnlockedApp(tester);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pump(background - const Duration(seconds: 1));
    expect(statusOf(container), VaultStatus.unlocked);

    await tester.pump(const Duration(seconds: 2));
    expect(statusOf(container), VaultStatus.locked);
  });

  testWidgets('stays unlocked when the window is restored before the delay (desktop)',
      (tester) async {
    final container = await pumpUnlockedApp(tester);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pump(const Duration(seconds: 5));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(background);

    expect(statusOf(container), VaultStatus.unlocked);
  });
}
