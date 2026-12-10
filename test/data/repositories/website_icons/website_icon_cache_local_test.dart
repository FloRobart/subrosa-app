import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:subrosa_app/data/repositories/website_icons/website_icon_cache_local.dart';
import 'package:subrosa_app/data/services/security/secure_storage_service.dart';
import 'package:subrosa_app/domain/models/platform/platform_exceptions.dart';
import 'package:subrosa_app/domain/models/website_icons/website_icon.dart';

import '../../../helpers/fake_services.dart';

/// A secure storage that cannot be reached, like the keyring of a Linux session that
/// has none.
class _UnavailableSecureStorage extends SecureStorageService {
  @override
  Future<String?> read(String key) async =>
      throw const SecureStorageUnavailableException('test');

  @override
  Future<void> write(String key, String value) async {
    throw const SecureStorageUnavailableException('test');
  }

  @override
  Future<void> delete(String key) async =>
      throw const SecureStorageUnavailableException('test');
}

/// True when [sequence] appears somewhere in [bytes].
bool _containsSequence(List<int> bytes, List<int> sequence) {
  for (var start = 0; start + sequence.length <= bytes.length; start++) {
    var matches = true;
    for (var index = 0; index < sequence.length && matches; index++) {
      matches = bytes[start + index] == sequence[index];
    }
    if (matches) {
      return true;
    }
  }

  return false;
}

void main() {
  late Directory temporaryDirectory;
  late Directory iconsDirectory;
  late FakeSecureStorageService secureStorage;

  final checkedAt = DateTime.utc(2026, 12, 1, 10);
  final dayAfter = Clock.fixed(checkedAt.add(const Duration(days: 1)));
  final icon = WebsiteIcon(
    pngBytes: Uint8List.fromList([137, 80, 78, 71, 13, 10, 26, 10, 42, 43]),
    isOpaque: true,
  );
  final foundLookup = WebsiteIconLookup.found(icon, checkedAt: checkedAt);

  WebsiteIconCacheLocal createCache({SecureStorageService? storage}) {
    return WebsiteIconCacheLocal(
      secureStorage: storage ?? secureStorage,
      cacheDirectory: () async => iconsDirectory,
    );
  }

  List<File> filesOfCache() =>
      iconsDirectory.listSync().whereType<File>().toList();

  setUp(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'website_icon_cache_test',
    );
    iconsDirectory = Directory(
      path.join(temporaryDirectory.path, 'website_icons'),
    );
    secureStorage = FakeSecureStorageService();
  });

  tearDown(() => temporaryDirectory.delete(recursive: true));

  group('WebsiteIconCacheLocal', () {
    test('keeps a found icon and reads it back', () async {
      final cache = createCache();
      await cache.write('github.com', foundLookup);

      final lookup = await withClock(dayAfter, () => cache.read('github.com'));
      expect(lookup?.outcome, WebsiteIconOutcome.found);
      expect(lookup?.icon?.pngBytes, icon.pngBytes);
      expect(lookup?.icon?.isOpaque, isTrue);
      expect(lookup?.checkedAt, checkedAt);

      expect(await withClock(dayAfter, () => cache.read('gitlab.com')), isNull);
    });

    test('keeps the websites without icon', () async {
      final cache = createCache();
      await cache.write(
        'example.com',
        WebsiteIconLookup.missing(checkedAt: checkedAt),
      );

      final lookup = await withClock(dayAfter, () => cache.read('example.com'));
      expect(lookup?.outcome, WebsiteIconOutcome.missing);
      expect(lookup?.icon, isNull);
    });

    test('hides the websites and their icons in the files', () async {
      await createCache().write('github.com', foundLookup);

      final file = filesOfCache().single;
      expect(path.basename(file.path), isNot(contains('github')));

      final bytes = file.readAsBytesSync();
      expect(latin1.decode(bytes), isNot(contains('github')));
      expect(_containsSequence(bytes, icon.pngBytes), isFalse);
    });

    test('forgets a lookup once its lifetime is over', () async {
      final cache = createCache();
      await cache.write(
        'down.example.com',
        WebsiteIconLookup.unreachable(checkedAt: checkedAt),
      );

      final beforeEnd = Clock.fixed(checkedAt.add(const Duration(hours: 23)));
      expect(
        await withClock(beforeEnd, () => cache.read('down.example.com')),
        isNotNull,
      );
      expect(
        await withClock(dayAfter, () => cache.read('down.example.com')),
        isNull,
      );
    });

    test('refuses a file moved to the name of another website', () async {
      final cache = createCache();
      await cache.write('github.com', foundLookup);
      final githubFile = filesOfCache().single;
      await cache.write(
        'gitlab.com',
        WebsiteIconLookup.missing(checkedAt: checkedAt),
      );
      final gitlabFile = filesOfCache().firstWhere(
        (file) => file.path != githubFile.path,
      );

      githubFile.copySync(gitlabFile.path);

      expect(await withClock(dayAfter, () => cache.read('gitlab.com')), isNull);
    });

    test('cannot read the icons once its secret is lost', () async {
      await createCache().write('github.com', foundLookup);
      secureStorage.values.clear();

      expect(
        await withClock(dayAfter, () => createCache().read('github.com')),
        isNull,
      );
      expect(filesOfCache(), isEmpty);
    });

    test('clear deletes the icons and the secret', () async {
      final cache = createCache();
      await cache.write('github.com', foundLookup);

      await cache.clear();

      expect(iconsDirectory.existsSync(), isFalse);
      expect(secureStorage.values, isEmpty);
      expect(await withClock(dayAfter, () => cache.read('github.com')), isNull);
    });

    test('writes nothing when the secure storage cannot be reached', () async {
      final cache = createCache(storage: _UnavailableSecureStorage());

      await cache.write('github.com', foundLookup);

      expect(await withClock(dayAfter, () => cache.read('github.com')), isNull);
      expect(iconsDirectory.existsSync(), isFalse);
    });
  });
}
