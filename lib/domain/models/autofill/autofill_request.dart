import 'package:freezed_annotation/freezed_annotation.dart';

part 'autofill_request.freezed.dart';

/// What Android tells about the application or website asking for credentials.
@freezed
abstract class AutofillRequest with _$AutofillRequest {
  const factory AutofillRequest({
    /// Package name of the application being filled, when known.
    String? appId,

    /// True only when Android itself identified the application. Otherwise [appId] was
    /// chosen by the application being filled, which can claim to be any other one.
    required bool appIdTrusted,

    /// Domain of the focused field, when the request comes from a website.
    String? webDomain,

    /// Scheme of the page of the focused field, `http` or `https`, when the browser
    /// tells it. A password filled in an `http` page travels in clear on the network.
    String? webScheme,

    /// True when Android verified that the application owns the domain, or when the
    /// application is one of the browsers known by the plugin (by its package name).
    /// The only reason to believe [webDomain]: any application able to open a web link
    /// counts as a "browser" for Android, and can claim any website.
    required bool webDomainVerified,
    required bool isWebOrigin,

    /// True when the plugin lists the application as a browser, by its package name or
    /// because it opens any web link.
    @Default(false) bool appIsBrowser,

    /// True when the application has the name of a browser but a signature that SubRosa
    /// does not know and that the user never trusted: [webDomain] is not believed, and
    /// the user may choose to trust this browser.
    @Default(false) bool isUnrecognisedBrowser,

    /* Values typed by the user, present only for a save request */
    String? saveUsername,
    String? savePassword,
  }) = _AutofillRequest;
}
