import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subrosa_app/config/constantes.dart';
import 'package:subrosa_app/data/services/vault/vault_session_manager.dart';
import 'package:subrosa_app/domain/models/vault/vault_session.dart';
import 'package:subrosa_app/domain/use_cases/vault/vault_usecase.dart';
import 'package:subrosa_app/ui/core/activity/user_activity_notifier.dart';
import 'package:subrosa_app/ui/core/ui/widgets/auto_lock_observer.dart';

import '../../helpers/test_container.dart';

void main() {
  const background = Duration(
    seconds: Constantes.defaultLockAfterBackgroundSeconds,
  );

  Future<ProviderContainer> pumpUnlockedApp(WidgetTester tester) async {
    final container = createTestContainer();
    await container
        .read(vaultUseCaseProvider)
        .createVault(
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

  VaultStatus statusOf(ProviderContainer container) =>
      container.read(vaultSessionProvider).status;

  testWidgets('locks while the application stays in the background', (
    tester,
  ) async {
    final container = await pumpUnlockedApp(tester);
    expect(statusOf(container), VaultStatus.unlocked);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump(background - const Duration(seconds: 1));
    expect(statusOf(container), VaultStatus.unlocked);

    /* The delay elapses without any return to the foreground */
    await tester.pump(const Duration(seconds: 2));
    expect(statusOf(container), VaultStatus.locked);
  });

  testWidgets('stays unlocked when the user comes back before the delay', (
    tester,
  ) async {
    final container = await pumpUnlockedApp(tester);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump(const Duration(seconds: 5));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(background);

    expect(statusOf(container), VaultStatus.unlocked);
  });

  /* On Linux and Windows, "inactive" means that the window lost the focus and "hidden"
     that it was minimised; "paused" never happens there */
  testWidgets('stays unlocked when the window only loses the focus (desktop)', (
    tester,
  ) async {
    final container = await pumpUnlockedApp(tester);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump(background + const Duration(seconds: 1));

    expect(statusOf(container), VaultStatus.unlocked);
  });

  testWidgets('locks when the window stays minimised (desktop)', (
    tester,
  ) async {
    final container = await pumpUnlockedApp(tester);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pump(background - const Duration(seconds: 1));
    expect(statusOf(container), VaultStatus.unlocked);

    await tester.pump(const Duration(seconds: 2));
    expect(statusOf(container), VaultStatus.locked);
  });

  testWidgets(
    'stays unlocked when the window is restored before the delay (desktop)',
    (tester) async {
      final container = await pumpUnlockedApp(tester);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      await tester.pump(const Duration(seconds: 5));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump(background);

      expect(statusOf(container), VaultStatus.unlocked);
    },
  );

  group('Alarm of Android', () {
    /// Android delivers the alarm of the background lock: the delay elapsed while the
    /// process was frozen, so the timer of Dart never fired.
    Future<void> fireBackgroundLockAlarm(WidgetTester tester) async {
      const codec = StandardMethodCodec();
      await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
        'fr.subrosa.app/platform',
        codec.encodeMethodCall(const MethodCall('lockAfterBackgroundDelay')),
        (_) {},
      );
      await tester.pump();
    }

    testWidgets(
      'locks the vault left in the background, without waiting for the timer',
      (tester) async {
        final container = await pumpUnlockedApp(tester);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);

        await fireBackgroundLockAlarm(tester);

        expect(statusOf(container), VaultStatus.locked);
      },
    );

    testWidgets('does nothing once the user is back in the application', (
      tester,
    ) async {
      final container = await pumpUnlockedApp(tester);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);

      await fireBackgroundLockAlarm(tester);

      expect(statusOf(container), VaultStatus.unlocked);
    });
  });

  group('Inactivity', () {
    const inactivity = Duration(
      seconds: Constantes.defaultLockAfterInactivitySeconds,
    );
    const almostTheDelay = Duration(
      seconds: Constantes.defaultLockAfterInactivitySeconds - 10,
    );

    testWidgets('locks without any interaction', (tester) async {
      final container = await pumpUnlockedApp(tester);

      await tester.pump(inactivity + const Duration(seconds: 1));

      expect(statusOf(container), VaultStatus.locked);
    });

    /* On a computer the vault can be unlocked with the keyboard alone: no click restarts the delay */
    testWidgets('starts the delay again at each unlock', (tester) async {
      final container = await pumpUnlockedApp(tester);
      await container.read(vaultUseCaseProvider).lock();
      await tester.pump(inactivity + const Duration(seconds: 1));

      await container
          .read(vaultUseCaseProvider)
          .unlock('correct horse battery staple');
      await tester.pump();
      expect(statusOf(container), VaultStatus.unlocked);

      await tester.pump(inactivity + const Duration(seconds: 1));
      expect(statusOf(container), VaultStatus.locked);
    });

    testWidgets('a key of a physical keyboard is an activity', (tester) async {
      final container = await pumpUnlockedApp(tester);

      await tester.pump(almostTheDelay);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
      await tester.pump(const Duration(seconds: 20));

      expect(statusOf(container), VaultStatus.unlocked);
    });

    /* The soft keyboard of a phone touches nothing of the application */
    testWidgets('a change in a form is an activity', (tester) async {
      final container = await pumpUnlockedApp(tester);

      await tester.pump(almostTheDelay);
      container.read(userActivityProvider.notifier).report();
      await tester.pump(const Duration(seconds: 20));

      expect(statusOf(container), VaultStatus.unlocked);
    });
  });
}
