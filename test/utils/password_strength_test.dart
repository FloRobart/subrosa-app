import 'package:flutter_test/flutter_test.dart';
import 'package:subrosa_app/utils/password_strength.dart';

void main() {
  group('estimatePasswordStrength', () {
    test('an empty password is very weak', () {
      final strength = estimatePasswordStrength('');

      expect(strength.level, PasswordStrengthLevel.veryWeak);
      expect(strength.entropyBits, 0);
    });

    test('a repeated character stays very weak whatever its length', () {
      expect(estimatePasswordStrength('aaaaaaaaaaaaaaaa').level, PasswordStrengthLevel.veryWeak);
      expect(estimatePasswordStrength('aaaaaaaaaaaaaaaa').entropyBits, 0);
    });

    test('a short word is weak', () {
      expect(
        estimatePasswordStrength('bonjour').level,
        isIn([PasswordStrengthLevel.veryWeak, PasswordStrengthLevel.weak]),
      );
    });

    test('a common pattern with digits and a symbol is only average', () {
      expect(estimatePasswordStrength('Password123!').level, PasswordStrengthLevel.fair);
    });

    test('a long mixed password is very strong', () {
      expect(
        estimatePasswordStrength('Tr0ub4dor&3-correct-Horse!').level,
        PasswordStrengthLevel.veryStrong,
      );
    });

    test('only the length and the number of distinct characters count', () {
      final lowercase = estimatePasswordStrength('abcdefghij').entropyBits;
      final mixed = estimatePasswordStrength('abcdeFGH1!').entropyBits;
      final longer = estimatePasswordStrength('abcdefghijklmnop').entropyBits;

      expect(mixed, lowercase);
      expect(longer, greaterThan(lowercase));
    });

    test('the ratio grows with the level', () {
      final weak = estimatePasswordStrength('abc');
      final strong = estimatePasswordStrength('Tr0ub4dor&3-correct-Horse!');

      expect(strong.ratio, greaterThan(weak.ratio));
      expect(strong.ratio, 1);
    });
  });
}
