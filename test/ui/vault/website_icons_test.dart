import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:subrosa_app/config/shared_preferences_keys.dart';
import 'package:subrosa_app/data/repositories/website_icons/website_icon_repository.dart';
import 'package:subrosa_app/domain/models/vault/entry_summary.dart';
import 'package:subrosa_app/domain/models/website_icons/website_icon.dart';
import 'package:subrosa_app/ui/core/settings/app_settings_controller.dart';
import 'package:subrosa_app/ui/core/settings/website_icons_activation.dart';
import 'package:subrosa_app/ui/vault/view_models/website_icons_viewmodel.dart';
import 'package:subrosa_app/ui/vault/widgets/entry_avatar.dart';

import '../../helpers/test_container.dart';
import '../../helpers/test_images.dart';

/// Icons known in advance, by website. Records the websites asked and the clears.
class _FakeWebsiteIconRepository implements WebsiteIconRepository {
  _FakeWebsiteIconRepository([this.icons = const {}]);

  final Map<String, WebsiteIcon> icons;
  final List<String> askedWebsites = [];
  int clearCount = 0;

  @override
  Future<WebsiteIcon?> iconOf(String website) async {
    askedWebsites.add(website);
    return icons[website];
  }

  @override
  Future<void> clear() async {
    clearCount++;
  }
}

final EntrySummary _githubEntry = EntrySummary(
  uuid: 'entry-uuid',
  title: 'GitHub',
  username: 'alice',
  url: 'https://github.com/login',
  groupUuid: 'root-uuid',
  lastModified: DateTime.utc(2026, 12, 1),
  iconIndex: 0,
);

void main() {
  Widget avatarApp(ProviderContainer container) {
    return UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        home: Scaffold(body: EntryAvatar(entry: _githubEntry)),
      ),
    );
  }

  group('EntryAvatar', () {
    testWidgets(
      'shows the first letter while the icons are off, without asking anything',
      (tester) async {
        final repository = _FakeWebsiteIconRepository();
        final container = createTestContainer(
          overrides: [
            websiteIconRepositoryProvider.overrideWithValue(repository),
          ],
        );

        await tester.pumpWidget(avatarApp(container));
        await tester.pumpAndSettle();

        expect(find.text('G'), findsOneWidget);
        expect(find.byType(Image), findsNothing);
        expect(repository.askedWebsites, isEmpty);
      },
    );

    testWidgets('shows the icon of the website once the icons are on', (
      tester,
    ) async {
      final png = await tester.runAsync(
        () => createTestPng(width: 64, height: 64, cornerRadius: 20),
      );
      final icon = WebsiteIcon(pngBytes: png!, isOpaque: false);
      final repository = _FakeWebsiteIconRepository({'github.com': icon});
      final container = createTestContainer(
        overrides: [
          websiteIconRepositoryProvider.overrideWithValue(repository),
          websiteIconsEnabledProvider.overrideWithValue(true),
        ],
      );

      await tester.pumpWidget(avatarApp(container));
      await tester.pumpAndSettle();

      expect(find.byType(Image), findsOneWidget);
      expect(find.text('G'), findsNothing);
      expect(repository.askedWebsites, ['github.com']);
    });

    testWidgets('keeps the first letter when the website has no icon', (
      tester,
    ) async {
      final container = createTestContainer(
        overrides: [
          websiteIconRepositoryProvider.overrideWithValue(
            _FakeWebsiteIconRepository(),
          ),
          websiteIconsEnabledProvider.overrideWithValue(true),
        ],
      );

      await tester.pumpWidget(avatarApp(container));
      await tester.pumpAndSettle();

      expect(find.text('G'), findsOneWidget);
    });
  });

  group('The proposal of the icons', () {
    Future<ProviderContainer> containerWithAnsweredSync({
      required bool syncAnswered,
    }) async {
      final container = createTestContainer(
        overrides: [
          websiteIconRepositoryProvider.overrideWithValue(
            _FakeWebsiteIconRepository(),
          ),
        ],
      );
      SharedPreferences.setMockInitialValues({
        SharedPreferencesKeys.syncProposalAnswered: syncAnswered,
      });
      await container.read(appSettingsProvider.future);

      return container;
    }

    test(
      'waits for the answer to the proposal of the synchronisation',
      () async {
        final container = await containerWithAnsweredSync(syncAnswered: false);

        expect(container.read(showWebsiteIconsProposalProvider), isFalse);
      },
    );

    test(
      'is shown once the synchronisation is answered, until answered itself',
      () async {
        final container = await containerWithAnsweredSync(syncAnswered: true);
        expect(container.read(showWebsiteIconsProposalProvider), isTrue);

        await container.read(websiteIconsActivationProvider).declineProposal();

        expect(container.read(showWebsiteIconsProposalProvider), isFalse);
        expect(container.read(websiteIconsEnabledProvider), isFalse);
      },
    );

    test('turning the icons off forgets the icons kept', () async {
      final repository = _FakeWebsiteIconRepository();
      final container = createTestContainer(
        overrides: [
          websiteIconRepositoryProvider.overrideWithValue(repository),
        ],
      );
      final activation = container.read(websiteIconsActivationProvider);

      await activation.setEnabled(true);
      expect(container.read(websiteIconsEnabledProvider), isTrue);
      expect(container.read(showWebsiteIconsProposalProvider), isFalse);
      expect(repository.clearCount, 0);

      await activation.setEnabled(false);
      expect(container.read(websiteIconsEnabledProvider), isFalse);
      expect(repository.clearCount, 1);
    });
  });
}
