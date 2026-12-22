import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/config/app_config.dart';
import 'package:subrosa_app/config/app_mode.dart';
import 'package:subrosa_app/domain/models/themes/theme_definition.dart';
import 'package:subrosa_app/domain/models/themes/theme_selection.dart';
import 'package:subrosa_app/routing/router.dart';
import 'package:subrosa_app/ui/core/themes/theme.dart';
import 'package:subrosa_app/ui/core/themes/theme_controller.dart';
import 'package:subrosa_app/ui/core/ui/widgets/auto_lock_observer.dart';
import 'package:subrosa_app/ui/core/ui/widgets/auto_sync_observer.dart';
import 'package:subrosa_app/ui/core/ui/widgets/web_session_guard.dart';

/// Root of the application.
class App extends ConsumerWidget {
  const App({super.key});

  Locale _buildLocaleFromConfig(String localeConfig) {
    final normalized = localeConfig.trim().replaceAll('-', '_');
    final parts = normalized.split('_');
    final languageCode = parts.isNotEmpty && parts.first.isNotEmpty
        ? parts.first.toLowerCase()
        : 'fr';
    final countryCode = parts.length > 1 && parts[1].isNotEmpty
        ? parts[1].toUpperCase()
        : null;

    return Locale(languageCode, countryCode);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themes =
        ref.watch(availableThemesProvider).value ?? const <ThemeDefinition>[];
    final selection =
        ref.watch(themeControllerProvider).value ?? const ThemeSelection();
    final appLocale = _buildLocaleFromConfig(AppConfig.localization);
    final isWeb = ref.read(appModeProvider) == AppMode.web;

    return MaterialApp.router(
      /* Title */
      title: AppConfig.appName,

      /* Localization */
      locale: appLocale,
      supportedLocales: [appLocale],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],

      /* Theming: the light and dark themes chosen by the user, from their JSON files */
      theme: AppTheme.fromDefinition(
        AppTheme.resolve(themes, selection.lightThemeId, Brightness.light),
      ),
      darkTheme: AppTheme.fromDefinition(
        AppTheme.resolve(themes, selection.darkThemeId, Brightness.dark),
      ),
      themeMode: selection.mode,

      /* Routing */
      routerConfig: ref.watch(routerProvider),

      /* Automatic lock and synchronisation around every screen. The lock observes the
         lifecycle first: at the return to the foreground, the vault is locked before the
         synchronisation decides between checking the server and synchronising. The web
         version also guards the vault that only lives in its page. */
      builder: (context, child) {
        final screens = AutoLockObserver(
          child: AutoSyncObserver(child: child ?? const SizedBox.shrink()),
        );
        if (!isWeb) {
          return screens;
        }

        return WebSessionGuard(child: screens);
      },

      /* Debug */
      debugShowCheckedModeBanner: false,
    );
  }
}
