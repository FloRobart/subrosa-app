import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:subrosa_app/domain/models/vault/entry_details.dart';
import 'package:subrosa_app/domain/models/vault/entry_field.dart';

part 'entry_version.freezed.dart';

/// A previous version of an account, from the history that KeePass keeps with it.
@freezed
abstract class EntryVersion with _$EntryVersion {
  const factory EntryVersion({
    /// The account as it was. Its modification date is the one of this version.
    required EntryDetails details,

    /// When the next version replaced this one.
    required DateTime replacedAt,

    /// The fields that the next version changed or removed, with their old value.
    required List<EntryField> replacedFields,

    /// The names of the fields that the next version added.
    required List<String> addedFieldNames,
  }) = _EntryVersion;
}
