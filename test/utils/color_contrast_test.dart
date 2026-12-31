import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:subrosa_app/utils/color_contrast.dart';

void main() {
  const white = Color(0xFFFFFFFF);
  const black = Color(0xFF000000);

  group('contrastRatio', () {
    test('goes from 1 for the same color to 21 for black and white', () {
      expect(contrastRatio(white, white), 1);
      expect(contrastRatio(black, white), closeTo(21, 0.001));
    });

    test('does not depend on the order of the colors', () {
      const crimson = Color(0xFFC82846);

      expect(contrastRatio(crimson, white), contrastRatio(white, crimson));
    });
  });

  group('readableTextColorOn', () {
    test(
      'gives a white text on a dark color, a black one on a light color',
      () {
        expect(readableTextColorOn(const Color(0xFFA51937)), white);
        expect(readableTextColorOn(const Color(0xFF8CB8FF)), black);
      },
    );

    test('always reaches the contrast of a text, whatever the color', () {
      const channelStep = 17;

      for (var red = 0; red <= 255; red += channelStep) {
        for (var green = 0; green <= 255; green += channelStep) {
          for (var blue = 0; blue <= 255; blue += channelStep) {
            final background = Color.fromARGB(255, red, green, blue);
            final text = readableTextColorOn(background);

            expect(
              contrastRatio(text, background),
              greaterThanOrEqualTo(4.5),
              reason: 'on $background',
            );
          }
        }
      }
    });
  });
}
