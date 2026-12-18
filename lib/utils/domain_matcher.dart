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

  /// True for an IPv4 or an IPv6 address. [Uri] reads them rather than `dart:io`,
  /// which does not exist in a browser.
  static bool _isIpAddress(String host) {
    return _isReadBy(Uri.parseIPv4Address, host) ||
        _isReadBy(Uri.parseIPv6Address, host);
  }

  static bool _isReadBy(
    List<int> Function(String address) parseAddress,
    String host,
  ) {
    try {
      parseAddress(host);
      return true;
    } on FormatException {
      return false;
    }
  }

  /*==========*/
  /* WEBSITES */
  /*==========*/
  /// Top-level domains of the list that never name a website of the public Internet:
  /// the reverse DNS (`arpa`) and the onion services of Tor (`onion`).
  static const Set<String> _nonWebsiteTopLevelDomains = {'arpa', 'onion'};

  /// A label of a host name: letters, digits and hyphens, without a hyphen at its ends.
  static final RegExp _hostLabelPattern = RegExp(
    r'^[a-z0-9]([a-z0-9-]*[a-z0-9])?$',
  );

  /// True when [host] names a website of the public Internet: a domain name under a
  /// top-level domain of the Public Suffix List, below a public suffix. False for an
  /// IP address, a single label (`localhost`), a public suffix itself (`co.uk`) and
  /// the names of private networks (`nas.local`, `router.lan`, `box.home.arpa`).
  bool isPublicWebsiteHost(String host) {
    final normalised = hostToAscii(host.trim());
    if (normalised.isEmpty || _isIpAddress(normalised)) {
      return false;
    }

    if (!_publicSuffixList.hasListedTopLevelDomain(normalised)) {
      return false;
    }

    final topLevelDomain = _publicSuffixList
        .publicSuffix(normalised)
        .split('.')
        .last;
    if (_nonWebsiteTopLevelDomains.contains(topLevelDomain)) {
      return false;
    }

    return _publicSuffixList.registrableDomain(normalised) != null;
  }

  /// The website an Android application most likely belongs to, read from its package
  /// name written backwards: `com.github.android` gives `github.com` and
  /// `org.telegram.messenger` gives `telegram.org`. Null when the reversed name is not
  /// a public website, like `local.example.app` or `my_app.example`.
  String? websiteOfAndroidPackage(String packageName) {
    final labels = packageName.trim().toLowerCase().split('.');
    if (labels.length < 2 || !labels.every(_hostLabelPattern.hasMatch)) {
      return null;
    }

    final reversedName = labels.reversed.join('.');
    if (!isPublicWebsiteHost(reversedName)) {
      return null;
    }

    return registrableDomain(reversedName);
  }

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
}
