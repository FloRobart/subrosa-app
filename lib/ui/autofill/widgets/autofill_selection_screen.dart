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
import 'package:subrosa_app/ui/core/ui/utils/readable_padding.dart';
import 'package:subrosa_app/ui/core/ui/widgets/app_dialogs.dart';
import 'package:subrosa_app/ui/core/ui/widgets/base_app.dart';
import 'package:subrosa_app/ui/core/ui/widgets/empty_state.dart';
import 'package:subrosa_app/ui/core/ui/widgets/loading_widget.dart';
import 'package:subrosa_app/ui/vault/widgets/entry_card.dart';

final _logger = Logger('AutofillSelectionScreen');

/// Chooses the account to fill in another application or browser.
class AutofillSelectionScreen extends ConsumerStatefulWidget {
  const AutofillSelectionScreen({super.key});

  @override
  ConsumerState<AutofillSelectionScreen> createState() =>
      _AutofillSelectionScreenState();
}

class _AutofillSelectionScreenState
    extends ConsumerState<AutofillSelectionScreen>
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
  /// A password saved for an encrypted site is not sent to an unencrypted page without
  /// the user confirming it.
  Future<void> _fill(AutofillRequest request, EntrySummary entry) async {
    final useCase = ref.read(autofillUseCaseProvider);
    if (useCase.sendsPasswordInClear(request, entry) &&
        !await _confirmFillInClear(request)) {
      return;
    }

    await useCase.fillWith(entry);
    if (!mounted) {
      return;
    }
    await closeAutofillWindow(ref);
  }

  Future<bool> _confirmFillInClear(AutofillRequest request) {
    return showConfirmationDialog(
      context,
      title: 'Page non chiffrée',
      message:
          'La page de ${request.webDomain} est ouverte en http, sans chiffrement : le '
          'mot de passe y serait envoyé en clair, lisible par quiconque écoute le réseau '
          '(Wi-Fi public, par exemple). Ce compte a été enregistré pour le site chiffré '
          '(https). Vérifiez l\'adresse dans le navigateur avant de continuer.',
      confirmLabel: 'Remplir quand même',
      isDestructive: true,
    );
  }

  /// Shows every account of the vault instead of the ones of the website or of the
  /// application. When none of them matches, or when the origin could not be verified,
  /// the user is warned first: an application or a website imitating another one is
  /// precisely the one that matches nothing, and the account picked there is stolen.
  Future<void> _setShowAllEntries(
    bool showAll, {
    required bool needsWarning,
  }) async {
    if (showAll && needsWarning && !await _confirmShowAllEntries()) {
      return;
    }
    if (mounted) {
      setState(() => _showAllEntries = showAll);
    }
  }

  Future<bool> _confirmShowAllEntries() {
    return showConfirmationDialog(
      context,
      title: 'Afficher tous les comptes ?',
      message:
          'SubRosa ne propose d\'office que les comptes enregistrés pour ce site ou '
          'cette application. Avant d\'en choisir un autre, vérifiez que vous êtes bien '
          'là où vous pensez être : un compte rempli dans une imitation est un compte volé.',
      confirmLabel: 'Afficher',
    );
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

  bool _isSaveRequest(AutofillRequest? request) =>
      request?.savePassword != null;

  List<EntrySummary> _filter(List<EntrySummary> entries) {
    final query = _query.trim().toLowerCase();
    if (query.isEmpty) {
      return entries;
    }

    return entries
        .where(
          (entry) =>
              entry.title.toLowerCase().contains(query) ||
              entry.username.toLowerCase().contains(query),
        )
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

  Widget _buildRequest(
    BuildContext context,
    AsyncValue<AutofillRequest?> request,
  ) {
    return request.when(
      loading: () => const BaseApp(title: 'Remplissage', body: LoadingWidget()),
      error: (_, _) => BaseApp(
        title: 'Remplissage',
        body: EmptyState(
          icon: Icons.error_outline,
          title: 'Impossible de lire la demande de remplissage',
          action: OutlinedButton(
            onPressed: _cancel,
            child: const Text('Fermer'),
          ),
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

  /// The accounts of the website or of the application, and only them: the other
  /// accounts stay behind an explicit switch, even when none matches. When the website
  /// announced by an application could not be verified, only the accounts of the
  /// application itself are proposed.
  Widget _buildSelection(BuildContext context, AutofillRequest request) {
    final useCase = ref.read(autofillUseCaseProvider);
    final matches = useCase.findMatches(request);
    final allEntries = ref.read(entryUseCaseProvider).getAllEntries();
    final needsWarningToShowAll =
        matches.isEmpty || useCase.unverifiedWebDomain(request) != null;
    final shownEntries = _filter(_showAllEntries ? allEntries : matches);

    return BaseApp(
      title: 'Choisir un compte',
      leading: IconButton(
        tooltip: 'Annuler',
        onPressed: _cancel,
        icon: const Icon(Icons.close),
      ),
      /* The warnings scroll with the accounts: fixed, they would leave no room for them
         above the keyboard */
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: readablePadding(
              context,
              const EdgeInsets.fromLTRB(16, 8, 16, 0),
            ),
            sliver: SliverToBoxAdapter(child: _buildOrigin(context, request)),
          ),
          PinnedHeaderSliver(child: _buildSearchField(context)),
          SliverPadding(
            padding: readablePadding(
              context,
              const EdgeInsets.symmetric(horizontal: 16),
            ),
            sliver: SliverToBoxAdapter(
              child: SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Afficher tous les comptes'),
                value: _showAllEntries,
                onChanged: (value) => _setShowAllEntries(
                  value,
                  needsWarning: needsWarningToShowAll,
                ),
              ),
            ),
          ),
          if (shownEntries.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState(
                icon: Icons.search_off,
                title: _showAllEntries
                    ? 'Aucun compte trouvé'
                    : 'Aucun compte enregistré pour ${useCase.originLabel(request)}',
              ),
            )
          else
            _buildEntries(context, request, shownEntries),
        ],
      ),
    );
  }

  /// What the account is for, with the warnings to read before choosing one.
  Widget _buildOrigin(BuildContext context, AutofillRequest request) {
    final useCase = ref.read(autofillUseCaseProvider);
    final unverifiedWebDomain = useCase.unverifiedWebDomain(request);
    final unrecognisedBrowser = useCase.unrecognisedBrowser(request);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Pour : ${useCase.originLabel(request)}',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        if (unrecognisedBrowser != null)
          UnrecognisedBrowserWarning(
            browserPackage: unrecognisedBrowser,
            onTrust: () =>
                trustBrowserOf(context, ref, request, unrecognisedBrowser),
          ),
        if (unverifiedWebDomain != null && unrecognisedBrowser == null)
          UnverifiedOriginWarning(claimedWebDomain: unverifiedWebDomain),
      ],
    );
  }

  /// Stays at the top of the accounts, which scroll under its opaque background.
  Widget _buildSearchField(BuildContext context) {
    return ColoredBox(
      color: Theme.of(context).colorScheme.surface,
      child: Padding(
        padding: readablePadding(
          context,
          const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        ),
        child: TextField(
          onChanged: (value) => setState(() => _query = value),
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search),
            hintText: 'Rechercher',
            isDense: true,
          ),
        ),
      ),
    );
  }

  Widget _buildEntries(
    BuildContext context,
    AutofillRequest request,
    List<EntrySummary> entries,
  ) {
    return SliverPadding(
      padding: readablePadding(
        context,
        const EdgeInsets.fromLTRB(16, 4, 16, 16),
      ),
      sliver: SliverList.separated(
        itemCount: entries.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, index) => EntryCard(
          entry: entries[index],
          onTap: () => _fill(request, entries[index]),
          onCopyPassword: () => _fill(request, entries[index]),
        ),
      ),
    );
  }
}
