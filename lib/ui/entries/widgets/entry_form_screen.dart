import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:subrosa_app/domain/models/vault/entry_draft.dart';
import 'package:subrosa_app/domain/use_cases/vault/entry_usecase.dart';
import 'package:subrosa_app/domain/use_cases/vault/group_usecase.dart';
import 'package:subrosa_app/ui/core/ui/widgets/app_dialogs.dart';
import 'package:subrosa_app/ui/core/ui/widgets/base_app.dart';
import 'package:subrosa_app/ui/entries/view_models/entry_form_viewmodel.dart';
import 'package:subrosa_app/ui/entries/widgets/entry_form.dart';

/// Screen creating an account (no [entryUuid]) or editing one.
class EntryFormScreen extends ConsumerStatefulWidget {
  const EntryFormScreen({super.key, this.entryUuid, this.initialGroupUuid});

  final String? entryUuid;
  final String? initialGroupUuid;

  @override
  ConsumerState<EntryFormScreen> createState() => _EntryFormScreenState();
}

class _EntryFormScreenState extends ConsumerState<EntryFormScreen> {
  late final EntryFormViewModel _viewModel;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final entryUuid = widget.entryUuid;
    _viewModel = EntryFormViewModel(
      groupPaths: ref.read(groupUseCaseProvider).getGroupPaths(),
      initialEntry: entryUuid == null
          ? null
          : ref.read(entryUseCaseProvider).getEntryDetails(entryUuid),
      initialGroupUuid: widget.initialGroupUuid,
    );
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  Future<void> _submit(EntryDraft draft) async {
    setState(() => _isSubmitting = true);
    try {
      final entryUuid = widget.entryUuid;
      if (entryUuid == null) {
        await ref.read(entryUseCaseProvider).createEntry(draft);
      } else {
        await ref
            .read(entryUseCaseProvider)
            .updateEntry(
              entryUuid,
              draft,
              initialEntry: _viewModel.initialEntry,
            );
      }

      if (mounted) {
        showAppSnackBar(
          context,
          entryUuid == null ? 'Compte ajouté.' : 'Compte modifié.',
        );
        context.pop();
      }
    } catch (error) {
      if (mounted) {
        showAppSnackBar(
          context,
          'L\'enregistrement a échoué : $error',
          isError: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return BaseApp(
      title: _viewModel.isEditing ? 'Modifier le compte' : 'Nouveau compte',
      body: EntryForm(
        viewModel: _viewModel,
        onSubmit: _submit,
        isSubmitting: _isSubmitting,
      ),
    );
  }
}
