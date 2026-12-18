import 'package:subrosa_app/data/services/auth/auth_manager.dart';
import 'package:subrosa_app/domain/models/vault/vault_session.dart';
import 'package:subrosa_app/routing/routes.dart';

/// The login screens.
const Set<String> _authenticationLocations = {
  AppRoutes.login,
  AppRoutes.codeEntry,
};

/// The screens allowed while no vault is open in the page: the vaults of the account,
/// and the creation of a new one.
const Set<String> _vaultChoiceLocations = {
  AppRoutes.vaults,
  AppRoutes.createVault,
};

/// The screens shown before a vault is open, which lead to it once it is.
const Set<String> _entryLocations = {
  AppRoutes.splash,
  AppRoutes.welcome,
  AppRoutes.vaults,
  AppRoutes.createVault,
  AppRoutes.unlock,
  AppRoutes.login,
  AppRoutes.codeEntry,
};

/// Where the web version sends the user, null when [location] is allowed.
///
/// The account comes first: the vault lives on the server. Once logged in, the user
/// chooses a vault of the account, which is downloaded and unlocked in the page. The
/// welcome screen and the files of the device belong to the applications, and the
/// autofill to Android: the web version never shows them.
String? redirectForWeb(
  AuthStatus authStatus,
  VaultStatus vaultStatus,
  String location,
) {
  if (authStatus == AuthStatus.unknown) {
    return _waitOnSplash(location);
  }

  if (authStatus == AuthStatus.unauthenticated) {
    return _authenticationLocations.contains(location) ? null : AppRoutes.login;
  }

  switch (vaultStatus) {
    case VaultStatus.loading:
      return _waitOnSplash(location);
    case VaultStatus.missing:
      return _vaultChoiceLocations.contains(location) ? null : AppRoutes.vaults;
    case VaultStatus.locked:
      return location == AppRoutes.unlock ? null : AppRoutes.unlock;
    case VaultStatus.unlocked:
      return _redirectOnceUnlocked(location);
  }
}

String? _waitOnSplash(String location) {
  return location == AppRoutes.splash ? null : AppRoutes.splash;
}

/// Once the vault is open, the screens that lead to it lead to the vault itself, and
/// the screens of the autofill do not exist.
String? _redirectOnceUnlocked(String location) {
  if (_entryLocations.contains(location) || _isAutofillLocation(location)) {
    return AppRoutes.home;
  }

  return null;
}

bool _isAutofillLocation(String location) {
  return location == AppRoutes.autofill ||
      location.startsWith('${AppRoutes.autofill}/');
}
