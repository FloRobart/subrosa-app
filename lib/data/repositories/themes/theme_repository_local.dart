import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:subrosa_app/config/assets.dart';
import 'package:subrosa_app/config/constantes.dart';
import 'package:subrosa_app/domain/models/platform/platform_exceptions.dart';
import 'package:subrosa_app/domain/models/themes/theme_definition.dart';
import 'package:subrosa_app/utils/hex_color.dart';

/// Themes stored as JSON files, in the assets and in the private storage.
class ThemeRepositoryLocal {
  const ThemeRepositoryLocal();

  static const Set<String> _brightnessValues = {'light', 'dark'};

  /*=========*/
  /* BUNDLED */
  /*=========*/
  Future<List<ThemeDefinition>> loadBundledThemes() async {
    final themes = <ThemeDefinition>[];
    for (final assetPath in Assets.bundledThemes) {
      themes.add(parseTheme(await rootBundle.loadString(assetPath)));
    }

    return themes;
  }

  /*==========*/
  /* IMPORTED */
  /*==========*/
  Future<Directory> _importedThemesDirectory() async {
    final supportDirectory = await getApplicationSupportDirectory();
    final directory = Directory(
      path.join(supportDirectory.path, Constantes.importedThemesFolderName),
    );
    await directory.create(recursive: true);

    return directory;
  }

  /// The imported themes, a file that became unreadable is skipped. A browser keeps no
  /// file: the web version has none.
  Future<List<ThemeDefinition>> loadImportedThemes() async {
    if (kIsWeb) {
      return const [];
    }

    final directory = await _importedThemesDirectory();
    final themes = <ThemeDefinition>[];

    await for (final entity in directory.list()) {
      if (entity is! File || path.extension(entity.path) != '.json') {
        continue;
      }
      try {
        themes.add(parseTheme(await entity.readAsString()));
      } on FormatException {
        continue;
      }
    }

    themes.sort((first, second) => first.name.compareTo(second.name));
    return themes;
  }

  Future<void> saveImportedTheme(ThemeDefinition theme, String content) async {
    final directory = await _importedThemesDirectory();
    final file = File(path.join(directory.path, '${theme.id}.json'));
    await file.writeAsString(content, flush: true);
  }

  Future<void> deleteImportedTheme(String id) async {
    final directory = await _importedThemesDirectory();
    final file = File(path.join(directory.path, '$id.json'));
    if (await file.exists()) {
      await file.delete();
    }
  }

  /// Lets the user choose a theme file. Null when cancelled.
  /// Throws [FileDialogException] when the dialog of the platform cannot be shown (on
  /// Linux it comes from the XDG desktop portal, which may be missing).
  Future<String?> pickThemeFileContent() async {
    final PlatformFile? picked;
    try {
      picked = await FilePicker.pickFile(
        dialogTitle: 'Choisir un thème (fichier JSON)',
        type: FileType.custom,
        allowedExtensions: const ['json'],
      );
    } on Object catch (error) {
      throw FileDialogException(error);
    }
    if (picked == null) {
      return null;
    }

    try {
      return utf8.decode(await picked.readAsBytes());
    } finally {
      /* On a phone the picker leaves a copy of the file in the cache of the application */
      try {
        await FilePicker.clearTemporaryFiles();
      } on Object catch (_) {
        /* Not supported on every platform */
      }
    }
  }

  /*=========*/
  /* PARSING */
  /*=========*/
  /// Reads a theme and checks that its colors and brightness can be used.
  ThemeDefinition parseTheme(String content) {
    final ThemeDefinition theme;
    try {
      theme = ThemeDefinition.fromJson(
        jsonDecode(content) as Map<String, dynamic>,
      );
    } on Object catch (error) {
      throw FormatException('Thème illisible : $error');
    }

    _validate(theme);
    return theme;
  }

  void _validate(ThemeDefinition theme) {
    if (theme.id.trim().isEmpty || theme.name.trim().isEmpty) {
      throw const FormatException('Le thème doit avoir un "id" et un "name".');
    }
    if (!RegExp(r'^[a-z0-9_-]+$').hasMatch(theme.id)) {
      throw const FormatException(
        'L\'"id" du thème ne peut contenir que des minuscules, chiffres, "_" et "-".',
      );
    }
    if (!_brightnessValues.contains(theme.brightness)) {
      throw const FormatException(
        '"brightness" doit valoir "light" ou "dark".',
      );
    }

    final colors = {
      'seed': theme.colors.seed,
      'primary': theme.colors.primary,
      'secondary': theme.colors.secondary,
      'tertiary': theme.colors.tertiary,
      'surface': theme.colors.surface,
      'error': theme.colors.error,
    };
    for (final color in colors.entries) {
      final value = color.value;
      if (value != null && parseHexColorValue(value) == null) {
        throw FormatException(
          'La couleur "${color.key}" doit être au format #RRGGBB.',
        );
      }
    }
  }
}
