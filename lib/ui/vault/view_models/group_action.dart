import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:subrosa_app/domain/models/vault/group_summary.dart';
import 'package:subrosa_app/domain/use_cases/vault/group_usecase.dart';
import 'package:subrosa_app/routing/routes.dart';
import 'package:subrosa_app/ui/core/ui/widgets/app_dialogs.dart';

/// Actions on a folder from the lists: open, create, rename, delete.
class GroupAction {
  GroupAction(this.ref, this.context);

  final WidgetRef ref;
  final BuildContext context;

  void open(GroupSummary group) {
    context.push(AppRoutes.groupPath(group.uuid));
  }

  Future<void> create(String? parentUuid) async {
    final name = await showTextInputDialog(
      context,
      title: 'Nouveau dossier',
      label: 'Nom du dossier',
      confirmLabel: 'Créer',
    );
    if (name == null) {
      return;
    }

    await _run(
      () => ref
          .read(groupUseCaseProvider)
          .createGroup(parentUuid: parentUuid, name: name),
      successMessage: 'Dossier créé.',
    );
  }

  Future<void> rename(GroupSummary group) async {
    final name = await showTextInputDialog(
      context,
      title: 'Renommer le dossier',
      label: 'Nom du dossier',
      initialValue: group.name,
      confirmLabel: 'Renommer',
    );
    if (name == null || name == group.name) {
      return;
    }

    await _run(
      () => ref.read(groupUseCaseProvider).renameGroup(group.uuid, name),
      successMessage: 'Dossier renommé.',
    );
  }

  Future<void> delete(GroupSummary group) async {
    final confirmed = await showConfirmationDialog(
      context,
      title: 'Supprimer le dossier',
      message: _deletionMessage(group),
      confirmLabel: 'Supprimer',
      isDestructive: true,
    );
    if (!confirmed) {
      return;
    }

    await _run(
      () => ref.read(groupUseCaseProvider).deleteGroup(group.uuid),
      successMessage: 'Dossier supprimé.',
    );
  }

  /// What the deletion does: a folder already in the recycle bin is deleted for good.
  String _deletionMessage(GroupSummary group) {
    if (group.isRecycleBin) {
      return 'La corbeille et tout son contenu seront supprimés définitivement.';
    }
    if (ref.read(groupUseCaseProvider).deletesForGood(group.uuid)) {
      return '« ${group.name} » et tout son contenu seront supprimés définitivement.';
    }

    return '« ${group.name} » et tout son contenu seront déplacés dans la corbeille.';
  }

  Future<void> _run(
    Future<void> Function() action, {
    required String successMessage,
  }) async {
    try {
      await action();
      if (context.mounted) {
        showAppSnackBar(context, successMessage);
      }
    } catch (error) {
      if (context.mounted) {
        showAppSnackBar(context, 'L\'opération a échoué.', isError: true);
      }
    }
  }
}
