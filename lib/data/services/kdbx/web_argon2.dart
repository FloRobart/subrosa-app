import 'dart:typed_data';

import 'package:argon2_ffi_base/argon2_ffi_base.dart';
import 'package:kdbx/kdbx_advanced.dart';
import 'package:subrosa_app/data/services/kdbx/argon2_worker_client.dart';
import 'package:subrosa_app/data/services/kdbx/native_argon2_self_test.dart';
import 'package:subrosa_app/domain/models/vault/vault_exceptions.dart';

/// The Argon2 implementation of the web version, used in place of the one of
/// `argon2_factory.dart` through the conditional import of `kdbx_service.dart`.
Argon2 createPlatformArgon2() => WebArgon2(worker: Argon2WorkerClient());

/// Argon2 key derivation of the web version.
///
/// A browser has neither the isolates nor the native library of the other platforms, and
/// the pure Dart implementation would freeze the page for tens of seconds. A WebAssembly
/// build of Argon2 (see `web/argon2/VENDORED.md`) runs in a Web Worker instead: the page
/// stays responsive while a vault is opened or saved.
///
/// The worker is only trusted once it derived the same hashes as the pure Dart
/// implementation on tiny parameters ([NativeArgon2SelfTest]): a wrong key would produce
/// vaults that no other KeePass client can open.
class WebArgon2 extends Argon2 {
  WebArgon2({required Argon2WorkerClient worker}) : _worker = worker;

  final Argon2WorkerClient _worker;

  /// The self-test, run once before the first derivation.
  Future<void>? _selfTest;

  /// The only Argon2 version built into the WebAssembly module: 1.3, the one KeePass
  /// has written since the first KDBX 4 files.
  static const int _workerArgon2Version = 0x13;

  /// The screens treat the WebAssembly build like the native library: both derive the
  /// key of a vault with the default settings in about a second.
  @override
  bool get isFfi => true;

  @override
  bool get isImplemented => true;

  /// A browser cannot wait for the worker without freezing the page: only the
  /// asynchronous derivation exists here.
  @override
  Uint8List argon2(Argon2Arguments args) {
    throw UnsupportedError('Argon2 only runs asynchronously in a browser.');
  }

  /// Throws [Argon2UnavailableException] when the browser cannot derive the key.
  @override
  Future<Uint8List> argon2Async(Argon2Arguments args) async {
    if (args.version != _workerArgon2Version) {
      /* Only a file written by hand uses an older version: derived right, but slowly */
      return const PointyCastleArgon2().argon2Async(args);
    }

    await (_selfTest ??= _runSelfTest());
    return _worker.derive(args);
  }

  Future<void> _runSelfTest() async {
    final passes = await const NativeArgon2SelfTest().passesAsync(
      _worker.derive,
    );
    if (!passes) {
      throw const Argon2UnavailableException();
    }
  }
}
