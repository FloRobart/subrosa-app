import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:subrosa_app/data/services/sync/sync_state_notifier.dart';
import 'package:subrosa_app/domain/models/sync/sync_state.dart';
import 'package:subrosa_app/routing/routes.dart';
import 'package:subrosa_app/ui/core/settings/sync_activation.dart';
import 'package:subrosa_app/ui/vault/view_models/sync_failure_banner_viewmodel.dart';
import 'package:subrosa_app/ui/vault/widgets/sync_failure_banner.dart';

import '../../helpers/recording_sync_activation.dart';

void main() {
  const rollbackError = SyncState(
    status: SyncStatus.error,
    errorMessage: 'Le serveur a renvoyé une version plus ancienne du coffre.',
  );
  const remotePasswordRequest = SyncState(
    status: SyncStatus.needsRemotePassword,
  );
  const loginRequest = SyncState(status: SyncStatus.needsLogin);
  const attempt = SyncState(status: SyncStatus.syncing);

  /// A container where the test sets the state of the synchronisation by hand.
  ProviderContainer createContainer({List<Override> overrides = const []}) {
    final container = ProviderContainer(overrides: overrides);
    addTearDown(container.dispose);

    return container;
  }

  void showSyncState(ProviderContainer container, SyncState state) {
    container.read(syncStateProvider.notifier).update(state);
  }

  group('What the top of the vault shows', () {
    /// Follows what is shown like the banner does while it is on screen.
    ProviderSubscription<SyncState?> followBanner(ProviderContainer container) {
      return container.listen(syncFailureBannerProvider, (_, _) {});
    }

    test(
      'is what waits for the user, never a status that resolves by itself',
      () {
        final container = createContainer();
        final shown = followBanner(container);

        for (final status in [
          SyncStatus.disabled,
          SyncStatus.idle,
          SyncStatus.offline,
          SyncStatus.serverBusy,
        ]) {
          showSyncState(
            container,
            SyncState(status: status, errorMessage: 'Message'),
          );
          expect(shown.read(), isNull, reason: '$status resolves by itself');
        }

        for (final waiting in [
          loginRequest,
          remotePasswordRequest,
          rollbackError,
        ]) {
          showSyncState(container, waiting);
          expect(shown.read(), waiting);
        }
      },
    );

    test(
      'keeps a failure during a new attempt, and drops it once the attempt gets through',
      () {
        final container = createContainer();
        showSyncState(container, rollbackError);
        final shown = followBanner(container);

        showSyncState(container, attempt);
        expect(shown.read(), rollbackError);

        showSyncState(container, const SyncState(status: SyncStatus.idle));
        expect(shown.read(), isNull);
      },
    );

    test(
      'drops a request to log in once an attempt starts: the account is logged in',
      () {
        final container = createContainer();
        final shown = followBanner(container);
        showSyncState(container, loginRequest);

        showSyncState(container, attempt);

        expect(shown.read(), isNull);
      },
    );

    test('shows nothing during an attempt that follows no failure', () {
      final container = createContainer();
      final shown = followBanner(container);

      showSyncState(container, attempt);

      expect(shown.read(), isNull);
    });
  });

  group('The banner', () {
    /// The banner at the top of the home screen, and the screens it leads to.
    Future<(ProviderContainer, GoRouter)> pumpBanner(
      WidgetTester tester, {
      List<Override> overrides = const [],
    }) async {
      final container = createContainer(overrides: overrides);
      final router = GoRouter(
        routes: [
          GoRoute(
            path: AppRoutes.home,
            builder: (_, _) => const Scaffold(body: SyncFailureBanner()),
          ),
          GoRoute(
            path: AppRoutes.account,
            builder: (_, _) =>
                const Scaffold(body: Text('Compte et synchronisation')),
          ),
          GoRoute(
            path: AppRoutes.login,
            builder: (_, _) => const Scaffold(body: Text('Connexion')),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(routerConfig: router),
        ),
      );

      return (container, router);
    }

    testWidgets(
      'shows nothing while the synchronisation does not wait for the user',
      (tester) async {
        final (container, _) = await pumpBanner(tester);

        showSyncState(container, const SyncState(status: SyncStatus.offline));
        await tester.pump();

        expect(find.byType(FilledButton), findsNothing);
      },
    );

    testWidgets('asks for the master password of the remote file', (
      tester,
    ) async {
      final (container, _) = await pumpBanner(tester);

      showSyncState(container, remotePasswordRequest);
      await tester.pump();

      expect(find.text('Synchronisation en attente'), findsOneWidget);
      expect(
        find.textContaining('autre mot de passe principal'),
        findsOneWidget,
      );
    });

    testWidgets(
      'shows the error, leads to the account screen, and is gone once solved there',
      (tester) async {
        final (container, router) = await pumpBanner(tester);
        showSyncState(container, rollbackError);
        await tester.pump();
        expect(find.text('Synchronisation arrêtée'), findsOneWidget);
        expect(find.text(rollbackError.errorMessage!), findsOneWidget);

        await tester.tap(find.text('Résoudre'));
        await tester.pumpAndSettle();
        expect(find.text('Compte et synchronisation'), findsOneWidget);

        /* The user solves it on the account screen, which covers the banner meanwhile */
        showSyncState(container, attempt);
        showSyncState(container, const SyncState(status: SyncStatus.idle));
        router.pop();
        await tester.pumpAndSettle();

        expect(find.text('Synchronisation arrêtée'), findsNothing);
      },
    );

    testWidgets('asks to log in again, and leads to the login', (tester) async {
      final (container, _) = await pumpBanner(tester);
      showSyncState(container, loginRequest);
      await tester.pump();
      expect(find.text('Reconnexion nécessaire'), findsOneWidget);

      await tester.tap(find.text('Se connecter'));
      await tester.pumpAndSettle();

      expect(find.text('Connexion'), findsOneWidget);
    });

    testWidgets(
      'staying logged out pauses the synchronisation until the next login',
      (tester) async {
        final activation = RecordingSyncActivation();
        final (container, _) = await pumpBanner(
          tester,
          overrides: [syncActivationProvider.overrideWithValue(activation)],
        );
        showSyncState(container, loginRequest);
        await tester.pump();

        await tester.tap(find.text('Rester déconnecté'));
        await tester.pump();

        expect(activation.calls, ['pauseUntilNextLogin']);
        expect(
          find.text(
            'La synchronisation reprendra à votre prochaine connexion.',
          ),
          findsOneWidget,
        );
      },
    );
  });
}
