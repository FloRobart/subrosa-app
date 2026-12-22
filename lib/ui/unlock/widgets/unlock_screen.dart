import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/config/app_mode.dart';
import 'package:subrosa_app/data/services/sync/sync_state_notifier.dart';
import 'package:subrosa_app/data/services/vault/vault_session_manager.dart';
import 'package:subrosa_app/domain/models/vault/vault_exceptions.dart';
import 'package:subrosa_app/ui/core/ui/forms/password_field.dart';
import 'package:subrosa_app/ui/core/ui/forms/submit_button.dart';
import 'package:subrosa_app/ui/core/ui/utils/platform_messages.dart';
import 'package:subrosa_app/ui/core/ui/utils/vault_file_messages.dart';
import 'package:subrosa_app/ui/core/ui/widgets/app_dialogs.dart';
import 'package:subrosa_app/ui/core/ui/widgets/welcome_layout.dart';
import 'package:subrosa_app/ui/unlock/view_models/unlock_viewmodel.dart';
import 'package:subrosa_app/ui/unlock/widgets/remote_version_status.dart';

/// Screen asking the master password of the configured file.
class UnlockScreen extends ConsumerStatefulWidget {
  const UnlockScreen({super.key});

  @override
  ConsumerState<UnlockScreen> createState() => _UnlockScreenState();
}

class _UnlockScreenState extends ConsumerState<UnlockScreen> {
  final _passwordController = TextEditingController();
  bool _isSubmitting = false;
  bool _canUseBiometrics = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _prepareBiometrics());
  }

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  /// Offers the biometrics right away when they are enabled.
  Future<void> _prepareBiometrics() async {
    final available = await ref
        .read(unlockViewModelProvider)
        .canUnlockWithBiometrics();
    if (!mounted) {
      return;
    }

    setState(() => _canUseBiometrics = available);
    if (available) {
      await _unlockWithBiometrics();
    }
  }

  Future<void> _unlockWithPassword() async {
    final password = _passwordController.text;
    if (password.isEmpty) {
      return;
    }

    await _runUnlock(() => ref.read(unlockViewModelProvider).unlock(password));
  }

  Future<void> _unlockWithBiometrics() async {
    await _runUnlock(
      () => ref.read(unlockViewModelProvider).unlockWithBiometrics(),
    );
  }

  Future<void> _runUnlock(Future<void> Function() unlock) async {
    setState(() => _isSubmitting = true);
    try {
      await unlock();
    } on InvalidMasterPasswordException {
      _showError('Mot de passe incorrect.');
    } on BiometricCancelledException {
      /* The user can still type the password */
    } on BiometricKeyInvalidatedException {
      setState(() => _canUseBiometrics = false);
      _showError(
        'La biométrie de l\'appareil ou le mot de passe a changé. Déverrouillez avec le '
        'mot de passe, puis réactivez le déverrouillage biométrique dans les paramètres.',
      );
    } on Argon2UnavailableException {
      _showError(argon2UnavailableMessage);
    } on VaultOpenException {
      _showError('Ce fichier ne peut pas être ouvert.');
    } catch (error) {
      _showError('Impossible d\'ouvrir le coffre : $error');
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  void _showError(String message) {
    if (mounted) {
      showAppSnackBar(context, message, isError: true);
    }
  }

  bool get _isWeb => ref.read(appModeProvider) == AppMode.web;

  /// The web version opens another vault of the account, the applications another file.
  String get _useAnotherFileLabel {
    if (_isWeb) {
      return 'Ouvrir un autre coffre';
    }

    return 'Utiliser un autre fichier';
  }

  String _useAnotherFileMessage() {
    if (_isWeb) {
      return openAnotherVaultOnWebMessage(
        hasUnsentChanges: ref.read(syncStateProvider).hasLocalChanges,
      );
    }

    return useAnotherFileMessage(ref.read(vaultSessionProvider).file);
  }

  Future<void> _useAnotherFile() async {
    final confirmed = await showConfirmationDialog(
      context,
      title: _useAnotherFileLabel,
      message: _useAnotherFileMessage(),
      confirmLabel: 'Continuer',
    );
    if (!confirmed) {
      return;
    }

    try {
      await ref.read(unlockViewModelProvider).useAnotherFile();
    } on BiometricCancelledException {
      _showError(
        'Confirmez avec la biométrie pour utiliser un autre fichier : elle sera désactivée pour ce coffre.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fileName = ref.watch(vaultSessionProvider).file?.name ?? '';

    /* The autofill window only fills or saves an account: it never changes the vault of the device */
    final canUseAnotherFile = ref.read(appModeProvider) != AppMode.autofill;

    return WelcomeLayout(
      title: 'Déverrouiller',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            fileName,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),

          const RemoteVersionStatus(),

          const SizedBox(height: 20),

          PasswordField(
            controller: _passwordController,
            label: 'Mot de passe principal',
            autofocus: !_canUseBiometrics,
            enabled: !_isSubmitting,
            onSubmitted: (_) => _unlockWithPassword(),
          ),

          const SizedBox(height: 20),

          SubmitButton(
            onPressed: _unlockWithPassword,
            isLoading: _isSubmitting,
            label: 'Déverrouiller',
            icon: Icons.lock_open_outlined,
          ),

          if (_canUseBiometrics) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _isSubmitting ? null : _unlockWithBiometrics,
              icon: const Icon(Icons.fingerprint),
              label: const Text('Déverrouiller avec la biométrie'),
            ),
          ],

          if (canUseAnotherFile) ...[
            const SizedBox(height: 12),
            TextButton(
              onPressed: _isSubmitting ? null : _useAnotherFile,
              child: Text(_useAnotherFileLabel),
            ),
          ],
        ],
      ),
    );
  }
}
