import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:subrosa_app/utils/public_suffix_list.dart';

void main() {
  group('PublicSuffixList with a small inline list', () {
    final list = PublicSuffixList.parse('''
// A comment line, followed by a blank line

com
co.uk
*.ck
!www.ck
github.io
com.es
''');

    test('parse ignores comments and blank lines', () {
      expect(list.ruleCount, 6);
    });

    test('registrableDomain keeps one label after an exact rule', () {
      expect(list.registrableDomain('login.example.com'), 'example.com');
      expect(list.registrableDomain('www.bbc.co.uk'), 'bbc.co.uk');
      expect(list.registrableDomain('example.com.es'), 'example.com.es');
    });

    test('registrableDomain treats a private suffix like a public one', () {
      expect(list.registrableDomain('alice.github.io'), 'alice.github.io');
      expect(list.registrableDomain('bob.github.io'), 'bob.github.io');
    });

    test('registrableDomain is null for a host that is a public suffix', () {
      expect(list.registrableDomain('github.io'), isNull);
      expect(list.registrableDomain('com'), isNull);
      expect(list.registrableDomain('co.uk'), isNull);
    });

    test('registrableDomain is null for a single label host', () {
      expect(list.registrableDomain('localhost'), isNull);
    });

    test('a wildcard rule matches one more label', () {
      expect(list.publicSuffix('foo.bar.ck'), 'bar.ck');
      expect(list.registrableDomain('foo.bar.ck'), 'foo.bar.ck');
      expect(list.registrableDomain('bar.ck'), isNull);
    });

    test('an exception rule beats the wildcard rule', () {
      expect(list.publicSuffix('www.ck'), 'ck');
      expect(list.registrableDomain('www.ck'), 'www.ck');
      expect(list.registrableDomain('foo.www.ck'), 'www.ck');
    });

    test('the default rule applies to an unknown suffix', () {
      expect(list.publicSuffix('unknown.tld'), 'tld');
      expect(list.registrableDomain('unknown.tld'), 'unknown.tld');
      expect(list.registrableDomain('deep.unknown.tld'), 'unknown.tld');
    });

    test('publicSuffix picks the longest matching rule', () {
      expect(list.publicSuffix('login.example.com'), 'com');
      expect(list.publicSuffix('www.bbc.co.uk'), 'co.uk');
      expect(list.publicSuffix('alice.github.io'), 'github.io');
      expect(list.publicSuffix('github.io'), 'github.io');
      expect(list.publicSuffix('localhost'), 'localhost');
    });

    test('uppercase letters and a trailing dot are normalised', () {
      expect(list.registrableDomain('Login.Example.COM.'), 'example.com');
      expect(list.publicSuffix('WWW.BBC.CO.UK.'), 'co.uk');
      expect(list.registrableDomain('GitHub.io'), isNull);
    });
  });

  group('PublicSuffixList with the bundled asset', () {
    final list = PublicSuffixList.parse(
      File('assets/public_suffix_list.dat').readAsStringSync(),
    );

    test('the asset holds the whole list', () {
      expect(list.ruleCount, greaterThan(10000));
    });

    test('private suffixes separate the sites hosted on a platform', () {
      expect(
        list.registrableDomain('victim.herokuapp.com'),
        'victim.herokuapp.com',
      );
      expect(list.registrableDomain('alice.github.io'), 'alice.github.io');
    });

    test('registrableDomain follows the ICANN rules', () {
      expect(list.registrableDomain('accounts.google.com'), 'google.com');
      expect(list.registrableDomain('www.impots.gouv.fr'), 'impots.gouv.fr');
      expect(list.registrableDomain('example.co.jp'), 'example.co.jp');
    });

    test('wildcard and exception rules of the real list', () {
      expect(list.registrableDomain('city.kawasaki.jp'), 'city.kawasaki.jp');
      expect(
        list.registrableDomain('foo.bar.kawasaki.jp'),
        'foo.bar.kawasaki.jp',
      );
      expect(list.registrableDomain('www.ck'), 'www.ck');
    });
  });
}
