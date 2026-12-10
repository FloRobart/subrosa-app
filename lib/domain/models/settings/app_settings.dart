import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:subrosa_app/config/constantes.dart';

part 'app_settings.freezed.dart';

/// Preferences of the user that are not part of the KeePass file.
@freezed
abstract class AppSettings with _$AppSettings {
  const factory AppSettings({
    /// Delay before locking once the application goes to the background, see [Constantes].
    @Default(Constantes.defaultLockAfterBackgroundSeconds)
    int lockAfterBackgroundSeconds,

    /// Delay before locking without any interaction, see [Constantes].
    @Default(Constantes.defaultLockAfterInactivitySeconds)
    int lockAfterInactivitySeconds,

    /// Delay before a copied secret is removed from the clipboard, 0 to keep it.
    @Default(Constantes.defaultClipboardClearSeconds) int clipboardClearSeconds,
    @Default(false) bool biometricUnlockEnabled,

    /// Hides the application in the recent apps and forbids screenshots (Android).
    @Default(true) bool screenProtectionEnabled,
    @Default(false) bool syncEnabled,

    /// True once the user answered the proposal of the synchronisation shown at the top
    /// of the vault, or turned the synchronisation on: the proposal is made only once.
    @Default(false) bool syncProposalAnswered,

    /// True once the user logged out, or chose to stay logged out after the session
    /// ended by itself: the synchronisation waits for the next login without asking
    /// for it. A session that ends by itself (token expired, or refused by the server)
    /// leaves it false, so that the vault asks the user to log in again.
    @Default(false) bool syncPausedByLogout,

    /// Shows the icon of the website of each account instead of the first letter of its
    /// title. Off until the user turns it on: each icon is asked to the website itself.
    @Default(false) bool websiteIconsEnabled,

    /// True once the user answered the proposal of the icons of the websites shown at
    /// the top of the vault, or turned them on or off in the settings.
    @Default(false) bool websiteIconsProposalAnswered,
  }) = _AppSettings;
}
