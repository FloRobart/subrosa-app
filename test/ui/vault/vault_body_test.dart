import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subrosa_app/domain/models/vault/entry_summary.dart';
import 'package:subrosa_app/domain/models/vault/group_content.dart';
import 'package:subrosa_app/domain/models/vault/group_summary.dart';
import 'package:subrosa_app/ui/vault/widgets/entry_card.dart';
import 'package:subrosa_app/ui/vault/widgets/vault_body.dart';

import '../../helpers/test_container.dart';

void main() {
  const root = GroupSummary(
    uuid: 'root-uuid',
    name: 'Racine',
    entryCount: 0,
    groupCount: 0,
    isRecycleBin: false,
  );
  final notice = find.text('Notice').hitTestable();

  EntrySummary accountNamed(String title) {
    return EntrySummary(
      uuid: title,
      title: title,
      username: '',
      url: '',
      groupUuid: root.uuid,
      lastModified: DateTime.utc(2026),
      iconIndex: 0,
    );
  }

  /// Shows the root folder with [accountCount] accounts, below a notice.
  Future<void> pumpVault(
    WidgetTester tester, {
    required int accountCount,
  }) async {
    final content = GroupContent(
      group: root,
      breadcrumbs: const [root],
      groups: const [],
      entries: [
        for (var number = 1; number <= accountCount; number++)
          accountNamed('Compte $number'),
      ],
    );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: createTestContainer(),
        child: MaterialApp(
          home: Scaffold(
            body: VaultBody(content: content, notices: const Text('Notice')),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('scrolls the notices with the accounts, to make room for them', (
    tester,
  ) async {
    await pumpVault(tester, accountCount: 30);
    expect(notice, findsOneWidget);

    await tester.drag(find.text('Compte 1'), const Offset(0, -300));
    await tester.pumpAndSettle();

    expect(notice, findsNothing);
  });

  testWidgets('centers the accounts of a wide window, which scrolls anywhere', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1600, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpVault(tester, accountCount: 30);
    expect(tester.getRect(find.byType(EntryCard).first).center.dx, 800);

    await tester.dragFrom(const Offset(60, 300), const Offset(0, -300));
    await tester.pumpAndSettle();

    expect(notice, findsNothing);
  });

  testWidgets('shows the notices above an empty vault too', (tester) async {
    await pumpVault(tester, accountCount: 0);

    expect(notice, findsOneWidget);
    expect(find.text('Aucun compte pour le moment'), findsOneWidget);
  });
}
