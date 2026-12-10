import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subrosa_app/config/app_config.dart';
import 'package:subrosa_app/config/legal_links.dart';
import 'package:subrosa_app/ui/core/ui/utils/external_link_opener.dart';
import 'package:subrosa_app/ui/settings/widgets/about_section.dart';

/// Records the links instead of opening the browser of the device.
class FakeExternalLinkOpener extends ExternalLinkOpener {
  const FakeExternalLinkOpener(this.openedLinks) : super();

  final List<Uri> openedLinks;

  @override
  Future<bool> open(Uri url) async {
    openedLinks.add(url);
    return true;
  }
}

void main() {
  /// Pumps the section alone, with a fake browser. Returns the links it opened.
  Future<List<Uri>> pumpAboutSection(WidgetTester tester) async {
    final openedLinks = <Uri>[];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          externalLinkOpenerProvider.overrideWithValue(
            FakeExternalLinkOpener(openedLinks),
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(body: SingleChildScrollView(child: AboutSection())),
        ),
      ),
    );

    return openedLinks;
  }

  Future<void> tapLink(WidgetTester tester, String label) async {
    await tester.ensureVisible(find.text(label));
    await tester.tap(find.text(label));
    await tester.pump();
  }

  testWidgets('shows the version, the licence and the advanced settings link', (
    tester,
  ) async {
    AppConfig.appVersion = '0.1.0+1';
    await pumpAboutSection(tester);

    expect(find.text('Version 0.1.0+1'), findsOneWidget);
    expect(find.textContaining(LegalLinks.licenseName), findsOneWidget);
    expect(find.text('Options avancées de KeePass'), findsOneWidget);
  });

  testWidgets(
    'opens the privacy policy, the source code and the licence text',
    (tester) async {
      final openedLinks = await pumpAboutSection(tester);

      await tapLink(tester, 'Politique de confidentialité');
      await tapLink(tester, 'Code source');
      await tapLink(tester, 'Texte de la licence');

      expect(openedLinks, [
        Uri.parse(LegalLinks.privacyPolicyUrl),
        Uri.parse(LegalLinks.sourceCodeUrl),
        Uri.parse(LegalLinks.licenseTextUrl),
      ]);
    },
  );

  test('every legal link is a public https page', () {
    const links = [
      LegalLinks.privacyPolicyUrl,
      LegalLinks.sourceCodeUrl,
      LegalLinks.licenseTextUrl,
    ];

    for (final link in links) {
      final uri = Uri.parse(link);
      expect(uri.scheme, 'https', reason: link);
      expect(uri.host, isNotEmpty, reason: link);
    }
  });
}
