import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';

/// The operating system the application runs on, safe to ask on every platform.
///
/// `Platform` of `dart:io` throws in a browser: the code that also runs in the web
/// version asks this class instead, which answers false for every system there.
class PlatformInfo {
  PlatformInfo._();

  static bool get isAndroid => !kIsWeb && Platform.isAndroid;

  static bool get isIOS => !kIsWeb && Platform.isIOS;

  static bool get isMacOS => !kIsWeb && Platform.isMacOS;

  static bool get isWindows => !kIsWeb && Platform.isWindows;
}
