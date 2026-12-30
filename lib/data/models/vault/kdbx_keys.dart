import 'package:kdbx/kdbx.dart';
import 'package:subrosa_app/domain/models/vault/standard_field_names.dart';

/// Names of the standard fields of a KeePass account.
class KdbxKeys {
  KdbxKeys._();

  static const KdbxKey title = KdbxKey(StandardFieldNames.title);
  static const KdbxKey username = KdbxKey(StandardFieldNames.username);
  static const KdbxKey password = KdbxKey(StandardFieldNames.password);
  static const KdbxKey url = KdbxKey(StandardFieldNames.url);
  static const KdbxKey notes = KdbxKey(StandardFieldNames.notes);

  /// Every other field of an account is a custom field.
  static final List<KdbxKey> standardKeys = [
    title,
    username,
    password,
    url,
    notes,
  ];
}
