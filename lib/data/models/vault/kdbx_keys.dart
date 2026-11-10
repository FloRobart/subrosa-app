import 'package:kdbx/kdbx.dart';

/// Names of the standard fields of a KeePass account.
class KdbxKeys {
  KdbxKeys._();

  static const KdbxKey title = KdbxKeyCommon.TITLE;
  static const KdbxKey username = KdbxKeyCommon.USER_NAME;
  static const KdbxKey password = KdbxKeyCommon.PASSWORD;
  static const KdbxKey url = KdbxKeyCommon.URL;
  static final KdbxKey notes = KdbxKey('Notes');

  /// Every other field of an account is a custom field.
  static final List<KdbxKey> standardKeys = [
    title,
    username,
    password,
    url,
    notes,
  ];
}
