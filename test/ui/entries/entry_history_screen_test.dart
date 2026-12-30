import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:subrosa_app/config/constantes.dart';
import 'package:subrosa_app/data/repositories/vault_file/vault_file_repository.dart';
import 'package:subrosa_app/data/services/security/clipboard_service.dart';
import 'package:subrosa_app/domain/models/vault/entry_details.dart';
import 'package:subrosa_app/domain/models/vault/entry_draft.dart';
import 'package:subrosa_app/domain/models/vault/entry_field.dart';
import 'package:subrosa_app/domain/use_cases/vault/entry_usecase.dart';
import 'package:subrosa_app/domain/use_cases/vault/vault_usecase.dart';
import 'package:subrosa_app/ui/core/ui/utils/format_date.dart';
import 'package:subrosa_app/ui/core/ui/widgets/copyable_field.dart';
import 'package:subrosa_app/ui/entries/widgets/entry_history_screen.dart';
import 'package:subrosa_app/ui/entries/widgets/entry_version_card.dart';

import '../../helpers/fake_vault_file_repository.dart';
import '../../helpers/test_container.dart';

/// Remembers the copied secrets instead of sending them to the system.
class _FakeClipboardService extends Fake implements ClipboardService {
  final List<String> copiedSecrets = [];

  @override
  Future<void> copySecret(String value) async => copiedSecrets.add(value);
}

