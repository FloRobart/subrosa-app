import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:subrosa_app/config/constantes.dart';
import 'package:subrosa_app/domain/models/vault/vault_exceptions.dart';
import 'package:subrosa_app/domain/models/vault/vault_security_settings.dart';
import 'package:subrosa_app/domain/use_cases/vault/vault_usecase.dart';
import 'package:subrosa_app/ui/core/themes/theme.dart';
import 'package:subrosa_app/ui/core/ui/forms/submit_button.dart';
import 'package:subrosa_app/ui/core/ui/widgets/app_dialogs.dart';
import 'package:subrosa_app/ui/core/ui/widgets/base_app.dart';
import 'package:subrosa_app/ui/core/ui/widgets/card_container.dart';
import 'package:subrosa_app/ui/settings/view_models/advanced_settings_viewmodel.dart';

/// Key derivation function and cipher of the KeePass file.
class AdvancedSettingsScreen extends ConsumerStatefulWidget {
  const AdvancedSettingsScreen({super.key});

  @override
  ConsumerState<AdvancedSettingsScreen> createState() =>
      _AdvancedSettingsScreenState();
}

class _AdvancedSettingsScreenState
    extends ConsumerState<AdvancedSettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  late final AdvancedSettingsViewModel _viewModel;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _viewModel = AdvancedSettingsViewModel(
      vaultUseCase: ref.read(vaultUseCaseProvider),
    );
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  Future<void> _apply() async {
    final formState = _formKey.currentState;
    if (formState == null || !formState.validate()) {
      return;
    }

    if (_viewModel.needsMemoryConfirmation) {
      final confirmed = await showConfirmationDialog(
        context,
        title: 'Mémoire élevée',
        message:
            'Au-delà de ${Constantes.kdfMemoryConfirmationMebibytes} Mio, un téléphone '
            'avec peu de mémoire peut ne plus réussir à ouvrir le fichier, y compris après '
            'une synchronisation. Continuer ?',
        confirmLabel: 'Continuer',
      );
      if (!confirmed || !mounted) {
        return;
      }
    }

    /* The file is re-encrypted: the master password is asked first */
    final masterPassword = await askMasterPassword(
      context,
      confirmLabel: 'Appliquer',
    );
    if (masterPassword == null || !mounted) {
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      await _viewModel.apply(masterPassword);
      if (mounted) {
        showAppSnackBar(context, 'Options appliquées au fichier.');
        context.pop();
      }
    } on InvalidMasterPasswordException {
      if (mounted) {
        showAppSnackBar(
          context,
          'Le mot de passe principal est incorrect.',
          isError: true,
        );
      }
    } catch (error) {
      if (mounted) {
        showAppSnackBar(
          context,
          'L\'application des options a échoué : $error',
          isError: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  List<Widget> _buildKdfFields() {
    if (!_viewModel.usesArgon2) {
      return [
        TextFormField(
          controller: _viewModel.aesRoundsController,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Tours de chiffrement',
            helperText: 'Recommandé : ${Constantes.defaultAesKdfRounds}',
          ),
          validator: _viewModel.validateAesRounds,
        ),
      ];
    }

    return [
      TextFormField(
        controller: _viewModel.memoryController,
        keyboardType: TextInputType.number,
        decoration: const InputDecoration(
          labelText: 'Mémoire (Mio)',
          helperText:
              'Recommandé : ${Constantes.defaultKdfMemoryMebibytes}, '
              'minimum ${Constantes.minKdfMemoryMebibytes}',
        ),
        validator: _viewModel.validateMemory,
      ),
      const SizedBox(height: 16),
      TextFormField(
        controller: _viewModel.iterationsController,
        keyboardType: TextInputType.number,
        decoration: const InputDecoration(
          labelText: 'Itérations',
          helperText: 'Recommandé : ${Constantes.defaultKdfIterations}',
        ),
        validator: _viewModel.validateIterations,
      ),
      const SizedBox(height: 16),
      TextFormField(
        controller: _viewModel.parallelismController,
        keyboardType: TextInputType.number,
        decoration: const InputDecoration(
          labelText: 'Parallélisme',
          helperText: 'Recommandé : ${Constantes.defaultKdfParallelism}',
        ),
        validator: _viewModel.validateParallelism,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return BaseApp(
      title: 'Options avancées',
      body: ListenableBuilder(
        listenable: _viewModel,
        builder: (context, _) {
          return Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                CardContainer(
                  color: AppTheme.warningColor.withValues(alpha: 0.12),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.warning_amber_outlined,
                        color: AppTheme.warningColor,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Ces options changent la façon dont le fichier est chiffré. '
                          'Des valeurs plus élevées rendent le mot de passe plus dur à '
                          'deviner, mais ralentissent l\'ouverture du coffre.',
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                DropdownButtonFormField<KeyDerivationKind>(
                  initialValue: _viewModel.keyDerivation,
                  decoration: const InputDecoration(
                    labelText: 'Dérivation de clé',
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: KeyDerivationKind.argon2id,
                      child: Text('Argon2id (recommandé)'),
                    ),
                    DropdownMenuItem(
                      value: KeyDerivationKind.argon2d,
                      child: Text('Argon2d'),
                    ),
                    DropdownMenuItem(
                      value: KeyDerivationKind.aesKdf,
                      child: Text('AES-KDF'),
                    ),
                  ],
                  onChanged: (kind) {
                    if (kind != null) {
                      _viewModel.selectKeyDerivation(kind);
                    }
                  },
                ),

                const SizedBox(height: 16),

                ..._buildKdfFields(),

                const SizedBox(height: 16),

                DropdownButtonFormField<VaultCipher>(
                  initialValue: _viewModel.cipher,
                  decoration: const InputDecoration(
                    labelText: 'Chiffrement du fichier',
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: VaultCipher.aes256,
                      child: Text('AES-256 (recommandé)'),
                    ),
                    DropdownMenuItem(
                      value: VaultCipher.chaCha20,
                      child: Text('ChaCha20'),
                    ),
                  ],
                  onChanged: (cipher) {
                    if (cipher != null) {
                      _viewModel.selectCipher(cipher);
                    }
                  },
                ),

                const SizedBox(height: 8),

                Text(
                  _viewModel.usesNativeArgon2
                      ? 'Argon2 natif disponible : ouverture rapide.'
                      : 'Argon2 natif indisponible : l\'ouverture peut être lente avec des valeurs élevées.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),

                const SizedBox(height: 24),

                SubmitButton(
                  onPressed: _apply,
                  isLoading: _isSubmitting,
                  label: 'Appliquer au fichier',
                  icon: Icons.check,
                ),

                const SizedBox(height: 8),

                TextButton(
                  onPressed: _viewModel.resetToDefaults,
                  child: const Text('Revenir aux valeurs recommandées'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
