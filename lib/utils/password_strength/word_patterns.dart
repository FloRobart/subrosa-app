import 'dart:math';

import 'package:subrosa_app/utils/password_strength/common_words.dart';
import 'package:subrosa_app/utils/password_strength/password_pattern.dart';

/* A word shorter than this is not looked for: two letters match everywhere */
const int _minWordLength = 3;

/* An attacker tries a word backwards right after the word itself */
const double _reversedWordGuesses = 2;

/* Each character written with a look-alike (`@` for `a`) doubles the spellings to try */
const double _guessesPerLookAlike = 2;

/// Letters without their accent: `é` is typed as easily as `e` on a French keyboard.
const Map<String, String> _unaccentedLetters = {
  'à': 'a',
  'â': 'a',
  'ä': 'a',
  'é': 'e',
  'è': 'e',
  'ê': 'e',
  'ë': 'e',
  'î': 'i',
  'ï': 'i',
  'ô': 'o',
  'ö': 'o',
  'ù': 'u',
  'û': 'u',
  'ü': 'u',
  'ç': 'c',
  'ñ': 'n',
};

/// The two usual ways of reading look-alike characters as letters: `1` is an `i` in
/// the first one and an `l` in the second one.
const List<Map<String, String>> _lookAlikeReadings = [
  {
    '4': 'a',
    '@': 'a',
    '8': 'b',
    '(': 'c',
    '3': 'e',
    '6': 'g',
    '9': 'g',
    '1': 'i',
    '!': 'i',
    '0': 'o',
    '5': 's',
    r'$': 's',
    '7': 't',
    '+': 't',
    '2': 'z',
  },
  {
    '4': 'a',
    '@': 'a',
    '8': 'b',
    '(': 'c',
    '3': 'e',
    '6': 'g',
    '9': 'g',
    '1': 'l',
    '!': 'l',
    '|': 'l',
    '0': 'o',
    '5': 's',
    r'$': 's',
    '7': 't',
    '+': 't',
    '2': 'z',
  },
];

/// The words of every list with their rank: the number of guesses to reach them.
final Map<String, int> _rankOfWords = _buildRanks([
  commonPasswords,
  commonWords,
  commonNames,
]);

final int _maxWordLength = _rankOfWords.keys
    .map((word) => word.length)
    .reduce(max);

Map<String, int> _buildRanks(List<String> wordLists) {
  final ranks = <String, int>{};
  for (final wordList in wordLists) {
    final words = wordList
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .toList();
    for (var index = 0; index < words.length; index++) {
      final rank = index + 1;
      ranks.update(
        words[index],
        (known) => min(known, rank),
        ifAbsent: () => rank,
      );
    }
  }

  return ranks;
}

/// Finds the common words of [password]: written as they are, with capital letters,
/// with look-alike characters (`p@ssw0rd`) or backwards (`drowssap`).
List<PasswordPattern> findCommonWordPatterns(String password) {
  final folded = _fold(password);
  final patterns = <PasswordPattern>[
    ..._wordsOf(password, folded, reading: folded, isReversed: false),
    ..._wordsOf(password, folded, reading: _reverse(folded), isReversed: true),
  ];

  for (final lookAlikes in _lookAlikeReadings) {
    final reading = _readLookAlikes(folded, lookAlikes);
    if (reading != folded) {
      patterns.addAll(
        _wordsOf(password, folded, reading: reading, isReversed: false),
      );
    }
  }

  return patterns;
}

/// The words found in [reading], one way of reading [password]. A word read through
/// look-alike characters only counts when it holds one: the plain reading finds the others.
List<PasswordPattern> _wordsOf(
  String password,
  String folded, {
  required String reading,
  required bool isReversed,
}) {
  final patterns = <PasswordPattern>[];
  final readsLookAlikes = !isReversed && reading != folded;

  for (var start = 0; start < reading.length; start++) {
    final longestEnd = min(reading.length, start + _maxWordLength);
    for (var end = start + _minWordLength; end <= longestEnd; end++) {
      final rank = _rankOfWords[reading.substring(start, end)];
      if (rank == null) {
        continue;
      }

      final lookAlikeCount = readsLookAlikes
          ? _differences(folded, reading, start, end)
          : 0;
      if (readsLookAlikes && lookAlikeCount == 0) {
        continue;
      }

      final from = isReversed ? reading.length - end : start;

      patterns.add(
        _wordPattern(
          password,
          from,
          end - start,
          rank,
          lookAlikeCount,
          isReversed,
        ),
      );
    }
  }

  return patterns;
}

PasswordPattern _wordPattern(
  String password,
  int start,
  int length,
  int rank,
  int lookAlikeCount,
  bool isReversed,
) {
  final token = password.substring(start, start + length);
  final guesses =
      rank *
      capitalLetterVariations(token) *
      pow(_guessesPerLookAlike, lookAlikeCount) *
      (isReversed ? _reversedWordGuesses : 1);

  return PasswordPattern(
    kind: PasswordPatternKind.commonWord,
    start: start,
    end: start + length - 1,
    guesses: guesses.toDouble(),
  );
}

/// [password] in lowercase and without accents, character for character: the positions
/// stay the ones of the password.
String _fold(String password) {
  final folded = StringBuffer();
  for (final codeUnit in password.codeUnits) {
    final character = String.fromCharCode(codeUnit);
    final lowered = character.toLowerCase();
    final sameLength = lowered.length == character.length;
    folded.write(
      _unaccentedLetters[lowered] ?? (sameLength ? lowered : character),
    );
  }

  return folded.toString();
}

String _readLookAlikes(String folded, Map<String, String> lookAlikes) {
  return folded
      .split('')
      .map((character) => lookAlikes[character] ?? character)
      .join();
}

String _reverse(String text) => text.split('').reversed.join();

/// The number of characters that differ between [first] and [second], from [start] to
/// [end] excluded.
int _differences(String first, String second, int start, int end) {
  var differences = 0;
  for (var index = start; index < end; index++) {
    if (first.codeUnitAt(index) != second.codeUnitAt(index)) {
      differences++;
    }
  }

  return differences;
}
