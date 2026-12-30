/// Names of the standard fields of an account. They are the ones of KeePass, which
/// reserves them: an additional field never has one of these names.
class StandardFieldNames {
  StandardFieldNames._();

  static const String title = 'Title';
  static const String username = 'UserName';
  static const String password = 'Password';
  static const String url = 'URL';
  static const String notes = 'Notes';
}
