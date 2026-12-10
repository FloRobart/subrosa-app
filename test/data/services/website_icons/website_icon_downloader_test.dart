import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:subrosa_app/config/constantes.dart';
import 'package:subrosa_app/data/services/website_icons/website_icon_downloader.dart';

import '../../../helpers/fake_websites.dart';

void main() {
  group('WebsiteIconDownloader.iconAddressesOf', () {
    test('lists the icons of the home page, then /favicon.ico', () async {
      final websites = FakeWebsites({
        'https://example.com/': () => htmlAnswer(
          '<link rel="apple-touch-icon" href="/touch.png">'
          '<link rel="icon" href="/icon-192.png" sizes="192x192">',
        ),
      });

      final addresses = await createTestDownloader(
        websites,
      ).iconAddressesOf('example.com');

      expect(addresses.map((address) => address.toString()), [
        'https://example.com/icon-192.png',
        'https://example.com/touch.png',
        'https://example.com/favicon.ico',
      ]);
    });

    test('keeps at most a few candidates', () async {
      final links = [
        for (var index = 0; index < 10; index++)
          '<link rel="icon" href="/$index.png">',
      ];
      final websites = FakeWebsites({
        'https://example.com/': () => htmlAnswer(links.join()),
      });

      final addresses = await createTestDownloader(
        websites,
      ).iconAddressesOf('example.com');

      expect(addresses, hasLength(Constantes.websiteIconMaxCandidates));
    });

    test(
      'follows the redirections towards the HTTPS public websites',
      () async {
        final websites = FakeWebsites({
          'https://twitter.com/': () => redirectionAnswer('https://x.com/'),
          'https://x.com/': () => htmlAnswer('<html><head></head></html>'),
        });

        final addresses = await createTestDownloader(
          websites,
        ).iconAddressesOf('twitter.com');

        expect(addresses.map((address) => address.toString()), [
          'https://x.com/favicon.ico',
        ]);
      },
    );

    test(
      'refuses the redirections towards HTTP or a private network',
      () async {
        final websites = FakeWebsites({
          'https://example.com/': () =>
              redirectionAnswer('http://example.com/'),
          'https://example.org/': () =>
              redirectionAnswer('https://192.168.1.1/'),
        });
        final downloader = createTestDownloader(websites);

        expect(
          (await downloader.iconAddressesOf(
            'example.com',
          )).map((address) => address.toString()),
          ['https://example.com/favicon.ico'],
        );
        expect(
          (await downloader.iconAddressesOf(
            'example.org',
          )).map((address) => address.toString()),
          ['https://example.org/favicon.ico'],
        );
        expect(websites.requestedAddresses, [
          'https://example.com/',
          'https://example.org/',
        ]);
      },
    );

    test('still tries /favicon.ico when the home page is refused', () async {
      final websites = FakeWebsites({
        'https://example.com/': () => statusAnswer(403),
      });

      final addresses = await createTestDownloader(
        websites,
      ).iconAddressesOf('example.com');

      expect(addresses.map((address) => address.toString()), [
        'https://example.com/favicon.ico',
      ]);
    });

    test('throws when the website cannot be reached', () async {
      final downloader = createTestDownloader(FakeWebsites({}));

      await expectLater(
        downloader.iconAddressesOf('example.com'),
        throwsA(isA<WebsiteUnreachableException>()),
      );
    });

    test('sends no header of the account', () async {
      final websites = FakeWebsites({
        'https://example.com/': () => htmlAnswer(''),
      });

      await createTestDownloader(websites).iconAddressesOf('example.com');

      final headers = websites.requests.single.headers.keys.map(
        (name) => name.toLowerCase(),
      );
      expect(headers, isNot(contains('authorization')));
      expect(headers, isNot(contains('cookie')));
    });
  });

  group('WebsiteIconDownloader.downloadImage', () {
    final websites = FakeWebsites({
      'https://example.com/icon.png': () => imageAnswer([1, 2, 3]),
      'https://example.com/missing.png': () => statusAnswer(404),
      'https://example.com/huge.png': () =>
          imageAnswer(Uint8List(Constantes.websiteIconMaxImageBytes + 1)),
    });
    final downloader = createTestDownloader(websites);

    test('downloads the bytes of an image', () async {
      expect(
        await downloader.downloadImage(
          Uri.parse('https://example.com/icon.png'),
        ),
        [1, 2, 3],
      );
    });

    test('reads the bytes of a data address without any request', () async {
      final bytes = await downloader.downloadImage(
        Uri.parse('data:image/png;base64,AQID'),
      );

      expect(bytes, [1, 2, 3]);
    });

    test(
      'gives null for an error, a too large answer or a website out of reach',
      () async {
        for (final address in [
          'https://example.com/missing.png',
          'https://example.com/huge.png',
          'https://unknown.example.com/icon.png',
          'http://example.com/icon.png',
        ]) {
          expect(
            await downloader.downloadImage(Uri.parse(address)),
            isNull,
            reason: address,
          );
        }
      },
    );
  });
}
