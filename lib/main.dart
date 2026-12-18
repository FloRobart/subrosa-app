import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:logging/logging.dart';
import 'package:subrosa_app/app.dart';
import 'package:subrosa_app/config/app_config.dart';
import 'package:subrosa_app/config/app_mode.dart';
import 'package:subrosa_app/data/services/autofill/domain_matching_providers.dart';
import 'package:subrosa_app/domain/use_cases/auth/login/login_usecase.dart';
import 'package:subrosa_app/domain/use_cases/autofill/autofill_usecase.dart';
import 'package:subrosa_app/domain/use_cases/settings/settings_usecase.dart';
import 'package:subrosa_app/domain/use_cases/web/web_session_usecase.dart';
import 'package:subrosa_app/utils/platform_info.dart';

final _logger = Logger('main');

void main() {
  /* The same code runs in a browser, where the vault comes from the server */
  runSubRosa(kIsWeb ? AppMode.web : AppMode.standard);
}

/// Entry point used by the Android autofill service (see AutofillActivity.kt).
@pragma('vm:entry-point')
void autofillEntryPoint() {
  runSubRosa(AppMode.autofill);
}

/// Starts the application in the given mode.
void runSubRosa(AppMode mode) {
  /// Keep binding initialization and runApp in the same zone.
  runZonedGuarded(
    () async {
      WidgetsFlutterBinding.ensureInitialized();

      /// Set system UI mode to manual to control status bar and navigation bar visibility.
      /// A browser has no such bars, and does not answer this call.
      if (!kIsWeb) {
        SystemChrome.setEnabledSystemUIMode(
          SystemUiMode.manual,
          overlays: [SystemUiOverlay.top, SystemUiOverlay.bottom],
        );
      }

      /// The logs of the services (for example a native Argon2 library that fails its
      /// self-test and is replaced by the pure Dart one) are printed in debug builds only:
      /// a release build writes nothing to the system log.
      Logger.root.level = kDebugMode ? Level.INFO : Level.OFF;
      if (kDebugMode) {
        Logger.root.onRecord.listen((record) {
          debugPrint(
            '${record.level.name} ${record.loggerName}: ${record.message}',
          );
        });
      }

      /// Capture Flutter framework errors
      FlutterError.onError = (details) {
        if (kDebugMode) {
          FlutterError.presentError(details);
        }
      };

      // Initialize config from runtime + compile-time sources.
      await AppConfig.load();

      // Initialize intl locale data for formatting dates (French)
      await initializeDateFormatting(AppConfig.localization);
      Intl.defaultLocale = AppConfig.localization;

      /* The public suffix list is parsed once, before the first autofill request */
      final publicSuffixList = await loadBundledPublicSuffixList();

      final container = ProviderContainer(
        overrides: [
          appModeProvider.overrideWithValue(mode),
          publicSuffixListProvider.overrideWithValue(publicSuffixList),
        ],
      );
      await _applyStartupSettings(container, mode);

      runApp(
        UncontrolledProviderScope(container: container, child: const App()),
      );
    },
    (error, stack) {
      _logger.severe('Uncaught zone error: $error', error, stack);
    },
  );
}

/// Applies the settings that act on the platform before the first screen is shown.
Future<void> _applyStartupSettings(
  ProviderContainer container,
  AppMode mode,
) async {
  await container.read(settingsUseCaseProvider).applyPlatformSettings();

  /* A browser keeps no vault from one visit to the next: the web version starts
     every visit from the account */
  if (mode == AppMode.web) {
    await container.read(webSessionUseCaseProvider).startVisit();
    return;
  }

  /* The autofill window starts while the application may be waiting for a login code:
     the user fills the password of the mailbox with SubRosa to read that code. The
     pending login belongs to the application, which is the only one to forget it */
  if (mode == AppMode.standard) {
    await container.read(loginUseCaseProvider).discardPendingLogin();
  }

  if (!PlatformInfo.isAndroid) {
    return;
  }
  try {
    await container.read(autofillUseCaseProvider).configure();
  } catch (error) {
    _logger.warning('Autofill configuration failed: $error');
  }
}
