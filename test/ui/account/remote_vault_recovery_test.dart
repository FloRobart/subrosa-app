import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:subrosa_app/config/app_config.dart';
import 'package:subrosa_app/data/repositories/settings/settings_repository.dart';
import 'package:subrosa_app/data/repositories/settings/settings_repository_impl.dart';
import 'package:subrosa_app/data/repositories/settings/settings_repository_local.dart';
import 'package:subrosa_app/data/repositories/vault_file/vault_file_repository.dart';
import 'package:subrosa_app/data/services/auth/auth_manager.dart';
import 'package:subrosa_app/data/services/vault/vault_session_manager.dart';
import 'package:subrosa_app/domain/models/settings/app_settings.dart';
import 'package:subrosa_app/domain/models/vault/entry_draft.dart';
import 'package:subrosa_app/domain/use_cases/sync/sync_usecase.dart';
import 'package:subrosa_app/domain/use_cases/vault/entry_usecase.dart';
import 'package:subrosa_app/domain/use_cases/vault/vault_usecase.dart';
import 'package:subrosa_app/routing/router.dart';
import 'package:subrosa_app/routing/routes.dart';
import 'package:subrosa_app/ui/account/widgets/remote_vault_tile.dart';

import '../../helpers/fake_sync_repository.dart';
import '../../helpers/fake_vault_file_repository.dart';
import '../../helpers/test_container.dart';

/// Preferences which take as long to be written as the ones of a phone: the screens are
/// built again around the vault that was just opened before the end of the write.
class _SlowSettingsRepository extends SettingsRepositoryImpl {
  const _SlowSettingsRepository()
    : super(local: const SettingsRepositoryLocal());

  @override
  Future<void> saveAppSettings(AppSettings settings) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    await super.saveAppSettings(settings);
  }
}

