import 'package:subrosa_app/utils/password_strength/password_pattern.dart';

/// The characters repeated from an index: their end, and what is repeated how many times.
typedef _Repetition = ({int end, String repeated, int count});

/// Finds the same characters repeated in a row: `aaaa`, `abcabcabc`. [guessesOf]
/// estimates the repeated characters themselves: `azertyazerty` costs the guesses of
/// `azerty`, twice.
List<PasswordPattern> findRepetitionPatterns(
  String password,
  double Function(String repeated) guessesOf,
) {
  final patterns = <PasswordPattern>[];
  var start = 0;

  while (start < password.length - 1) {
    final repetition = _longestRepetitionFrom(password, start);
    if (repetition == null) {
      start++;
      continue;
    }

    patterns.add(
      PasswordPattern(
        kind: PasswordPatternKind.repetition,
        start: start,
        end: repetition.end,
        guesses: guessesOf(repetition.repeated) * repetition.count,
      ),
    );
    start = repetition.end + 1;
  }

  return patterns;
}

/// The repetition covering the most characters from [start], with the shortest repeated
/// characters when several cover as many: `aaaa` is `a` four times, not `aa` twice.
_Repetition? _longestRepetitionFrom(String password, int start) {
  _Repetition? longest;
  final maxRepeatedLength = (password.length - start) ~/ 2;

  for (
    var repeatedLength = 1;
    repeatedLength <= maxRepeatedLength;
    repeatedLength++
  ) {
    final repeated = password.substring(start, start + repeatedLength);
    final count = _countRepetitions(password, start, repeated);
    final end = start + count * repeatedLength - 1;
    if (count >= 2 && (longest == null || end > longest.end)) {
      longest = (end: end, repeated: repeated, count: count);
    }
  }

  return longest;
}

int _countRepetitions(String password, int start, String repeated) {
  var count = 1;
  while (password.startsWith(repeated, start + count * repeated.length)) {
    count++;
  }

  return count;
}
