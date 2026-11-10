import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/data/repositories/settings/settings_repository_impl.dart';
import 'package:subrosa_app/data/repositories/settings/settings_repository_local.dart';
import 'package:subrosa_app/domain/models/settings/app_settings.dart';
import 'package:subrosa_app/domain/models/settings/password_generator_options.dart';
import 'package:subrosa_app/domain/models/themes/theme_selection.dart';

/// Provides an instance of [SettingsRepository].
final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return SettingsRepositoryImpl(local: const SettingsRepositoryLocal());
});

/// Repository interface for the preferences of the user.
abstract class SettingsRepository {
  Future<AppSettings> getAppSettings();
  Future<void> saveAppSettings(AppSettings settings);

  Future<PasswordGeneratorOptions> getPasswordGeneratorOptions();
  Future<void> savePasswordGeneratorOptions(PasswordGeneratorOptions options);

  Future<ThemeSelection> getThemeSelection();
  Future<void> saveThemeSelection(ThemeSelection selection);
}
