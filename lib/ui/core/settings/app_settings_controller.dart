import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/domain/models/settings/app_settings.dart';
import 'package:subrosa_app/domain/use_cases/settings/settings_usecase.dart';

/// Provides the settings of the application (persisted in the shared preferences).
final appSettingsProvider =
    AsyncNotifierProvider<AppSettingsController, AppSettings>(
      AppSettingsController.new,
    );

/// Settings of the application in MVVM (state + persistence).
class AppSettingsController extends AsyncNotifier<AppSettings> {
  @override
  Future<AppSettings> build() {
    return ref.read(settingsUseCaseProvider).getSettings();
  }

  /// Applies a change and saves it. The saved settings are loaded first: a change applied
  /// to the defaults would overwrite every other setting, for example when a login from
  /// the welcome screen resumes the synchronisation before any screen read the settings.
  Future<void> change(AppSettings Function(AppSettings) apply) async {
    final current = await future;
    final updated = apply(current);
    state = AsyncData(updated);
    await ref.read(settingsUseCaseProvider).updateSettings(updated);
  }

  /// Reloads the settings changed elsewhere (biometric unlock).
  Future<void> reload() async {
    state = AsyncData(await ref.read(settingsUseCaseProvider).getSettings());
  }
}
