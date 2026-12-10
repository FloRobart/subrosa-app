import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/config/known_browser_certificates.dart';
import 'package:subrosa_app/data/repositories/autofill/trusted_browsers_local.dart';
import 'package:subrosa_app/data/services/security/platform_channel_service.dart';

/// Provides the single [BrowserIdentityService] of the application.
final browserIdentityServiceProvider = Provider<BrowserIdentityService>((ref) {
  return BrowserIdentityService(
    platform: ref.read(platformChannelServiceProvider),
    trustedBrowsers: const TrustedBrowsersLocal(),
  );
});

/// Tells whether an application named like a browser is that browser.
///
/// A browser is believed when it announces the website it shows, and the autofill plugin
/// recognises the browsers by their package name alone. Any application can take the
/// package name of a browser that is not installed on the device, then announce the
/// website of its choice. The signature of an application cannot be taken: a browser is
/// believed only when Android reports for it a certificate that SubRosa knows
/// ([knownBrowserCertificates]) or that the user chose to trust.
class BrowserIdentityService {
  BrowserIdentityService({
    required this.platform,
    required this.trustedBrowsers,
    this.knownCertificates = knownBrowserCertificates,
  });

  final PlatformChannelService platform;
  final TrustedBrowsersLocal trustedBrowsers;
  final Map<String, List<String>> knownCertificates;

  /// True when [packageName] is signed by a certificate known for it, or trusted for it
  /// by the user. False when Android reports no certificate for it.
  Future<bool> isGenuine(String packageName) async {
    final installedCertificates = await platform.signingCertificatesOf(
      packageName,
    );
    if (installedCertificates.isEmpty) {
      return false;
    }

    final acceptedCertificates = {
      ...?knownCertificates[packageName],
      ...await trustedBrowsers.certificatesOf(packageName),
    };

    return installedCertificates.any(acceptedCertificates.contains);
  }

  /// The user trusts the application installed as [packageName]: its signature is
  /// remembered. Another application taking this name later, once this one is
  /// uninstalled, has another signature and is not believed.
  /// Returns false when Android reports no certificate to remember.
  Future<bool> trust(String packageName) async {
    final installedCertificates = await platform.signingCertificatesOf(
      packageName,
    );
    if (installedCertificates.isEmpty) {
      return false;
    }

    await trustedBrowsers.trust(packageName, installedCertificates);
    return true;
  }
}
