import 'dart:math';

import 'package:subrosa_app/utils/password_strength/password_pattern.dart';

/* A walk shorter than this is not looked for: two neighbours are too common */
const int _minWalkLength = 3;

/// The place of a key on a keyboard.
typedef _KeyPlace = ({int row, int column});

/// A keyboard: its keys by character, and whether its rows are shifted from one to the
/// next (letters) or aligned (numeric keypad).
class _Keyboard {
  _Keyboard(
    List<List<String>> rowsOfCharacters, {
    required this.hasShiftedRows,
  }) {
    for (var row = 0; row < rowsOfCharacters.length; row++) {
      _placeRow(rowsOfCharacters[row], row);
    }
  }

  final bool hasShiftedRows;
  final Map<int, _KeyPlace> _placeOfCharacters = {};

  /// A row is given once per character a key types: `1234` then `&é"'` for the same keys.
  void _placeRow(List<String> charactersOfKeys, int row) {
    for (final characters in charactersOfKeys) {
      for (var column = 0; column < characters.length; column++) {
        _placeOfCharacters[characters.codeUnitAt(column)] = (
          row: row,
          column: column,
        );
      }
    }
  }

  _KeyPlace? placeOf(int codeUnit) => _placeOfCharacters[codeUnit];

  int get keyCount => _placeOfCharacters.values.toSet().length;

  /// On shifted rows, a key touches its two neighbours of the row, the two keys above
  /// and the two keys below. On aligned rows, it touches the eight keys around it.
  bool areNeighbours(_KeyPlace first, _KeyPlace second) {
    final rowStep = second.row - first.row;
    final columnStep = second.column - first.column;
    if (rowStep == 0 && columnStep == 0) {
      return false;
    }
    if (!hasShiftedRows) {
      return rowStep.abs() <= 1 && columnStep.abs() <= 1;
    }

    return switch (rowStep) {
      0 => columnStep.abs() == 1,
      -1 => columnStep == 0 || columnStep == 1,
      1 => columnStep == 0 || columnStep == -1,
      _ => false,
    };
  }

  /// The average number of neighbours of a key.
  late final double averageNeighbourCount = _averageNeighbourCount();

  double _averageNeighbourCount() {
    final places = _placeOfCharacters.values.toSet();
    var neighbourCount = 0;
    for (final place in places) {
      neighbourCount += places
          .where((other) => areNeighbours(place, other))
          .length;
    }

    return neighbourCount / places.length;
  }
}

final List<_Keyboard> _keyboards = [
  /* AZERTY: the top row types symbols, and digits with the shift key */
  _Keyboard([
    ['1234567890', '&é"\'(-è_çà'],
    ['azertyuiop'],
    ['qsdfghjklm'],
    ['wxcvbn'],
  ], hasShiftedRows: true),
  /* QWERTY */
  _Keyboard([
    ['1234567890', '!@#\$%^&*()'],
    ['qwertyuiop'],
    ['asdfghjkl'],
    ['zxcvbnm'],
  ], hasShiftedRows: true),
  /* Numeric keypad */
  _Keyboard([
    ['789'],
    ['456'],
    ['123'],
    ['0'],
  ], hasShiftedRows: false),
];

/// Finds the keys typed by sliding a finger on a keyboard (AZERTY, QWERTY or numeric
/// keypad): `azerty`, `qsdfgh`, `1qaz2wsx`, `7410`.
List<PasswordPattern> findKeyboardWalkPatterns(String password) {
  final lowered = _lowerEachCharacter(password);

  return [
    for (final keyboard in _keyboards) ..._walksOn(keyboard, password, lowered),
  ];
}

List<PasswordPattern> _walksOn(
  _Keyboard keyboard,
  String password,
  List<int> lowered,
) {
  final patterns = <PasswordPattern>[];
  var start = 0;

  while (start < lowered.length - 1) {
    final walk = _walkFrom(keyboard, lowered, start);
    if (walk.length >= _minWalkLength) {
      patterns.add(_walkPattern(keyboard, password, start, walk));
    }

    start += walk.length;
  }

  return patterns;
}

/// The longest walk starting at [start]: its length and its number of straight lines,
/// one more at each change of direction.
({int length, int turns}) _walkFrom(
  _Keyboard keyboard,
  List<int> lowered,
  int start,
) {
  var length = 1;
  var turns = 0;
  _KeyPlace? lastStep;
  var place = keyboard.placeOf(lowered[start]);

  while (place != null && start + length < lowered.length) {
    final next = keyboard.placeOf(lowered[start + length]);
    if (next == null || !keyboard.areNeighbours(place, next)) {
      break;
    }

    final step = (
      row: next.row - place.row,
      column: next.column - place.column,
    );
    if (step != lastStep) {
      turns++;
      lastStep = step;
    }

    place = next;
    length++;
  }

  return (length: length, turns: turns);
}

/// An attacker tries every starting key, then every walk of each length and number of
/// turns up to the ones of this walk.
PasswordPattern _walkPattern(
  _Keyboard keyboard,
  String password,
  int start,
  ({int length, int turns}) walk,
) {
  var guesses = 0.0;
  for (var length = 2; length <= walk.length; length++) {
    final possibleTurns = min(walk.turns, length - 1);
    for (var turns = 1; turns <= possibleTurns; turns++) {
      guesses +=
          binomial(length - 1, turns - 1) *
          keyboard.keyCount *
          pow(keyboard.averageNeighbourCount, turns);
    }
  }

  final token = password.substring(start, start + walk.length);
  return PasswordPattern(
    kind: PasswordPatternKind.keyboardWalk,
    start: start,
    end: start + walk.length - 1,
    guesses: guesses * capitalLetterVariations(token),
  );
}

/// The characters of [password] in lowercase, one for one: accents are kept, since `é`
/// and `è` are keys of the top row of an AZERTY keyboard.
List<int> _lowerEachCharacter(String password) {
  return password.codeUnits.map((codeUnit) {
    final lowered = String.fromCharCode(codeUnit).toLowerCase();
    return lowered.length == 1 ? lowered.codeUnitAt(0) : codeUnit;
  }).toList();
}
