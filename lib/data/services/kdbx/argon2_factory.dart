import 'package:argon2_ffi_base/argon2_ffi_base.dart';
import 'package:subrosa_app/data/services/kdbx/background_argon2.dart';

/// The Argon2 implementation of Android, Linux and Windows: the native library in a
/// background isolate, or the pure Dart one when the library cannot be trusted.
///
/// The web version uses `web_argon2.dart` instead, through the conditional import of
/// `kdbx_service.dart`: a browser has neither isolates nor native libraries.
Argon2 createPlatformArgon2() => BackgroundArgon2.detect();
