import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:subrosa_app/routing/routes.dart';

/// A KeePass uuid is written in base64: about a quarter of the uuids hold a "/", and
/// about as many hold a "+".
const String _uuidWithSlashAndPlus = 'GZgm+OF/RKOFNKIF4mS4Pw==';

/// A route whose screen only shows the text built from what it received.
GoRoute _describingRoute(
  String path,
  String Function(GoRouterState state) describe,
) {
  return GoRoute(
    path: path,
    builder: (_, state) => Scaffold(body: Text(describe(state))),
  );
}

/// Opens [location] in a router whose routes of the vault are declared like in the
/// application. Like the application, a location that matches no route goes back to
/// the home screen.
Future<void> _goTo(WidgetTester tester, String location) async {
  final vaultRouter = GoRouter(
    onException: (_, _, router) => router.go(AppRoutes.home),
    routes: [
      _describingRoute(AppRoutes.home, (_) => 'Accueil'),
      _describingRoute(
        AppRoutes.group,
        (state) => 'Dossier ${state.pathParameters['uuid']}',
      ),
      _describingRoute(AppRoutes.newEntry, (state) {
        final groupUuid =
            state.uri.queryParameters[AppRoutes.groupQueryParameter];

        return 'Nouveau compte dans $groupUuid';
      }),
      _describingRoute(
        AppRoutes.entryDetails,
        (state) => 'Compte ${state.pathParameters['uuid']}',
      ),
      _describingRoute(
        AppRoutes.editEntry,
        (state) => 'Modification ${state.pathParameters['uuid']}',
      ),
      _describingRoute(
        AppRoutes.entryHistory,
        (state) => 'Historique ${state.pathParameters['uuid']}',
      ),
    ],
  );
  addTearDown(vaultRouter.dispose);

  await tester.pumpWidget(MaterialApp.router(routerConfig: vaultRouter));
  vaultRouter.go(location);
  await tester.pumpAndSettle();
}

void main() {
  group('A folder or an account whose uuid holds a "/" and a "+"', () {
    testWidgets('opens the folder', (tester) async {
      await _goTo(tester, AppRoutes.groupPath(_uuidWithSlashAndPlus));

      expect(find.text('Dossier $_uuidWithSlashAndPlus'), findsOneWidget);
    });

    testWidgets('opens the account', (tester) async {
      await _goTo(tester, AppRoutes.entryDetailsPath(_uuidWithSlashAndPlus));

      expect(find.text('Compte $_uuidWithSlashAndPlus'), findsOneWidget);
    });

    testWidgets('opens the edition of the account', (tester) async {
      await _goTo(tester, AppRoutes.editEntryPath(_uuidWithSlashAndPlus));

      expect(find.text('Modification $_uuidWithSlashAndPlus'), findsOneWidget);
    });

    testWidgets('opens the history of the account', (tester) async {
      await _goTo(tester, AppRoutes.entryHistoryPath(_uuidWithSlashAndPlus));

      expect(find.text('Historique $_uuidWithSlashAndPlus'), findsOneWidget);
    });

    testWidgets('creates the new account in that folder', (tester) async {
      await _goTo(
        tester,
        AppRoutes.newEntryPath(groupUuid: _uuidWithSlashAndPlus),
      );

      expect(
        find.text('Nouveau compte dans $_uuidWithSlashAndPlus'),
        findsOneWidget,
      );
    });
  });
}
