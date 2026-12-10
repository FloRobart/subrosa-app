import 'dart:math';

import 'package:subrosa_app/utils/password_strength/password_pattern.dart';

/* Guesses for one character in which nothing was recognised. Kept low on purpose: an
   attacker tries the likely characters first, not the whole keyboard */
const double _guessesPerUnpredictableCharacter = 10;

/* A pattern that is only a part of the password costs at least this much: the attacker
   also has to guess where it starts */
const double _minGuessesOfSingleCharacter = 10;
const double _minGuessesOfPart = 50;

/* Each additional part costs this much more: an attacker tries the passwords made of
   few parts before the ones made of many */
const double _guessesPerAdditionalPart = 10000;

/// The fewest guesses found for a password, with the parts they were counted on.
typedef FewestGuesses = ({double guesses, List<PasswordPattern> parts});

/// Cuts a password into the parts an attacker needs the fewest guesses to find: the
/// patterns recognised in it, and unpredictable characters between them.
///
/// Like zxcvbn, the search keeps, for every end index and every number of parts, the
/// cheapest way of covering the characters up to that index. Covering with `l` parts
/// costs the product of their guesses, times the orders of `l` parts (`l!`), plus the
/// cost of the passwords made of fewer parts.
class FewestGuessesSearch {
  FewestGuessesSearch({
    required this.passwordLength,
    required List<PasswordPattern> patterns,
  }) : _patternsByEnd = List.generate(passwordLength, (_) => []),
       _lastPartByCount = List.generate(passwordLength, (_) => {}),
       _productByCount = List.generate(passwordLength, (_) => {}),
       _guessesByCount = List.generate(passwordLength, (_) => {}) {
    for (final pattern in patterns) {
      _patternsByEnd[pattern.end].add(pattern);
    }
  }

  final int passwordLength;
  final List<List<PasswordPattern>> _patternsByEnd;

  /* For the characters up to an index, by number of parts covering them: the last
     part, the product of the guesses of the parts, and the total guesses */
  final List<Map<int, PasswordPattern>> _lastPartByCount;
  final List<Map<int, double>> _productByCount;
  final List<Map<int, double>> _guessesByCount;

  FewestGuesses run() {
    if (passwordLength == 0) {
      return (guesses: 1, parts: const []);
    }

    for (var end = 0; end < passwordLength; end++) {
      for (final pattern in _patternsByEnd[end]) {
        _considerAfterEveryCover(pattern);
      }
      _considerUnpredictableParts(end);
    }

    return _cheapestCover();
  }

  /// Tries [pattern] as the last part, after each cover of the characters before it.
  void _considerAfterEveryCover(PasswordPattern pattern) {
    if (pattern.start == 0) {
      _consider(pattern, partCount: 1);
      return;
    }

    final previousCounts = _lastPartByCount[pattern.start - 1].keys.toList();
    for (final previousCount in previousCounts) {
      _consider(pattern, partCount: previousCount + 1);
    }
  }

  /// Tries unpredictable characters as the last part, from every start up to [end].
  /// Two unpredictable parts in a row are never cheaper than a single longer one.
  void _considerUnpredictableParts(int end) {
    _consider(_unpredictable(0, end), partCount: 1);

    for (var start = 1; start <= end; start++) {
      final part = _unpredictable(start, end);
      final previousParts = Map.of(_lastPartByCount[start - 1]);
      for (final previous in previousParts.entries) {
        if (previous.value.kind != PasswordPatternKind.unpredictable) {
          _consider(part, partCount: previous.key + 1);
        }
      }
    }
  }

  /// Keeps [part] as the last of [partCount] parts, unless a cover of the same
  /// characters with as many parts or fewer already costs less.
  void _consider(PasswordPattern part, {required int partCount}) {
    var product = _guessesInPassword(part);
    if (partCount > 1) {
      product *= _productByCount[part.start - 1][partCount - 1]!;
    }

    final guesses =
        _factorial(partCount) * product +
        pow(_guessesPerAdditionalPart, partCount - 1);
    final isBeaten = _guessesByCount[part.end].entries.any((known) {
      return known.key <= partCount && known.value <= guesses;
    });
    if (isBeaten) {
      return;
    }

    _lastPartByCount[part.end][partCount] = part;
    _productByCount[part.end][partCount] = product;
    _guessesByCount[part.end][partCount] = guesses;
  }

  double _guessesInPassword(PasswordPattern part) {
    if (part.length == passwordLength) {
      return max(part.guesses, 1);
    }

    final minGuesses = part.length == 1
        ? _minGuessesOfSingleCharacter
        : _minGuessesOfPart;
    return max(part.guesses, minGuesses);
  }

  PasswordPattern _unpredictable(int start, int end) {
    return PasswordPattern(
      kind: PasswordPatternKind.unpredictable,
      start: start,
      end: end,
      guesses: pow(
        _guessesPerUnpredictableCharacter,
        end - start + 1,
      ).toDouble(),
    );
  }

  /// The cover of the whole password that costs the least, read back from its last part.
  FewestGuesses _cheapestCover() {
    final lastIndex = passwordLength - 1;
    final cheapest = _guessesByCount[lastIndex].entries.reduce((
      best,
      candidate,
    ) {
      return candidate.value < best.value ? candidate : best;
    });

    final parts = <PasswordPattern>[];
    var end = lastIndex;
    for (var partCount = cheapest.key; partCount >= 1; partCount--) {
      final part = _lastPartByCount[end][partCount]!;
      parts.insert(0, part);
      end = part.start - 1;
    }

    return (guesses: cheapest.value, parts: parts);
  }

  static double _factorial(int number) {
    var result = 1.0;
    for (var factor = 2; factor <= number; factor++) {
      result *= factor;
    }

    return result;
  }
}
