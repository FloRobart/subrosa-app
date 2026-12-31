import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subrosa_app/ui/core/ui/widgets/empty_state.dart';

void main() {
  /// Shows the message of an empty list, in the [height] that the screen leaves to it.
  Future<void> pumpEmptyState(
    WidgetTester tester, {
    required double height,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            height: height,
            child: const EmptyState(
              icon: Icons.search_off,
              title: 'Aucun compte trouvé',
              message: 'Vérifiez le nom',
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('is centered when it has room', (tester) async {
    await pumpEmptyState(tester, height: 600);

    final top = tester.getRect(find.byType(Icon)).top;
    final bottom = tester.getRect(find.text('Vérifiez le nom')).bottom;

    expect((top + bottom) / 2, moreOrLessEquals(300, epsilon: 1));
  });

  testWidgets('scrolls when the keyboard leaves too little room', (
    tester,
  ) async {
    final message = find.text('Vérifiez le nom').hitTestable();
    await pumpEmptyState(tester, height: 120);
    expect(message, findsNothing);

    await tester.drag(find.byType(EmptyState), const Offset(0, -200));
    await tester.pumpAndSettle();

    expect(message, findsOneWidget);
  });
}
