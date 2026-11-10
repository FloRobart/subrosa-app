import 'package:flutter_test/flutter_test.dart';
import 'package:subrosa_app/utils/domain_matcher.dart';
import 'package:subrosa_app/utils/public_suffix_list.dart';

void main() {
  final matcher = DomainMatcher(
    PublicSuffixList.parse('com\nfr\nde\nes\nio\nuk\nco.uk\ngithub.io\nherokuapp.com\ncom.es'),
  );

  group('DomainMatcher', () {
    test('hostOf reads the host with or without scheme, in ASCII form', () {
      expect(DomainMatcher.hostOf('https://Mail.Google.com/inbox'), 'mail.google.com');
      expect(DomainMatcher.hostOf('www.exemple.fr'), 'www.exemple.fr');
      expect(DomainMatcher.hostOf('https://bücher.de/login'), 'xn--bcher-kva.de');
      expect(DomainMatcher.hostOf('https://example.com:8443/path'), 'example.com');
      expect(DomainMatcher.hostOf(''), isNull);
      expect(DomainMatcher.hostOf('androidapp://com.example'), isNull);
    });

    test('registrableDomain follows the public suffix list', () {
      expect(matcher.registrableDomain('accounts.google.com'), 'google.com');
      expect(matcher.registrableDomain('www.bbc.co.uk'), 'bbc.co.uk');
      expect(matcher.registrableDomain('example.com'), 'example.com');
      expect(matcher.registrableDomain('alice.github.io'), 'alice.github.io');
      expect(matcher.registrableDomain('www.alice.github.io'), 'alice.github.io');
      expect(matcher.registrableDomain('shop.example.com.es'), 'example.com.es');
    });

    test('registrableDomain keeps a suffix, a single label or an IP address as is', () {
      expect(matcher.registrableDomain('github.io'), 'github.io');
      expect(matcher.registrableDomain('localhost'), 'localhost');
      expect(matcher.registrableDomain('10.0.0.1'), '10.0.0.1');
      expect(matcher.registrableDomain('::1'), '::1');
    });

    test('urlMatchesDomain accepts the sub domains of the same site', () {
      expect(matcher.urlMatchesDomain('https://mail.google.com', 'accounts.google.com'), isTrue);
      expect(matcher.urlMatchesDomain('google.com', 'www.google.com'), isTrue);
      expect(matcher.urlMatchesDomain('https://google.com', 'google.fr'), isFalse);
      expect(matcher.urlMatchesDomain('', 'google.com'), isFalse);
    });

    test('urlMatchesDomain refuses the look-alike and the shared hosting sites', () {
      expect(matcher.urlMatchesDomain('https://example.com', 'example.com.evil.net'), isFalse);
      expect(matcher.urlMatchesDomain('https://example.com', 'evil-example.com'), isFalse);
      expect(matcher.urlMatchesDomain('https://alice.github.io', 'bob.github.io'), isFalse);
      expect(matcher.urlMatchesDomain('https://victim.herokuapp.com', 'attacker.herokuapp.com'), isFalse);
      expect(matcher.urlMatchesDomain('https://example.com.es', 'other.com.es'), isFalse);
      expect(matcher.urlMatchesDomain('https://10.0.0.1', '10.9.0.1'), isFalse);
      expect(matcher.urlMatchesDomain('https://10.0.0.1/admin', '10.0.0.1'), isTrue);
    });

    test('urlMatchesDomain compares the internationalised hosts in both forms', () {
      expect(matcher.urlMatchesDomain('https://bücher.de', 'xn--bcher-kva.de'), isTrue);
      expect(matcher.urlMatchesDomain('https://xn--bcher-kva.de', 'shop.bücher.de'), isTrue);
      expect(matcher.urlMatchesDomain('https://bücher.de', 'bucher.de'), isFalse);
    });

    test('androidPackageOf reads the package of an androidapp URL', () {
      expect(DomainMatcher.androidPackageOf('androidapp://com.example.bank'), 'com.example.bank');
      expect(DomainMatcher.androidPackageOf('androidapp://com.example.bank/'), 'com.example.bank');
      expect(DomainMatcher.androidPackageOf('https://example.com'), isNull);
      expect(DomainMatcher.androidPackageOf('androidapp://'), isNull);
    });

    test('packageLooksLikeUrl finds the site name in the package', () {
      expect(matcher.packageLooksLikeUrl('com.google.android.gm', 'https://mail.google.com'), isTrue);
      expect(matcher.packageLooksLikeUrl('com.example.bank', 'https://bank.example.com'), isTrue);
      expect(matcher.packageLooksLikeUrl('com.other.app', 'https://bank.example.com'), isFalse);
      expect(matcher.packageLooksLikeUrl('com.go.app', 'https://go.com'), isFalse);
    });
  });
}
