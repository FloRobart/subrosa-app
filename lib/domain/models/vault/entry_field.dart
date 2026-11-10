import 'package:freezed_annotation/freezed_annotation.dart';

part 'entry_field.freezed.dart';

/// An additional field of an account, like the custom fields of KeePass.
@freezed
abstract class EntryField with _$EntryField {
  const factory EntryField({
    required String name,
    required String value,

    /// A protected field is hidden by default and encrypted in memory.
    required bool isProtected,
  }) = _EntryField;
}
