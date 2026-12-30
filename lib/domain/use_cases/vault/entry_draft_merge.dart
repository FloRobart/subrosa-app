import 'package:kdbx/kdbx.dart' show mergeThreeWays;
import 'package:subrosa_app/domain/models/vault/entry_details.dart';
import 'package:subrosa_app/domain/models/vault/entry_draft.dart';
import 'package:subrosa_app/domain/models/vault/entry_field.dart';

/// Brings the edit form of an account up to date with the account.
extension EntryDraftMerge on EntryDraft {
  /// This draft, with the current value of everything the user did not touch.
  ///
  /// The form shows the account as it was when it opened, [initial]. A synchronisation
  /// may change the account while the user types: saving the whole form would put the
  /// old values back and remove the custom fields that arrived meanwhile. [current] is
  /// the account as it is now.
  EntryDraft mergedWith(EntryDetails current, {required EntryDetails initial}) {
    return EntryDraft(
      title: _valueToSave(title, initial.title, current.title),
      username: _valueToSave(username, initial.username, current.username),
      password: _valueToSave(password, initial.password, current.password),
      url: _valueToSave(url, initial.url, current.url),
      notes: _valueToSave(notes, initial.notes, current.notes),
      customFields: _customFieldsToSave(
        initial.customFields,
        current.customFields,
      ),
      groupUuid: _valueToSave(groupUuid, initial.groupUuid, current.groupUuid),
    );
  }

  static String _valueToSave(String typed, String initial, String current) {
    return typed == initial ? current : typed;
  }

  List<EntryField> _customFieldsToSave(
    List<EntryField> initial,
    List<EntryField> current,
  ) {
    final typedFields = _byName(customFields);
    final initialFields = _byName(initial);
    final currentFields = _byName(current);

    return [
      for (final name in {...typedFields.keys, ...currentFields.keys})
        ?mergeThreeWays(
          commonValues: [initialFields[name]],
          older: currentFields[name],
          recent: typedFields[name],
        ),
    ];
  }

  static Map<String, EntryField> _byName(List<EntryField> fields) {
    return {for (final field in fields) field.name: field};
  }
}
