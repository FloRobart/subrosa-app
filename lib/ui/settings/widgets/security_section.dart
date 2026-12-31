import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/config/constantes.dart';
import 'package:subrosa_app/domain/models/settings/app_settings.dart';
import 'package:subrosa_app/domain/models/vault/vault_exceptions.dart';
import 'package:subrosa_app/ui/core/settings/app_settings_controller.dart';
import 'package:subrosa_app/ui/core/ui/utils/delay_labels.dart';
import 'package:subrosa_app/ui/core/ui/widgets/app_dialogs.dart';
import 'package:subrosa_app/ui/core/ui/widgets/card_container.dart';
import 'package:subrosa_app/ui/core/ui/widgets/section_title.dart';
import 'package:subrosa_app/ui/settings/view_models/settings_viewmodel.dart';
import 'package:subrosa_app/ui/settings/widgets/change_master_password_dialog.dart';

/// Automatic lock, clipboard, biometrics, screen protection and master password.
class SecuritySection extends ConsumerWidget {
  const SecuritySection({super.key});

  Future<void> _toggleBiometrics(
    BuildContext context,
    WidgetRef ref,
    bool enable,
  ) async {
    final viewModel = ref.read(settingsViewModelProvider);
    try {
      final changed = enable
          ? await _enableBiometrics(context, viewModel)
          : await _disableBiometrics(context, viewModel);
      if (!changed) {
        return;
      }
      await ref.read(appSettingsProvider.notifier).reload();
    } on BiometricCancelledException {
      /* Nothing changed */
    } on BiometricUnavailableException {
      if (context.mounted) {
        showAppSnackBar(
          context,
          'Aucune biométrie configurée sur cet appareil.',
          isError: true,
        );
      }
    }
  }

  /// The master password is asked first: an unlocked phone in other hands must not be
  /// enough to open the vault later with a fingerprint added to the device. Returns
  /// true when enabled.
  Future<bool> _enableBiometrics(
    BuildContext context,
    SettingsViewModel viewModel,
  ) {
    return _changeBiometrics(
      context,
      confirmLabel: 'Activer',
      change: viewModel.enableBiometrics,
    );
  }

  /// The master password is asked first: an unlocked phone in other hands must not be
  /// enough to take the quick unlock away from its owner. Returns true when disabled.
  Future<bool> _disableBiometrics(
    BuildContext context,
    SettingsViewModel viewModel,
  ) {
    return _changeBiometrics(
      context,
      confirmLabel: 'Désactiver',
      change: viewModel.disableBiometrics,
    );
  }

  /// Asks the master password, then applies [change] with it. Returns false when the
  /// user cancelled or typed a wrong password.
  Future<bool> _changeBiometrics(
    BuildContext context, {
    required String confirmLabel,
    required Future<void> Function(String masterPassword) change,
  }) async {
    final masterPassword = await askMasterPassword(
      context,
      confirmLabel: confirmLabel,
    );
    if (masterPassword == null) {
      return false;
    }

    try {
      await change(masterPassword);
      return true;
    } on InvalidMasterPasswordException {
      if (context.mounted) {
        showAppSnackBar(
          context,
          'Le mot de passe principal est incorrect.',
          isError: true,
        );
      }
      return false;
    }
  }

  /// On Windows the key of the vault is only encrypted for the Windows account (DPAPI):
  /// Windows Hello guards the application, not the key itself, which any program
  /// running under the same account can read.
  String _biometricsDescription(
    SettingsViewModel viewModel, {
    required bool available,
  }) {
    if (!available) {
      return 'Aucune biométrie disponible sur cet appareil';
    }
    if (viewModel.isWindows) {
      return 'Windows Hello à la place du mot de passe principal. La clé du coffre reste '
          'lisible par les programmes lancés avec votre compte Windows.';
    }

    return 'Empreinte ou visage à la place du mot de passe principal';
  }

