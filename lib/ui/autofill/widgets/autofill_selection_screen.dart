import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';
import 'package:subrosa_app/domain/models/autofill/autofill_request.dart';
import 'package:subrosa_app/domain/models/vault/entry_summary.dart';
import 'package:subrosa_app/domain/use_cases/autofill/autofill_usecase.dart';
import 'package:subrosa_app/domain/use_cases/vault/entry_usecase.dart';
import 'package:subrosa_app/ui/autofill/view_models/autofill_viewmodel.dart';
import 'package:subrosa_app/ui/autofill/widgets/autofill_save_form.dart';
import 'package:subrosa_app/ui/autofill/widgets/unverified_origin_warning.dart';
import 'package:subrosa_app/ui/core/ui/widgets/base_app.dart';
import 'package:subrosa_app/ui/core/ui/widgets/empty_state.dart';
import 'package:subrosa_app/ui/core/ui/widgets/loading_widget.dart';
import 'package:subrosa_app/ui/vault/widgets/entry_card.dart';

final _logger = Logger('AutofillSelectionScreen');

/// Chooses the account to fill in another application or browser.
class AutofillSelectionScreen extends ConsumerStatefulWidget {
  const AutofillSelectionScreen({super.key});

  @override
  ConsumerState<AutofillSelectionScreen> createState() => _AutofillSelectionScreenState();
}

class _AutofillSelectionScreenState extends ConsumerState<AutofillSelectionScreen>
    with WidgetsBindingObserver {
  bool _showAllEntries = false;
  String _query = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    /* The request is read again at each start: never the one of a previous launch */
    ref.invalidate(autofillRequestProvider);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// The window is singleTop: a new request reaches a window still alive through
  /// onNewIntent, which only brings it back to the foreground.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) {
      ref.invalidate(autofillRequestProvider);
    }
  }

  /// Fills the form: the plugin finishes the window, the vault is locked all the same.
  Future<void> _fill(EntrySummary entry) async {
    await ref.read(autofillUseCaseProvider).fillWith(entry);
    if (!mounted) {
      return;
    }
    await closeAutofillWindow(ref);
  }

  /// Declines to fill: Android gets its answer, then the window closes.
  Future<void> _cancel() async {
    try {
      await ref.read(autofillUseCaseProvider).cancel();
    } on PlatformException catch (error) {
      _logger.warning('Autofill cancel failed: ${error.code}');
    }
    if (!mounted) {
      return;
    }
    await closeAutofillWindow(ref);
  }

  /// The back gesture leaves the window like a cancel. A save request expects no answer
  /// from the window (Android started it without asking for a result), a fill request
  /// is declined first.
  Future<void> _leaveOnBackGesture() async {
    final request = ref.read(autofillRequestProvider).value;
    if (_isSaveRequest(request)) {
      await closeAutofillWindow(ref);
      return;
    }
    await _cancel();
  }

  bool _isSaveRequest(AutofillRequest? request) => request?.savePassword != null;

  List<EntrySummary> _filter(List<EntrySummary> entries) {
    final query = _query.trim().toLowerCase();
    if (query.isEmpty) {
      return entries;
    }

    return entries
        .where((entry) =>
            entry.title.toLowerCase().contains(query) ||
            entry.username.toLowerCase().contains(query))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final request = ref.watch(autofillRequestProvider);

    /* The back gesture is a cancel too: the vault is locked before the window closes */
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          unawaited(_leaveOnBackGesture());
        }
      },
      child: _buildRequest(context, request),
    );
  }

  Widget _buildRequest(BuildContext context, AsyncValue<AutofillRequest?> request) {
    return request.when(
      loading: () => const BaseApp(title: 'Remplissage', body: LoadingWidget()),
      error: (_, _) => BaseApp(
        title: 'Remplissage',
        body: EmptyState(
          icon: Icons.error_outline,
          title: 'Impossible de lire la demande de remplissage',
          action: OutlinedButton(onPressed: _cancel, child: const Text('Fermer')),
        ),
      ),
      data: (request) {
        if (request == null) {
          return const BaseApp(
            title: 'Remplissage',
            body: EmptyState(
              icon: Icons.info_outline,
              title: 'Ouvrez SubRosa depuis un formulaire de connexion',
            ),
          );
        }
        if (_isSaveRequest(request)) {
          return AutofillSaveForm(request: request);
        }

        return _buildSelection(context, request);
      },
    );
  }

  /// The accounts of the website or of the application. When the website announced by
  /// an application could not be verified, only the accounts of the application itself
  /// are proposed, and the other accounts stay behind an explicit switch.
  Widget _buildSelection(BuildContext context, AutofillRequest request) {
    final theme = Theme.of(context);
    final useCase = ref.read(autofillUseCaseProvider);
    final matches = useCase.findMatches(request);
    final allEntries = ref.read(entryUseCaseProvider).getAllEntries();
    final unverifiedWebDomain = useCase.unverifiedWebDomain(request);
    final isOriginTrusted = unverifiedWebDomain == null;
    final showEverything = _showAllEntries || (matches.isEmpty && isOriginTrusted);
    final shownEntries = showEverything
        ? _filter(allEntries)
        : _filter(matches.map((match) => match.entry).toList());
    final suggestionUuids = {
      for (final match in matches)
        if (!match.isExact) match.entry.uuid,
    };

    return BaseApp(
      title: 'Choisir un compte',
      leading: IconButton(
        tooltip: 'Annuler',
        onPressed: _cancel,
        icon: const Icon(Icons.close),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Pour : ${useCase.originLabel(request)}', style: theme.textTheme.titleSmall),
                if (unverifiedWebDomain != null)
                  UnverifiedOriginWarning(claimedWebDomain: unverifiedWebDomain),
                const SizedBox(height: 8),
                TextField(
                  onChanged: (value) => setState(() => _query = value),
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: 'Rechercher',
                    isDense: true,
                  ),
                ),
                if (matches.isNotEmpty || !isOriginTrusted)
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Afficher tous les comptes'),
                    value: _showAllEntries,
                    onChanged: (value) => setState(() => _showAllEntries = value),
                  ),
              ],
            ),
          ),
          Expanded(
            child: shownEntries.isEmpty
                ? EmptyState(
                    icon: Icons.search_off,
                    title: isOriginTrusted
                        ? 'Aucun compte trouvé'
                        : 'Aucun compte lié à cette application',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(12),
                    itemCount: shownEntries.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final entry = shownEntries[index];
                      return EntryCard(
                        entry: entry,
                        badge: suggestionUuids.contains(entry.uuid) ? 'suggestion' : null,
                        onTap: () => _fill(entry),
                        onCopyPassword: () => _fill(entry),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
