import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subrosa_app/domain/models/vault/group_summary.dart';
import 'package:subrosa_app/ui/vault/widgets/breadcrumb_bar.dart';

void main() {
  const root = GroupSummary(
    uuid: 'root-uuid',
    name: 'Racine',
    entryCount: 0,
    groupCount: 1,
    isRecycleBin: false,
  );
  const bank = GroupSummary(
    uuid: 'bank-uuid',
    name: 'Banque',
    parentUuid: 'root-uuid',
    entryCount: 3,
    groupCount: 0,
    isRecycleBin: false,
  );
  final parentButton = find.widgetWithText(TextButton, 'Accueil');

  late List<GroupSummary> tappedGroups;

  /// Shows the path of the folder [bank].
  Future<void> pumpBreadcrumb(WidgetTester tester) async {
    tappedGroups = [];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BreadcrumbBar(
            breadcrumbs: const [root, bank],
            onGroupTap: tappedGroups.add,
          ),
        ),
      ),
    );
  }

  testWidgets('goes back to the parent that is tapped', (tester) async {
    await pumpBreadcrumb(tester);

    await tester.tap(parentButton);

    expect(tappedGroups, [root]);
  });

  testWidgets('shows the current folder as a text, not as a disabled button', (
    tester,
  ) async {
    await pumpBreadcrumb(tester);

    expect(find.text('Banque'), findsOneWidget);
    expect(find.widgetWithText(TextButton, 'Banque'), findsNothing);
  });

  testWidgets('has parents large enough for a finger', (tester) async {
    await pumpBreadcrumb(tester);

    final targetSize = tester.getSize(parentButton);

    expect(targetSize.shortestSide, greaterThanOrEqualTo(48));
  });
}
