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

  /// Applies a change and saves it.
  Future<void> change(AppSettings Function(AppSettings) apply) async {
    final current = state.value ?? const AppSettings();
    final updated = apply(current);
    state = AsyncData(updated);
    await ref.read(settingsUseCaseProvider).updateSettings(updated);
  }

  /// Reloads the settings changed elsewhere (biometric unlock).
  Future<void> reload() async {
    state = AsyncData(await ref.read(settingsUseCaseProvider).getSettings());
  }
}
