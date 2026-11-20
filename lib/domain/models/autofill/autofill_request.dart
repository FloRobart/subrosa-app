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

    /// True when Android verified that the application owns the domain, or when the
    /// application is one of the browsers known by the plugin (by its package name).
    /// The only reason to believe [webDomain]: any application able to open a web link
    /// counts as a "browser" for Android, and can claim any website.
    required bool webDomainVerified,
    required bool isWebOrigin,

    /* Values typed by the user, present only for a save request */
    String? saveUsername,
    String? savePassword,
  }) = _AutofillRequest;
}
