import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:subrosa_app/domain/models/vault/entry_draft.dart';
import 'package:subrosa_app/domain/models/vault/entry_field.dart';
import 'package:subrosa_app/domain/use_cases/vault/entry_usecase.dart';
import 'package:subrosa_app/domain/use_cases/vault/vault_usecase.dart';
import 'package:subrosa_app/routing/routes.dart';
import 'package:subrosa_app/ui/core/ui/widgets/copyable_field.dart';
import 'package:subrosa_app/ui/entries/widgets/entry_details_screen.dart';

import '../../helpers/test_container.dart';

void main() {
  const masterPassword = 'correct horse battery staple';

  /// Saves an account with [customFields], gives it each of the [nextPasswords], then
  /// locks the vault and opens it again, so that the account is read from the file.
  /// Returns the uuid of the account.
  Future<String> saveAndReopenAccount(
    ProviderContainer container,
    List<EntryField> customFields,
    List<String> nextPasswords,
  ) async {
    final vaultUseCase = container.read(vaultUseCaseProvider);
    await vaultUseCase.createVault(
      masterPassword: masterPassword,
      security: fastSecurity,
    );

    final entryUseCase = container.read(entryUseCaseProvider);
    final account = await entryUseCase.createEntry(
      EntryDraft(
        title: 'Banque',
        username: 'me',
        password: 'secret',
        url: '',
        notes: 'Conseiller : Mme Martin',
        customFields: customFields,
        groupUuid: entryUseCase.getGroupContent(null).group.uuid,
      ),
    );
    for (final password in nextPasswords) {
      await entryUseCase.updateEntry(
        account.uuid,
        account.toDraft().copyWith(password: password),
      );
    }

    await vaultUseCase.lock();
    await vaultUseCase.unlock(masterPassword);

    return account.uuid;
  }

  /// Shows an account with [customFields], as it is read from the reopened vault. Its
  /// password was changed to each of the [nextPasswords].
  Future<void> pumpReopenedAccount(
    WidgetTester tester, {
    List<EntryField> customFields = const [],
    List<String> nextPasswords = const [],
  }) async {
    final container = createTestContainer();
    final accountUuid = await tester.runAsync(
      () => saveAndReopenAccount(container, customFields, nextPasswords),
    );

    final router = GoRouter(
      routes: [
        GoRoute(
          path: AppRoutes.home,
          builder: (_, _) => EntryDetailsScreen(uuid: accountUuid!),
        ),
        GoRoute(
          path: AppRoutes.entryHistory,
          builder: (_, state) => Text(
            state.pathParameters['uuid'] == accountUuid
                ? 'History of the account'
                : 'Another history',
          ),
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
    await tester.pumpAndSettle();
  }

  testWidgets('shows every custom field, whatever its name', (tester) async {
    const customFields = [
      EntryField(name: 'Code (Carte)', value: '1234', isProtected: false),
      EntryField(name: 'Code (carte)', value: '5678', isProtected: false),
      EntryField(name: 'N° [accès] & <clé>', value: '42', isProtected: false),
      EntryField(name: 'notes', value: 'Agence de Lyon', isProtected: false),
    ];

    await pumpReopenedAccount(tester, customFields: customFields);

    for (final field in customFields) {
      expect(find.text(field.name), findsOneWidget);
      expect(find.text(field.value), findsOneWidget);
    }
    expect(find.text('Conseiller : Mme Martin'), findsOneWidget);
  });

  testWidgets('keeps a masked custom field masked when it is empty', (
    tester,
  ) async {
    const customFields = [
      EntryField(name: 'PIN', value: '', isProtected: true),
      EntryField(name: 'Agence', value: '', isProtected: false),
    ];

    await pumpReopenedAccount(tester, customFields: customFields);

    Finder showButtonOf(String fieldName) => find.descendant(
      of: find.widgetWithText(CopyableField, fieldName),
      matching: find.byTooltip('Afficher'),
    );
    expect(showButtonOf('PIN'), findsOneWidget);
    expect(showButtonOf('Agence'), findsNothing);
  });

  testWidgets('counts the previous versions and opens the history', (
    tester,
  ) async {
    await pumpReopenedAccount(tester, nextPasswords: ['second', 'third']);
    expect(find.text('2 versions précédentes'), findsOneWidget);

    await tester.tap(find.text('Historique'));
    await tester.pumpAndSettle();

    expect(find.text('History of the account'), findsOneWidget);
  });

  testWidgets('writes a single previous version in the singular', (
    tester,
  ) async {
    await pumpReopenedAccount(tester, nextPasswords: ['second']);

    expect(find.text('1 version précédente'), findsOneWidget);
  });

  testWidgets('shows no history for an account that was never changed', (
    tester,
  ) async {
    await pumpReopenedAccount(tester);

    expect(find.text('Historique'), findsNothing);
  });
}
