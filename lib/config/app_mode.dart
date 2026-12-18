import 'package:flutter_riverpod/flutter_riverpod.dart';

/// How the application was launched.
enum AppMode {
  /// Opened by the user from the launcher.
  standard,

  /// Opened by the Android autofill service to choose or save an account.
  autofill,

  /// Opened in a web browser: the login comes first, the vault is downloaded from the
  /// server, unlocked in the page, and only lives in its memory.
  web,
}

/// Provides the launch mode, overridden in `main.dart`.
final appModeProvider = Provider<AppMode>((ref) => AppMode.standard);
