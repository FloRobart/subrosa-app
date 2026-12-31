import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subrosa_app/data/services/autofill/autofill_bridge.dart';
import 'package:subrosa_app/domain/models/autofill/autofill_request.dart';
import 'package:subrosa_app/domain/models/vault/entry_draft.dart';
import 'package:subrosa_app/domain/use_cases/vault/entry_usecase.dart';
import 'package:subrosa_app/domain/use_cases/vault/vault_usecase.dart';
import 'package:subrosa_app/ui/autofill/widgets/autofill_selection_screen.dart';

import '../../helpers/fake_autofill.dart';
import '../../helpers/test_container.dart';

void main() {
  late FakeAutofillBridge bridge;

  /// Opens the autofill window on [request], over a vault holding the account of a bank.
  Future<void> pumpSelection(
    WidgetTester tester,
    AutofillRequest request,
  ) async {
    bridge = FakeAutofillBridge()..request = request;
    final container = createTestContainer(
      overrides: [autofillBridgeProvider.overrideWithValue(bridge)],
    );
    await tester.runAsync(() async {
      await container
          .read(vaultUseCaseProvider)
          .createVault(
            masterPassword: 'correct horse battery staple',
            security: fastSecurity,
          );
      final entries = container.read(entryUseCaseProvider);
      await entries.createEntry(
        EntryDraft(
          title: 'Banque',
          username: 'me',
          password: 'secret',
          url: 'https://bank.example.com',
          notes: '',
          groupUuid: entries.getGroupContent(null).group.uuid,
        ),
      );
    });

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: AutofillSelectionScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('proposes no account to an application that none is linked to', (
    tester,
  ) async {
    /* An application imitating the one of the bank: no account of the vault is linked to it */
    await pumpSelection(
      tester,
      const AutofillRequest(
        appId: 'com.bank.imitation',
        appIdTrusted: true,
        webDomainVerified: false,
        isWebOrigin: false,
      ),
    );

    expect(
      find.text('Aucun compte enregistré pour com.bank.imitation'),
      findsOneWidget,
    );
    expect(find.text('Banque'), findsNothing);

    /* Every account only shows once the user asked for it and read the warning */
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(find.text('Afficher tous les comptes ?'), findsOneWidget);
    expect(find.text('Banque'), findsNothing);

    await tester.tap(find.text('Afficher'));
    await tester.pumpAndSettle();
    expect(find.text('Banque'), findsOneWidget);
  });

  testWidgets(
    'asks before sending to an http page a password saved for the https site',
    (tester) async {
      await pumpSelection(
        tester,
        const AutofillRequest(
          appId: 'com.android.chrome',
          appIdTrusted: true,
          webDomain: 'bank.example.com',
          webScheme: 'http',
          webDomainVerified: true,
          isWebOrigin: true,
        ),
      );

      await tester.tap(find.text('Banque'));
      await tester.pumpAndSettle();
      expect(find.text('Page non chiffrée'), findsOneWidget);

      await tester.tap(find.text('Annuler'));
      await tester.pumpAndSettle();
      expect(bridge.filledLabels, isEmpty);

      await tester.tap(find.text('Banque'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remplir quand même'));
      await tester.pumpAndSettle();
      expect(bridge.filledLabels, ['Banque']);
    },
  );

  testWidgets('scrolls its warning, but not the search, above a keyboard', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(340, 620);
    tester.view.devicePixelRatio = 1;
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    addTearDown(tester.view.reset);

    /* The browser that SubRosa does not know has the tallest warning: if it did not
       fit, the test would fail by itself */
    await pumpSelection(
      tester,
      const AutofillRequest(
        appId: 'org.mozilla.fennec_fdroid',
        appIdTrusted: true,
        webDomain: 'bank.example.com',
        webDomainVerified: false,
        isWebOrigin: true,
        appIsBrowser: true,
        isUnrecognisedBrowser: true,
      ),
    );
    final warning = find
        .textContaining('ne reconnaît pas la signature')
        .hitTestable();
    expect(warning, findsOneWidget);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -400));
    await tester.pumpAndSettle();

    expect(warning, findsNothing);
    expect(find.byType(TextField).hitTestable(), findsOneWidget);
  });
}
