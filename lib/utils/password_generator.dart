import 'dart:math';

import 'package:subrosa_app/config/constantes.dart';
import 'package:subrosa_app/domain/models/settings/password_generator_options.dart';

/// Generates a random password. Every selected family of characters appears at
/// least once, and the characters are drawn with the secure generator of the platform.
String generatePassword(PasswordGeneratorOptions options, {Random? random}) {
  final generator = random ?? Random.secure();
  final families = _selectedFamilies(options);
  final allCharacters = families.join();

  final characters = <String>[];
  for (final family in families) {
    characters.add(family[generator.nextInt(family.length)]);
  }

  while (characters.length < options.length) {
    characters.add(allCharacters[generator.nextInt(allCharacters.length)]);
  }

  characters.shuffle(generator);
  return characters.take(options.length).join();
}

/// The families of characters chosen by the user, lowercase letters when none is chosen.
List<String> _selectedFamilies(PasswordGeneratorOptions options) {
  final families = <String>[
    if (options.useLowercase) Constantes.lowercaseCharacters,
    if (options.useUppercase) Constantes.uppercaseCharacters,
    if (options.useDigits) Constantes.digitCharacters,
    if (options.useSymbols) Constantes.symbolCharacters,
  ];

  if (families.isEmpty) {
    return [Constantes.lowercaseCharacters];
  }

  return families;
}
