import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:subrosa_app/domain/models/vault/entry_draft.dart';
import 'package:subrosa_app/domain/models/vault/entry_field.dart';
import 'package:subrosa_app/domain/models/vault/standard_field_names.dart';

part 'entry_details.freezed.dart';

/// Every value of an account, loaded only when the user opens it.
@freezed
abstract class EntryDetails with _$EntryDetails {
  const EntryDetails._();

  const factory EntryDetails({
    required String uuid,
    required String title,
    required String username,
    required String password,
    required String url,
    required String notes,
    required List<EntryField> customFields,
    required String groupUuid,
    required String groupName,
    required DateTime createdAt,
    required DateTime lastModified,
    required int iconIndex,

    /// When the account stops being valid (KeePass "Expires"), null when it never expires.
    DateTime? expiresAt,
  }) = _EntryDetails;

  /// Every field of the account, standard or additional, in the order of the screens.
  /// Two fields never have the same name.
  List<EntryField> get fields => [
    EntryField(
      name: StandardFieldNames.title,
      value: title,
      isProtected: false,
    ),
    EntryField(
      name: StandardFieldNames.username,
      value: username,
      isProtected: false,
    ),
    EntryField(
      name: StandardFieldNames.password,
      value: password,
      isProtected: true,
    ),
    EntryField(name: StandardFieldNames.url, value: url, isProtected: false),
    ...customFields,
    EntryField(
      name: StandardFieldNames.notes,
      value: notes,
      isProtected: false,
    ),
  ];

  /// The values of the account, ready to be saved again.
  EntryDraft toDraft() {
    return EntryDraft(
      title: title,
      username: username,
      password: password,
      url: url,
      notes: notes,
      customFields: customFields,
      groupUuid: groupUuid,
    );
  }
}
