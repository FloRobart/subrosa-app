import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subrosa_app/config/assets.dart';
import 'package:subrosa_app/data/repositories/themes/theme_repository_local.dart';
import 'package:subrosa_app/domain/models/themes/theme_definition.dart';
import 'package:subrosa_app/ui/core/themes/app_color_scheme.dart';
import 'package:subrosa_app/ui/core/themes/avatar_colors.dart';
import 'package:subrosa_app/ui/core/themes/status_colors.dart';
import 'package:subrosa_app/ui/core/themes/theme.dart';
import 'package:subrosa_app/utils/color_contrast.dart';

/// Contrasts that the WCAG ask for (level AA) for a text, and for an icon or the border
/// of a control.
const double _textContrast = 4.5;
const double _graphicContrast = 3;

/// The least that an imported theme can give.
const List<ThemeDefinition> _seedOnlyThemes = [
  ThemeDefinition(
    id: 'seed_only_dark',
    name: 'Seed only',
    brightness: 'dark',
    colors: ThemeColors(seed: '#A51937'),
  ),
  ThemeDefinition(
    id: 'seed_only_light',
    name: 'Seed only',
    brightness: 'light',
    colors: ThemeColors(seed: '#A51937'),
  ),
];

ThemeDefinition _readTheme(String path) {
  return const ThemeRepositoryLocal().parseTheme(File(path).readAsStringSync());
}

/// Distance of [color] from a pure grey, from 0 (a grey) to 1 (a vivid color).
double _tintOf(Color color) {
  final channels = [color.r, color.g, color.b];

  return channels.reduce(max) - channels.reduce(min);
}

void _expectContrast(
  Color foreground,
  Color background,
  double minimum, {
  required String reason,
}) {
  expect(
    contrastRatio(foreground, background),
    greaterThanOrEqualTo(minimum),
    reason: reason,
  );
}

void main() {
  final bundledThemes = Assets.bundledThemes.map(_readTheme).toList();
  final themes = [
    ...bundledThemes,
    _readTheme('assets/themes/example_custom_theme.json'),
    ..._seedOnlyThemes,
  ];

  for (final theme in themes) {
    group('The theme ${theme.id}', () {
      final colors = AppTheme.fromDefinition(theme).colorScheme;
      final statusColors = StatusColors.forBrightness(colors.brightness);
      final surfaces = {
        'background': colors.surface,
        'card': colors.surfaceContainerLow,
        'menu': colors.surfaceContainer,
        'dialog': colors.surfaceContainerHigh,
      };
      final noticeAccents = {
        'proposal': colors.secondary,
        'warning': statusColors.warning,
        'error': colors.error,
      };

      test('has texts that can be read on every surface', () {
        final textColors = {
          'text': colors.onSurface,
          'secondary text': colors.onSurfaceVariant,
          'link': colors.secondary,
          'error': colors.error,
          'success': statusColors.success,
          'warning': statusColors.warning,
          'information': statusColors.info,
        };

        for (final MapEntry(key: surfaceName, value: surface)
            in surfaces.entries) {
          for (final MapEntry(key: textName, value: text)
              in textColors.entries) {
            _expectContrast(
              text,
              surface,
              _textContrast,
              reason: '$textName on the $surfaceName',
            );
          }
        }
      });

      test('has notices that can be read', () {
        for (final MapEntry(key: name, value: accent)
            in noticeAccents.entries) {
          final notice = tintCard(colors.surfaceContainerLow, accent);

          _expectContrast(
            colors.onSurface,
            notice,
            _textContrast,
            reason: 'text of a notice: $name',
          );
          _expectContrast(
            colors.secondary,
            notice,
            _textContrast,
            reason: 'link of a notice: $name',
          );
          _expectContrast(
            accent,
            notice,
            _graphicContrast,
            reason: 'icon of a notice: $name',
          );
        }
      });

      test('has buttons and messages whose text can be read', () {
        final filledColors = {
          'main action': (colors.onPrimary, colors.primary),
          'answer to a dialog': (colors.onSecondary, colors.secondary),
          'deletion': (colors.onError, colors.error),
          'message': (colors.onInverseSurface, colors.inverseSurface),
        };

        for (final MapEntry(key: name, value: (text, background))
            in filledColors.entries) {
          _expectContrast(text, background, _textContrast, reason: name);
        }
      });

      test('has controls that stand out from what is behind them', () {
        for (final MapEntry(key: surfaceName, value: surface)
            in surfaces.entries) {
          _expectContrast(
            colors.outline,
            surface,
            _graphicContrast,
            reason: 'border of a field on the $surfaceName',
          );
        }

        for (final surfaceName in ['background', 'card']) {
          _expectContrast(
            colors.primary,
            surfaces[surfaceName]!,
            _graphicContrast,
            reason: 'main button on the $surfaceName',
          );
        }

        _expectContrast(
          colors.tertiary,
          colors.tertiaryContainer,
          _graphicContrast,
          reason: 'icon of a folder',
        );
      });
    });
  }

  test('A theme without a secondary color has links that can be read', () {
    const darkPrimaryTheme = ThemeColors(seed: '#A51937', primary: '#5A0F20');
    final colors = buildAppColorScheme(darkPrimaryTheme, Brightness.dark);

    _expectContrast(
      colors.secondary,
      colors.surfaceContainerLow,
      _textContrast,
      reason: 'link on a card',
    );
  });

  for (final theme in bundledThemes) {
    test('The theme ${theme.id} never tints its surfaces nor its texts', () {
      final colors = AppTheme.fromDefinition(theme).colorScheme;
      final neutralColors = [
        colors.surface,
        colors.surfaceContainerLow,
        colors.surfaceContainer,
        colors.surfaceContainerHigh,
        colors.surfaceContainerHighest,
        colors.outline,
        colors.outlineVariant,
        colors.onSurfaceVariant,
        colors.onSurface,
      ];

      for (final color in neutralColors) {
        expect(_tintOf(color), lessThan(0.01), reason: '$color');
      }
    });
  }

  test('The bundled dark themes have an almost black background', () {
    final darkThemes = bundledThemes.where(
      (theme) => theme.brightness == 'dark',
    );
    expect(darkThemes, isNotEmpty);

    for (final theme in darkThemes) {
      final background = AppTheme.fromDefinition(theme).colorScheme.surface;

      expect(
        contrastRatio(background, Colors.black),
        lessThan(1.1),
        reason: theme.id,
      );
    }
  });

  test('The avatars stand out from the cards of the bundled themes', () {
    for (final theme in bundledThemes) {
      final card = AppTheme.fromDefinition(
        theme,
      ).colorScheme.surfaceContainerLow;

      for (final avatarColor in avatarColors) {
        _expectContrast(
          avatarColor,
          card,
          _graphicContrast,
          reason: '$avatarColor in ${theme.id}',
        );
      }
    }
  });

  test('The first frames have the colors of the theme files that load', () {
    expect(
      AppTheme.fallbackLight,
      _readTheme('assets/themes/subrosa_light.json'),
    );
    expect(
      AppTheme.fallbackDark,
      _readTheme('assets/themes/subrosa_dark.json'),
    );
  });
}
