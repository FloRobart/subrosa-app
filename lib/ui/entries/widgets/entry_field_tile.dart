import 'package:flutter/material.dart';
import 'package:subrosa_app/domain/models/vault/entry_field.dart';
import 'package:subrosa_app/domain/models/vault/standard_field_names.dart';
import 'package:subrosa_app/ui/core/ui/widgets/copyable_field.dart';

/// Name of a field as the user knows it. An additional field keeps the name that the
/// user gave it.
String entryFieldLabel(String fieldName) {
  return switch (fieldName) {
    StandardFieldNames.title => 'Nom du compte',
    StandardFieldNames.username => 'Identifiant',
    StandardFieldNames.password => 'Mot de passe',
    StandardFieldNames.url => 'Site ou application',
    StandardFieldNames.notes => 'Notes',
    _ => fieldName,
  };
}

/// A field of an account with its label, its icon and a copy button.
class EntryFieldTile extends StatelessWidget {
  const EntryFieldTile({
    super.key,
    required this.field,
    this.maxLines,
    this.extraAction,
  });

  final EntryField field;

  /// See [CopyableField.maxLines].
  final int? maxLines;

  /// See [CopyableField.extraAction].
  final Widget? extraAction;

  IconData get _icon {
    return switch (field.name) {
      StandardFieldNames.title => Icons.title,
      StandardFieldNames.username => Icons.person_outline,
      StandardFieldNames.password => Icons.password_outlined,
      StandardFieldNames.url => Icons.link_outlined,
      StandardFieldNames.notes => Icons.notes_outlined,
      _ => Icons.label_outline,
    };
  }

  @override
  Widget build(BuildContext context) {
    return CopyableField(
      icon: _icon,
      label: entryFieldLabel(field.name),
      value: field.value,
      isSecret: field.isProtected,
      maxLines: maxLines,
      extraAction: extraAction,
    );
  }
}
