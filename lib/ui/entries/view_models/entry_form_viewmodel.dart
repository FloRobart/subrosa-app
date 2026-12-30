import 'package:flutter/material.dart';
import 'package:subrosa_app/domain/models/vault/entry_details.dart';
import 'package:subrosa_app/domain/models/vault/entry_draft.dart';
import 'package:subrosa_app/domain/models/vault/entry_field.dart';
import 'package:subrosa_app/domain/use_cases/vault/entry_usecase.dart';
import 'package:subrosa_app/domain/use_cases/vault/group_usecase.dart';

/// A custom field being edited.
class CustomFieldEditor {
  CustomFieldEditor({
    String name = '',
    String value = '',
    this.isProtected = false,
  }) : nameController = TextEditingController(text: name),
       valueController = TextEditingController(text: value);

  final TextEditingController nameController;
  final TextEditingController valueController;
  bool isProtected;

  /// The name as it is saved, without the spaces typed around it.
  String get name => nameController.text.trim();

  void dispose() {
    nameController.dispose();
    valueController.dispose();
  }
}

/// ViewModel of the account form, for a creation (no initial account) or an edition.
class EntryFormViewModel extends ChangeNotifier {
  EntryFormViewModel({
    required this.groupPaths,
    this.initialEntry,
    String? initialGroupUuid,
  }) {
    titleController = TextEditingController(text: initialEntry?.title ?? '');
    usernameController = TextEditingController(
      text: initialEntry?.username ?? '',
    );
    passwordController = TextEditingController(
      text: initialEntry?.password ?? '',
    );
    urlController = TextEditingController(text: initialEntry?.url ?? '');
    notesController = TextEditingController(text: initialEntry?.notes ?? '');
    customFields = [
      for (final field in initialEntry?.customFields ?? const <EntryField>[])
        CustomFieldEditor(
          name: field.name,
          value: field.value,
          isProtected: field.isProtected,
        ),
    ];
    selectedGroupUuid = _resolveGroup(
      initialEntry?.groupUuid ?? initialGroupUuid,
    );
    passwordController.addListener(notifyListeners);
  }

  final List<GroupPath> groupPaths;
  final EntryDetails? initialEntry;

  late final TextEditingController titleController;
  late final TextEditingController usernameController;
  late final TextEditingController passwordController;
  late final TextEditingController urlController;
  late final TextEditingController notesController;
  late final List<CustomFieldEditor> customFields;
  late String selectedGroupUuid;

  bool get isEditing => initialEntry != null;

  /// The wanted folder when it exists, the root folder otherwise.
  String _resolveGroup(String? wantedUuid) {
    for (final path in groupPaths) {
      if (path.group.uuid == wantedUuid) {
        return wantedUuid!;
      }
    }

    return groupPaths.first.group.uuid;
  }

  void selectGroup(String uuid) {
    selectedGroupUuid = uuid;
    notifyListeners();
  }

  void setPassword(String password) {
    passwordController.text = password;
  }

  void addCustomField() {
    customFields.add(CustomFieldEditor());
    notifyListeners();
  }

  void removeCustomField(CustomFieldEditor field) {
    customFields.remove(field);
    field.dispose();
    notifyListeners();
  }

  void toggleCustomFieldProtection(CustomFieldEditor field) {
    field.isProtected = !field.isProtected;
    notifyListeners();
  }

  /// Error shown under the name of a custom field, null when the name can be saved.
  ///
  /// An account holds one value per name: a name used twice would silently lose one of
  /// the two values. Names that only differ by their case are different names.
  String? validateCustomFieldName(CustomFieldEditor field) {
    if (field.name.isEmpty) {
      return null;
    }

    if (EntryUseCase.isStandardFieldName(field.name)) {
      return 'Nom réservé par KeePass, choisissez-en un autre';
    }

    final isUsedByAnotherField = customFields.any(
      (other) => other != field && other.name == field.name,
    );
    if (isUsedByAnotherField) {
      return 'Un autre champ porte déjà ce nom';
    }

    return null;
  }

  /// Builds the values to save. Custom fields without a name are ignored.
  EntryDraft buildDraft() {
    return EntryDraft(
      title: titleController.text,
      username: usernameController.text,
      password: passwordController.text,
      url: urlController.text,
      notes: notesController.text,
      customFields: [
        for (final field in customFields)
          if (field.name.isNotEmpty)
            EntryField(
              name: field.name,
              value: field.valueController.text,
              isProtected: field.isProtected,
            ),
      ],
      groupUuid: selectedGroupUuid,
    );
  }

  @override
  void dispose() {
    passwordController.removeListener(notifyListeners);
    titleController.dispose();
    usernameController.dispose();
    passwordController.dispose();
    urlController.dispose();
    notesController.dispose();
    for (final field in customFields) {
      field.dispose();
    }
    super.dispose();
  }
}
