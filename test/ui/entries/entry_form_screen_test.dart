import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:subrosa_app/domain/models/vault/entry_draft.dart';
import 'package:subrosa_app/domain/models/vault/entry_field.dart';
import 'package:subrosa_app/domain/use_cases/vault/entry_usecase.dart';
import 'package:subrosa_app/domain/use_cases/vault/vault_usecase.dart';
import 'package:subrosa_app/ui/entries/widgets/entry_form_screen.dart';

import '../../helpers/test_container.dart';

void main() {
  const receivedField = EntryField(
    name: 'F-Droid empreinte SHA-256',
    value: '43:23:8D',
    isProtected: false,
  );

  late ProviderContainer container;
  late EntryDraft savedDraft;

  EntryUseCase entryUseCase() => container.read(entryUseCaseProvider);

  /// Creates a vault with one account, and returns the uuid of the account.
  Future<String> createAccount() async {
    await container
        .read(vaultUseCaseProvider)
        .createVault(
          masterPassword: 'correct horse battery staple',
          security: fastSecurity,
        );
    savedDraft = EntryDraft(
      title: 'SubRosa',
      username: 'user',
      password: 'initial password',
      url: '',
      notes: '',
      groupUuid: entryUseCase().getGroupContent(null).group.uuid,
    );
    final account = await entryUseCase().createEntry(savedDraft);

    return account.uuid;
  }

  /// Shows the edit form of the account, above the screen which opened it.
  Future<void> pumpEditForm(WidgetTester tester, String accountUuid) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final router = GoRouter(
      initialLocation: '/account/edit',
      routes: [
        GoRoute(
          path: '/account',
          builder: (_, _) => const Scaffold(body: Text('Account')),
          routes: [
            GoRoute(
              path: 'edit',
              builder: (_, _) => EntryFormScreen(entryUuid: accountUuid),
            ),
          ],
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

  testWidgets('keeps what the account received while the form was open', (
    tester,
  ) async {
    container = createTestContainer();
    final accountUuid = (await tester.runAsync(createAccount))!;
    await pumpEditForm(tester, accountUuid);

    await tester.runAsync(
      () => entryUseCase().updateEntry(
        accountUuid,
        savedDraft.copyWith(
          password: 'received password',
          customFields: const [receivedField],
        ),
      ),
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Notes'),
      'typed in the form',
    );
    await tester.runAsync(() async {
      await tester.tap(find.text('Enregistrer'));
      await pumpEventQueue();
    });
    await tester.pumpAndSettle();

    expect(find.text('Account'), findsOneWidget);
    final account = entryUseCase().getEntryDetails(accountUuid)!;
    expect(account.notes, 'typed in the form');
    expect(account.password, 'received password');
    expect(account.customFields, const [receivedField]);
  });
}
