import 'package:flutter_autofill_service/flutter_autofill_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/config/constantes.dart';
import 'package:subrosa_app/data/services/autofill/autofill_bridge.dart';
import 'package:subrosa_app/data/services/autofill/browser_identity_service.dart';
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
    browserIdentity: ref.read(browserIdentityServiceProvider),
    entryUseCase: ref.read(entryUseCaseProvider),
    domainMatcher: ref.read(domainMatcherProvider),
  );
});

/// Fills the forms of other applications and browsers with the accounts of the vault.
class AutofillUseCase {
  AutofillUseCase({
    required this.bridge,
    required this.browserIdentity,
    required this.entryUseCase,
    required this.domainMatcher,
  });

  final AutofillBridge bridge;
  final BrowserIdentityService browserIdentity;
  final EntryUseCase entryUseCase;
  final DomainMatcher domainMatcher;

  static const String _unknownOrigin = 'cette application';
  static const String _unencryptedScheme = 'http';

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
  /// What Android tells about the form to fill. The plugin believes the website shown
  /// by an application whose package name is the one of a browser: here the browser must
  /// also be the real one, known by its signature or trusted by the user. Otherwise its
  /// website is not believed, like the one of any other application.
  Future<AutofillRequest?> readRequest() async {
    final request = await bridge.readRequest();
    if (request == null || !_isBelievedAsBrowser(request)) {
      return request;
    }

    final appId = _trustedAppId(request);
    final isGenuine = appId != null && await browserIdentity.isGenuine(appId);
    if (isGenuine) {
      return request;
    }

    return request.copyWith(
      webDomainVerified: false,
      isUnrecognisedBrowser: true,
    );
  }

  /// True when the website of the request is believed because a browser shows it.
  bool _isBelievedAsBrowser(AutofillRequest request) {
    return request.appIsBrowser && request.webDomainVerified;
  }

  /// The package of the browser whose signature is unknown, null for any other request.
  String? unrecognisedBrowser(AutofillRequest request) {
    if (!request.isUnrecognisedBrowser) {
      return null;
    }

    return _trustedAppId(request);
  }

  /// The user trusts the browser of the request, installed from a source they know: its
  /// signature is remembered, and the websites it shows are believed from now on.
  /// Returns false when nothing could be remembered.
  Future<bool> trustBrowser(AutofillRequest request) async {
    final browser = unrecognisedBrowser(request);
    if (browser == null) {
      return false;
    }

    return browserIdentity.trust(browser);
  }

  Future<bool> isFillRequested() => bridge.isFillRequested;

  /// True when the website announced by the request can be believed: Android verified
  /// that the application owns the domain, or the application is a browser whose
  /// signature is known (see [readRequest]). Being able to open web links is not
  /// enough: any application can declare it and then claim any website.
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

  /// True when filling [entry] would send to an unencrypted page (`http`) a password
  /// saved for an encrypted site: on a hostile network, anyone can serve the `http`
  /// page of a site and read what is typed in it. An account saved with an `http`
  /// address was saved for such a page on purpose (a router, a device of the home).
  bool sendsPasswordInClear(AutofillRequest request, EntrySummary entry) {
    if (request.webScheme != _unencryptedScheme) {
      return false;
    }

    return !entry.url.trim().toLowerCase().startsWith('$_unencryptedScheme://');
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
      (first, second) =>
          first.title.toLowerCase().compareTo(second.title.toLowerCase()),
    );
    return matches;
  }

  bool _matches(EntrySummary entry, AutofillRequest request) {
    final webDomain = request.webDomain;
    if (webDomain != null && isOriginTrusted(request)) {
      return domainMatcher.urlMatchesDomain(entry.url, webDomain);
    }

    final appId = _appIdentity(request);
    return appId != null && entry.androidPackage == appId;
  }

  /// The package name of the application, when Android itself identified it.
  String? _trustedAppId(AutofillRequest request) {
    if (!request.appIdTrusted) {
      return null;
    }

    return request.appId;
  }

  /// The package name accounts are linked to. A browser has none: an account linked to
  /// its package would be proposed on every website it shows.
  String? _appIdentity(AutofillRequest request) {
    if (request.appIsBrowser) {
      return null;
    }

    return _trustedAppId(request);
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

  /// The URL stored for a saved account: the website when it can be believed, with the
  /// scheme of the page, or the Android package with the scheme understood by KeePassDX
  /// and Keepass2Android. A package that Android did not identify is not stored: the
  /// account would later be proposed to the application it impersonated. Neither is
  /// the package of a browser.
  String suggestedUrl(AutofillRequest request) {
    final webDomain = request.webDomain;
    if (webDomain != null && isOriginTrusted(request)) {
      final scheme = request.webScheme == _unencryptedScheme
          ? _unencryptedScheme
          : 'https';
      return '$scheme://$webDomain';
    }

    final appId = _appIdentity(request);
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

    return _appIdentity(request)?.split('.').last ?? '';
  }
}
