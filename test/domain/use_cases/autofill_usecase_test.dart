import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subrosa_app/data/repositories/autofill/trusted_browsers_local.dart';
import 'package:subrosa_app/data/services/autofill/autofill_bridge.dart';
import 'package:subrosa_app/data/services/autofill/browser_identity_service.dart';
import 'package:subrosa_app/data/services/vault/vault_session_manager.dart';
import 'package:subrosa_app/domain/models/autofill/autofill_request.dart';
import 'package:subrosa_app/domain/models/vault/entry_draft.dart';
import 'package:subrosa_app/domain/use_cases/autofill/autofill_usecase.dart';
import 'package:subrosa_app/domain/use_cases/vault/entry_usecase.dart';
import 'package:subrosa_app/domain/use_cases/vault/vault_usecase.dart';

import '../../helpers/fake_autofill.dart';
import '../../helpers/test_container.dart';

void main() {
  late ProviderContainer container;
  late FakeAutofillBridge bridge;
  late FakeInstalledApplications installedApplications;

  const chromeCertificate = 'certificate-of-the-real-chrome';
  const otherCertificate = 'certificate-of-another-developer';

  /* A browser known by the plugin: the website it shows is what the user sees in the
     address bar, and the plugin marks it as verified */
  const browserRequest = AutofillRequest(
    appId: 'com.android.chrome',
    appIdTrusted: true,
    webDomain: 'login.bank.example.com',
    webDomainVerified: true,
    isWebOrigin: true,
  );

  /* An application that Android verified as the owner of the website */
  const verifiedApplicationRequest = AutofillRequest(
    appId: 'com.bank.app',
    appIdTrusted: true,
    webDomain: 'bank.example.com',
    webDomainVerified: true,
    isWebOrigin: true,
  );

  /* Any other application can claim any website */
  const impostorRequest = AutofillRequest(
    appId: 'com.evil.app',
    appIdTrusted: true,
    webDomain: 'bank.example.com',
    webDomainVerified: false,
    isWebOrigin: true,
  );

  setUp(() async {
    bridge = FakeAutofillBridge();
    installedApplications = FakeInstalledApplications();
    container = createTestContainer(
      overrides: [
        autofillBridgeProvider.overrideWithValue(bridge),
        browserIdentityServiceProvider.overrideWithValue(
          BrowserIdentityService(
            platform: installedApplications,
            trustedBrowsers: const TrustedBrowsersLocal(),
            knownCertificates: const {
              'com.android.chrome': [chromeCertificate],
            },
          ),
        ),
      ],
    );
    await container
        .read(vaultUseCaseProvider)
        .createVault(
          masterPassword: 'correct horse battery staple',
          security: fastSecurity,
        );
    final entries = container.read(entryUseCaseProvider);
    final root = entries.getGroupContent(null).group.uuid;
    for (final (title, url) in [
      ('Banque', 'https://bank.example.com'),
      ('Evil app', 'androidapp://com.evil.app'),
      ('Alice pages', 'https://alice.github.io'),
    ]) {
      await entries.createEntry(
        EntryDraft(
          title: title,
          username: 'me',
          password: 'secret',
          url: url,
          notes: '',
          groupUuid: root,
        ),
      );
    }
  });

  AutofillUseCase useCase() => container.read(autofillUseCaseProvider);

  List<String> titlesOf(AutofillRequest request) {
    return useCase().findMatches(request).map((entry) => entry.title).toList();
  }

  group('AutofillUseCase', () {
    test('trusts the website shown by a browser or verified by Android', () {
      expect(useCase().isOriginTrusted(browserRequest), isTrue);
      expect(useCase().isOriginTrusted(verifiedApplicationRequest), isTrue);
      expect(titlesOf(browserRequest), ['Banque']);
      expect(titlesOf(verifiedApplicationRequest), ['Banque']);
      expect(useCase().originLabel(browserRequest), 'login.bank.example.com');
      expect(useCase().unverifiedWebDomain(browserRequest), isNull);
    });

    test(
      'ignores the website claimed by an application Android could not verify',
      () {
        expect(useCase().isOriginTrusted(impostorRequest), isFalse);
        expect(
          useCase().unverifiedWebDomain(impostorRequest),
          'bank.example.com',
        );
        expect(useCase().originLabel(impostorRequest), 'com.evil.app');
        expect(titlesOf(impostorRequest), ['Evil app']);
      },
    );

    /* Android counts as a "browser" any application able to open a web link: such an
       application gets no verified domain from the plugin unless it is a known browser */
    test('does not trust an application only because it opens web links', () {
      const linkHandlerRequest = AutofillRequest(
        appId: 'com.evil.browser',
        appIdTrusted: true,
        webDomain: 'bank.example.com',
        webDomainVerified: false,
        isWebOrigin: true,
      );

      expect(useCase().isOriginTrusted(linkHandlerRequest), isFalse);
      expect(titlesOf(linkHandlerRequest), isEmpty);
    });

    test(
      'never proposes an account because the package name looks like its site',
      () {
        /* "example" is the name of the site of the bank account (bank.example.com) */
        const lookalikeRequest = AutofillRequest(
          appId: 'com.example.rewards',
          appIdTrusted: true,
          webDomainVerified: false,
          isWebOrigin: false,
        );

        expect(titlesOf(lookalikeRequest), isEmpty);
      },
    );

    test('ignores a package name that Android did not identify', () {
      const unidentifiedRequest = AutofillRequest(
        appId: 'com.evil.app',
        appIdTrusted: false,
        webDomainVerified: false,
        isWebOrigin: false,
      );

      expect(titlesOf(unidentifiedRequest), isEmpty);
      expect(useCase().originLabel(unidentifiedRequest), 'cette application');
      expect(useCase().suggestedUrl(unidentifiedRequest), '');
    });

    test(
      'saves the credentials typed in an unverified application under its package',
      () {
        expect(
          useCase().suggestedUrl(impostorRequest),
          'androidapp://com.evil.app',
        );
        expect(useCase().suggestedTitle(impostorRequest), 'app');
        expect(
          useCase().suggestedUrl(browserRequest),
          'https://login.bank.example.com',
        );
        expect(useCase().suggestedTitle(browserRequest), 'example.com');
      },
    );

    group('Browser recognised by its signature', () {
      /* What the plugin sends for an application whose package name is in its list of
         browsers: the website is marked as verified on the name alone */
      AutofillRequest requestOfBrowser(String packageName) {
        return AutofillRequest(
          appId: packageName,
          appIdTrusted: true,
          webDomain: 'bank.example.com',
          webScheme: 'https',
          webDomainVerified: true,
          isWebOrigin: true,
          appIsBrowser: true,
        );
      }

      Future<AutofillRequest> readRequestOf(String packageName) async {
        bridge.request = requestOfBrowser(packageName);
        return (await useCase().readRequest())!;
      }

      test(
        'believes the website shown by a browser whose signature is known',
        () async {
          installedApplications.certificates['com.android.chrome'] = {
            chromeCertificate,
          };

          final request = await readRequestOf('com.android.chrome');

          expect(useCase().isOriginTrusted(request), isTrue);
          expect(useCase().unrecognisedBrowser(request), isNull);
          expect(titlesOf(request), ['Banque']);
        },
      );

      test(
        'does not believe an application that only took the name of a browser',
        () async {
          installedApplications.certificates['com.android.chrome'] = {
            otherCertificate,
          };

          final request = await readRequestOf('com.android.chrome');

          expect(useCase().isOriginTrusted(request), isFalse);
          expect(useCase().unrecognisedBrowser(request), 'com.android.chrome');
          expect(titlesOf(request), isEmpty);
          expect(
            useCase().suggestedUrl(request),
            '',
            reason: 'no account is linked to a browser',
          );
        },
      );

      test(
        'does not believe a browser whose signature Android does not report',
        () async {
          final request = await readRequestOf('com.android.chrome');

          expect(useCase().isOriginTrusted(request), isFalse);
          expect(await useCase().trustBrowser(request), isFalse);
        },
      );

      test(
        'believes a browser the user trusted, as long as its signature stays the same',
        () async {
          const fennec = 'org.mozilla.fennec_fdroid';
          installedApplications.certificates[fennec] = {otherCertificate};
          final unknown = await readRequestOf(fennec);
          expect(useCase().unrecognisedBrowser(unknown), fennec);

          expect(await useCase().trustBrowser(unknown), isTrue);
          final trusted = await readRequestOf(fennec);
          expect(useCase().isOriginTrusted(trusted), isTrue);
          expect(titlesOf(trusted), ['Banque']);

          /* The browser is uninstalled, and another application takes its name */
          installedApplications.certificates[fennec] = {
            'certificate-of-an-impostor',
          };
          final impostor = await readRequestOf(fennec);
          expect(useCase().isOriginTrusted(impostor), isFalse);
        },
      );

      test('never links an account to the package of a browser', () async {
        final entries = container.read(entryUseCaseProvider);
        final root = entries.getGroupContent(null).group.uuid;
        await entries.createEntry(
          EntryDraft(
            title: 'Linked to the browser',
            username: 'me',
            password: 'secret',
            url: 'androidapp://com.android.chrome',
            notes: '',
            groupUuid: root,
          ),
        );
        installedApplications.certificates['com.android.chrome'] = {
          otherCertificate,
        };

        final request = await readRequestOf('com.android.chrome');

        expect(titlesOf(request), isEmpty);
      });
    });

    group('Unencrypted page', () {
      const httpRequest = AutofillRequest(
        appId: 'com.android.chrome',
        appIdTrusted: true,
        webDomain: 'bank.example.com',
        webScheme: 'http',
        webDomainVerified: true,
        isWebOrigin: true,
      );

      test(
        'asks before sending to an http page a password saved for the https site',
        () {
          final bank = useCase().findMatches(httpRequest).single;

          expect(useCase().sendsPasswordInClear(httpRequest, bank), isTrue);
          expect(useCase().sendsPasswordInClear(browserRequest, bank), isFalse);
        },
      );

      test(
        'fills without asking an account saved for the http page itself',
        () async {
          final entries = container.read(entryUseCaseProvider);
          final root = entries.getGroupContent(null).group.uuid;
          final router = await entries.createEntry(
            EntryDraft(
              title: 'Routeur',
              username: 'admin',
              password: 'secret',
              url: 'http://bank.example.com',
              notes: '',
              groupUuid: root,
            ),
          );
          final summary = entries.getAllEntries().singleWhere(
            (entry) => entry.uuid == router.uuid,
          );

          expect(useCase().sendsPasswordInClear(httpRequest, summary), isFalse);
        },
      );

      test(
        'saves an account typed in an http page with the scheme of the page',
        () {
          expect(
            useCase().suggestedUrl(httpRequest),
            'http://bank.example.com',
          );
        },
      );
    });

    test('never proposes an account whose expiry date is past', () async {
      final entries = container.read(entryUseCaseProvider);
      final bank = entries.getAllEntries().singleWhere(
        (entry) => entry.title == 'Banque',
      );
      final kdbxEntry = container
          .read(vaultSessionProvider.notifier)
          .openVault
          .findEntry(bank.uuid)!;
      kdbxEntry.times.expires.set(true);
      kdbxEntry.times.expiryTime.set(DateTime.utc(2020, 1, 1));

      const request = AutofillRequest(
        appId: 'com.android.chrome',
        appIdTrusted: true,
        webDomain: 'bank.example.com',
        webDomainVerified: true,
        isWebOrigin: true,
      );
      expect(titlesOf(request), isEmpty);

      kdbxEntry.times.expiryTime.set(DateTime.utc(2999, 1, 1));
      expect(titlesOf(request), ['Banque']);
    });

    test('does not offer the account of another tenant of a shared host', () {
      const otherTenant = AutofillRequest(
        appId: 'com.android.chrome',
        appIdTrusted: true,
        webDomain: 'bob.github.io',
        webDomainVerified: true,
        isWebOrigin: true,
      );

      expect(titlesOf(otherTenant), isEmpty);
      expect(titlesOf(otherTenant.copyWith(webDomain: 'www.alice.github.io')), [
        'Alice pages',
      ]);
    });
  });
}
