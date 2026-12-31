import 'package:flutter/material.dart';
import 'package:subrosa_app/ui/core/themes/status_colors.dart';
import 'package:subrosa_app/utils/password_strength.dart';

/// Shows how strong a password is, as a coloured bar and a word, with what makes it
/// easy to guess while it is not strong.
class PasswordStrengthBar extends StatelessWidget {
  const PasswordStrengthBar({super.key, required this.password});

  final String password;

  Color _colorOf(BuildContext context, PasswordStrengthLevel level) {
    switch (level) {
      case PasswordStrengthLevel.veryWeak:
      case PasswordStrengthLevel.weak:
        return Theme.of(context).colorScheme.error;
      case PasswordStrengthLevel.fair:
        return StatusColors.of(context).warning;
      case PasswordStrengthLevel.strong:
      case PasswordStrengthLevel.veryStrong:
        return StatusColors.of(context).success;
    }
  }

  String _description(PasswordStrength strength) {
    final description = 'Mot de passe ${strength.label.toLowerCase()}';
    final weakness = strength.weaknessLabel;
    final isStrong = strength.level.index >= PasswordStrengthLevel.strong.index;
    if (weakness == null || isStrong) {
      return description;
    }

    return '$description : il $weakness';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (password.isEmpty) {
      return const SizedBox.shrink();
    }

    final strength = estimatePasswordStrength(password);
    final color = _colorOf(context, strength.level);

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
          _description(strength),
          style: theme.textTheme.bodySmall?.copyWith(color: color),
        ),
      ],
    );
  }
}
