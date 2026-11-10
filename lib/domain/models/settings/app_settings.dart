import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:subrosa_app/config/constantes.dart';

part 'app_settings.freezed.dart';

/// Preferences of the user that are not part of the KeePass file.
@freezed
abstract class AppSettings with _$AppSettings {
  const factory AppSettings({
    /// Delay before locking once the application goes to the background, see [Constantes].
    @Default(Constantes.defaultLockAfterBackgroundSeconds) int lockAfterBackgroundSeconds,

    /// Delay before locking without any interaction, see [Constantes].
    @Default(Constantes.defaultLockAfterInactivitySeconds) int lockAfterInactivitySeconds,

    /// Delay before a copied secret is removed from the clipboard, 0 to keep it.
    @Default(Constantes.defaultClipboardClearSeconds) int clipboardClearSeconds,
    @Default(false) bool biometricUnlockEnabled,

    /// Hides the application in the recent apps and forbids screenshots (Android).
    @Default(true) bool screenProtectionEnabled,
    @Default(false) bool syncEnabled,
  }) = _AppSettings;
}
