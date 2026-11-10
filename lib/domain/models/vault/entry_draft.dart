import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:subrosa_app/domain/models/vault/entry_field.dart';

part 'entry_draft.freezed.dart';

/// The values typed by the user to create or update an account.
@freezed
abstract class EntryDraft with _$EntryDraft {
  const factory EntryDraft({
    required String title,
    required String username,
    required String password,
    required String url,
    required String notes,
    @Default([]) List<EntryField> customFields,
    required String groupUuid,
  }) = _EntryDraft;
}
