import 'package:flutter_test/flutter_test.dart';
import 'package:subrosa_app/data/services/auth/auth_manager.dart';
import 'package:subrosa_app/domain/models/vault/vault_session.dart';
import 'package:subrosa_app/routing/routes.dart';
import 'package:subrosa_app/routing/web_redirect.dart';

void main() {
  group('redirectForWeb', () {
    test('waits on the splash screen while the login is looked up', () {
      expect(
        redirectForWeb(
          AuthStatus.unknown,
          VaultStatus.missing,
          AppRoutes.vaults,
        ),
        AppRoutes.splash,
      );
      expect(
        redirectForWeb(
          AuthStatus.unknown,
          VaultStatus.missing,
          AppRoutes.splash,
        ),
        isNull,
      );
    });

    test('asks for the login before anything else', () {
      const lockedOut = [
        AppRoutes.splash,
        AppRoutes.welcome,
        AppRoutes.vaults,
        AppRoutes.unlock,
        AppRoutes.home,
      ];
      for (final location in lockedOut) {
        expect(
          redirectForWeb(
            AuthStatus.unauthenticated,
            VaultStatus.missing,
            location,
          ),
          AppRoutes.login,
          reason: location,
        );
      }

      expect(
        redirectForWeb(
          AuthStatus.unauthenticated,
          VaultStatus.missing,
          AppRoutes.login,
        ),
        isNull,
      );
      expect(
        redirectForWeb(
          AuthStatus.unauthenticated,
          VaultStatus.missing,
          AppRoutes.codeEntry,
        ),
        isNull,
      );
    });

    test('hides an open vault as soon as the login ends', () {
      expect(
        redirectForWeb(
          AuthStatus.unauthenticated,
          VaultStatus.unlocked,
          AppRoutes.home,
        ),
        AppRoutes.login,
      );
    });

    test('waits on the splash screen while the vault is looked up', () {
      expect(
        redirectForWeb(
          AuthStatus.authenticated,
          VaultStatus.loading,
          AppRoutes.login,
        ),
        AppRoutes.splash,
      );
    });

    test('lists the vaults of the account while none is open in the page', () {
      expect(
        redirectForWeb(
          AuthStatus.authenticated,
          VaultStatus.missing,
          AppRoutes.login,
        ),
        AppRoutes.vaults,
      );
      expect(
        redirectForWeb(
          AuthStatus.authenticated,
          VaultStatus.missing,
          AppRoutes.welcome,
        ),
        AppRoutes.vaults,
      );
      expect(
        redirectForWeb(
          AuthStatus.authenticated,
          VaultStatus.missing,
          AppRoutes.vaults,
        ),
        isNull,
      );
      expect(
        redirectForWeb(
          AuthStatus.authenticated,
          VaultStatus.missing,
          AppRoutes.createVault,
        ),
        isNull,
      );
    });

    test('asks for the master password of the downloaded vault', () {
      expect(
        redirectForWeb(
          AuthStatus.authenticated,
          VaultStatus.locked,
          AppRoutes.home,
        ),
        AppRoutes.unlock,
      );
      expect(
        redirectForWeb(
          AuthStatus.authenticated,
          VaultStatus.locked,
          AppRoutes.vaults,
        ),
        AppRoutes.unlock,
      );
      expect(
        redirectForWeb(
          AuthStatus.authenticated,
          VaultStatus.locked,
          AppRoutes.unlock,
        ),
        isNull,
      );
    });

    test('leaves the entry screens once the vault is open', () {
      const entryScreens = [
        AppRoutes.splash,
        AppRoutes.login,
        AppRoutes.vaults,
        AppRoutes.createVault,
        AppRoutes.unlock,
      ];
      for (final location in entryScreens) {
        expect(
          redirectForWeb(
            AuthStatus.authenticated,
            VaultStatus.unlocked,
            location,
          ),
          AppRoutes.home,
          reason: location,
        );
      }

      expect(
        redirectForWeb(
          AuthStatus.authenticated,
          VaultStatus.unlocked,
          AppRoutes.settings,
        ),
        isNull,
      );
      expect(
        redirectForWeb(
          AuthStatus.authenticated,
          VaultStatus.unlocked,
          AppRoutes.account,
        ),
        isNull,
      );
    });

    test('never shows the screens of the Android autofill', () {
      expect(
        redirectForWeb(
          AuthStatus.authenticated,
          VaultStatus.unlocked,
          AppRoutes.autofill,
        ),
        AppRoutes.home,
      );
      expect(
        redirectForWeb(
          AuthStatus.authenticated,
          VaultStatus.unlocked,
          AppRoutes.autofillSave,
        ),
        AppRoutes.home,
      );
    });
  });
}
