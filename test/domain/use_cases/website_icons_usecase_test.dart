import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:subrosa_app/data/repositories/website_icons/website_icon_repository.dart';
import 'package:subrosa_app/domain/models/vault/entry_summary.dart';
import 'package:subrosa_app/domain/models/website_icons/website_icon.dart';
import 'package:subrosa_app/domain/use_cases/website_icons/website_icons_usecase.dart';
import 'package:subrosa_app/utils/domain_matcher.dart';

import '../../helpers/test_container.dart';

/// Icons known in advance, by website. Records the websites asked.
class _FakeWebsiteIconRepository implements WebsiteIconRepository {
  _FakeWebsiteIconRepository([this.icons = const {}]);

  final Map<String, WebsiteIcon> icons;
  final List<String> askedWebsites = [];
  bool failsToRead = false;
  bool isCleared = false;

  @override
  Future<WebsiteIcon?> iconOf(String website) async {
    askedWebsites.add(website);
    if (failsToRead) {
      throw const FileSystemException('disk unreadable');
    }

    return icons[website];
  }

  @override
  Future<void> clear() async {
    isCleared = true;
  }
}

EntrySummary _entry({
  String title = 'Compte',
  String url = '',
  String? androidPackage,
}) {
  return EntrySummary(
    uuid: 'entry-uuid',
    title: title,
    username: 'alice',
    url: url,
    androidPackage: androidPackage,
    groupUuid: 'root-uuid',
    lastModified: DateTime.utc(2026, 12, 1),
    iconIndex: 0,
  );
}

void main() {
  final domainMatcher = DomainMatcher(testPublicSuffixList);
  final icon = WebsiteIcon(
    pngBytes: Uint8List.fromList([1, 2, 3]),
    isOpaque: false,
  );

  WebsiteIconsUseCase createUseCase(WebsiteIconRepository repository) {
    return WebsiteIconsUseCase(
      websiteIconRepository: repository,
      domainMatcher: domainMatcher,
    );
  }

  group('WebsiteIconsUseCase.websiteOf', () {
    final useCase = createUseCase(_FakeWebsiteIconRepository());

    test('reads the host of the address of the account first', () {
      expect(
        useCase.websiteOf(
          _entry(
            url: 'https://accounts.google.com/signin',
            title: 'github.com',
          ),
        ),
        'accounts.google.com',
      );
      expect(useCase.websiteOf(_entry(url: 'www.amazon.fr')), 'www.amazon.fr');
    });

    test('reads a title that is a domain name', () {
      expect(useCase.websiteOf(_entry(title: 'GitHub.com')), 'github.com');
      expect(
        useCase.websiteOf(_entry(title: ' www.amazon.fr ')),
        'www.amazon.fr',
      );
    });

    test('ignores the titles that are not a domain name', () {
      for (final title in [
        'alice@example.com',
        'Banque perso',
        'notes.txt',
        'v1.2',
        'https://example.com',
      ]) {
        expect(useCase.websiteOf(_entry(title: title)), isNull, reason: title);
      }
    });

    test('reads the website of the Android application', () {
      final entry = _entry(
        url: 'androidapp://com.github.android',
        androidPackage: 'com.github.android',
      );

      expect(useCase.websiteOf(entry), 'github.com');
    });

    test('names no website for a private address or an empty account', () {
      expect(
        useCase.websiteOf(_entry(url: 'https://192.168.1.1/admin')),
        isNull,
      );
      expect(useCase.websiteOf(_entry(url: 'http://nas.local:5000')), isNull);
      expect(useCase.websiteOf(_entry()), isNull);
    });
  });

  group('WebsiteIconsUseCase.iconOf', () {
    test('asks the registrable domain when the host has no icon', () async {
      final repository = _FakeWebsiteIconRepository({'example.com': icon});

      expect(
        await createUseCase(repository).iconOf('login.example.com'),
        same(icon),
      );
      expect(repository.askedWebsites, ['login.example.com', 'example.com']);
    });

    test('asks once when the host is its own registrable domain', () async {
      final repository = _FakeWebsiteIconRepository();

      expect(await createUseCase(repository).iconOf('example.com'), isNull);
      expect(repository.askedWebsites, ['example.com']);
    });

    test('gives null instead of an error', () async {
      final repository = _FakeWebsiteIconRepository()..failsToRead = true;

      expect(await createUseCase(repository).iconOf('example.com'), isNull);
    });

    test('forgetIcons empties the repository', () async {
      final repository = _FakeWebsiteIconRepository();

      await createUseCase(repository).forgetIcons();

      expect(repository.isCleared, isTrue);
    });
  });
}
