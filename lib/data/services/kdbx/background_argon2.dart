import 'dart:isolate';

import 'package:argon2_ffi_base/argon2_ffi_base.dart';
import 'package:flutter/foundation.dart';
import 'package:kdbx/kdbx_advanced.dart';
import 'package:logging/logging.dart';
import 'package:subrosa_app/data/services/kdbx/native_argon2_self_test.dart';

final _logger = Logger('BackgroundArgon2');

/// Argon2 key derivation run in a background isolate, so that the interface stays
/// responsive while a vault is opened or saved (the derivation takes a few hundred
/// milliseconds on purpose, to slow down brute force attacks).
///
/// The native implementation of the argon2_ffi plugin is used when its library can be
/// loaded and passes the [NativeArgon2SelfTest], otherwise the pure Dart implementation
/// of the kdbx package takes over.
class BackgroundArgon2 extends Argon2 {
  const BackgroundArgon2({required this.useNative});

  /*===========*/
  /* DETECTION */
  /*===========*/
  /// Detects whether the native library of the argon2_ffi plugin is available and
  /// trustworthy. A library that cannot be loaded, throws or derives a wrong hash is
  /// never used: a wrong key would produce vaults that no other KeePass client can open.
  ///
  /// [loadNative] is only replaced by the tests.
  factory BackgroundArgon2.detect({
    Argon2 Function() loadNative = Argon2FfiFlutter.new,
  }) {
    final native = _loadNativeOrNull(loadNative);
    if (native == null) {
      return const BackgroundArgon2(useNative: false);
    }

    final trusted = const NativeArgon2SelfTest().passes(native);
    if (!trusted) {
      _logger.warning(
        'Native Argon2 rejected by the self-test, using the Dart implementation',
      );
    }

    return BackgroundArgon2(useNative: trusted);
  }

  static Argon2? _loadNativeOrNull(Argon2 Function() loadNative) {
    try {
      return loadNative();
    } catch (error) {
      _logger.warning(
        'Native Argon2 unavailable, using the Dart implementation',
        error,
      );
      return null;
    }
  }

  /// True when the key derivation runs with the native library.
  final bool useNative;

  @override
  bool get isFfi => useNative;

  @override
  bool get isImplemented => true;

  /*============*/
  /* DERIVATION */
  /*============*/
  @override
  Uint8List argon2(Argon2Arguments args) =>
      _createDelegate(useNative).argon2(args);

  @override
  Future<Uint8List> argon2Async(Argon2Arguments args) {
    final useNative = this.useNative;
    return Isolate.run(() => _createDelegate(useNative).argon2(args));
  }

  /// The delegate is created inside the isolate: a dynamic library handle cannot be shared.
  static Argon2 _createDelegate(bool useNative) {
    if (useNative) {
      return Argon2FfiFlutter();
    }

    return const PointyCastleArgon2();
  }
}
