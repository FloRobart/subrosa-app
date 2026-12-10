import 'package:flutter_test/flutter_test.dart';
import 'package:subrosa_app/utils/domain_matcher.dart';
import 'package:subrosa_app/utils/public_suffix_list.dart';

import '../helpers/test_container.dart';

void main() {
  final matcher = DomainMatcher(
    PublicSuffixList.parse(
      'com\nfr\nde\nes\nio\nuk\nco.uk\ngithub.io\nherokuapp.com\ncom.es',
    ),
  );

  group('DomainMatcher', () {
    test('hostOf reads the host with or without scheme, in ASCII form', () {
      expect(
        DomainMatcher.hostOf('https://Mail.Google.com/inbox'),
        'mail.google.com',
      );
      expect(DomainMatcher.hostOf('www.exemple.fr'), 'www.exemple.fr');
      expect(
        DomainMatcher.hostOf('https://bücher.de/login'),
        'xn--bcher-kva.de',
      );
      expect(
        DomainMatcher.hostOf('https://example.com:8443/path'),
        'example.com',
      );
      expect(DomainMatcher.hostOf(''), isNull);
      expect(DomainMatcher.hostOf('androidapp://com.example'), isNull);
    });

    test('registrableDomain follows the public suffix list', () {
      expect(matcher.registrableDomain('accounts.google.com'), 'google.com');
      expect(matcher.registrableDomain('www.bbc.co.uk'), 'bbc.co.uk');
      expect(matcher.registrableDomain('example.com'), 'example.com');
      expect(matcher.registrableDomain('alice.github.io'), 'alice.github.io');
      expect(
        matcher.registrableDomain('www.alice.github.io'),
        'alice.github.io',
      );
      expect(
        matcher.registrableDomain('shop.example.com.es'),
        'example.com.es',
      );
    });

    test(
      'registrableDomain keeps a suffix, a single label or an IP address as is',
      () {
        expect(matcher.registrableDomain('github.io'), 'github.io');
        expect(matcher.registrableDomain('localhost'), 'localhost');
        expect(matcher.registrableDomain('10.0.0.1'), '10.0.0.1');
        expect(matcher.registrableDomain('::1'), '::1');
      },
    );

    test('urlMatchesDomain accepts the sub domains of the same site', () {
      expect(
        matcher.urlMatchesDomain(
          'https://mail.google.com',
          'accounts.google.com',
        ),
        isTrue,
      );
      expect(matcher.urlMatchesDomain('google.com', 'www.google.com'), isTrue);
      expect(
        matcher.urlMatchesDomain('https://google.com', 'google.fr'),
        isFalse,
      );
      expect(matcher.urlMatchesDomain('', 'google.com'), isFalse);
    });

    test(
      'urlMatchesDomain refuses the look-alike and the shared hosting sites',
      () {
        expect(
          matcher.urlMatchesDomain(
            'https://example.com',
            'example.com.evil.net',
          ),
          isFalse,
        );
        expect(
          matcher.urlMatchesDomain('https://example.com', 'evil-example.com'),
          isFalse,
        );
        expect(
          matcher.urlMatchesDomain('https://alice.github.io', 'bob.github.io'),
          isFalse,
        );
        expect(
          matcher.urlMatchesDomain(
            'https://victim.herokuapp.com',
            'attacker.herokuapp.com',
          ),
          isFalse,
        );
        expect(
          matcher.urlMatchesDomain('https://example.com.es', 'other.com.es'),
          isFalse,
        );
        expect(
          matcher.urlMatchesDomain('https://10.0.0.1', '10.9.0.1'),
          isFalse,
        );
        expect(
          matcher.urlMatchesDomain('https://10.0.0.1/admin', '10.0.0.1'),
          isTrue,
        );
      },
    );

    test(
      'urlMatchesDomain compares the internationalised hosts in both forms',
      () {
        expect(
          matcher.urlMatchesDomain('https://bücher.de', 'xn--bcher-kva.de'),
          isTrue,
        );
        expect(
          matcher.urlMatchesDomain(
            'https://xn--bcher-kva.de',
            'shop.bücher.de',
          ),
          isTrue,
        );
        expect(
          matcher.urlMatchesDomain('https://bücher.de', 'bucher.de'),
          isFalse,
        );
      },
    );

    test('androidPackageOf reads the package of an androidapp URL', () {
      expect(
        DomainMatcher.androidPackageOf('androidapp://com.example.bank'),
        'com.example.bank',
      );
      expect(
        DomainMatcher.androidPackageOf('androidapp://com.example.bank/'),
        'com.example.bank',
      );
      expect(DomainMatcher.androidPackageOf('https://example.com'), isNull);
      expect(DomainMatcher.androidPackageOf('androidapp://'), isNull);
    });
  });

  group('DomainMatcher with the bundled public suffix list', () {
    final bundledMatcher = DomainMatcher(testPublicSuffixList);

    test(
      'isPublicWebsiteHost accepts the domain names of the public Internet',
      () {
        for (final host in [
          'github.com',
          'accounts.google.com',
          'www.bbc.co.uk',
          'alice.github.io',
          'bücher.de',
          'example.com.',
        ]) {
          expect(
            bundledMatcher.isPublicWebsiteHost(host),
            isTrue,
            reason: host,
          );
        }
      },
    );

    test(
      'isPublicWebsiteHost refuses the addresses, suffixes and private networks',
      () {
        for (final host in [
          '',
          'localhost',
          '192.168.1.1',
          '::1',
          'nas.local',
          'router.lan',
          'printer.internal',
          'box.home.arpa',
          'expyuzz4wqqyqhjn.onion',
          'co.uk',
          'github.io',
        ]) {
          expect(
            bundledMatcher.isPublicWebsiteHost(host),
            isFalse,
            reason: host,
          );
        }
      },
    );

    test('websiteOfAndroidPackage reads the package name backwards', () {
      expect(
        bundledMatcher.websiteOfAndroidPackage('com.github.android'),
        'github.com',
      );
      expect(
        bundledMatcher.websiteOfAndroidPackage('org.telegram.messenger'),
        'telegram.org',
      );
      expect(
        bundledMatcher.websiteOfAndroidPackage('com.whatsapp'),
        'whatsapp.com',
      );
      expect(
        bundledMatcher.websiteOfAndroidPackage('uk.co.bbc.iplayer'),
        'bbc.co.uk',
      );
    });

    test('websiteOfAndroidPackage names no website for an unusual package', () {
      expect(
        bundledMatcher.websiteOfAndroidPackage('local.example.app'),
        isNull,
      );
      expect(bundledMatcher.websiteOfAndroidPackage('com.example_app'), isNull);
      expect(bundledMatcher.websiteOfAndroidPackage('android'), isNull);
      expect(bundledMatcher.websiteOfAndroidPackage(''), isNull);
    });
  });
}
