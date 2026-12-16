import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:subrosa_app/data/repositories/website_icons/website_icon_cache_local.dart';
import 'package:subrosa_app/data/repositories/website_icons/website_icon_repository_impl.dart';
import 'package:subrosa_app/data/services/website_icons/website_icon_normalizer.dart';

import '../../../helpers/fake_services.dart';
import '../../../helpers/fake_websites.dart';
import '../../../helpers/test_images.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory temporaryDirectory;
  late Uint8List iconPng;

  WebsiteIconRepositoryImpl createRepository(
    FakeWebsites websites, {
    FakeSecureStorageService? secureStorage,
  }) {
    return WebsiteIconRepositoryImpl(
      cache: WebsiteIconCacheLocal(
        secureStorage: secureStorage ?? FakeSecureStorageService(),
        cacheDirectory: () async =>
            Directory(path.join(temporaryDirectory.path, 'icons')),
      ),
      downloader: createTestDownloader(websites),
      normalizer: const WebsiteIconNormalizer(),
    );
  }

  setUp(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'website_icon_repository_test',
    );
    iconPng = await createTestPng(width: 64, height: 64);
  });

  tearDown(() => temporaryDirectory.delete(recursive: true));

  group('WebsiteIconRepositoryImpl', () {
    test('asks the website once, then reads its icon from the cache', () async {
      final websites = FakeWebsites({
        'https://example.com/': () =>
            htmlAnswer('<link rel="icon" href="/icon.png" sizes="64x64">'),
        'https://example.com/icon.png': () => imageAnswer(iconPng),
      });
      final repository = createRepository(websites);

      final firstIcon = await repository.iconOf('example.com');
      final secondIcon = await repository.iconOf('example.com');

      expect(firstIcon?.isOpaque, isTrue);
      expect(secondIcon?.pngBytes, firstIcon?.pngBytes);
      expect(websites.requestedAddresses, [
        'https://example.com/',
        'https://example.com/icon.png',
      ]);
    });

    test('tries the next candidate when an answer is not an image', () async {
      final websites = FakeWebsites({
        'https://example.com/': () =>
            htmlAnswer('<link rel="icon" href="/broken.png">'),
        'https://example.com/broken.png': () =>
            imageAnswer(utf8.encode('<html>404</html>')),
        'https://example.com/favicon.ico': () =>
            imageAnswer(iconPng, contentType: 'image/x-icon'),
      });

      expect(await createRepository(websites).iconOf('example.com'), isNotNull);
    });

    test(
      'remembers the websites without icon and the ones out of reach',
      () async {
        final websites = FakeWebsites({
          'https://example.com/': () => htmlAnswer('<html></html>'),
          'https://example.com/favicon.ico': () => statusAnswer(404),
        });
        final repository = createRepository(websites);

        expect(await repository.iconOf('example.com'), isNull);
        expect(await repository.iconOf('unreachable.example.org'), isNull);
        websites.requests.clear();

        expect(await repository.iconOf('example.com'), isNull);
        expect(await repository.iconOf('unreachable.example.org'), isNull);
        expect(websites.requests, isEmpty);
      },
    );

    test(
      'shares one request between the accounts of the same website',
      () async {
        final websites = FakeWebsites({
          'https://example.com/': () => htmlAnswer(''),
          'https://example.com/favicon.ico': () => imageAnswer(iconPng),
        });
        final repository = createRepository(websites);

        final icons = await Future.wait([
          repository.iconOf('example.com'),
          repository.iconOf('example.com'),
        ]);

        expect(icons, everyElement(isNotNull));
        expect(websites.requestedAddresses, [
          'https://example.com/',
          'https://example.com/favicon.ico',
        ]);
      },
    );

    test('keeps nothing of a lookup that ends after a clear', () async {
      final homePageGate = Completer<void>();
      final websites = FakeWebsites({
        'https://example.com/': () async {
          await homePageGate.future;
          return htmlAnswer('');
        },
        'https://example.com/favicon.ico': () => imageAnswer(iconPng),
      });
      final repository = createRepository(websites);

      final pendingIcon = repository.iconOf('example.com');
      await pumpEventQueue();
      await repository.clear();
      homePageGate.complete();
      expect(await pendingIcon, isNotNull);

      websites.requests.clear();
      await repository.iconOf('example.com');
      expect(websites.requestedAddresses, contains('https://example.com/'));
    });

    test(
      'keeps nothing of a lookup whose cache read ends after a clear',
      () async {
        // The clear happens while the cache is still being read: on a slow machine,
        // the file system can take longer than the test above waits for
        final secureStorage = _GatedSecureStorageService();
        final websites = FakeWebsites({
          'https://example.com/': () => htmlAnswer(''),
          'https://example.com/favicon.ico': () => imageAnswer(iconPng),
        });
        final repository = createRepository(
          websites,
          secureStorage: secureStorage,
        );

        final pendingIcon = repository.iconOf('example.com');
        await pumpEventQueue();
        await repository.clear();
        secureStorage.readGate.complete();
        expect(await pendingIcon, isNotNull);

        websites.requests.clear();
        await repository.iconOf('example.com');
        expect(websites.requestedAddresses, contains('https://example.com/'));
      },
    );
  });
}

/// A secure storage whose reads wait for [readGate]: the cache of the icons, which reads
/// its secret first, is then still being read while the test goes on.
class _GatedSecureStorageService extends FakeSecureStorageService {
  final Completer<void> readGate = Completer<void>();

  @override
  Future<String?> read(String key) async {
    await readGate.future;

    return super.read(key);
  }
}
