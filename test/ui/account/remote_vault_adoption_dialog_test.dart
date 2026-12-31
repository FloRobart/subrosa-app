import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subrosa_app/domain/models/sync/remote_vault.dart';
import 'package:subrosa_app/domain/models/sync/sync_exceptions.dart';
import 'package:subrosa_app/domain/models/vault/vault_exceptions.dart';
import 'package:subrosa_app/domain/use_cases/sync/sync_usecase.dart';
import 'package:subrosa_app/ui/account/view_models/account_viewmodel.dart';
import 'package:subrosa_app/ui/account/widgets/remote_vault_adoption_dialog.dart';

import '../../helpers/fake_sync_repository.dart';
import '../../helpers/test_container.dart';

/// Gets a vault at the pace of the test, which tells each step and how it ends.
class _ControlledAccountViewModel implements AccountViewModel {
  final List<String> typedPasswords = [];

  late void Function(RemoteVaultAdoptionStep step) startStep;
  late Completer<RemoteVaultAdoption> result;

  @override
  Future<RemoteVaultAdoption> adoptRemoteVault(
    RemoteVault vault,
    String masterPassword, {
    void Function(RemoteVaultAdoptionStep step)? onStep,
  }) {
    typedPasswords.add(masterPassword);
    startStep = onStep!;
    result = Completer<RemoteVaultAdoption>();
    startStep(RemoteVaultAdoptionStep.downloading);

    return result.future;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _ControlledAccountViewModel viewModel;

  final vault = StoredVault(
    id: 'vault-1',
    name: 'mon_coffre.kdbx',
    bytes: Uint8List(1),
    version: 1,
  ).toRemote();

  Future<void> openDialog(WidgetTester tester) async {
    viewModel = _ControlledAccountViewModel();
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: createTestContainer(
          overrides: [accountViewModelProvider.overrideWithValue(viewModel)],
        ),
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showRemoteVaultAdoptionDialog(context, vault),
                child: const Text('Open the dialog'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open the dialog'));
    await tester.pumpAndSettle();
  }

  /// Opens the dialog, and starts getting the vault with [password].
  Future<void> submitPassword(WidgetTester tester, String password) async {
    await openDialog(tester);
    await tester.enterText(find.byType(TextField), password);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
  }

  /// The marker shown next to the [label] of a step.
  Finder markerOf(String label, Finder marker) {
    return find.descendant(
      of: find.ancestor(of: find.text(label), matching: find.byType(Row)),
      matching: marker,
    );
  }

  testWidgets('shows the step running, the ones done and the ones to come', (
    tester,
  ) async {
    await submitPassword(tester, 'password');
    final spinner = find.byType(CircularProgressIndicator);
    final done = find.byIcon(Icons.check_circle);
    final toCome = find.byIcon(Icons.circle_outlined);
    expect(find.text('mon_coffre.kdbx'), findsOneWidget);
    expect(
      markerOf('Téléchargement depuis le serveur', spinner),
      findsOneWidget,
    );
    expect(toCome, findsNWidgets(2));

    viewModel.startStep(RemoteVaultAdoptionStep.decrypting);
    await tester.pump();
    expect(markerOf('Téléchargement depuis le serveur', done), findsOneWidget);
    expect(markerOf('Déchiffrement du coffre', spinner), findsOneWidget);
    expect(markerOf('Enregistrement sur cet appareil', toCome), findsOneWidget);

    viewModel.startStep(RemoteVaultAdoptionStep.saving);
    await tester.pump();
    expect(done, findsNWidgets(2));
    expect(
      markerOf('Enregistrement sur cet appareil', spinner),
      findsOneWidget,
    );
  });

  testWidgets('a failure stays in sight above the keyboard of a small phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.view.viewInsets = const FakeViewPadding(bottom: 260);
    addTearDown(tester.view.reset);
    await submitPassword(tester, 'password');

    viewModel.result.completeError(const InvalidMasterPasswordException());
    await tester.pumpAndSettle();

    expect(find.text('Mot de passe incorrect.').hitTestable(), findsOneWidget);
    expect(find.byType(TextField).hitTestable(), findsOneWidget);
  });

  testWidgets('does not ask the server anything without a password', (
    tester,
  ) async {
    await submitPassword(tester, '');

    expect(viewModel.typedPasswords, isEmpty);
    expect(find.text('Récupérer ce coffre'), findsOneWidget);
  });

  testWidgets('two quick taps on the button get the vault once', (
    tester,
  ) async {
    await openDialog(tester);
    await tester.enterText(find.byType(TextField), 'password');

    /* Both before the next frame, like on a phone whose screen is late */
    await tester.tap(find.text('Récupérer'));
    await tester.tap(find.text('Récupérer'));

    expect(viewModel.typedPasswords, ['password']);
  });

  group('Explains a failure, then takes the same password again', () {
    const failures = <Exception, String>{
      InvalidMasterPasswordException(): 'Mot de passe incorrect.',
      SyncOfflineException(): 'Le serveur est injoignable',
      SyncServerBusyException(null): 'Le serveur est occupé',
      SyncRemoteVaultNotFoundException(): 'n\'existe plus sur le serveur',
      VaultOpenException('damaged'): 'ne peut pas être ouvert',
      SyncServerException(500, 'panne'): 'Erreur du serveur : panne',
    };

    for (final MapEntry(key: failure, value: message) in failures.entries) {
      testWidgets('${failure.runtimeType}', (tester) async {
        await submitPassword(tester, 'password');

        viewModel.result.completeError(failure);
        await tester.pump();
        expect(find.textContaining(message), findsOneWidget);
        expect(find.byIcon(Icons.error_outline), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsNothing);

        await tester.tap(find.text('Récupérer'));
        await tester.pump();
        expect(viewModel.typedPasswords, ['password', 'password']);
        expect(find.textContaining(message), findsNothing);
      });
    }
  });
}
