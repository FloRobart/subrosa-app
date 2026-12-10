import 'package:subrosa_app/config/constantes.dart';
import 'package:subrosa_app/utils/password_strength.dart';

/// Error shown under the field of a new master password, null when it is acceptable:
/// long enough, and not one that an attacker who stole the file finds in a day.
///
/// Only a new master password is checked: a vault that already exists opens with the
/// password it has, whatever its strength.
String? validateNewMasterPassword(String? password) {
  if (password == null ||
      password.length < Constantes.minMasterPasswordLength) {
    return 'Au moins ${Constantes.minMasterPasswordLength} caractères';
  }

  final strength = estimatePasswordStrength(password);
  if (strength.protectsVault) {
    return null;
  }

  final weakness = strength.weaknessLabel;
  final reason = weakness == null ? '' : ' : il $weakness';
  return 'Trop facile à deviner$reason. Une phrase de plusieurs mots sans rapport entre '
      'eux est plus sûre et plus simple à retenir.';
}
