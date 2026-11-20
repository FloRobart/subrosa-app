import 'package:flutter_autofill_service/flutter_autofill_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/config/constantes.dart';
import 'package:subrosa_app/data/services/autofill/autofill_bridge.dart';
import 'package:subrosa_app/data/services/autofill/domain_matching_providers.dart';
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

  /// True when the website announced by the request can be believed: Android verified
  /// that the application owns the domain, or the application is a browser known by its
  /// package name. Being able to open web links is not enough: any application can
  /// declare it and then claim any website, so only its own package name is used.
  bool isOriginTrusted(AutofillRequest request) {
    if (!request.isWebOrigin) {
      return true;
    }

    return request.webDomainVerified;
  }

  /// The website announced by a request that cannot be believed, null otherwise.
  String? unverifiedWebDomain(AutofillRequest request) {
    if (isOriginTrusted(request)) {
      return null;
    }

    return request.webDomain;
  }

  /// What the accounts are matched against: the website when it can be believed,
  /// otherwise the application itself when Android identified it.
  String originLabel(AutofillRequest request) {
    final appId = _trustedAppId(request);
    if (isOriginTrusted(request)) {
      return request.webDomain ?? appId ?? _unknownOrigin;
    }

    return appId ?? _unknownOrigin;
  }

  /// The accounts of the website, or the ones linked to the application by its package
  /// name (`androidapp://`), sorted by title. An account is never proposed because the
  /// name of an application looks like its website: `com.paypal.rewards` may belong to
  /// anybody. An account whose KeePass expiry date is past is never proposed either.
  List<EntrySummary> findMatches(AutofillRequest request) {
    final matches = entryUseCase
        .getAllEntries()
        .where((entry) => !entry.isExpired && _matches(entry, request))
        .toList();

    matches.sort(
      (first, second) => first.title.toLowerCase().compareTo(second.title.toLowerCase()),
    );
    return matches;
  }

  bool _matches(EntrySummary entry, AutofillRequest request) {
    final webDomain = request.webDomain;
    if (webDomain != null && isOriginTrusted(request)) {
      return domainMatcher.urlMatchesDomain(entry.url, webDomain);
    }

    final appId = _trustedAppId(request);
    return appId != null && entry.androidPackage == appId;
  }

  /// The package name of the application, when Android itself identified it.
  String? _trustedAppId(AutofillRequest request) {
    if (!request.appIdTrusted) {
      return null;
    }

    return request.appId;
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
  /// Android package with the scheme understood by KeePassDX and Keepass2Android. A
  /// package that Android did not identify is not stored: the account would later be
  /// proposed to the application it impersonated.
  String suggestedUrl(AutofillRequest request) {
    final webDomain = request.webDomain;
    if (webDomain != null && isOriginTrusted(request)) {
      return 'https://$webDomain';
    }

    final appId = _trustedAppId(request);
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

    return _trustedAppId(request)?.split('.').last ?? '';
  }
}