  Future<void> _changeMasterPassword(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final change = await showChangeMasterPasswordDialog(context);
    if (change == null) {
      return;
    }

    try {
      await ref
          .read(settingsViewModelProvider)
          .changeMasterPassword(change.currentPassword, change.newPassword);
      if (context.mounted) {
        showAppSnackBar(context, 'Mot de passe principal changé.');
      }
    } on InvalidMasterPasswordException {
      if (context.mounted) {
        showAppSnackBar(
          context,
          'Le mot de passe actuel est incorrect.',
          isError: true,
        );
      }
    } catch (error) {
      if (context.mounted) {
        showAppSnackBar(
          context,
          'Le changement a échoué : $error',
          isError: true,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings =
        ref.watch(appSettingsProvider).value ?? const AppSettings();
    final controller = ref.read(appSettingsProvider.notifier);
    final biometricsAvailable =
        ref.watch(biometricAvailabilityProvider).value ?? false;
    final viewModel = ref.read(settingsViewModelProvider);

    return CardContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionTitle(icon: Icons.security_outlined, title: 'Sécurité'),

          DropdownButtonFormField<int>(
            initialValue: settings.lockAfterBackgroundSeconds,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Verrouiller en arrière-plan',
            ),
            items: [
              for (final seconds
                  in Constantes.lockAfterBackgroundChoicesSeconds)
                DropdownMenuItem(
                  value: seconds,
                  child: Text(lockDelayLabel(seconds)),
                ),
            ],
            onChanged: (seconds) {
              if (seconds != null) {
                controller.change(
                  (current) =>
                      current.copyWith(lockAfterBackgroundSeconds: seconds),
                );
              }
            },
          ),

          const SizedBox(height: 12),

          DropdownButtonFormField<int>(
            initialValue: settings.lockAfterInactivitySeconds,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Verrouiller sans activité',
            ),
            items: [
              for (final seconds
                  in Constantes.lockAfterInactivityChoicesSeconds)
                DropdownMenuItem(
                  value: seconds,
                  child: Text(lockDelayLabel(seconds)),
                ),
            ],
            onChanged: (seconds) {
              if (seconds != null) {
                controller.change(
                  (current) =>
                      current.copyWith(lockAfterInactivitySeconds: seconds),
                );
              }
            },
          ),

          const SizedBox(height: 12),

          DropdownButtonFormField<int>(
            initialValue: settings.clipboardClearSeconds,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Effacer le presse-papiers',
            ),
            items: [
              for (final seconds in Constantes.clipboardClearChoicesSeconds)
                DropdownMenuItem(
                  value: seconds,
                  child: Text(clipboardDelayLabel(seconds)),
                ),
            ],
            onChanged: (seconds) {
              if (seconds != null) {
                controller.change(
                  (current) => current.copyWith(clipboardClearSeconds: seconds),
                );
              }
            },
          ),

          const SizedBox(height: 8),

          /* A browser gives no access to the biometrics of the device */
          if (!viewModel.isWeb)
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Déverrouillage biométrique'),
              subtitle: Text(
                _biometricsDescription(
                  viewModel,
                  available: biometricsAvailable,
                ),
              ),
              value: settings.biometricUnlockEnabled,
              onChanged: biometricsAvailable
                  ? (enable) => _toggleBiometrics(context, ref, enable)
                  : null,
            ),

          if (viewModel.isAndroid)
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Protection de l\'écran'),
              subtitle: const Text(
                'Interdit les captures et masque l\'application dans les applications récentes',
              ),
              value: settings.screenProtectionEnabled,
              onChanged: (enable) => controller.change(
                (current) => current.copyWith(screenProtectionEnabled: enable),
              ),
            ),

          const SizedBox(height: 8),

          OutlinedButton.icon(
            onPressed: () => _changeMasterPassword(context, ref),
            icon: const Icon(Icons.password_outlined),
            label: const Text('Changer le mot de passe principal'),
          ),
        ],
      ),
    );
  }
}
