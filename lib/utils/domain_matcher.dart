import 'dart:io';

import 'package:subrosa_app/config/constantes.dart';
import 'package:subrosa_app/utils/public_suffix_list.dart';
import 'package:subrosa_app/utils/punycode.dart';

/// Compares the URL of an account with the website or the application asking for it.
///
/// Two hosts belong to the same website when they share the same registrable domain
/// according to the Public Suffix List: `login.example.com` and `example.com` match,
/// `alice.github.io` and `bob.github.io` do not, because GitHub Pages sites belong to
/// different people. An IP address only matches itself. Hosts are compared in their
/// ASCII form, so `bücher.de` and `xn--bcher-kva.de` are the same website.
class DomainMatcher {
  const DomainMatcher(this._publicSuffixList);

  final PublicSuffixList _publicSuffixList;

  /*=======*/
  /* HOSTS */
  /*=======*/
  /// Host of a URL, with or without scheme, in its ASCII form. Null for an empty, an
  /// unreadable or an `androidapp://` URL.
  static String? hostOf(String url) {
    final trimmed = url.trim();
    if (trimmed.isEmpty || trimmed.startsWith(Constantes.androidAppUrlScheme)) {
      return null;
    }

    final withScheme = trimmed.contains('://') ? trimmed : 'https://$trimmed';
    final host = Uri.tryParse(withScheme)?.host ?? '';
    if (host.isEmpty) {
      return null;
    }

    return hostToAscii(host);
  }

  /// `accounts.google.com` gives `google.com`, `www.bbc.co.uk` gives `bbc.co.uk` and
  /// `alice.github.io` stays `alice.github.io`. A host that is itself a public suffix,
  /// a single label or an IP address is returned unchanged.
  String registrableDomain(String host) {
    final normalised = hostToAscii(host.trim());
    if (_isIpAddress(normalised)) {
      return normalised;
    }

    return _publicSuffixList.registrableDomain(normalised) ?? normalised;
  }

  /// True when the URL belongs to the same website as [domain].
  bool urlMatchesDomain(String url, String domain) {
    final host = hostOf(url);
    if (host == null) {
      return false;
    }

    return registrableDomain(host) == registrableDomain(domain);
  }

  static bool _isIpAddress(String host) => InternetAddress.tryParse(host) != null;

  /*==============*/
  /* APPLICATIONS */
  /*==============*/
  /// The Android package stored in a URL like `androidapp://com.example.app`.
  static String? androidPackageOf(String url) {
    final trimmed = url.trim();
    if (!trimmed.startsWith(Constantes.androidAppUrlScheme)) {
      return null;
    }

    final packageName = trimmed
        .substring(Constantes.androidAppUrlScheme.length)
        .replaceAll('/', '')
        .trim();
    if (packageName.isEmpty) {
      return null;
    }

    return packageName;
  }

  /// True when the name of the website appears in the package name, like
  /// `com.google.android.gm` for `mail.google.com`. A hint, not a proof.
  bool packageLooksLikeUrl(String packageName, String url) {
    final host = hostOf(url);
    if (host == null) {
      return false;
    }

    final siteName = registrableDomain(host).split('.').first;
    if (siteName.length < 3) {
      return false;
    }

    return packageName.toLowerCase().split('.').contains(siteName);
  }
}
