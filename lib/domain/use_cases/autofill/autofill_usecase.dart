import 'package:flutter_autofill_service/flutter_autofill_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/config/constantes.dart';
import 'package:subrosa_app/data/services/autofill/autofill_bridge.dart';
import 'package:subrosa_app/data/services/autofill/domain_matching_providers.dart';
import 'package:subrosa_app/domain/models/autofill/autofill_match.dart';
import 'package:subrosa_app/domain/models/autofill/autofill_request.dart';
import 'package:subrosa_app/domain/models/vault/entry_draft.dart';
import 'package:subrosa_app/domain/models/vault/entry_summary.dart';
import 'package:subrosa_app/domain/use_cases/vault/entry_usecase.dart';
import 'package:subrosa_app/utils/domain_matcher.dart';

/// Provides an instance of [AutofillUseCase].
final autofillUseCaseProvider = Provider<AutofillUseCase>((ref) {
  return AutofillUseCase(
    bridge: ref.read(autofillBridgeProvider),
    entryUseCase: ref.read(entryUseCaseProvider),
    domainMatcher: ref.read(domainMatcherProvider),
  );
});

/// Fills the forms of other applications and browsers with the accounts of the vault.
class AutofillUseCase {
  AutofillUseCase({
    required this.bridge,
    required this.entryUseCase,
    required this.domainMatcher,
  });

  final AutofillBridge bridge;
  final EntryUseCase entryUseCase;
  final DomainMatcher domainMatcher;

  static const String _unknownOrigin = 'cette application';

  /*========*/
  /* STATUS */
  /*========*/
  Future<AutofillServiceStatus> getStatus() => bridge.status;

  /// Opens the Android settings to choose SubRosa as autofill service.
  Future<bool> enable() async {
    await bridge.configure();
    return bridge.requestEnable();
  }

  Future<void> disable() => bridge.disable();

  /// Makes sure the plugin uses the in-app selection flow, at each launch.
  Future<void> configure() => bridge.configure();

  /*=========*/
  /* REQUEST */
  /*=========*/
  Future<AutofillRequest?> readRequest() => bridge.readRequest();

  Future<bool> isFillRequested() => bridge.isFillRequested;

  /// True when the website announced by the request can be believed: the request comes
  /// from a browser, or Android verified that the application owns the domain. Any
  /// other application can claim any website, so only its package name is trusted.
  bool isOriginTrusted(AutofillRequest request) {
    if (!request.isWebOrigin) {
      return true;
    }

    return request.appIsBrowser || request.webDomainVerified;
  }

  /// The website announced by a request that cannot be believed, null otherwise.
  String? unverifiedWebDomain(AutofillRequest request) {
    if (isOriginTrusted(request)) {
      return null;
    }

    return request.webDomain;
  }

  /// What the accounts are matched against: the website when it can be believed,
  /// otherwise the application itself.
  String originLabel(AutofillRequest request) {
    if (isOriginTrusted(request)) {
      return request.webDomain ?? request.appId ?? _unknownOrigin;
    }

    return request.appId ?? _unknownOrigin;
  }

  /// The accounts matching the website or the application, exact matches first.
  /// An account whose KeePass expiry date is past is never proposed.
  List<AutofillMatch> findMatches(AutofillRequest request) {
    final matches = <AutofillMatch>[];
    for (final entry in entryUseCase.getAllEntries()) {
      if (entry.isExpired) {
        continue;
      }

      final match = _matchEntry(entry, request);
      if (match != null) {
        matches.add(match);
      }
    }

    matches.sort((first, second) {
      if (first.isExact != second.isExact) {
        return first.isExact ? -1 : 1;
      }
      return first.entry.title.toLowerCase().compareTo(second.entry.title.toLowerCase());
    });

    return matches;
  }

  AutofillMatch? _matchEntry(EntrySummary entry, AutofillRequest request) {
    final webDomain = request.webDomain;
    if (webDomain != null && isOriginTrusted(request)) {
      return _matchWebsite(entry, webDomain);
    }

    return _matchApplication(entry, request.appId);
  }

  AutofillMatch? _matchWebsite(EntrySummary entry, String webDomain) {
    if (domainMatcher.urlMatchesDomain(entry.url, webDomain)) {
      return AutofillMatch(entry: entry, isExact: true);
    }

    return null;
  }

  AutofillMatch? _matchApplication(EntrySummary entry, String? appId) {
    if (appId == null) {
      return null;
    }
    if (entry.androidPackage == appId) {
      return AutofillMatch(entry: entry, isExact: true);
    }
    if (domainMatcher.packageLooksLikeUrl(appId, entry.url)) {
      return AutofillMatch(entry: entry, isExact: false);
    }

    return null;
  }

  /*======*/
  /* FILL */
  /*======*/
  /// Fills the form with the account and closes the autofill window.
  Future<void> fillWith(EntrySummary entry) async {
    final details = entryUseCase.getEntryDetails(entry.uuid);
    if (details == null) {
      await bridge.cancel();
      return;
    }

    await bridge.fill(
      id: details.uuid,
      label: details.title,
      username: details.username,
      password: details.password,
    );
  }

  Future<void> cancel() => bridge.cancel();

  /*======*/
  /* SAVE */
  /*======*/
  /// Creates an account from the credentials typed in another application.
  Future<void> saveCredentials({
    required AutofillRequest request,
    required String title,
    required String username,
    required String password,
    required String groupUuid,
  }) async {
    await entryUseCase.createEntry(
      EntryDraft(
        title: title,
        username: username,
        password: password,
        url: suggestedUrl(request),
        notes: '',
        groupUuid: groupUuid,
      ),
    );
    await bridge.completeSave();
  }

  /// The URL stored for a saved account: the website when it can be believed, or the
  /// Android package with the scheme understood by KeePassDX and Keepass2Android.
  String suggestedUrl(AutofillRequest request) {
    final webDomain = request.webDomain;
    if (webDomain != null && isOriginTrusted(request)) {
      return 'https://$webDomain';
    }

    final appId = request.appId;
    if (appId != null) {
      return '${Constantes.androidAppUrlScheme}$appId';
    }

    return '';
  }

  /// A readable title for a saved account: the website or the last part of the package.
  String suggestedTitle(AutofillRequest request) {
    final webDomain = request.webDomain;
    if (webDomain != null && isOriginTrusted(request)) {
      return domainMatcher.registrableDomain(webDomain);
    }

    return request.appId?.split('.').last ?? '';
  }
}