void main() {
  final longNotes = List.generate(8, (index) => 'ligne $index').join('\n');

  late ProviderContainer container;
  late _FakeClipboardService clipboard;
  late String accountUuid;

  EntryUseCase entryUseCase() => container.read(entryUseCaseProvider);

  EntryDetails account() => entryUseCase().getEntryDetails(accountUuid)!;

  DateTime dateOfDay(int day) => DateTime.utc(2026, 3, day, 10);

  Future<T> onDay<T>(int day, Future<T> Function() action) =>
      withClock(Clock.fixed(dateOfDay(day)), action);

  Future<void> editAccount(EntryDraft Function(EntryDraft draft) edit) =>
      entryUseCase().updateEntry(accountUuid, edit(account().toDraft()));

  /// Creates a vault with an account that was never changed.
  Future<void> createAccount() async {
    await container
        .read(vaultUseCaseProvider)
        .createVault(
          masterPassword: 'correct horse battery staple',
          security: fastSecurity,
        );
    final created = await entryUseCase().createEntry(
      EntryDraft(
        title: 'Banque',
        username: 'me',
        password: 'first password',
        url: '',
        notes: longNotes,
        customFields: const [
          EntryField(name: 'Code (carte)', value: '1234', isProtected: true),
        ],
        groupUuid: entryUseCase().getGroupContent(null).group.uuid,
      ),
    );
    accountUuid = created.uuid;
  }

  /// Creates an account on the first day, then changes its password on the second day,
  /// and both its password and its notes on the third one.
  Future<void> createChangedAccount() async {
    await onDay(1, createAccount);
    await onDay(
      2,
      () => editAccount((draft) => draft.copyWith(password: 'second password')),
    );
    await onDay(
      3,
      () => editAccount(
        (draft) => draft.copyWith(password: 'third password', notes: ''),
      ),
    );
  }

  /// Shows the history of the account, above the screen which opened it.
  Future<void> pumpHistory(
    WidgetTester tester, {
    Future<void> Function()? fillVault,
    Size size = const Size(800, 1600),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(fillVault ?? createChangedAccount);

    final router = GoRouter(
      initialLocation: '/account/history',
      routes: [
        GoRoute(
          path: '/account',
          builder: (_, _) => const Scaffold(body: Text('Account')),
          routes: [
            GoRoute(
              path: 'history',
              builder: (_, _) => EntryHistoryScreen(uuid: accountUuid),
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

  Finder versionOfDay(int day) => find.widgetWithText(
    EntryVersionCard,
    'Version du ${formatDate(dateOfDay(day))}',
  );

  Finder inVersionOfDay(int day, Finder finder) =>
      find.descendant(of: versionOfDay(day), matching: finder);

  /// Taps "Restaurer" on a version, then [answer] in the confirmation.
  Future<void> askToRestore(
    WidgetTester tester, {
    required int day,
    required String answer,
  }) async {
    await tester.tap(inVersionOfDay(day, find.text('Restaurer')));
    await tester.pumpAndSettle();

    await tester.runAsync(() async {
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text(answer),
        ),
      );
      await pumpEventQueue();
    });
    await tester.pumpAndSettle();
  }

  setUp(() {
    clipboard = _FakeClipboardService();
    container = createTestContainer(
      overrides: [clipboardServiceProvider.overrideWithValue(clipboard)],
    );
  });

  testWidgets('shows what each change replaced, the most recent first', (
    tester,
  ) async {
    await pumpHistory(tester);

    final cards = tester.widgetList<EntryVersionCard>(
      find.byType(EntryVersionCard),
    );
    expect(cards.map((card) => card.version.details.lastModified), [
      dateOfDay(2),
      dateOfDay(1),
    ]);
    expect(
      inVersionOfDay(1, find.text('Remplacée le ${formatDate(dateOfDay(2))}')),
      findsOneWidget,
    );
    expect(inVersionOfDay(1, find.text('Mot de passe')), findsOneWidget);
    expect(inVersionOfDay(1, find.text('Notes')), findsNothing);
    expect(inVersionOfDay(2, find.text('Mot de passe')), findsOneWidget);
    expect(inVersionOfDay(2, find.text('Notes')), findsOneWidget);
  });

  testWidgets('names the fields that the next version added', (tester) async {
    await pumpHistory(
      tester,
      fillVault: () async {
        await createAccount();
        await editAccount(
          (draft) => draft.copyWith(url: 'https://bank.example'),
        );
      },
    );

    expect(find.text('Ajouté ensuite : Site ou application'), findsOneWidget);
  });

  testWidgets('reveals and copies an old password', (tester) async {
    await pumpHistory(tester);
    expect(find.text('first password'), findsNothing);

    await tester.tap(inVersionOfDay(1, find.byTooltip('Afficher')));
    await tester.pump();
    expect(find.text('first password'), findsOneWidget);
    expect(find.text('second password'), findsNothing);

    await tester.tap(inVersionOfDay(1, find.byTooltip('Copier')));
    await tester.pump();
    expect(clipboard.copiedSecrets, ['first password']);
  });

  testWidgets('keeps a new version masked when another one is revealed', (
    tester,
  ) async {
    await pumpHistory(tester);
    await tester.tap(inVersionOfDay(2, find.byTooltip('Afficher')));
    await tester.pump();

    await tester.runAsync(
      () => onDay(
        4,
        () => editAccount((draft) => draft.copyWith(password: 'fourth')),
      ),
    );
    await tester.pumpAndSettle();

    expect(versionOfDay(3), findsOneWidget);
    expect(find.text('third password'), findsNothing);
    expect(find.text('second password'), findsOneWidget);
  });

  testWidgets('shows every field of a version on demand', (tester) async {
    await pumpHistory(tester);
    expect(inVersionOfDay(1, find.byType(CopyableField)), findsOneWidget);

    await tester.tap(inVersionOfDay(1, find.text('Tout afficher')));
    await tester.pump();
    final fields = tester.widgetList<CopyableField>(
      inVersionOfDay(1, find.byType(CopyableField)),
    );
    expect(fields.map((field) => field.label), [
      'Nom du compte',
      'Identifiant',
      'Mot de passe',
      'Code (carte)',
      'Notes',
    ]);
    expect(find.text('1234'), findsNothing);

    await tester.tap(inVersionOfDay(1, find.text('Réduire')));
    await tester.pump();
    expect(inVersionOfDay(1, find.byType(CopyableField)), findsOneWidget);
  });

  testWidgets('cuts long notes until everything is shown', (tester) async {
    await pumpHistory(tester);
    final notes = inVersionOfDay(2, find.text(longNotes));
    final cutHeight = tester.getSize(notes).height;

    await tester.tap(inVersionOfDay(2, find.text('Tout afficher')));
    await tester.pump();

    expect(tester.getSize(notes).height, greaterThan(cutHeight));
  });

  testWidgets('restores a version, then goes back to the account', (
    tester,
  ) async {
    await pumpHistory(tester);

    await askToRestore(tester, day: 1, answer: 'Restaurer');

    expect(find.text('Account'), findsOneWidget);
    expect(find.text('Version restaurée.'), findsOneWidget);
    expect(account().password, 'first password');
    expect(account().notes, longNotes);

    /* Like every change, the restoration schedules a synchronisation */
    await tester.pump(Constantes.syncDebounce);
  });

  testWidgets('restores nothing without a confirmation', (tester) async {
    await pumpHistory(tester);

    await askToRestore(tester, day: 1, answer: 'Annuler');

    expect(find.byType(EntryVersionCard), findsNWidgets(2));
    expect(account().password, 'third password');
  });

  testWidgets('stays on the history when the restoration fails', (
    tester,
  ) async {
    await pumpHistory(tester);
    final files =
        container.read(vaultFileRepositoryProvider) as FakeVaultFileRepository;
    files.writeFailure = Exception('disk full');

    await askToRestore(tester, day: 1, answer: 'Restaurer');

    expect(find.text('La restauration a échoué.'), findsOneWidget);
    expect(find.byType(EntryVersionCard), findsNWidgets(2));
    expect(account().password, 'third password');
  });

  testWidgets('says that the account has no previous version', (tester) async {
    await pumpHistory(tester, fillVault: createAccount);

    expect(find.text('Aucune version précédente'), findsOneWidget);
  });

  testWidgets('announces each version as a header to a screen reader', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpHistory(tester);

    for (final day in [1, 2]) {
      final title = find.text('Version du ${formatDate(dateOfDay(day))}');
      expect(tester.getSemantics(title).flagsCollection.isHeader, isTrue);
    }
    semantics.dispose();
  });

  testWidgets('fits a small phone with a large text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await pumpHistory(tester, size: const Size(320, 4000));
    await tester.tap(inVersionOfDay(1, find.text('Tout afficher')));
    await tester.pumpAndSettle();

    /* A text or a button that does not fit makes the test fail by itself */
    expect(inVersionOfDay(1, find.text('Réduire')), findsOneWidget);
  });
}
