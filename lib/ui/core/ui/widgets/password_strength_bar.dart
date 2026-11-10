import 'package:flutter/material.dart';
import 'package:subrosa_app/ui/core/themes/theme.dart';
import 'package:subrosa_app/utils/password_strength.dart';

/// Shows how strong a password is, as a coloured bar and a word.
class PasswordStrengthBar extends StatelessWidget {
  const PasswordStrengthBar({super.key, required this.password});

  final String password;

  Color _colorOf(PasswordStrengthLevel level) {
    switch (level) {
      case PasswordStrengthLevel.veryWeak:
      case PasswordStrengthLevel.weak:
        return AppTheme.errorColor;
      case PasswordStrengthLevel.fair:
        return AppTheme.warningColor;
      case PasswordStrengthLevel.strong:
      case PasswordStrengthLevel.veryStrong:
        return AppTheme.successColor;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (password.isEmpty) {
      return const SizedBox.shrink();
    }

    final strength = estimatePasswordStrength(password);
    final color = _colorOf(strength.level);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: strength.ratio,
            minHeight: 6,
            color: color,
            backgroundColor: theme.colorScheme.surfaceContainerHighest,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Mot de passe ${strength.label.toLowerCase()}',
          style: theme.textTheme.bodySmall?.copyWith(color: color),
        ),
      ],
    );
  }
}
