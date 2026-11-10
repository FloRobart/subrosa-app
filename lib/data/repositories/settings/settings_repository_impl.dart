import 'package:subrosa_app/data/repositories/settings/settings_repository.dart';
import 'package:subrosa_app/data/repositories/settings/settings_repository_local.dart';
import 'package:subrosa_app/domain/models/settings/app_settings.dart';
import 'package:subrosa_app/domain/models/settings/password_generator_options.dart';
import 'package:subrosa_app/domain/models/themes/theme_selection.dart';

/// Repository of the preferences of the user, stored on the device only.
class SettingsRepositoryImpl implements SettingsRepository {
  const SettingsRepositoryImpl({required this.local});

  final SettingsRepositoryLocal local;

  @override
  Future<AppSettings> getAppSettings() => local.getAppSettings();

  @override
  Future<void> saveAppSettings(AppSettings settings) =>
      local.saveAppSettings(settings);

  @override
  Future<PasswordGeneratorOptions> getPasswordGeneratorOptions() =>
      local.getPasswordGeneratorOptions();

  @override
  Future<void> savePasswordGeneratorOptions(PasswordGeneratorOptions options) =>
      local.savePasswordGeneratorOptions(options);

  @override
  Future<ThemeSelection> getThemeSelection() => local.getThemeSelection();

  @override
  Future<void> saveThemeSelection(ThemeSelection selection) =>
      local.saveThemeSelection(selection);
}
