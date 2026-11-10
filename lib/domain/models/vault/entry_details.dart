import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:subrosa_app/domain/models/vault/entry_field.dart';

part 'entry_details.freezed.dart';

/// Every value of an account, loaded only when the user opens it.
@freezed
abstract class EntryDetails with _$EntryDetails {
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
}
