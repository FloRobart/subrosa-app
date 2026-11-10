import 'package:flutter/foundation.dart';
import 'package:subrosa_app/domain/models/settings/password_generator_options.dart';
import 'package:subrosa_app/domain/use_cases/settings/settings_usecase.dart';

/// ViewModel of the password generator sheet.
class PasswordGeneratorViewModel extends ChangeNotifier {
  PasswordGeneratorViewModel({required this.settingsUseCase});

  final SettingsUseCase settingsUseCase;

  PasswordGeneratorOptions options = const PasswordGeneratorOptions();
  String generatedPassword = '';

  /// Loads the last options used, then generates a first password.
  Future<void> load() async {
    options = await settingsUseCase.getPasswordGeneratorOptions();
    regenerate();
  }

  void regenerate() {
    generatedPassword = settingsUseCase.generatePassword(options);
    notifyListeners();
  }

  Future<void> updateOptions(PasswordGeneratorOptions newOptions) async {
    options = newOptions;
    regenerate();
    await settingsUseCase.updatePasswordGeneratorOptions(newOptions);
  }
}
