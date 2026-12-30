import 'package:freezed_annotation/freezed_annotation.dart';

part 'entry_field.freezed.dart';

/// A field of an account: an additional one, like the custom fields of KeePass, or a
/// standard one, under a name of `StandardFieldNames`.
@freezed
abstract class EntryField with _$EntryField {
  const factory EntryField({
    required String name,
    required String value,

    /// A protected field is hidden by default and encrypted in memory.
    required bool isProtected,
  }) = _EntryField;
}
