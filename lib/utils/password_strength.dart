import 'dart:math';

/// Strength levels shown to the user.
enum PasswordStrengthLevel { veryWeak, weak, fair, strong, veryStrong }

/// Estimated strength of a password.
class PasswordStrength {
  const PasswordStrength({required this.entropyBits, required this.level});

  final double entropyBits;
  final PasswordStrengthLevel level;

  /// Position of the level between 0 and 1, for a progress bar.
  double get ratio => (level.index + 1) / PasswordStrengthLevel.values.length;

  String get label {
    switch (level) {
      case PasswordStrengthLevel.veryWeak:
        return 'Très faible';
      case PasswordStrengthLevel.weak:
        return 'Faible';
      case PasswordStrengthLevel.fair:
        return 'Moyen';
      case PasswordStrengthLevel.strong:
        return 'Fort';
      case PasswordStrengthLevel.veryStrong:
        return 'Très fort';
    }
  }
}

/// Estimates the strength of a password from its length and the number of distinct
/// characters it uses, whatever those characters are: `length × log2(distinct)`.
///
/// Digits and symbols do not raise the score by themselves, so `Password123!` (12
/// characters, 11 distinct) stays average while a long passphrase or a generated
/// password made of many different characters is strong. Repeated characters add
/// length but no variety: `aaaaaaaaaaaa` stays very weak.
PasswordStrength estimatePasswordStrength(String password) {
  final characters = password.runes.toList();
  if (characters.isEmpty) {
    return const PasswordStrength(
      entropyBits: 0,
      level: PasswordStrengthLevel.veryWeak,
    );
  }

  final distinctCount = characters.toSet().length;
  final entropyBits = characters.length * (log(distinctCount) / ln2);

  return PasswordStrength(entropyBits: entropyBits, level: _levelOf(entropyBits));
}

PasswordStrengthLevel _levelOf(double entropyBits) {
  if (entropyBits < 28) {
    return PasswordStrengthLevel.veryWeak;
  }
  if (entropyBits < 40) {
    return PasswordStrengthLevel.weak;
  }
  if (entropyBits < 56) {
    return PasswordStrengthLevel.fair;
  }
  if (entropyBits < 72) {
    return PasswordStrengthLevel.strong;
  }

  return PasswordStrengthLevel.veryStrong;
}
