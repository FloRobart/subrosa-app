import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:subrosa_app/config/constantes.dart';
import 'package:subrosa_app/data/services/website_icons/website_icon_normalizer.dart';

import '../../../helpers/test_images.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const normalizer = WebsiteIconNormalizer();
  const finalSize = (Constantes.websiteIconSide, Constantes.websiteIconSide);

  group('WebsiteIconNormalizer', () {
    test('turns an opaque square image into an opaque square PNG', () async {
      final icon = await normalizer.normalize(
        await createTestPng(width: 180, height: 180),
      );

      expect(icon?.isOpaque, isTrue);
      expect(await sizeOfImage(icon!.pngBytes), finalSize);
    });

    test('enlarges a small icon to the final size', () async {
      final icon = await normalizer.normalize(
        await createTestPng(width: 16, height: 16),
      );

      expect(await sizeOfImage(icon!.pngBytes), finalSize);
    });

    test('keeps the transparency of an icon with round corners', () async {
      final icon = await normalizer.normalize(
        await createTestPng(width: 64, height: 64, cornerRadius: 20),
      );

      expect(icon?.isOpaque, isFalse);
    });

    test('centres a rectangular image on a transparent square', () async {
      final icon = await normalizer.normalize(
        await createTestPng(width: 120, height: 80),
      );

      expect(icon?.isOpaque, isFalse);
      expect(await sizeOfImage(icon!.pngBytes), finalSize);
    });

    test('reads the ICO files', () async {
      final bytes = File(
        'windows/runner/resources/app_icon.ico',
      ).readAsBytesSync();

      expect(await normalizer.normalize(bytes), isNotNull);
    });

    test('refuses what is not an icon', () async {
      final notIcons = {
        'empty answer': Uint8List(0),
        'SVG': utf8.encode('<svg xmlns="http://www.w3.org/2000/svg"></svg>'),
        'HTML page': utf8.encode('<html><body>Not found</body></html>'),
        'tiny image': await createTestPng(width: 8, height: 8),
        'banner': await createTestPng(width: 300, height: 60),
        'transparent image': await createTestPng(
          width: 64,
          height: 64,
          color: const ui.Color(0x00000000),
        ),
      };

      for (final notIcon in notIcons.entries) {
        expect(
          await normalizer.normalize(Uint8List.fromList(notIcon.value)),
          isNull,
          reason: notIcon.key,
        );
      }
    });
  });
}
