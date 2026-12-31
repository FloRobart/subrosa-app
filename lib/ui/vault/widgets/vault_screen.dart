import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:subrosa_app/config/app_config.dart';
import 'package:subrosa_app/data/services/vault/vault_session_manager.dart';
import 'package:subrosa_app/domain/models/vault/group_content.dart';
import 'package:subrosa_app/domain/use_cases/vault/vault_usecase.dart';
import 'package:subrosa_app/routing/routes.dart';
import 'package:subrosa_app/ui/core/ui/widgets/base_app.dart';
import 'package:subrosa_app/ui/core/ui/widgets/loading_widget.dart';
import 'package:subrosa_app/ui/vault/view_models/group_action.dart';
import 'package:subrosa_app/ui/vault/view_models/vault_viewmodel.dart';
import 'package:subrosa_app/ui/vault/widgets/sync_failure_banner.dart';
import 'package:subrosa_app/ui/vault/widgets/sync_proposal_card.dart';
import 'package:subrosa_app/ui/vault/widgets/vault_body.dart';
import 'package:subrosa_app/ui/vault/widgets/website_icons_proposal_card.dart';

/// Main screen: the accounts and folders of the vault.
class VaultScreen extends ConsumerWidget {
  const VaultScreen({super.key, this.groupUuid});

  /// Folder shown, the root folder when null.
  final String? groupUuid;

  /// Lets the user choose what to add.
  Future<void> _showAddMenu(BuildContext context, WidgetRef ref) async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.vpn_key_outlined),
              title: const Text('Nouveau compte'),
              subtitle: const Text('Un identifiant et un mot de passe'),
              onTap: () => Navigator.of(sheetContext).pop('entry'),
            ),
            ListTile(
              leading: const Icon(Icons.create_new_folder_outlined),
              title: const Text('Nouveau dossier'),
              subtitle: const Text('Pour ranger vos comptes'),
              onTap: () => Navigator.of(sheetContext).pop('group'),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (choice == null || !context.mounted) {
      return;
    }

    if (choice == 'entry') {
      context.push(AppRoutes.newEntryPath(groupUuid: groupUuid));
      return;
    }
    await GroupAction(ref, context).create(groupUuid);
  }

  /// The root folder shows, above its content, what the synchronisation waits for from
  /// the user, then the proposals of the synchronisation and of the icons of the
  /// websites until the user answers them, one at a time.
  Widget _buildBody(GroupContent content, {required bool isRoot}) {
    if (!isRoot) {
      return VaultBody(content: content);
    }

    return VaultBody(
      content: content,
      notices: const Column(
        children: [
          SyncFailureBanner(),
          SyncProposalCard(),
          WebsiteIconsProposalCard(),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final content = ref.watch(groupContentProvider(groupUuid));
    final databaseName = ref.watch(vaultSessionProvider).databaseName;
    final isRoot = groupUuid == null;

    return BaseApp(
      title: isRoot
          ? (databaseName ?? AppConfig.appName)
          : (content?.group.name ?? ''),
      actions: [
        IconButton(
          tooltip: 'Rechercher',
          onPressed: () => context.push(AppRoutes.search),
          icon: const Icon(Icons.search),
        ),
        IconButton(
          tooltip: 'Verrouiller',
          onPressed: () => ref.read(vaultUseCaseProvider).lock(),
          icon: const Icon(Icons.lock_outline),
        ),
        IconButton(
          tooltip: 'Paramètres',
          onPressed: () => context.push(AppRoutes.settings),
          icon: const Icon(Icons.settings_outlined),
        ),
      ],
      body: content == null
          ? const LoadingWidget()
          : _buildBody(content, isRoot: isRoot),
      floatingActionButton: content == null || content.group.isRecycleBin
          ? null
          : FloatingActionButton(
              tooltip: 'Ajouter',
              onPressed: () => _showAddMenu(context, ref),
              child: const Icon(Icons.add),
            ),
    );
  }
}
