import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subrosa_app/ui/core/themes/avatar_colors.dart';
import 'package:subrosa_app/utils/color_contrast.dart';

void main() {
  test('Every avatar has a letter that can be read', () {
    for (final color in avatarColors) {
      expect(
        contrastRatio(Colors.white, color),
        greaterThanOrEqualTo(4.5),
        reason: '$color',
      );
    }
  });

  test('An account keeps its color, whatever the case of its title', () {
    /* The palette and the choice of a color are not to change: the users know their
       accounts by their color */
    expect(avatarColorOf('GitHub'), const Color(0xFF177984));
    expect(avatarColorOf('github'), avatarColorOf('GitHub'));
  });

  test('An account without a title has a color too', () {
    expect(avatarColors, contains(avatarColorOf('')));
  });

  test('The accounts of a vault are spread over every color', () {
    const titles = [
      'Amazon',
      'Ameli',
      'Banque',
      'Box internet',
      'Discord',
      'EDF',
      'Facebook',
      'Fnac',
      'GitHub',
      'Google',
      'Impôts',
      'Leboncoin',
      'LinkedIn',
      'Netflix',
      'Outlook',
      'PayPal',
      'SNCF Connect',
      'Spotify',
      'Steam',
      'Twitch',
      'Uber',
      'Vinted',
      'Wi-Fi maison',
      'YouTube',
    ];

    expect(titles.map(avatarColorOf).toSet(), hasLength(avatarColors.length));
  });
}
