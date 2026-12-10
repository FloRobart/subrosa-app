import 'dart:math';

import 'package:subrosa_app/utils/password_strength/date_patterns.dart';
import 'package:subrosa_app/utils/password_strength/fewest_guesses_search.dart';
import 'package:subrosa_app/utils/password_strength/keyboard_patterns.dart';
import 'package:subrosa_app/utils/password_strength/password_pattern.dart';
import 'package:subrosa_app/utils/password_strength/repetition_patterns.dart';
import 'package:subrosa_app/utils/password_strength/sequence_patterns.dart';
import 'package:subrosa_app/utils/password_strength/word_patterns.dart';

export 'package:subrosa_app/utils/password_strength/password_pattern.dart'
    show PasswordPatternKind;

/// Strength levels shown to the user.
enum PasswordStrengthLevel { veryWeak, weak, fair, strong, veryStrong }

/* Powers of ten of guesses under which a password gets each level. The file of a vault
   is protected by a slow key derivation: an attacker who stole it tries a few thousand
   passwords per second and per graphics card, so 10^8 guesses take about a day */
const double _veryWeakBelowGuessesLog10 = 6;
const double _weakBelowGuessesLog10 = 8;
const double _fairBelowGuessesLog10 = 10;
const double _strongBelowGuessesLog10 = 12;

/* Only the start of a very long password is analysed: the analysis grows faster than
   the length, and a password of this length is very strong unless its start already
   shows a pattern */
const int _maxAnalysedLength = 100;

/// Estimated strength of a password.
class PasswordStrength {
  const PasswordStrength({
    required this.guessesLog10,
    required this.level,
    required this.mainWeakness,
  });

  /// The number of guesses an attacker needs, as a power of ten: 8 for 10^8 guesses.
  final double guessesLog10;
  final PasswordStrengthLevel level;

  /// The pattern covering the largest part of the password, null when nothing was
  /// recognised in it.
  final PasswordPatternKind? mainWeakness;

  /// Position of the level between 0 and 1, for a progress bar.
  double get ratio => (level.index + 1) / PasswordStrengthLevel.values.length;

  /// True when the password is strong enough to be the master password of a vault.
  bool get protectsVault => level.index >= PasswordStrengthLevel.fair.index;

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

  /// What makes the password easy to guess, null when nothing was recognised in it.
  String? get weaknessLabel {
    switch (mainWeakness) {
      case PasswordPatternKind.commonWord:
        return 'contient un mot ou un mot de passe courant';
      case PasswordPatternKind.keyboardWalk:
        return 'suit les touches du clavier';
      case PasswordPatternKind.sequence:
        return 'contient une suite de caractères';
      case PasswordPatternKind.repetition:
        return 'répète les mêmes caractères';
      case PasswordPatternKind.date:
        return 'contient une date';
      case PasswordPatternKind.unpredictable:
      case null:
        return null;
    }
  }
}

/// Estimates the strength of a password like zxcvbn does: by the number of guesses of
/// an attacker who knows how people build their passwords, instead of counting the
/// kinds of characters.
///
/// The password is cut into the patterns found in it (common passwords, words and
/// names, keys next to each other on an AZERTY or QWERTY keyboard, sequences,
/// repetitions, dates), the rest being characters to try one by one. The cut needing
/// the fewest guesses gives the strength: `azertyuiopqsdfgh` is two keyboard rows, not
/// sixteen letters, and `Password123!` is a common password followed by a sequence.
///
/// A word that the lists do not hold is counted like random letters: the estimate is
/// then too kind. The lists cover the most common French and English words only.
PasswordStrength estimatePasswordStrength(String password) {
  final analysed = password.length > _maxAnalysedLength
      ? password.substring(0, _maxAnalysedLength)
      : password;
  final fewest = _fewestGuessesOf(analysed);
  final guessesLog10 = log(fewest.guesses) / ln10;

  return PasswordStrength(
    guessesLog10: guessesLog10,
    level: _levelOf(guessesLog10),
    mainWeakness: _mainWeaknessOf(fewest.parts),
  );
}

FewestGuesses _fewestGuessesOf(String password) {
  final patterns = [
    ...findCommonWordPatterns(password),
    ...findKeyboardWalkPatterns(password),
    ...findSequencePatterns(password),
    ...findRepetitionPatterns(
      password,
      (repeated) => _fewestGuessesOf(repeated).guesses,
    ),
    ...findDatePatterns(password),
  ];

  return FewestGuessesSearch(
    passwordLength: password.length,
    patterns: patterns,
  ).run();
}

PasswordPatternKind? _mainWeaknessOf(List<PasswordPattern> parts) {
  final recognised = parts.where(
    (part) => part.kind != PasswordPatternKind.unpredictable,
  );
  if (recognised.isEmpty) {
    return null;
  }

  return recognised
      .reduce((longest, part) => part.length > longest.length ? part : longest)
      .kind;
}

PasswordStrengthLevel _levelOf(double guessesLog10) {
  if (guessesLog10 < _veryWeakBelowGuessesLog10) {
    return PasswordStrengthLevel.veryWeak;
  }
  if (guessesLog10 < _weakBelowGuessesLog10) {
    return PasswordStrengthLevel.weak;
  }
  if (guessesLog10 < _fairBelowGuessesLog10) {
    return PasswordStrengthLevel.fair;
  }
  if (guessesLog10 < _strongBelowGuessesLog10) {
    return PasswordStrengthLevel.strong;
  }

  return PasswordStrengthLevel.veryStrong;
}
