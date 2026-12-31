import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/domain/models/vault/entry_draft.dart';
import 'package:subrosa_app/ui/core/activity/user_activity_notifier.dart';
import 'package:subrosa_app/ui/core/ui/forms/label_field.dart';
import 'package:subrosa_app/ui/core/ui/forms/password_field.dart';
import 'package:subrosa_app/ui/core/ui/forms/submit_button.dart';
import 'package:subrosa_app/ui/core/ui/utils/readable_padding.dart';
import 'package:subrosa_app/ui/core/ui/widgets/password_strength_bar.dart';
import 'package:subrosa_app/ui/core/ui/widgets/section_title.dart';
import 'package:subrosa_app/ui/entries/view_models/entry_form_viewmodel.dart';
import 'package:subrosa_app/ui/entries/widgets/custom_fields_editor.dart';
import 'package:subrosa_app/ui/entries/widgets/password_generator_sheet.dart';

/// Form of an account. [onSubmit] receives the values to save.
class EntryForm extends ConsumerStatefulWidget {
  const EntryForm({
    super.key,
    required this.viewModel,
    required this.onSubmit,
    required this.isSubmitting,
  });

  final EntryFormViewModel viewModel;
  final Future<void> Function(EntryDraft draft) onSubmit;
  final bool isSubmitting;

  @override
  ConsumerState<EntryForm> createState() => _EntryFormState();
}

class _EntryFormState extends ConsumerState<EntryForm> {
  final _formKey = GlobalKey<FormState>();

  Future<void> _submit() async {
    final formState = _formKey.currentState;
    if (formState == null || !formState.validate()) {
      return;
    }

    await widget.onSubmit(widget.viewModel.buildDraft());
  }

  Future<void> _generatePassword() async {
    final password = await showPasswordGeneratorSheet(context);
    if (password != null) {
      widget.viewModel.setPassword(password);
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = widget.viewModel;

    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        return Form(
          key: _formKey,
          /* Typing a long note is an activity, even without touching the screen */
          onChanged: () => ref.read(userActivityProvider.notifier).report(),
          child: ListView(
            padding: readablePadding(context, const EdgeInsets.all(16)),
            children: [
              LabelField(
                controller: viewModel.titleController,
                label: 'Nom du compte',
                hintText: 'Ex : Gmail, Banque, Netflix',
                icon: Icons.title,
                isRequired: true,
                autofocus: !viewModel.isEditing,
              ),

              const SizedBox(height: 16),

              LabelField(
                controller: viewModel.usernameController,
                label: 'Identifiant ou email',
                icon: Icons.person_outline,
                keyboardType: TextInputType.emailAddress,
              ),

              const SizedBox(height: 16),

              PasswordField(
                controller: viewModel.passwordController,
                label: 'Mot de passe',
                textInputAction: TextInputAction.next,
                suffix: IconButton(
                  tooltip: 'Générer un mot de passe',
                  onPressed: _generatePassword,
                  icon: const Icon(Icons.casino_outlined),
                ),
              ),

              const SizedBox(height: 8),

              PasswordStrengthBar(password: viewModel.passwordController.text),

              const SizedBox(height: 16),

              LabelField(
                controller: viewModel.urlController,
                label: 'Site web',
                hintText: 'Ex : www.exemple.fr',
                icon: Icons.link_outlined,
                keyboardType: TextInputType.url,
              ),

              const SizedBox(height: 16),

              DropdownButtonFormField<String>(
                initialValue: viewModel.selectedGroupUuid,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Dossier',
                  prefixIcon: Icon(Icons.folder_outlined),
                ),
                items: [
                  for (final path in viewModel.groupPaths)
                    DropdownMenuItem(
                      value: path.group.uuid,
                      child: Text(path.path, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) {
                    viewModel.selectGroup(value);
                  }
                },
              ),

              const SizedBox(height: 16),

              LabelField(
                controller: viewModel.notesController,
                label: 'Notes',
                icon: Icons.notes_outlined,
                maxLines: 4,
                keyboardType: TextInputType.multiline,
              ),

              const SizedBox(height: 24),

              const SectionTitle(
                icon: Icons.label_outline,
                title: 'Champs supplémentaires',
              ),
              CustomFieldsEditor(viewModel: viewModel),

              const SizedBox(height: 24),

              SubmitButton(
                onPressed: _submit,
                isLoading: widget.isSubmitting,
                label: viewModel.isEditing
                    ? 'Enregistrer'
                    : 'Ajouter le compte',
                icon: Icons.check,
              ),

              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }
}
