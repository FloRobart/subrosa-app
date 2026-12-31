import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subrosa_app/ui/core/ui/widgets/app_dialogs.dart';

/// Some users do not tell the colors apart: an error or a deletion needs an icon.
void main() {
  /// Shows an empty screen and returns its context.
  Future<BuildContext> pumpScreen(WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: SizedBox.expand())),
    );

    return tester.element(find.byType(SizedBox).first);
  }

  testWidgets('An error message has an icon, an information has none', (
    tester,
  ) async {
    final context = await pumpScreen(tester);
    final errorIcon = find.byIcon(Icons.error_outline);

    showAppSnackBar(context, 'Mot de passe copié.');
    await tester.pumpAndSettle();
    expect(find.text('Mot de passe copié.'), findsOneWidget);
    expect(errorIcon, findsNothing);

    showAppSnackBar(context, 'Serveur injoignable.', isError: true);
    await tester.pumpAndSettle();
    expect(find.text('Serveur injoignable.'), findsOneWidget);
    expect(errorIcon, findsOneWidget);
  });

  testWidgets('Only the confirmation of a deletion has a warning icon', (
    tester,
  ) async {
    final context = await pumpScreen(tester);
    final warningIcon = find.byIcon(Icons.warning_amber_outlined);

    Future<void> askConfirmation({required bool isDestructive}) async {
      unawaited(
        showConfirmationDialog(
          context,
          title: 'Continuer ?',
          message: 'Message',
          confirmLabel: 'Confirmer',
          isDestructive: isDestructive,
        ),
      );
      await tester.pumpAndSettle();
    }

    await askConfirmation(isDestructive: true);
    expect(warningIcon, findsOneWidget);

    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    await askConfirmation(isDestructive: false);
    expect(find.text('Continuer ?'), findsOneWidget);
    expect(warningIcon, findsNothing);
  });
}
