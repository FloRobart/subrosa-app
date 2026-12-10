import 'package:flutter_test/flutter_test.dart';
import 'package:subrosa_app/config/app_mode.dart';
import 'package:subrosa_app/domain/models/vault/vault_session.dart';
import 'package:subrosa_app/routing/router.dart';
import 'package:subrosa_app/routing/routes.dart';

void main() {
  group('redirectFor', () {
    test('waits on the splash screen while the file is looked up', () {
      expect(
        redirectFor(VaultStatus.loading, AppMode.standard, AppRoutes.home),
        AppRoutes.splash,
      );
      expect(
        redirectFor(VaultStatus.loading, AppMode.standard, AppRoutes.splash),
        isNull,
      );
    });

    test('sends to the welcome screen when no file is configured', () {
      expect(
        redirectFor(VaultStatus.missing, AppMode.standard, AppRoutes.home),
        AppRoutes.welcome,
      );
      expect(
        redirectFor(
          VaultStatus.missing,
          AppMode.standard,
          AppRoutes.createVault,
        ),
        isNull,
      );
      expect(
        redirectFor(VaultStatus.missing, AppMode.standard, AppRoutes.unlock),
        AppRoutes.welcome,
      );
    });

    test('sends to the unlock screen when the vault is locked', () {
      expect(
        redirectFor(VaultStatus.locked, AppMode.standard, AppRoutes.home),
        AppRoutes.unlock,
      );
      expect(
        redirectFor(VaultStatus.locked, AppMode.standard, AppRoutes.settings),
        AppRoutes.unlock,
      );
      expect(
        redirectFor(VaultStatus.locked, AppMode.standard, AppRoutes.unlock),
        isNull,
      );
    });

    test('leaves the entry screens once the vault is open', () {
      expect(
        redirectFor(VaultStatus.unlocked, AppMode.standard, AppRoutes.unlock),
        AppRoutes.home,
      );
      expect(
        redirectFor(VaultStatus.unlocked, AppMode.standard, AppRoutes.splash),
        AppRoutes.home,
      );
      expect(
        redirectFor(VaultStatus.unlocked, AppMode.standard, AppRoutes.settings),
        isNull,
      );
      expect(
        redirectFor(VaultStatus.unlocked, AppMode.autofill, AppRoutes.unlock),
        AppRoutes.autofill,
      );
    });

    test('opens the autofill screens in the autofill window only', () {
      expect(
        redirectFor(VaultStatus.unlocked, AppMode.autofill, AppRoutes.autofill),
        isNull,
      );
      expect(
        redirectFor(
          VaultStatus.unlocked,
          AppMode.autofill,
          AppRoutes.autofillSave,
        ),
        isNull,
      );

      expect(
        redirectFor(VaultStatus.unlocked, AppMode.standard, AppRoutes.autofill),
        AppRoutes.home,
      );
      expect(
        redirectFor(
          VaultStatus.unlocked,
          AppMode.standard,
          AppRoutes.autofillSave,
        ),
        AppRoutes.home,
      );
      expect(
        redirectFor(VaultStatus.locked, AppMode.standard, AppRoutes.autofill),
        AppRoutes.unlock,
      );
    });

    test('always allows the login screens', () {
      for (final status in VaultStatus.values) {
        expect(redirectFor(status, AppMode.standard, AppRoutes.login), isNull);
        expect(
          redirectFor(status, AppMode.standard, AppRoutes.codeEntry),
          isNull,
        );
      }
    });

    test(
      'allows the account screen without a file or once the vault is open',
      () {
        expect(
          redirectFor(VaultStatus.missing, AppMode.standard, AppRoutes.account),
          isNull,
        );
        expect(
          redirectFor(
            VaultStatus.unlocked,
            AppMode.standard,
            AppRoutes.account,
          ),
          isNull,
        );
      },
    );

    test(
      'keeps the account screen behind the unlock screen when the vault is locked',
      () {
        expect(
          redirectFor(VaultStatus.locked, AppMode.standard, AppRoutes.account),
          AppRoutes.unlock,
        );
        expect(
          redirectFor(VaultStatus.loading, AppMode.standard, AppRoutes.account),
          AppRoutes.splash,
        );
      },
    );
  });

  group('Login screens opened from the proposal of the synchronisation', () {
    test(
      'carry the request to turn the synchronisation on to the code entry',
      () {
        expect(
          AppRoutes.enablesSync(
            Uri.parse(AppRoutes.loginPath(enableSync: true)),
          ),
          isTrue,
        );
        expect(
          AppRoutes.enablesSync(
            Uri.parse(AppRoutes.codeEntryPath(enableSync: true)),
          ),
          isTrue,
        );
      },
    );

    test('stay plain login screens otherwise', () {
      expect(AppRoutes.loginPath(), AppRoutes.login);
      expect(AppRoutes.codeEntryPath(), AppRoutes.codeEntry);
      expect(AppRoutes.enablesSync(Uri.parse(AppRoutes.login)), isFalse);
    });
  });
}
