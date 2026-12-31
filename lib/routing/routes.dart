/// Central definition of the routes of the application.
class AppRoutes {
  AppRoutes._();

  /* Startup */
  static const String splash = '/splash';
  static const String home = '/';

  /* Onboarding */
  static const String welcome = '/welcome';
  static const String createVault = '/create';
  static const String unlock = '/unlock';

  /// The vaults of the account, from which the web version opens one.
  static const String vaults = '/vaults';

  /* Vault */
  static const String group = '/groups/:uuid';
  static const String search = '/search';
  static const String newEntry = '/entries/new';
  static const String entryDetails = '/entries/:uuid';
  static const String editEntry = '/entries/:uuid/edit';
  static const String entryHistory = '/entries/:uuid/history';

  /* Settings */
  static const String settings = '/settings';
  static const String advancedSettings = '/settings/advanced';
  static const String account = '/settings/account';

  /* Auth */
  static const String login = '/login';
  static const String codeEntry = '/code_entry';

  /* Autofill */
  static const String autofill = '/autofill';
  static const String autofillSave = '/autofill/save';

  /* Query parameters */
  static const String groupQueryParameter = 'group';

  /// Set on the login screens opened from the proposal of the synchronisation: the
  /// login turns the synchronisation on and goes back to the vault.
  static const String enableSyncQueryParameter = 'enable_sync';

  /// The login screen, which turns the synchronisation on once done when [enableSync].
  static String loginPath({bool enableSync = false}) {
    return _withEnableSync(login, enableSync: enableSync);
  }

  /// The code entry screen, which turns the synchronisation on when [enableSync].
  static String codeEntryPath({bool enableSync = false}) {
    return _withEnableSync(codeEntry, enableSync: enableSync);
  }

  /// True when a login screen was opened from the proposal of the synchronisation.
  static bool enablesSync(Uri uri) {
    return uri.queryParameters[enableSyncQueryParameter] == 'true';
  }

  static String _withEnableSync(String path, {required bool enableSync}) {
    if (!enableSync) {
      return path;
    }

    return '$path?$enableSyncQueryParameter=true';
  }

  static String groupPath(String uuid) => '/groups/${_encodeUuid(uuid)}';

  static String entryDetailsPath(String uuid) =>
      '/entries/${_encodeUuid(uuid)}';

  static String editEntryPath(String uuid) =>
      '/entries/${_encodeUuid(uuid)}/edit';

  static String entryHistoryPath(String uuid) =>
      '/entries/${_encodeUuid(uuid)}/history';

  static String newEntryPath({String? groupUuid}) {
    if (groupUuid == null) {
      return newEntry;
    }

    /* Built with Uri, which encodes the value: a raw "+" of the base64 uuid would be
       read back as a space, and the account would be created in the root folder */
    return Uri(
      path: newEntry,
      queryParameters: {groupQueryParameter: groupUuid},
    ).toString();
  }

  /// Encodes a KeePass uuid for a path. The uuids are written in base64, whose "/"
  /// would cut the path in two: no route would match it, and the router would send
  /// the user back to the home screen. go_router decodes the path parameters, so the
  /// screens receive the uuid unchanged.
  static String _encodeUuid(String uuid) => Uri.encodeComponent(uuid);
}
