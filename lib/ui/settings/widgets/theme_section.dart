import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/domain/models/themes/theme_definition.dart';
import 'package:subrosa_app/domain/models/themes/theme_selection.dart';
import 'package:subrosa_app/ui/core/themes/theme_controller.dart';
import 'package:subrosa_app/domain/models/platform/platform_exceptions.dart';
import 'package:subrosa_app/ui/core/ui/utils/platform_messages.dart';
import 'package:subrosa_app/ui/core/ui/widgets/app_dialogs.dart';
import 'package:subrosa_app/ui/core/ui/widgets/card_container.dart';
import 'package:subrosa_app/ui/core/ui/widgets/section_title.dart';
import 'package:subrosa_app/ui/settings/view_models/settings_viewmodel.dart';

/// Choice of the theme mode and of the light and dark themes, import of JSON themes.
class ThemeSection extends ConsumerWidget {
  const ThemeSection({super.key});

  Future<void> _importTheme(BuildContext context, WidgetRef ref) async {
    try {
      final theme = await ref
          .read(themeControllerProvider.notifier)
          .importTheme();
      if (theme != null && context.mounted) {
        showAppSnackBar(context, 'Thème « ${theme.name} » importé.');
      }
    } on FormatException catch (error) {
      if (context.mounted) {
        showAppSnackBar(context, error.message, isError: true);
      }
    } on FileDialogException {
      if (context.mounted) {
        showAppSnackBar(context, fileDialogUnavailableMessage, isError: true);
      }
    } catch (error) {
      /* An unreadable file, for example: never a silent failure */
      if (context.mounted) {
        showAppSnackBar(
          context,
          'L\'import du thème a échoué : $error',
          isError: true,
        );
      }
    }
  }

  List<DropdownMenuItem<String>> _itemsOf(
    List<ThemeDefinition> themes,
    String brightness,
  ) {
    return [
      for (final theme in themes)
        if (theme.brightness == brightness)
          DropdownMenuItem(
            value: theme.id,
            child: Text(theme.name, overflow: TextOverflow.ellipsis),
          ),
    ];
  }

  /// A value absent from the items would crash the dropdown: fall back to the first one.
  String? _validValue(List<DropdownMenuItem<String>> items, String value) {
    if (items.any((item) => item.value == value)) {
      return value;
    }

    return items.isEmpty ? null : items.first.value;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selection =
        ref.watch(themeControllerProvider).value ?? const ThemeSelection();
    final themes =
        ref.watch(availableThemesProvider).value ?? const <ThemeDefinition>[];
    final controller = ref.read(themeControllerProvider.notifier);
    final lightItems = _itemsOf(themes, 'light');
    final darkItems = _itemsOf(themes, 'dark');

    return CardContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionTitle(icon: Icons.color_lens_outlined, title: 'Thème'),

          DropdownButtonFormField<ThemeMode>(
            initialValue: selection.mode,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Apparence'),
            items: const [
              DropdownMenuItem(
                value: ThemeMode.system,
                child: Text('Comme le système'),
              ),
              DropdownMenuItem(value: ThemeMode.light, child: Text('Clair')),
              DropdownMenuItem(value: ThemeMode.dark, child: Text('Sombre')),
            ],
            onChanged: (mode) {
              if (mode != null) {
                controller.setMode(mode);
              }
            },
          ),

          const SizedBox(height: 12),

          DropdownButtonFormField<String>(
            initialValue: _validValue(lightItems, selection.lightThemeId),
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Thème clair'),
            items: lightItems,
            onChanged: (id) {
              if (id != null) {
                controller.setLightTheme(id);
              }
            },
          ),

          const SizedBox(height: 12),

          DropdownButtonFormField<String>(
            initialValue: _validValue(darkItems, selection.darkThemeId),
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Thème sombre'),
            items: darkItems,
            onChanged: (id) {
              if (id != null) {
                controller.setDarkTheme(id);
              }
            },
          ),

          /* The web version keeps no file in the browser, imported themes included */
          if (!ref.read(settingsViewModelProvider).isWeb) ...[
            const SizedBox(height: 12),

            OutlinedButton.icon(
              onPressed: () => _importTheme(context, ref),
              icon: const Icon(Icons.file_upload_outlined),
              label: const Text('Importer un thème (fichier JSON)'),
            ),
          ],
        ],
      ),
    );
  }
}
