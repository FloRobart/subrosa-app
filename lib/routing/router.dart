import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:subrosa_app/config/app_mode.dart';
import 'package:subrosa_app/data/services/auth/auth_manager.dart';
import 'package:subrosa_app/data/services/vault/vault_session_manager.dart';
import 'package:subrosa_app/domain/models/vault/vault_session.dart';
import 'package:subrosa_app/routing/routes.dart';
import 'package:subrosa_app/routing/web_redirect.dart';
import 'package:subrosa_app/ui/account/widgets/account_screen.dart';
import 'package:subrosa_app/ui/auth/code_entry/widgets/code_entry_screen.dart';
import 'package:subrosa_app/ui/auth/login/widgets/login_screen.dart';
import 'package:subrosa_app/ui/autofill/widgets/autofill_selection_screen.dart';
import 'package:subrosa_app/ui/core/ui/widgets/splash_screen.dart';
import 'package:subrosa_app/ui/create_vault/widgets/create_vault_screen.dart';
import 'package:subrosa_app/ui/entries/widgets/entry_details_screen.dart';
import 'package:subrosa_app/ui/entries/widgets/entry_form_screen.dart';
import 'package:subrosa_app/ui/entries/widgets/entry_history_screen.dart';
import 'package:subrosa_app/ui/search/widgets/search_screen.dart';
import 'package:subrosa_app/ui/settings/widgets/advanced_settings_screen.dart';
import 'package:subrosa_app/ui/settings/widgets/settings_screen.dart';
import 'package:subrosa_app/ui/unlock/widgets/unlock_screen.dart';
import 'package:subrosa_app/ui/vault/widgets/vault_screen.dart';
import 'package:subrosa_app/ui/vaults/widgets/vaults_screen.dart';
import 'package:subrosa_app/ui/welcome/widgets/welcome_screen.dart';

/// Tells the router to evaluate its redirections again when the vault status changes,
/// and in the web version when the login changes too.
class _RouterRefreshNotifier extends ChangeNotifier {
  void refresh() => notifyListeners();
}

/// Provides the [GoRouter] of the application, with the redirections based on the
/// state of the vault: no file, locked or unlocked. The web version also depends on
/// the login: the account comes first there (see [redirectForWeb]).
final routerProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier();
  ref.listen(
    vaultSessionProvider.select((session) => session.status),
    (_, _) => refreshNotifier.refresh(),
  );
  ref.onDispose(refreshNotifier.dispose);
  final appMode = ref.read(appModeProvider);
  if (appMode == AppMode.web) {
    ref.listen(authNotifierProvider, (_, _) => refreshNotifier.refresh());
  }

  return GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: refreshNotifier,
    /* Debug builds only: a release would log every page visited in the console */
    debugLogDiagnostics: kDebugMode,
    onException: (context, state, router) {
      router.go(AppRoutes.home);
    },

    redirect: (context, state) {
      final status = ref.read(vaultSessionProvider).status;
      if (appMode == AppMode.web) {
        final authStatus = ref.read(authNotifierProvider);
        return redirectForWeb(authStatus, status, state.matchedLocation);
      }

      return redirectFor(status, appMode, state.matchedLocation);
    },

    routes: [
      GoRoute(path: AppRoutes.splash, builder: (_, _) => const SplashScreen()),
      GoRoute(path: AppRoutes.home, builder: (_, _) => const VaultScreen()),
      GoRoute(
        path: AppRoutes.welcome,
        builder: (_, _) => const WelcomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.createVault,
        builder: (_, _) => const CreateVaultScreen(),
      ),
      GoRoute(path: AppRoutes.unlock, builder: (_, _) => const UnlockScreen()),
      GoRoute(path: AppRoutes.vaults, builder: (_, _) => const VaultsScreen()),
      GoRoute(
        path: AppRoutes.group,
        builder: (_, state) =>
            VaultScreen(groupUuid: state.pathParameters['uuid']),
      ),
      GoRoute(path: AppRoutes.search, builder: (_, _) => const SearchScreen()),

      /* Declared before the details route, so that "new" is not read as an uuid */
      GoRoute(
        path: AppRoutes.newEntry,
        builder: (_, state) => EntryFormScreen(
          initialGroupUuid:
              state.uri.queryParameters[AppRoutes.groupQueryParameter],
        ),
      ),
      GoRoute(
        path: AppRoutes.entryDetails,
        builder: (_, state) =>
            EntryDetailsScreen(uuid: state.pathParameters['uuid']!),
      ),
      GoRoute(
        path: AppRoutes.editEntry,
        builder: (_, state) =>
            EntryFormScreen(entryUuid: state.pathParameters['uuid']),
      ),
      GoRoute(
        path: AppRoutes.entryHistory,
        builder: (_, state) =>
            EntryHistoryScreen(uuid: state.pathParameters['uuid']!),
      ),

      GoRoute(
        path: AppRoutes.settings,
        builder: (_, _) => const SettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.advancedSettings,
        builder: (_, _) => const AdvancedSettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.account,
        builder: (_, _) => const AccountScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (_, state) =>
            LoginScreen(enableSyncAfterLogin: AppRoutes.enablesSync(state.uri)),
      ),
      GoRoute(
        path: AppRoutes.codeEntry,
        builder: (_, state) => CodeEntryScreen(
          enableSyncAfterLogin: AppRoutes.enablesSync(state.uri),
        ),
      ),
      GoRoute(
        path: AppRoutes.autofill,
        builder: (_, _) => const AutofillSelectionScreen(),
      ),
    ],
  );
});

