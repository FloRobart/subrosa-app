import 'package:flutter_test/flutter_test.dart';
import 'package:subrosa_app/domain/models/vault/vault_security_settings.dart';
import 'package:subrosa_app/domain/use_cases/vault/vault_usecase.dart';
import 'package:subrosa_app/ui/settings/view_models/advanced_settings_viewmodel.dart';

/// Gives the default security settings, the only thing the form reads when it opens.
class DefaultSettingsVaultUseCase implements VaultUseCase {
  @override
  VaultSecuritySettings getSecuritySettings() => const VaultSecuritySettings();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late AdvancedSettingsViewModel viewModel;

  setUp(() {
    viewModel = AdvancedSettingsViewModel(
      vaultUseCase: DefaultSettingsVaultUseCase(),
    );
  });

  tearDown(() {
    viewModel.dispose();
  });

  group('validateIterations', () {
    /* A database written by KeePassDX: 64 MiB and 125 iterations */
    test('accepts many iterations with a moderate memory', () {
      viewModel.memoryController.text = '64';

      expect(viewModel.validateIterations('125'), isNull);
      expect(viewModel.validateIterations('800'), isNull);
    });

    test('accepts the default settings of new vaults', () {
      expect(
        viewModel.validateIterations(viewModel.iterationsController.text),
        isNull,
      );
    });

    test('limits the iterations by the typed memory', () {
      viewModel.memoryController.text = '64';
      expect(
        viewModel.validateIterations('801'),
        'Entre 2 et 800 avec 64 Mio de mémoire',
      );

      viewModel.memoryController.text = '512';
      expect(
        viewModel.validateIterations('101'),
        'Entre 2 et 100 avec 512 Mio de mémoire',
      );
    });

    test('checks the iterations against the closest valid memory', () {
      viewModel.memoryController.text = 'beaucoup';
      expect(
        viewModel.validateIterations('1601'),
        'Entre 2 et 1600 avec 32 Mio de mémoire',
      );

      viewModel.memoryController.text = '4096';
      expect(viewModel.validateIterations('50'), isNull);
      expect(
        viewModel.validateIterations('51'),
        'Entre 2 et 50 avec 1024 Mio de mémoire',
      );
    });

    test('still asks for a whole number of at least 2 iterations', () {
      expect(viewModel.validateIterations('trois'), 'Nombre entier attendu');
      expect(viewModel.validateIterations('1'), startsWith('Entre 2 et '));
    });
  });
}
