import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/domain/models/autofill/autofill_request.dart';
import 'package:subrosa_app/domain/use_cases/autofill/autofill_usecase.dart';
import 'package:subrosa_app/domain/use_cases/vault/group_usecase.dart';
import 'package:subrosa_app/ui/autofill/view_models/autofill_viewmodel.dart';
import 'package:subrosa_app/ui/autofill/widgets/unverified_origin_warning.dart';
import 'package:subrosa_app/ui/core/ui/forms/label_field.dart';
import 'package:subrosa_app/ui/core/ui/forms/password_field.dart';
import 'package:subrosa_app/ui/core/ui/forms/submit_button.dart';
import 'package:subrosa_app/ui/core/ui/utils/readable_padding.dart';
import 'package:subrosa_app/ui/core/ui/widgets/app_dialogs.dart';
import 'package:subrosa_app/ui/core/ui/widgets/base_app.dart';

/// Saves the credentials typed in another application as a new account.
class AutofillSaveForm extends ConsumerStatefulWidget {
  const AutofillSaveForm({super.key, required this.request});

  final AutofillRequest request;

  @override
  ConsumerState<AutofillSaveForm> createState() => _AutofillSaveFormState();
}

class _AutofillSaveFormState extends ConsumerState<AutofillSaveForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _usernameController;
  late final TextEditingController _passwordController;
  late final List<GroupPath> _groupPaths;
  late String _groupUuid;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final useCase = ref.read(autofillUseCaseProvider);
    _titleController = TextEditingController(
      text: useCase.suggestedTitle(widget.request),
    );
    _usernameController = TextEditingController(
      text: widget.request.saveUsername ?? '',
    );
    _passwordController = TextEditingController(
      text: widget.request.savePassword ?? '',
    );
    _groupPaths = ref.read(groupUseCaseProvider).getGroupPaths();
    _groupUuid = _groupPaths.first.group.uuid;
  }

  /// The request is read again once the user trusted its browser: the website is now
  /// believed, and names the account when the user typed no name yet.
  @override
  void didUpdateWidget(AutofillSaveForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_titleController.text.isEmpty) {
      _titleController.text = ref
          .read(autofillUseCaseProvider)
          .suggestedTitle(widget.request);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  /// Saves the account, sends it to the server, then locks the vault and closes the
  /// window: the plugin only sends it to the background once the save is complete.
  Future<void> _save() async {
    final formState = _formKey.currentState;
    if (formState == null || !formState.validate()) {
      return;
    }

    setState(() => _isSubmitting = true);
    final saved = await _saveCredentials();
    if (saved) {
      await sendSavedAccount(ref);
    }
    if (!mounted) {
      return;
    }
    setState(() => _isSubmitting = false);

    if (saved) {
      await closeAutofillWindow(ref);
    }
  }

  /// False when the account could not be saved: the user can try again or cancel.
  Future<bool> _saveCredentials() async {
    try {
      await ref
          .read(autofillUseCaseProvider)
          .saveCredentials(
            request: widget.request,
            title: _titleController.text,
            username: _usernameController.text,
            password: _passwordController.text,
            groupUuid: _groupUuid,
          );
      return true;
    } catch (error) {
      if (mounted) {
        showAppSnackBar(
          context,
          'L\'enregistrement a échoué : $error',
          isError: true,
        );
      }
      return false;
    }
  }

  /// Leaves without saving. Android expects no answer: it opened the window for a save
  /// without asking for a result. The back gesture is handled by the selection screen.
  Future<void> _cancel() => closeAutofillWindow(ref);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final useCase = ref.read(autofillUseCaseProvider);
    final unverifiedWebDomain = useCase.unverifiedWebDomain(widget.request);
    final unrecognisedBrowser = useCase.unrecognisedBrowser(widget.request);

    return BaseApp(
      title: 'Enregistrer ce compte ?',
      leading: IconButton(
        tooltip: 'Ne pas enregistrer',
        onPressed: _isSubmitting ? null : _cancel,
        icon: const Icon(Icons.close),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: readablePadding(context, const EdgeInsets.all(16)),
          children: [
            Text(
              'Identifiants saisis dans ${useCase.originLabel(widget.request)}',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            if (unrecognisedBrowser != null)
              UnrecognisedBrowserWarning(
                browserPackage: unrecognisedBrowser,
                onTrust: () => trustBrowserOf(
                  context,
                  ref,
                  widget.request,
                  unrecognisedBrowser,
                ),
              ),
            if (unverifiedWebDomain != null && unrecognisedBrowser == null)
              UnverifiedOriginWarning(claimedWebDomain: unverifiedWebDomain),
            const SizedBox(height: 16),
            LabelField(
              controller: _titleController,
              label: 'Nom du compte',
              icon: Icons.title,
              isRequired: true,
            ),
            const SizedBox(height: 16),
            LabelField(
              controller: _usernameController,
              label: 'Identifiant ou email',
              icon: Icons.person_outline,
            ),
            const SizedBox(height: 16),
            PasswordField(
              controller: _passwordController,
              label: 'Mot de passe',
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _groupUuid,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Dossier',
                prefixIcon: Icon(Icons.folder_outlined),
              ),
              items: [
                for (final path in _groupPaths)
                  DropdownMenuItem(
                    value: path.group.uuid,
                    child: Text(path.path, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() => _groupUuid = value);
                }
              },
            ),
            const SizedBox(height: 24),
            SubmitButton(
              onPressed: _save,
              isLoading: _isSubmitting,
              label: 'Enregistrer',
              icon: Icons.save_outlined,
            ),
          ],
        ),
      ),
    );
  }
}
