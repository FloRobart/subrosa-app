import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/ui/core/ui/utils/readable_padding.dart';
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
  /// Higher than the bar of the other screens: a field fills that one up to its edges.
  static const double _barHeight = 72;

  String _query = '';

  Widget _buildResults(BuildContext context) {
    if (_query.trim().isEmpty) {
      return const EmptyState(
        icon: Icons.search,
        title: 'Tapez un nom, un identifiant ou un site',
      );
    }

    final results = ref.watch(searchResultsProvider(_query));
    if (results.isEmpty) {
      return const EmptyState(
        icon: Icons.search_off,
        title: 'Aucun compte trouvé',
      );
    }

    final entryAction = EntryAction(ref, context);

    return ListView.separated(
      padding: readablePadding(context, const EdgeInsets.all(12)),
      itemCount: results.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) => EntryCard(
        entry: results[index],
        onTap: () => entryAction.showDetails(results[index]),
        onCopyPassword: () => entryAction.copyPassword(results[index]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: _barHeight,
        title: TextField(
          autofocus: true,
          onChanged: (value) => setState(() => _query = value),
          textInputAction: TextInputAction.search,
          decoration: const InputDecoration(
            hintText: 'Rechercher un compte',
            prefixIcon: Icon(Icons.search),
          ),
        ),
      ),
      body: SafeArea(child: _buildResults(context)),
    );
  }
}
