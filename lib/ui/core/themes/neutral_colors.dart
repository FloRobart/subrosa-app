import 'package:flutter/material.dart';

/// The greys of a theme: its surfaces, its borders and its texts. They are mixed from the
/// background alone, never from an accent color: surfaces tinted by the accent made the
/// whole interface look like one color, and its cards melt into the background.
class NeutralColors {
  const NeutralColors._({
    required this.background,
    required this.card,
    required this.menu,
    required this.dialog,
    required this.track,
    required this.separator,
    required this.controlBorder,
    required this.secondaryText,
    required this.text,
  });

  /// A shadow does not show on black: the closer a surface is to the user, the lighter
  /// it gets.
  factory NeutralColors.dark(Color background) {
    Color lighten(double ratio) => Color.lerp(background, Colors.white, ratio)!;

    return NeutralColors._(
      background: background,
      card: lighten(0.06),
      menu: lighten(0.08),
      dialog: lighten(0.11),
      track: lighten(0.17),
      separator: lighten(0.22),
      controlBorder: lighten(0.52),
      secondaryText: lighten(0.76),
      text: lighten(0.96),
    );
  }

  /// White surfaces, which stand out on a light grey background.
  factory NeutralColors.light(Color background) {
    Color darken(double ratio) => Color.lerp(background, Colors.black, ratio)!;

    return NeutralColors._(
      background: background,
      card: Colors.white,
      menu: Colors.white,
      dialog: Colors.white,
      track: darken(0.09),
      separator: darken(0.17),
      controlBorder: darken(0.54),
      secondaryText: darken(0.72),
      text: darken(0.92),
    );
  }

  final Color background;
  final Color card;
  final Color menu;
  final Color dialog;

  /// Empty part of a gauge, of a slider or of a switch turned off.
  final Color track;

  /// Border of a card or line between two contents: visible, without drawing the eye.
  final Color separator;

  /// Border of a field or of a button: it alone shows where to tap.
  final Color controlBorder;

  final Color secondaryText;
  final Color text;
}
