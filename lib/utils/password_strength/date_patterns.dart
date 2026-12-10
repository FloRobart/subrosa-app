import 'dart:math';

import 'package:clock/clock.dart';
import 'package:subrosa_app/utils/password_strength/password_pattern.dart';

/* Years people put in a password: births, weddings, the current year */
const int _minYear = 1900;
const int _maxYear = 2050;

/* An attacker tries at least this many years around the current one */
const int _minYearsToTry = 20;

const double _daysInYear = 365;

/* The usual separators of a date are tried along with it */
const double _separatorGuesses = 4;

/* Two digits of a year above this one are read in the previous century: 87 is 1987 */
const int _lastTwoDigitYearOfThisCentury = 50;

final RegExp _yearExpression = RegExp(r'(?:19|20)\d\d');
final RegExp _separatedDateExpression = RegExp(
  r'(\d{1,4})([\s/\\_.-])(\d{1,2})\2(\d{1,4})',
);
final RegExp _digitsExpression = RegExp(r'\d+');

/// Finds the years and the dates of [password]: `1987`, `14/07/1989`, `2001-12-25`,
/// `25122001`, `140789`.
List<PasswordPattern> findDatePatterns(String password) {
  return [
    ..._yearPatterns(password),
    ..._separatedDatePatterns(password),
    ..._compactDatePatterns(password),
  ];
}

List<PasswordPattern> _yearPatterns(String password) {
  return [
    for (final match in _yearExpression.allMatches(password))
      _datePattern(
        match.start,
        match.end - 1,
        _yearsToTry(int.parse(match.group(0)!)),
      ),
  ];
}

List<PasswordPattern> _separatedDatePatterns(String password) {
  final patterns = <PasswordPattern>[];
  for (final match in _separatedDateExpression.allMatches(password)) {
    final first = int.parse(match.group(1)!);
    final middle = int.parse(match.group(3)!);
    final last = int.parse(match.group(4)!);
    final year = _yearOfDate(first, middle, last);
    if (year == null) {
      continue;
    }

    final guesses = _yearsToTry(year) * _daysInYear * _separatorGuesses;
    patterns.add(_datePattern(match.start, match.end - 1, guesses));
  }

  return patterns;
}

/// Dates written without separator, on six or eight digits: day, month and year in the
/// French, American or international order.
List<PasswordPattern> _compactDatePatterns(String password) {
  final patterns = <PasswordPattern>[];
  for (final digits in _digitsExpression.allMatches(password)) {
    for (final length in const [6, 8]) {
      for (var start = digits.start; start + length <= digits.end; start++) {
        final year = _yearOfCompactDate(
          password.substring(start, start + length),
        );
        if (year != null) {
          patterns.add(
            _datePattern(
              start,
              start + length - 1,
              _yearsToTry(year) * _daysInYear,
            ),
          );
        }
      }
    }
  }

  return patterns;
}

int? _yearOfCompactDate(String digits) {
  int part(int start, int end) => int.parse(digits.substring(start, end));

  if (digits.length == 6) {
    return _yearOfDate(part(0, 2), part(2, 4), part(4, 6));
  }

  return _yearOfDate(part(0, 2), part(2, 4), part(4, 8)) ??
      _yearOfDate(part(0, 4), part(4, 6), part(6, 8));
}

/// The year of three numbers read as a date, null when they are not one. The year is
/// the first or the last number; the two others are a day and a month, in any order.
int? _yearOfDate(int first, int middle, int last) {
  if (_isDayAndMonth(first, middle)) {
    return _fullYear(last);
  }
  if (_isDayAndMonth(middle, last)) {
    return _fullYear(first);
  }

  return null;
}

bool _isDayAndMonth(int first, int second) {
  final smallest = min(first, second);
  final largest = max(first, second);

  return smallest >= 1 && smallest <= 12 && largest <= 31;
}

/// A year on four digits, null when it is out of the years people use. Two digits are
/// read in this century or the previous one.
int? _fullYear(int year) {
  if (year < 100) {
    return year > _lastTwoDigitYearOfThisCentury ? 1900 + year : 2000 + year;
  }

  return year >= _minYear && year <= _maxYear ? year : null;
}

double _yearsToTry(int year) {
  return max((year - clock.now().year).abs(), _minYearsToTry).toDouble();
}

PasswordPattern _datePattern(int start, int end, double guesses) {
  return PasswordPattern(
    kind: PasswordPatternKind.date,
    start: start,
    end: end,
    guesses: guesses,
  );
}