/// The login screens, reachable whatever the state of the vault.
const Set<String> _authenticationLocations = {
  AppRoutes.login,
  AppRoutes.codeEntry,
};

/// The screens allowed while no file is configured: the onboarding, and the account
/// screen so that a vault kept on the server can be downloaded on a new device.
const Set<String> _onboardingLocations = {
  AppRoutes.welcome,
  AppRoutes.createVault,
  AppRoutes.account,
};

/// The screens shown before the vault is open.
const Set<String> _entryLocations = {
  AppRoutes.splash,
  AppRoutes.welcome,
  AppRoutes.createVault,
  AppRoutes.unlock,
};

/// Where the user has to be sent, null when [location] is allowed. A locked vault
/// only shows the unlock screen: the account screen, which can delete the copy kept
/// on the server, waits for the master password like everything else.
@visibleForTesting
String? redirectFor(VaultStatus status, AppMode mode, String location) {
  if (_authenticationLocations.contains(location)) {
    return null;
  }

  switch (status) {
    case VaultStatus.loading:
      return location == AppRoutes.splash ? null : AppRoutes.splash;
    case VaultStatus.missing:
      return _onboardingLocations.contains(location) ? null : AppRoutes.welcome;
    case VaultStatus.locked:
      return location == AppRoutes.unlock ? null : AppRoutes.unlock;
    case VaultStatus.unlocked:
      return _redirectOnceUnlocked(mode, location);
  }
}

/// Once the vault is open, the entry screens lead to the first screen of the window.
/// The screens of the autofill only open in the autofill window: in the application,
/// they would answer a request that Android never made, which another application
/// could forge to receive an account.
String? _redirectOnceUnlocked(AppMode mode, String location) {
  final firstScreen = mode == AppMode.autofill
      ? AppRoutes.autofill
      : AppRoutes.home;
  if (_entryLocations.contains(location)) {
    return firstScreen;
  }

  if (mode != AppMode.autofill && _isAutofillLocation(location)) {
    return AppRoutes.home;
  }
  return null;
}

bool _isAutofillLocation(String location) {
  return location == AppRoutes.autofill ||
      location.startsWith('${AppRoutes.autofill}/');
}
