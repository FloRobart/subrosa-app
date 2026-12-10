import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subrosa_app/utils/master_password_validator.dart';
import 'package:subrosa_app/utils/password_strength.dart';

void main() {
  PasswordStrengthLevel levelOf(String password) =>
      estimatePasswordStrength(password).level;
  PasswordPatternKind? weaknessOf(String password) =>
      estimatePasswordStrength(password).mainWeakness;

  const weakLevels = [
    PasswordStrengthLevel.veryWeak,
    PasswordStrengthLevel.weak,
  ];

  group('estimatePasswordStrength', () {
    test('an empty password is very weak', () {
      final strength = estimatePasswordStrength('');

      expect(strength.level, PasswordStrengthLevel.veryWeak);
      expect(strength.guessesLog10, 0);
      expect(strength.mainWeakness, isNull);
    });

    test(
      'a common password is very weak, with capital letters, digits or look-alikes',
      () {
        for (final password in [
          '123456',
          'motdepasse',
          'Soleil',
          'P@ssw0rd',
          'drowssap',
          'Password123!',
        ]) {
          expect(
            levelOf(password),
            PasswordStrengthLevel.veryWeak,
            reason: password,
          );
        }
        expect(weaknessOf('motdepasse'), PasswordPatternKind.commonWord);
        expect(weaknessOf('P@ssw0rd'), PasswordPatternKind.commonWord);
      },
    );

    test(
      'keys next to each other are weak, on an AZERTY and on a QWERTY keyboard',
      () {
        /* The example of the audit: sixteen letters, but two rows of the keyboard */
        expect(levelOf('azertyuiopqsdfgh'), isIn(weakLevels));
        expect(weaknessOf('tyuiopmlkjh'), PasswordPatternKind.keyboardWalk);

        for (final password in [
          'qsdfghjklm',
          'wxcvbn',
          'asdfghjkl',
          '1qaz2wsx',
          'zxcvbnm',
          '74108520',
        ]) {
          expect(levelOf(password), isIn(weakLevels), reason: password);
        }
      },
    );

    test('sequences and repetitions are weak whatever their length', () {
      expect(levelOf('12345678'), PasswordStrengthLevel.veryWeak);
      expect(levelOf('abcdefghijklmnop'), PasswordStrengthLevel.veryWeak);
      expect(levelOf('aaaaaaaaaaaaaaaa'), PasswordStrengthLevel.veryWeak);
      expect(levelOf('abcabcabcabcabc'), PasswordStrengthLevel.veryWeak);
      expect(levelOf('azertyazertyazerty'), PasswordStrengthLevel.veryWeak);

      expect(weaknessOf('acegikmoq'), PasswordPatternKind.sequence);
      expect(weaknessOf('aaaaaaaaaaaaaaaa'), PasswordPatternKind.repetition);
    });

    test('a date is weak, with or without separators', () {
      withClock(Clock.fixed(DateTime(2026, 11, 26)), () {
        for (final password in [
          '14/07/1989',
          '2001-12-25',
          '25122001',
          '140789',
          '1987',
        ]) {
          expect(levelOf(password), isIn(weakLevels), reason: password);
          expect(
            weaknessOf(password),
            PasswordPatternKind.date,
            reason: password,
          );
        }
      });
    });

    test('a first name followed by a year stays weak', () {
      expect(levelOf('Camille2012'), isIn(weakLevels));
      expect(levelOf('nicolas1987!'), isIn(weakLevels));
    });

    test('random characters are strong, and stronger with the length', () {
      expect(levelOf('kX9#mP2q'), PasswordStrengthLevel.fair);
      expect(levelOf('kX9#mP2qv7'), PasswordStrengthLevel.strong);
      expect(levelOf('kX9#mP2qv7Lr'), PasswordStrengthLevel.veryStrong);
    });

    test('a phrase of several unrelated words is very strong', () {
      expect(
        levelOf('correct horse battery staple'),
        PasswordStrengthLevel.veryStrong,
      );
      expect(
        levelOf('cheval-agrafe-pile-nuage'),
        PasswordStrengthLevel.veryStrong,
      );
      expect(
        levelOf('Tr0ub4dor&3-correct-Horse!'),
        PasswordStrengthLevel.veryStrong,
      );
    });

    test('two common words are never strong', () {
      expect(levelOf('bonjoursoleil'), isIn(weakLevels));
      expect(levelOf('bonjour soleil'), PasswordStrengthLevel.fair);
    });

    test('a very long password is estimated without slowing the form down', () {
      final stopwatch = Stopwatch()..start();
      final strength = estimatePasswordStrength('k9#Xq' * 200);
      stopwatch.stop();

      expect(strength.level, isNotNull);
      expect(stopwatch.elapsedMilliseconds, lessThan(500));
    });

    test('the ratio grows with the level', () {
      final weak = estimatePasswordStrength('abc');
      final strong = estimatePasswordStrength('Tr0ub4dor&3-correct-Horse!');

      expect(strong.ratio, greaterThan(weak.ratio));
      expect(strong.ratio, 1);
    });
  });

  group('validateNewMasterPassword', () {
    test('refuses a password too short', () {
      expect(validateNewMasterPassword(null), contains('8 caractères'));
      expect(validateNewMasterPassword('kX9#mP2'), contains('8 caractères'));
    });

    test('refuses a password easy to guess, and says why', () {
      expect(
        validateNewMasterPassword('12345678'),
        contains('Trop facile à deviner'),
      );
      expect(
        validateNewMasterPassword('tyuiopmlkjh'),
        contains('touches du clavier'),
      );
      expect(
        validateNewMasterPassword('motdepasse'),
        contains('mot de passe courant'),
      );
    });

    test('accepts random characters and phrases of several words', () {
      expect(validateNewMasterPassword('kX9#mP2q'), isNull);
      expect(validateNewMasterPassword('correct horse battery staple'), isNull);
    });
  });
}
