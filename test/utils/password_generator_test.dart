import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:subrosa_app/domain/models/settings/password_generator_options.dart';
import 'package:subrosa_app/utils/password_generator.dart';

void main() {
  group('generatePassword', () {
    test('respects the length', () {
      for (final length in [8, 20, 64]) {
        final password = generatePassword(
          PasswordGeneratorOptions(length: length),
        );
        expect(password.length, length);
      }
    });

    test('contains every selected family of characters', () {
      final random = Random(42);
      for (var attempt = 0; attempt < 50; attempt++) {
        final password = generatePassword(
          const PasswordGeneratorOptions(length: 8),
          random: random,
        );

        expect(password, matches(RegExp('[a-z]')));
        expect(password, matches(RegExp('[A-Z]')));
        expect(password, matches(RegExp('[0-9]')));
        expect(password, matches(RegExp(r'[^a-zA-Z0-9]')));
      }
    });

    test('only uses the selected families', () {
      final password = generatePassword(
        const PasswordGeneratorOptions(
          length: 30,
          useUppercase: false,
          useSymbols: false,
        ),
      );

      expect(password, matches(RegExp(r'^[a-z0-9]+$')));
    });

    test('falls back to lowercase letters when no family is selected', () {
      final password = generatePassword(
        const PasswordGeneratorOptions(
          length: 12,
          useUppercase: false,
          useLowercase: false,
          useDigits: false,
          useSymbols: false,
        ),
      );

      expect(password, matches(RegExp(r'^[a-z]{12}$')));
    });

    test('gives different passwords', () {
      final first = generatePassword(const PasswordGeneratorOptions());
      final second = generatePassword(const PasswordGeneratorOptions());

      expect(first, isNot(second));
    });
  });
}
