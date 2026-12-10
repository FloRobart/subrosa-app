import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:subrosa_app/data/services/security/clipboard_service.dart';
import 'package:subrosa_app/domain/models/vault/entry_summary.dart';
import 'package:subrosa_app/domain/use_cases/vault/entry_usecase.dart';
import 'package:subrosa_app/routing/routes.dart';
import 'package:subrosa_app/ui/core/ui/widgets/app_dialogs.dart';

/// Actions on an account from the lists: open, copy the password, delete.
class EntryAction {
  EntryAction(this.ref, this.context);

  final WidgetRef ref;
  final BuildContext context;

  void showDetails(EntrySummary entry) {
    context.push(AppRoutes.entryDetailsPath(entry.uuid));
  }

  /// Copies the password without opening the account.
  Future<void> copyPassword(EntrySummary entry) async {
    final details = ref.read(entryUseCaseProvider).getEntryDetails(entry.uuid);
    if (details == null || details.password.isEmpty) {
      showAppSnackBar(context, 'Ce compte n\'a pas de mot de passe.');
      return;
    }

    await ref.read(clipboardServiceProvider).copySecret(details.password);
    if (context.mounted) {
      showAppSnackBar(context, 'Mot de passe copié.');
    }
  }

  Future<void> copyUsername(EntrySummary entry) async {
    if (entry.username.isEmpty) {
      showAppSnackBar(context, 'Ce compte n\'a pas d\'identifiant.');
      return;
    }

    await ref.read(clipboardServiceProvider).copyText(entry.username);
    if (context.mounted) {
      showAppSnackBar(context, 'Identifiant copié.');
    }
  }

  /// Asks a confirmation, then moves the account to the recycle bin (or deletes it).
  /// Returns true when the account was deleted.
  Future<bool> delete(
    EntrySummary entry, {
    required bool isInRecycleBin,
  }) async {
    final confirmed = await showConfirmationDialog(
      context,
      title: 'Supprimer ce compte',
      message: isInRecycleBin
          ? '« ${entry.title} » sera supprimé définitivement.'
          : '« ${entry.title} » sera déplacé dans la corbeille.',
      confirmLabel: 'Supprimer',
      isDestructive: true,
    );
    if (!confirmed) {
      return false;
    }

    try {
      await ref.read(entryUseCaseProvider).deleteEntry(entry.uuid);
      if (context.mounted) {
        showAppSnackBar(context, 'Compte supprimé.');
      }
      return true;
    } catch (error) {
      if (context.mounted) {
        showAppSnackBar(context, 'La suppression a échoué.', isError: true);
      }
      return false;
    }
  }
}
