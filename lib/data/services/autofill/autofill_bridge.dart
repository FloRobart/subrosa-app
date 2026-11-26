import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_autofill_service/flutter_autofill_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';
import 'package:subrosa_app/domain/models/autofill/autofill_request.dart';

final _logger = Logger('AutofillBridge');

/// Provides an instance of [AutofillBridge].
final autofillBridgeProvider = Provider<AutofillBridge>((ref) {
  return AutofillBridge(AutofillService());
});

/// Wrapper of the flutter_autofill_service plugin (Android only).
class AutofillBridge {
  AutofillBridge(this._service);

  final AutofillService _service;

  Future<bool> get isSupported => _service.hasAutofillServicesSupport;

  Future<AutofillServiceStatus> get status => _service.status;

  /// Opens the Android settings where the user chooses SubRosa as autofill service.
  Future<bool> requestEnable() => _service.requestSetAutofillService();

  Future<void> disable() => _service.disableAutofillServices();

  /// The user picks the account in SubRosa and it is filled at once.
  Future<void> configure() {
    return _service.setPreferences(
      AutofillPreferences(
        enableDebug: false,
        enableSaving: true,
        enableIMERequests: true,
        useInAppSelection: true,
        useEphemeralDataset: true,
        enableFillDialog: true,
      ),
    );
  }

  /// True when the application was opened by Android to choose an account.
  Future<bool> get isFillRequested => _service.fillRequestedInteractive;

  /// What Android tells about the application or website being filled, null outside
  /// of an autofill launch.
  Future<AutofillRequest?> readRequest() async {
    final metadata = await _service.autofillMetadata;
    if (metadata == null) {
      return null;
    }

    final focusedDomain = metadata.focusedWebDomain;
    return AutofillRequest(
      appId: metadata.appId,
      appIdTrusted: metadata.appIdTrusted,
      webDomain: focusedDomain?.domain,
      webScheme: focusedDomain?.scheme,
      webDomainVerified: focusedDomain?.dalVerified ?? false,
      isWebOrigin: metadata.isWebOrigin,
      appIsBrowser: metadata.appIsBrowser,
      saveUsername: metadata.saveInfo?.username,
      savePassword: metadata.saveInfo?.password,
    );
  }

  /// Fills the form with the chosen account and closes the autofill window.
  Future<bool> fill({
    required String id,
    required String label,
    required String username,
    required String password,
  }) {
    return _service.resultWithDataset(
      id: id,
      label: label,
      username: username,
      password: password,
    );
  }

  /// Declines to fill and closes the autofill window.
  Future<void> cancel() => _service.resultWithDatasets(null);

  /// Tells Android that the proposed credentials were handled.
  ///
  /// The plugin only sends the window to the background (moveTaskToBack, without finish)
  /// and never answers this call: awaiting it would block the caller forever, so the
  /// reply is not waited for. The screen then closes the window itself, which also
  /// forgets the handled request (the plugin keeps serving the intent of a live window).
  Future<void> completeSave() async {
    unawaited(_notifySaveComplete());
  }

  Future<void> _notifySaveComplete() async {
    try {
      await _service.onSaveComplete();
    } on PlatformException catch (error) {
      _logger.warning('onSaveComplete failed: ${error.code}');
    }
  }
}
