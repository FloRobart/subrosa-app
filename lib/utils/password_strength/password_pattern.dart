import 'dart:math';

/// What makes a part of a password easy, or hard, to guess.
enum PasswordPatternKind {
  /// A word of the lists of common passwords, words and names.
  commonWord,

  /// Keys next to each other on a keyboard: `azerty`, `qsdfgh`, `1qaz2wsx`.
  keyboardWalk,

  /// Characters following each other: `abcdef`, `13579`, `9876`.
  sequence,

  /// The same characters repeated: `aaaa`, `abcabcabc`.
  repetition,

  /// A year or a date: `1987`, `14/07/1989`, `25122001`.
  date,

  /// Nothing recognised: characters an attacker has to try one by one.
  unpredictable,
}

/// A part of a password, from [start] to [end] included, with the number of guesses an
/// attacker who knows the patterns of this kind needs to find it.
class PasswordPattern {
  const PasswordPattern({
    required this.kind,
    required this.start,
    required this.end,
    required this.guesses,
  });

  final PasswordPatternKind kind;
  final int start;
  final int end;
  final double guesses;

  int get length => end - start + 1;
}

/// The number of ways of putting capital letters in [token] that an attacker tries
/// along with it: none for a lowercase token, two for the usual ones (first letter,
/// last letter, everything), more for capitals placed anywhere.
double capitalLetterVariations(String token) {
  final upperCount = _count(token, _isUpperCase);
  final lowerCount = _count(token, _isLowerCase);
  if (upperCount == 0) {
    return 1;
  }

  final startsUpper = _isUpperCase(token.codeUnitAt(0)) && upperCount == 1;
  final endsUpper =
      _isUpperCase(token.codeUnitAt(token.length - 1)) && upperCount == 1;
  if (startsUpper || endsUpper || lowerCount == 0) {
    return 2;
  }

  var variations = 0.0;
  for (var capitals = 1; capitals <= min(upperCount, lowerCount); capitals++) {
    variations += binomial(upperCount + lowerCount, capitals);
  }

  return variations;
}

/// The number of ways of choosing [chosen] items among [total].
double binomial(int total, int chosen) {
  if (chosen > total) {
    return 0;
  }

  var result = 1.0;
  for (var step = 1; step <= chosen; step++) {
    result = result * (total - chosen + step) / step;
  }

  return result;
}

int _count(String token, bool Function(int codeUnit) matches) {
  return token.codeUnits.where(matches).length;
}

bool _isUpperCase(int codeUnit) {
  final character = String.fromCharCode(codeUnit);
  return character != character.toLowerCase();
}

bool _isLowerCase(int codeUnit) {
  final character = String.fromCharCode(codeUnit);
  return character != character.toUpperCase();
}
