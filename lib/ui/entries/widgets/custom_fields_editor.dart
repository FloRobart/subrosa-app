import 'package:flutter/material.dart';
import 'package:subrosa_app/ui/entries/view_models/entry_form_viewmodel.dart';

/// Editor of the additional fields of an account.
class CustomFieldsEditor extends StatelessWidget {
  const CustomFieldsEditor({super.key, required this.viewModel});

  final EntryFormViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final field in viewModel.customFields)
          Padding(
            /* The error of a removed field must not move to the field that follows it */
            key: ObjectKey(field),
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: field.nameController,
                        textInputAction: TextInputAction.next,
                        autovalidateMode: AutovalidateMode.onUnfocus,
                        validator: (_) =>
                            viewModel.validateCustomFieldName(field),
                        decoration: const InputDecoration(
                          labelText: 'Nom du champ',
                          errorMaxLines: 2,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: field.isProtected
                          ? 'Champ masqué'
                          : 'Champ visible',
                      onPressed: () =>
                          viewModel.toggleCustomFieldProtection(field),
                      icon: Icon(
                        field.isProtected
                            ? Icons.lock_outline
                            : Icons.lock_open_outlined,
                        color: field.isProtected
                            ? theme.colorScheme.secondary
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Retirer ce champ',
                      onPressed: () => viewModel.removeCustomField(field),
                      icon: Icon(
                        Icons.remove_circle_outline,
                        color: theme.colorScheme.error,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: field.valueController,
                  obscureText: field.isProtected,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(labelText: 'Valeur'),
                ),
              ],
            ),
          ),
        OutlinedButton.icon(
          onPressed: viewModel.addCustomField,
          icon: const Icon(Icons.add),
          label: const Text('Ajouter un champ'),
        ),
      ],
    );
  }
}
