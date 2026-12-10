import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/config/constantes.dart';
import 'package:subrosa_app/domain/use_cases/settings/settings_usecase.dart';
import 'package:subrosa_app/ui/core/ui/widgets/password_strength_bar.dart';
import 'package:subrosa_app/ui/entries/view_models/password_generator_viewmodel.dart';

/// Shows the generator and returns the password chosen by the user, null when cancelled.
Future<String?> showPasswordGeneratorSheet(BuildContext context) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => const PasswordGeneratorSheet(),
  );
}

/// Random password generator with its options.
class PasswordGeneratorSheet extends ConsumerStatefulWidget {
  const PasswordGeneratorSheet({super.key});

  @override
  ConsumerState<PasswordGeneratorSheet> createState() =>
      _PasswordGeneratorSheetState();
}

class _PasswordGeneratorSheetState
    extends ConsumerState<PasswordGeneratorSheet> {
  late final PasswordGeneratorViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = PasswordGeneratorViewModel(
      settingsUseCase: ref.read(settingsUseCaseProvider),
    );
    _viewModel.load();
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        ),
        child: ListenableBuilder(
          listenable: _viewModel,
          builder: (context, _) {
            final options = _viewModel.options;

            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Générer un mot de passe',
                  style: theme.textTheme.titleLarge,
                ),

                const SizedBox(height: 16),

                /* Generated password, not selectable: the selection toolbar of the system
                   would copy it without the sensitive flag or share it */
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          _viewModel.generatedPassword,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontFamily: 'monospace',
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Régénérer',
                        onPressed: _viewModel.regenerate,
                        icon: const Icon(Icons.refresh),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 8),

                PasswordStrengthBar(password: _viewModel.generatedPassword),

                const SizedBox(height: 8),

                /* Length */
                Row(
                  children: [
                    const Text('Longueur'),
                    Expanded(
                      child: Slider(
                        value: options.length.toDouble(),
                        min: Constantes.minGeneratedPasswordLength.toDouble(),
                        max: Constantes.maxGeneratedPasswordLength.toDouble(),
                        divisions:
                            Constantes.maxGeneratedPasswordLength -
                            Constantes.minGeneratedPasswordLength,
                        label: '${options.length}',
                        onChanged: (value) => _viewModel.updateOptions(
                          options.copyWith(length: value.round()),
                        ),
                      ),
                    ),
                    SizedBox(width: 32, child: Text('${options.length}')),
                  ],
                ),

                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Majuscules (A-Z)'),
                  value: options.useUppercase,
                  onChanged: (value) => _viewModel.updateOptions(
                    options.copyWith(useUppercase: value),
                  ),
                ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Minuscules (a-z)'),
                  value: options.useLowercase,
                  onChanged: (value) => _viewModel.updateOptions(
                    options.copyWith(useLowercase: value),
                  ),
                ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Chiffres (0-9)'),
                  value: options.useDigits,
                  onChanged: (value) => _viewModel.updateOptions(
                    options.copyWith(useDigits: value),
                  ),
                ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Symboles (!@#…)'),
                  value: options.useSymbols,
                  onChanged: (value) => _viewModel.updateOptions(
                    options.copyWith(useSymbols: value),
                  ),
                ),

                const SizedBox(height: 12),

                ElevatedButton.icon(
                  onPressed: () =>
                      Navigator.of(context).pop(_viewModel.generatedPassword),
                  icon: const Icon(Icons.check),
                  label: const Text('Utiliser ce mot de passe'),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
