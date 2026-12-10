import 'package:subrosa_app/utils/password_strength/password_pattern.dart';

/* A sequence shorter than this is not looked for */
const int _minSequenceLength = 3;

/* The largest step between two characters of a sequence: `acegi` is one, `afkpu` too */
const int _maxStep = 5;

/* Guesses for the first character: the obvious starts, a digit, anything else */
const double _obviousStartGuesses = 4;
const double _digitStartGuesses = 10;
const double _otherStartGuesses = 26;
const String _obviousStarts = 'aAzZ019';

/* A sequence going down is tried after the ones going up */
const double _descendingGuesses = 2;

/// Finds the characters following each other at a regular step: `abcdef`, `13579`,
/// `9876`, `ZYX`.
List<PasswordPattern> findSequencePatterns(String password) {
  final patterns = <PasswordPattern>[];
  final codeUnits = password.codeUnits;
  var start = 0;

  while (start < codeUnits.length - 1) {
    final step = codeUnits[start + 1] - codeUnits[start];
    final end = _endOfSequence(codeUnits, start, step);
    if (_isSequence(step, end - start + 1)) {
      patterns.add(_sequencePattern(password, start, end, step));
    }

    start = end > start + 1 ? end : start + 1;
  }

  return patterns;
}

/// The last index of the characters that follow [start] at the same [step].
int _endOfSequence(List<int> codeUnits, int start, int step) {
  var end = start + 1;
  while (end + 1 < codeUnits.length &&
      codeUnits[end + 1] - codeUnits[end] == step) {
    end++;
  }

  return end;
}

bool _isSequence(int step, int length) {
  return length >= _minSequenceLength && step != 0 && step.abs() <= _maxStep;
}

PasswordPattern _sequencePattern(
  String password,
  int start,
  int end,
  int step,
) {
  final firstCharacter = password[start];
  var guesses = _startGuesses(firstCharacter);
  if (step < 0) {
    guesses *= _descendingGuesses;
  }

  return PasswordPattern(
    kind: PasswordPatternKind.sequence,
    start: start,
    end: end,
    guesses: guesses * (end - start + 1),
  );
}

double _startGuesses(String firstCharacter) {
  if (_obviousStarts.contains(firstCharacter)) {
    return _obviousStartGuesses;
  }
  if (RegExp(r'\d').hasMatch(firstCharacter)) {
    return _digitStartGuesses;
  }

  return _otherStartGuesses;
}
