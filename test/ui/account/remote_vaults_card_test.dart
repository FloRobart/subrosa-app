import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subrosa_app/data/services/sync/sync_state_notifier.dart';
import 'package:subrosa_app/data/services/vault/vault_session_manager.dart';
import 'package:subrosa_app/domain/models/sync/remote_vault.dart';
import 'package:subrosa_app/domain/models/sync/sync_state.dart';
import 'package:subrosa_app/domain/models/vault/vault_session.dart';
import 'package:subrosa_app/ui/account/view_models/account_viewmodel.dart';
import 'package:subrosa_app/ui/account/widgets/remote_vault_tile.dart';
import 'package:subrosa_app/ui/account/widgets/remote_vaults_card.dart';

import '../../helpers/fake_sync_repository.dart';
import '../../helpers/test_container.dart';

/// A device whose vault stays in the given state.
class _FixedVaultSession extends VaultSessionManager {
  _FixedVaultSession(this.status);

  final VaultStatus status;

  @override
  VaultSession build() => VaultSession(status: status);
}

/// Reads the storage of the device at the pace of the test, like a slow phone.
class _SlowAccountViewModel implements AccountViewModel {
  final Completer<bool> storageRead = Completer<bool>();

  @override
  Future<bool> adoptionWouldAbandonChanges(RemoteVault vault) =>
      storageRead.future;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  const vaultOfTheDevice = 'coffre_ouvert.kdbx';
  const anotherVault = 'autre_coffre.kdbx';

  final passwordRequest = find.text('Récupérer ce coffre');

  late FakeSyncServer server;

  setUp(() {
    server = FakeSyncServer();
    for (final name in [vaultOfTheDevice, anotherVault]) {
      server.vaults[name] = StoredVault(
        id: name,
        name: name,
        bytes: Uint8List(1),
        version: 1,
      );
    }
  });

  /// Shows the vaults of the server on a device linked to [vaultOfTheDevice].
  Future<void> pumpCard(
    WidgetTester tester, {
    required VaultStatus status,
    AccountViewModel? viewModel,
  }) async {
    final container = createTestContainer(
      server: server,
      overrides: [
        vaultSessionProvider.overrideWith(() => _FixedVaultSession(status)),
        if (viewModel != null)
          accountViewModelProvider.overrideWithValue(viewModel),
      ],
    );
    container
        .read(syncStateProvider.notifier)
        .update(
          const SyncState(
            status: SyncStatus.idle,
            remoteVaultId: vaultOfTheDevice,
          ),
        );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(child: RemoteVaultsCard()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder tileOf(String name) => find.widgetWithText(RemoteVaultTile, name);

  Finder menuOf(String name) => find.descendant(
    of: tileOf(name),
    matching: find.byTooltip('Options du coffre'),
  );

  testWidgets('the vault open on this device has nothing to get', (
    tester,
  ) async {
    await pumpCard(tester, status: VaultStatus.unlocked);

    await tester.tap(tileOf(vaultOfTheDevice));
    await tester.pumpAndSettle();
    expect(passwordRequest, findsNothing);

    await tester.tap(tileOf(anotherVault));
    await tester.pumpAndSettle();
    expect(passwordRequest, findsOneWidget);
  });

  testWidgets('a vault whose file is lost on this device can be got again', (
    tester,
  ) async {
    await pumpCard(tester, status: VaultStatus.missing);

    await tester.tap(tileOf(vaultOfTheDevice));
    await tester.pumpAndSettle();

    expect(passwordRequest, findsOneWidget);
  });

  testWidgets('two quick taps ask the master password once', (tester) async {
    final viewModel = _SlowAccountViewModel();
    await pumpCard(tester, status: VaultStatus.missing, viewModel: viewModel);

    await tester.tap(tileOf(anotherVault));
    await tester.tap(tileOf(anotherVault));
    viewModel.storageRead.complete(false);
    await tester.pumpAndSettle();

    expect(passwordRequest, findsOneWidget);
  });

  testWidgets('nothing can be deleted from the server before a vault is open', (
    tester,
  ) async {
    await pumpCard(tester, status: VaultStatus.missing);

    expect(menuOf(vaultOfTheDevice), findsNothing);
    expect(menuOf(anotherVault), findsNothing);
  });

  testWidgets('the menu of a vault deletes it from the server', (tester) async {
    await pumpCard(tester, status: VaultStatus.unlocked);

    await tester.tap(menuOf(anotherVault));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Supprimer du serveur'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Supprimer'));
    await tester.pumpAndSettle();

    expect(server.vaults.keys, [vaultOfTheDevice]);
    expect(tileOf(anotherVault), findsNothing);
  });

  testWidgets('fits a small phone with large texts', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    await pumpCard(tester, status: VaultStatus.unlocked);
    await tester.ensureVisible(tileOf(anotherVault));
    await tester.tap(tileOf(anotherVault));
    await tester.pumpAndSettle();

    expect(passwordRequest, findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
