import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subrosa_app/domain/models/vault/entry_draft.dart';
import 'package:subrosa_app/domain/models/vault/entry_field.dart';
import 'package:subrosa_app/domain/models/vault/group_summary.dart';
import 'package:subrosa_app/domain/use_cases/vault/group_usecase.dart';
import 'package:subrosa_app/ui/entries/view_models/entry_form_viewmodel.dart';
import 'package:subrosa_app/ui/entries/widgets/entry_form.dart';

void main() {
  const rootPath = GroupPath(
    group: GroupSummary(
      uuid: 'root-uuid',
      name: 'Racine',
      entryCount: 0,
      groupCount: 0,
      isRecycleBin: false,
    ),
    path: 'Racine',
  );
  const reservedNameError = 'Nom réservé par KeePass, choisissez-en un autre';
  const usedNameError = 'Un autre champ porte déjà ce nom';

  late EntryFormViewModel viewModel;

  setUp(() {
    viewModel = EntryFormViewModel(groupPaths: const [rootPath]);
  });

  tearDown(() {
    viewModel.dispose();
  });

  group('validateCustomFieldName', () {
    CustomFieldEditor addFieldNamed(String name) {
      viewModel.addCustomField();

      return viewModel.customFields.last..nameController.text = name;
    }

    test('accepts special characters and names that differ by their case', () {
      const names = [
        'Code (Carte)',
        'Code (carte)',
        'N° [accès] & <clé>',
        'password',
        'notes',
      ];
      final fields = names.map(addFieldNamed).toList();

      for (final field in fields) {
        expect(viewModel.validateCustomFieldName(field), isNull);
      }
    });

    test('refuses the names of the standard fields', () {
      const names = ['Title', 'UserName', 'Password', 'URL', ' Notes '];

      for (final name in names) {
        expect(
          viewModel.validateCustomFieldName(addFieldNamed(name)),
          reservedNameError,
          reason: name,
        );
      }
    });

    test('refuses a name used by another custom field', () {
      final firstField = addFieldNamed('PIN');
      final secondField = addFieldNamed('PIN ');

      expect(viewModel.validateCustomFieldName(firstField), usedNameError);
      expect(viewModel.validateCustomFieldName(secondField), usedNameError);
    });

    test('ignores the fields without a name, which are not saved', () {
      final firstField = addFieldNamed('');
      final secondField = addFieldNamed(' ');

      expect(viewModel.validateCustomFieldName(firstField), isNull);
      expect(viewModel.validateCustomFieldName(secondField), isNull);
    });
  });

  group('The form of an account', () {
    final fieldName = find.widgetWithText(TextFormField, 'Nom du champ');
    final fieldValue = find.widgetWithText(TextFormField, 'Valeur');

    late List<EntryDraft> submittedDrafts;

    /// Shows the form of a new account, tall enough to see it whole.
    Future<void> pumpForm(WidgetTester tester, {double width = 800}) async {
      tester.view.physicalSize = Size(width, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      submittedDrafts = [];
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: EntryForm(
                viewModel: viewModel,
                onSubmit: (draft) async => submittedDrafts.add(draft),
                isSubmitting: false,
              ),
            ),
          ),
        ),
      );
    }

    Future<void> addField(WidgetTester tester, String name) async {
      await tester.tap(find.text('Ajouter un champ'));
      await tester.pumpAndSettle();
      await tester.enterText(fieldName.last, name);
      await tester.enterText(fieldValue.last, 'value of $name');
      await tester.pumpAndSettle();
    }

    testWidgets('saves nothing until every custom field has its own name', (
      tester,
    ) async {
      await pumpForm(tester);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nom du compte'),
        'Banque',
      );

      /* The error shows as soon as the user leaves the name for the value */
      await addField(tester, 'Notes');
      expect(find.text(reservedNameError), findsOneWidget);

      await tester.tap(find.text('Ajouter le compte'));
      await tester.pumpAndSettle();
      expect(submittedDrafts, isEmpty);

      await tester.enterText(fieldName, 'Notes (agence)');
      await tester.tap(find.text('Ajouter le compte'));
      await tester.pumpAndSettle();
      expect(find.text(reservedNameError), findsNothing);
      expect(submittedDrafts.single.customFields, const [
        EntryField(
          name: 'Notes (agence)',
          value: 'value of Notes',
          isProtected: false,
        ),
      ]);
    });

    testWidgets('forgets the error of a custom field with the field', (
      tester,
    ) async {
      await pumpForm(tester);
      await addField(tester, 'URL');
      await addField(tester, 'PIN');
      expect(find.text(reservedNameError), findsOneWidget);

      await tester.tap(find.byTooltip('Retirer ce champ').first);
      await tester.pumpAndSettle();

      expect(find.text('PIN'), findsOneWidget);
      expect(find.text(reservedNameError), findsNothing);
    });

    testWidgets('fits a phone even with a long folder name', (tester) async {
      final longPath = 'Racine / ${'Banque et assurances ' * 5}';
      viewModel.dispose();
      viewModel = EntryFormViewModel(
        groupPaths: [GroupPath(group: rootPath.group, path: longPath)],
      );

      /* A list wider than the screen makes the test fail by itself */
      await pumpForm(tester, width: 360);

      expect(find.text(longPath), findsOneWidget);
    });
  });
}
