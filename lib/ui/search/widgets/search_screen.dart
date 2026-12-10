import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/ui/core/ui/widgets/empty_state.dart';
import 'package:subrosa_app/ui/search/view_models/search_viewmodel.dart';
import 'package:subrosa_app/ui/vault/view_models/entry_action.dart';
import 'package:subrosa_app/ui/vault/widgets/entry_card.dart';

/// Search of an account by its title, user name or website.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final results = ref.watch(searchResultsProvider(_query));
    final entryAction = EntryAction(ref, context);

    return Scaffold(
      appBar: AppBar(
        title: TextField(
          autofocus: true,
          onChanged: (value) => setState(() => _query = value),
          textInputAction: TextInputAction.search,
          decoration: const InputDecoration(
            hintText: 'Rechercher un compte',
            border: InputBorder.none,
            prefixIcon: Icon(Icons.search),
          ),
        ),
      ),
      body: SafeArea(
        child: _query.trim().isEmpty
            ? const EmptyState(
                icon: Icons.search,
                title: 'Tapez un nom, un identifiant ou un site',
              )
            : results.isEmpty
            ? const EmptyState(
                icon: Icons.search_off,
                title: 'Aucun compte trouvé',
              )
            : ListView.separated(
                padding: const EdgeInsets.all(12),
                itemCount: results.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) => EntryCard(
                  entry: results[index],
                  onTap: () => entryAction.showDetails(results[index]),
                  onCopyPassword: () =>
                      entryAction.copyPassword(results[index]),
                ),
              ),
      ),
    );
  }
}
