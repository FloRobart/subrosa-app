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

  /* Vault */
  static const String group = '/groups/:uuid';
  static const String search = '/search';
  static const String newEntry = '/entries/new';
  static const String entryDetails = '/entries/:uuid';
  static const String editEntry = '/entries/:uuid/edit';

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

  static String groupPath(String uuid) => '/groups/$uuid';

  static String entryDetailsPath(String uuid) => '/entries/$uuid';

  static String editEntryPath(String uuid) => '/entries/$uuid/edit';

  static String newEntryPath({String? groupUuid}) {
    if (groupUuid == null) {
      return newEntry;
    }

    return '$newEntry?$groupQueryParameter=$groupUuid';
  }
}
