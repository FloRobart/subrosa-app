import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

/// Provides the [ExternalLinkOpener] of the application, replaced by a fake in the tests.
final externalLinkOpenerProvider = Provider<ExternalLinkOpener>((ref) {
  return const ExternalLinkOpener();
});

/// Opens a public web page (privacy policy, source code...) in the browser of the device.
///
/// The page is always opened outside of the application: SubRosa forbids the screenshots
/// of its own windows and has no reason to embed a browser.
class ExternalLinkOpener {
  const ExternalLinkOpener();

  /// Returns false when no application of the device can open [url].
  Future<bool> open(Uri url) async {
    try {
      return await launchUrl(url, mode: LaunchMode.externalApplication);
    } on PlatformException {
      /* The platform refused the URL: the caller tells the user, nothing else to do */
      return false;
    }
  }
}