/// The whole journey, with the real screens, router and use cases: the vault of a computer
/// is got from the account on a phone.
void main() {
  const masterPassword = 'correct horse battery staple';
  const accountTitle = 'Banque';

  final loading = find.text('Synchronisation en cours…');
  final success = find.text(
    'Coffre récupéré : il se synchronise avec votre compte.',
  );

  late StoredVault vaultOfTheComputer;
  late FakeSyncServer server;
  late ProviderContainer phone;
  late GoRouter router;

  setUpAll(() async {
    AppConfig.appName = 'SubRosa';

    final serverOfTheComputer = FakeSyncServer();
    final computer = createTestContainer(server: serverOfTheComputer);
    await logInAndEnableSync(computer);
    await computer
        .read(vaultUseCaseProvider)
        .createVault(masterPassword: masterPassword, security: fastSecurity);
    final entries = computer.read(entryUseCaseProvider);
    await entries.createEntry(
      EntryDraft(
        title: accountTitle,
        username: 'me',
        password: 'secret',
        url: '',
        notes: '',
        groupUuid: entries.getGroupContent(null).group.uuid,
      ),
    );
    await computer.read(syncUseCaseProvider).synchronize();

    final sent = serverOfTheComputer.vaults.values.single;
    vaultOfTheComputer = StoredVault(
      id: sent.id,
      name: 'coffre_du_pc.kdbx',
      bytes: sent.bytes,
      version: sent.version,
    );
  });

  setUp(() async {
    server = FakeSyncServer();
    server.vaults[vaultOfTheComputer.id] = vaultOfTheComputer.copy();
    phone = createTestContainer(
      server: server,
      overrides: [
        settingsRepositoryProvider.overrideWithValue(
          const _SlowSettingsRepository(),
        ),
      ],
    );
    await logIn(phone);
  });

  SyncUseCase sync() => phone.read(syncUseCaseProvider);

  /// Starts the application on the phone, whose account is logged in.
  Future<void> pumpPhone(WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    router = phone.read(routerProvider);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: phone,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Leads to the account screen like the login does.
  Future<void> openAccountAfterLogin(WidgetTester tester) async {
    router.go(AppRoutes.account);
    await tester.pumpAndSettle();
  }

  /// Leads to the account screen like the settings do.
  Future<void> openAccountOverTheVault(WidgetTester tester) async {
    unawaited(router.push(AppRoutes.account));
    await tester.pumpAndSettle();
  }

  Future<void> tapVault(WidgetTester tester) async {
    await tester.tap(find.byType(RemoteVaultTile));
    await tester.pumpAndSettle();
  }

  Future<void> submitPassword(WidgetTester tester, String password) async {
    await tester.enterText(find.byType(TextField), password);
    await tester.tap(find.text('Récupérer'));
    await tester.pump();
  }

  /// Lets the frames and the work which takes real time (the keys derived from the
  /// password, the preferences) advance together until [expected] is on screen.
  Future<void> pumpUntilShown(WidgetTester tester, Finder expected) async {
    const maxRounds = 500;
    for (var round = 0; round < maxRounds; round++) {
      if (expected.evaluate().isNotEmpty) {
        return;
      }

      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump(const Duration(milliseconds: 20));
    }

    fail('Never shown: $expected');
  }

  Future<void> expectVaultOpened(WidgetTester tester) async {
    await pumpUntilShown(tester, success);
    await tester.pumpAndSettle();

    expect(router.state.matchedLocation, AppRoutes.home);
    expect(find.text(accountTitle), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
  }

  testWidgets('a tap anywhere on the card asks the master password at once', (
    tester,
  ) async {
    await pumpPhone(tester);
    await openAccountAfterLogin(tester);
    final card = find.byType(RemoteVaultTile);
    expect(
      find.descendant(of: card, matching: find.byTooltip('Options du coffre')),
      findsNothing,
      reason: 'there is a single thing to do with the vault on a new device',
    );

    await tester.tapAt(tester.getTopLeft(card) + const Offset(20, 20));
    await tester.pumpAndSettle();

    expect(find.text('Récupérer ce coffre'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('shows the synchronisation until the vault is open', (
    tester,
  ) async {
    await pumpPhone(tester);
    await openAccountAfterLogin(tester);
    final download = server.downloadGate = Completer<void>();

    await tapVault(tester);
    await submitPassword(tester, masterPassword);
    expect(loading, findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    /* Neither the back button of the phone nor a tap next to the dialog hides it */
    await tester.binding.handlePopRoute();
    await tester.tapAt(const Offset(5, 5));
    await tester.pump(const Duration(seconds: 1));
    expect(loading, findsOneWidget);

    download.complete();
    await expectVaultOpened(tester);
  });

  testWidgets('ends the same way when opened from the welcome screen', (
    tester,
  ) async {
    await pumpPhone(tester);
    await tester.tap(find.text('Récupérer mon coffre depuis mon compte'));
    await tester.pumpAndSettle();

    await tapVault(tester);
    await submitPassword(tester, masterPassword);

    await expectVaultOpened(tester);
  });

  testWidgets('explains a wrong password, and lets the user try again', (
    tester,
  ) async {
    await pumpPhone(tester);
    await openAccountAfterLogin(tester);

    await tapVault(tester);
    await submitPassword(tester, 'wrong password');
    await pumpUntilShown(tester, find.text('Mot de passe incorrect.'));
    expect(loading, findsNothing);

    await submitPassword(tester, masterPassword);

    await expectVaultOpened(tester);
  });

  testWidgets('takes the place of the open vault, whose file is kept', (
    tester,
  ) async {
    await tester.runAsync(
      () => phone
          .read(vaultUseCaseProvider)
          .createVault(
            masterPassword: 'another master password',
            security: fastSecurity,
          ),
    );
    final previousFile = phone.read(vaultSessionProvider).file!;
    await pumpPhone(tester);
    await openAccountOverTheVault(tester);

    await tapVault(tester);
    expect(
      find.textContaining('Il prendra la place du coffre ouvert'),
      findsOneWidget,
    );
    await submitPassword(tester, masterPassword);

    await expectVaultOpened(tester);
    final files =
        phone.read(vaultFileRepositoryProvider) as FakeVaultFileRepository;
    expect(files.files, contains(previousFile.path));
    expect(phone.read(vaultSessionProvider).file, isNot(previousFile));
  });

  testWidgets(
    'says when the vault is the one already open, and changes nothing',
    (tester) async {
      await tester.runAsync(() async {
        final remote = (await sync().listRemoteVaults()).single;
        await sync().adoptRemoteVault(remote, masterPassword);
        await sync().unlinkRemoteVault();
      });
      final openFile = phone.read(vaultSessionProvider).file;
      await pumpPhone(tester);
      await openAccountOverTheVault(tester);

      await tapVault(tester);
      await submitPassword(tester, masterPassword);
      await pumpUntilShown(tester, find.textContaining('rien n\'est remplacé'));
      await tester.pumpAndSettle();

      expect(router.state.matchedLocation, AppRoutes.account);
      expect(find.byType(AlertDialog), findsNothing);
      expect(phone.read(vaultSessionProvider).file, openFile);
    },
  );

  testWidgets('a session which expires meanwhile leaves a way out', (
    tester,
  ) async {
    await pumpPhone(tester);
    await openAccountAfterLogin(tester);
    await tapVault(tester);
    server.refuseToken = phone.read(authNotifierProvider.notifier).logout;

    await submitPassword(tester, masterPassword);
    await pumpUntilShown(tester, find.textContaining('Votre session a expiré'));
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();

    expect(find.text('Se connecter ou créer un compte'), findsOneWidget);
    expect(
      find.byType(BackButton),
      findsOneWidget,
      reason: 'the screen was built again behind the dialog',
    );
  });
}
