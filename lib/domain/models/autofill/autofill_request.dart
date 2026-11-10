import 'package:freezed_annotation/freezed_annotation.dart';

part 'autofill_request.freezed.dart';

/// What Android tells about the application or website asking for credentials.
@freezed
abstract class AutofillRequest with _$AutofillRequest {
  const factory AutofillRequest({
    /// Package name of the application being filled, when known.
    String? appId,

    /// True only when Android itself identified the application.
    required bool appIdTrusted,

    /// Domain of the focused field, when the request comes from a website.
    String? webDomain,

    /// True when Android verified that the application owns the domain, or when it is a known browser.
    required bool webDomainVerified,
    required bool isWebOrigin,
    required bool appIsBrowser,

    /* Values typed by the user, present only for a save request */
    String? saveUsername,
    String? savePassword,
  }) = _AutofillRequest;
}
