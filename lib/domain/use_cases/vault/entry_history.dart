import 'package:subrosa_app/domain/models/vault/entry_details.dart';
import 'package:subrosa_app/domain/models/vault/entry_version.dart';

/// The previous versions of an account, the most recent first.
///
/// [states] are the account after each of its changes, the oldest first: the last one is
/// the account as it is now.
///
/// KeePass also keeps a version when the account only moved to another folder, or when
/// another application changed something that SubRosa does not show. Such a version looks
/// like the previous one: both are shown as one, with the date of the first.
List<EntryVersion> previousVersionsOf(List<EntryDetails> states) {
  final versions = <EntryVersion>[];
  final maskedStates = _maskInEveryState(states);
  var lastState = maskedStates.first;

  for (final nextState in maskedStates.skip(1)) {
    final version = _compareWithNext(lastState, nextState);
    final looksLikeNext =
        version.replacedFields.isEmpty && version.addedFieldNames.isEmpty;
    if (looksLikeNext) {
      continue;
    }

    versions.add(version);
    lastState = nextState;
  }

  return versions.reversed.toList();
}

/// A field masked in one of the [states] becomes masked in all of them: its old values
/// are as secret as the one that the user chose to mask.
List<EntryDetails> _maskInEveryState(List<EntryDetails> states) {
  final maskedNames = {
    for (final state in states)
      for (final field in state.customFields)
        if (field.isProtected) field.name,
  };

  return [
    for (final state in states)
      state.copyWith(
        customFields: [
          for (final field in state.customFields)
            field.copyWith(isProtected: maskedNames.contains(field.name)),
        ],
      ),
  ];
}

/// An empty field counts as a missing one: the user sees nothing in it.
EntryVersion _compareWithNext(EntryDetails state, EntryDetails nextState) {
  final values = _valuesByFieldName(state);
  final nextValues = _valuesByFieldName(nextState);

  return EntryVersion(
    details: state,
    replacedAt: nextState.lastModified,
    replacedFields: [
      for (final field in state.fields)
        if (field.value.isNotEmpty && field.value != nextValues[field.name])
          field,
    ],
    addedFieldNames: [
      for (final name in nextValues.keys)
        if (!values.containsKey(name)) name,
    ],
  );
}

Map<String, String> _valuesByFieldName(EntryDetails state) {
  return {
    for (final field in state.fields)
      if (field.value.isNotEmpty) field.name: field.value,
  };
}
