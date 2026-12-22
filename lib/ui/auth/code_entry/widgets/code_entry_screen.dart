import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:subrosa_app/domain/models/platform/platform_exceptions.dart';
import 'package:subrosa_app/routing/routes.dart';
import 'package:subrosa_app/ui/auth/code_entry/view_models/code_entry_viewmodel.dart';
import 'package:subrosa_app/ui/core/settings/sync_activation.dart';
import 'package:subrosa_app/ui/core/ui/utils/platform_messages.dart';
import 'package:subrosa_app/ui/core/ui/utils/sync_messages.dart';
import 'package:subrosa_app/ui/core/ui/widgets/app_dialogs.dart';
import 'package:subrosa_app/ui/core/ui/widgets/welcome_layout.dart';

/// Entry of the code received by email.
class CodeEntryScreen extends ConsumerStatefulWidget {
  const CodeEntryScreen({super.key, this.enableSyncAfterLogin = false});

  /// True when the login was started from the proposal of the synchronisation.
  final bool enableSyncAfterLogin;

  @override
  ConsumerState<CodeEntryScreen> createState() => _CodeEntryScreenState();
}

class _CodeEntryScreenState extends ConsumerState<CodeEntryScreen> {
  final _codeController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting || _codeController.text.trim().isEmpty) {
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final success = await ref
          .read(codeEntryViewModelProvider)
          .verifyCode(_codeController.text);
      if (!mounted) {
        return;
      }

      if (!success) {
        showAppSnackBar(context, 'Code incorrect ou expiré.', isError: true);
        return;
      }
      await _leaveLogin();
    } on SecureStorageUnavailableException {
      /* Linux without a keyring: the JWT has nowhere safe to go */
      if (mounted) {
        showAppSnackBar(
          context,
          secureStorageUnavailableMessage,
          isError: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  /// Once logged in, the account screen shows the synchronisation. A login started from
  /// the proposal of the synchronisation turns it on and goes back to the vault, unless
  /// the account already keeps vaults on the server: the account screen lets the user
  /// choose first. A vault locked meanwhile, while the user read the email, shows the
  /// unlock screen first: the redirections of the router take care of it.
  Future<void> _leaveLogin() async {
    if (!widget.enableSyncAfterLogin) {
      context.go(AppRoutes.account);
      return;
    }

    try {
      final answer = await ref
          .read(codeEntryViewModelProvider)
          .acceptSyncProposal();
      _leaveLoginAfter(answer);
    } on Exception {
      /* Logged in, but the server could not list the vaults: the switch of the account
         screen turns the synchronisation on once it answers */
      if (mounted) {
        showAppSnackBar(context, syncServerUnreachableMessage, isError: true);
        context.go(AppRoutes.account);
      }
    }
  }

  void _leaveLoginAfter(SyncProposalAnswer answer) {
    if (!mounted) {
      return;
    }

    switch (answer) {
      case SyncProposalAnswer.enabled:
        showAppSnackBar(context, syncEnabledMessage);
        context.go(AppRoutes.home);
      case SyncProposalAnswer.needsVaultChoice:
        showAppSnackBar(context, chooseRemoteVaultMessage);
        context.go(AppRoutes.account);
      case SyncProposalAnswer.needsLogin:
        /* A token already expired on arrival (clock of the device): the account screen
           shows the user as logged out */
        context.go(AppRoutes.account);
    }
  }

  /// Back to the login screen. After a reload of the web page, the code entry is the
  /// only screen left: the login screen is opened instead.
  void _goBack() {
    if (context.canPop()) {
      context.pop();
      return;
    }

    context.go(AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return WelcomeLayout(
      title: 'Code de connexion',
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        leading: BackButton(onPressed: _goBack),
      ),
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Saisissez le code reçu par email.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium,
          ),

          const SizedBox(height: 20),

          TextField(
            controller: _codeController,
            enabled: !_isSubmitting,
            autofocus: true,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(),
            autofillHints: const [AutofillHints.oneTimeCode],
            decoration: const InputDecoration(
              labelText: 'Code',
              prefixIcon: Icon(Icons.pin_outlined),
            ),
          ),

          const SizedBox(height: 16),

          ElevatedButton(
            onPressed: _isSubmitting ? null : _submit,
            style: ElevatedButton.styleFrom(
              minimumSize: const Size.fromHeight(50),
            ),
            child: _isSubmitting
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  )
                : const Text('Valider'),
          ),
        ],
      ),
    );
  }
}
