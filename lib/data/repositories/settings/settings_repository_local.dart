import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:subrosa_app/config/shared_preferences_keys.dart';
import 'package:subrosa_app/domain/models/settings/app_settings.dart';
import 'package:subrosa_app/domain/models/settings/password_generator_options.dart';
import 'package:subrosa_app/domain/models/themes/theme_selection.dart';

/// Preferences of the user stored in the shared preferences of the device.
class SettingsRepositoryLocal {
  const SettingsRepositoryLocal();

  /*==============*/
  /* APP SETTINGS */
  /*==============*/
  Future<AppSettings> getAppSettings() async {
    final sharedPreferences = await SharedPreferences.getInstance();
    const defaults = AppSettings();

    return AppSettings(
      lockAfterBackgroundSeconds:
          sharedPreferences.getInt(
            SharedPreferencesKeys.lockAfterBackgroundSeconds,
          ) ??
          defaults.lockAfterBackgroundSeconds,
      lockAfterInactivitySeconds:
          sharedPreferences.getInt(
            SharedPreferencesKeys.lockAfterInactivitySeconds,
          ) ??
          defaults.lockAfterInactivitySeconds,
      clipboardClearSeconds:
          sharedPreferences.getInt(
            SharedPreferencesKeys.clipboardClearSeconds,
          ) ??
          defaults.clipboardClearSeconds,
      biometricUnlockEnabled:
          sharedPreferences.getBool(
            SharedPreferencesKeys.biometricUnlockEnabled,
          ) ??
          defaults.biometricUnlockEnabled,
      screenProtectionEnabled:
          sharedPreferences.getBool(
            SharedPreferencesKeys.screenProtectionEnabled,
          ) ??
          defaults.screenProtectionEnabled,
      syncEnabled:
          sharedPreferences.getBool(SharedPreferencesKeys.syncEnabled) ??
          defaults.syncEnabled,
      syncProposalAnswered:
          sharedPreferences.getBool(
            SharedPreferencesKeys.syncProposalAnswered,
          ) ??
          defaults.syncProposalAnswered,
      syncPausedByLogout:
          sharedPreferences.getBool(SharedPreferencesKeys.syncPausedByLogout) ??
          defaults.syncPausedByLogout,
      websiteIconsEnabled:
          sharedPreferences.getBool(
            SharedPreferencesKeys.websiteIconsEnabled,
          ) ??
          defaults.websiteIconsEnabled,
      websiteIconsProposalAnswered:
          sharedPreferences.getBool(
            SharedPreferencesKeys.websiteIconsProposalAnswered,
          ) ??
          defaults.websiteIconsProposalAnswered,
    );
  }

  Future<void> saveAppSettings(AppSettings settings) async {
    final sharedPreferences = await SharedPreferences.getInstance();
    await sharedPreferences.setInt(
      SharedPreferencesKeys.lockAfterBackgroundSeconds,
      settings.lockAfterBackgroundSeconds,
    );
    await sharedPreferences.setInt(
      SharedPreferencesKeys.lockAfterInactivitySeconds,
      settings.lockAfterInactivitySeconds,
    );
    await sharedPreferences.setInt(
      SharedPreferencesKeys.clipboardClearSeconds,
      settings.clipboardClearSeconds,
    );
    await sharedPreferences.setBool(
      SharedPreferencesKeys.biometricUnlockEnabled,
      settings.biometricUnlockEnabled,
    );
    await sharedPreferences.setBool(
      SharedPreferencesKeys.screenProtectionEnabled,
      settings.screenProtectionEnabled,
    );
    await sharedPreferences.setBool(
      SharedPreferencesKeys.syncEnabled,
      settings.syncEnabled,
    );
    await sharedPreferences.setBool(
      SharedPreferencesKeys.syncProposalAnswered,
      settings.syncProposalAnswered,
    );
    await sharedPreferences.setBool(
      SharedPreferencesKeys.syncPausedByLogout,
      settings.syncPausedByLogout,
    );
    await sharedPreferences.setBool(
      SharedPreferencesKeys.websiteIconsEnabled,
      settings.websiteIconsEnabled,
    );
    await sharedPreferences.setBool(
      SharedPreferencesKeys.websiteIconsProposalAnswered,
      settings.websiteIconsProposalAnswered,
    );
  }

  /*====================*/
  /* PASSWORD GENERATOR */
  /*====================*/
  Future<PasswordGeneratorOptions> getPasswordGeneratorOptions() async {
    final sharedPreferences = await SharedPreferences.getInstance();
    const defaults = PasswordGeneratorOptions();

    return PasswordGeneratorOptions(
      length:
          sharedPreferences.getInt(
            SharedPreferencesKeys.generatedPasswordLength,
          ) ??
          defaults.length,
      useUppercase:
          sharedPreferences.getBool(
            SharedPreferencesKeys.generatedPasswordUppercase,
          ) ??
          defaults.useUppercase,
      useLowercase:
          sharedPreferences.getBool(
            SharedPreferencesKeys.generatedPasswordLowercase,
          ) ??
          defaults.useLowercase,
      useDigits:
          sharedPreferences.getBool(
            SharedPreferencesKeys.generatedPasswordDigits,
          ) ??
          defaults.useDigits,
      useSymbols:
          sharedPreferences.getBool(
            SharedPreferencesKeys.generatedPasswordSymbols,
          ) ??
          defaults.useSymbols,
    );
  }

  Future<void> savePasswordGeneratorOptions(
    PasswordGeneratorOptions options,
  ) async {
    final sharedPreferences = await SharedPreferences.getInstance();
    await sharedPreferences.setInt(
      SharedPreferencesKeys.generatedPasswordLength,
      options.length,
    );
    await sharedPreferences.setBool(
      SharedPreferencesKeys.generatedPasswordUppercase,
      options.useUppercase,
    );
    await sharedPreferences.setBool(
      SharedPreferencesKeys.generatedPasswordLowercase,
      options.useLowercase,
    );
    await sharedPreferences.setBool(
      SharedPreferencesKeys.generatedPasswordDigits,
      options.useDigits,
    );
    await sharedPreferences.setBool(
      SharedPreferencesKeys.generatedPasswordSymbols,
      options.useSymbols,
    );
  }

  /*=======*/
  /* THEME */
  /*=======*/
  Future<ThemeSelection> getThemeSelection() async {
    final sharedPreferences = await SharedPreferences.getInstance();
    const defaults = ThemeSelection();

    return ThemeSelection(
      mode: _themeModeFromString(
        sharedPreferences.getString(SharedPreferencesKeys.themeMode),
      ),
      lightThemeId:
          sharedPreferences.getString(SharedPreferencesKeys.lightThemeId) ??
          defaults.lightThemeId,
      darkThemeId:
          sharedPreferences.getString(SharedPreferencesKeys.darkThemeId) ??
          defaults.darkThemeId,
    );
  }

  Future<void> saveThemeSelection(ThemeSelection selection) async {
    final sharedPreferences = await SharedPreferences.getInstance();
    await sharedPreferences.setString(
      SharedPreferencesKeys.themeMode,
      selection.mode.name,
    );
    await sharedPreferences.setString(
      SharedPreferencesKeys.lightThemeId,
      selection.lightThemeId,
    );
    await sharedPreferences.setString(
      SharedPreferencesKeys.darkThemeId,
      selection.darkThemeId,
    );
  }

  ThemeMode _themeModeFromString(String? value) {
    for (final mode in ThemeMode.values) {
      if (mode.name == value) {
        return mode;
      }
    }

    return ThemeMode.system;
  }
}
