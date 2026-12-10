import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/data/repositories/settings/settings_repository.dart';
import 'package:subrosa_app/data/services/security/platform_channel_service.dart';
import 'package:subrosa_app/domain/models/settings/app_settings.dart';
import 'package:subrosa_app/domain/models/settings/password_generator_options.dart';
import 'package:subrosa_app/utils/password_generator.dart'
    as password_generator;

/// Provides an instance of [SettingsUseCase].
final settingsUseCaseProvider = Provider<SettingsUseCase>((ref) {
  return SettingsUseCase(
    settingsRepository: ref.read(settingsRepositoryProvider),
    platformChannel: ref.read(platformChannelServiceProvider),
  );
});

/// Preferences of the application and password generator.
class SettingsUseCase {
  SettingsUseCase({
    required this.settingsRepository,
    required this.platformChannel,
  });

  final SettingsRepository settingsRepository;
  final PlatformChannelService platformChannel;

  Future<AppSettings> getSettings() {
    return settingsRepository.getAppSettings();
  }

  /// Saves the settings and applies the ones that act on the platform.
  Future<void> updateSettings(AppSettings settings) async {
    await settingsRepository.saveAppSettings(settings);
    await platformChannel.setSecureScreen(settings.screenProtectionEnabled);
  }

  /// Applies the settings that act on the platform, at startup.
  Future<void> applyPlatformSettings() async {
    final settings = await settingsRepository.getAppSettings();
    await platformChannel.setSecureScreen(settings.screenProtectionEnabled);
  }

  Future<PasswordGeneratorOptions> getPasswordGeneratorOptions() {
    return settingsRepository.getPasswordGeneratorOptions();
  }

  Future<void> updatePasswordGeneratorOptions(
    PasswordGeneratorOptions options,
  ) {
    return settingsRepository.savePasswordGeneratorOptions(options);
  }

  String generatePassword(PasswordGeneratorOptions options) {
    return password_generator.generatePassword(options);
  }
}
