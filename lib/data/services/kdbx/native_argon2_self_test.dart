import 'dart:convert';

import 'package:argon2_ffi_base/argon2_ffi_base.dart';
import 'package:flutter/foundation.dart';
import 'package:kdbx/kdbx.dart';
import 'package:kdbx/kdbx_advanced.dart';
import 'package:logging/logging.dart';

final _logger = Logger('NativeArgon2SelfTest');

/// Checks that an Argon2 implementation derives the same Argon2d and Argon2id hashes as
/// the pure Dart one, on tiny fixed parameters.
///
/// The native argon2_ffi plugin used to return an uninitialised buffer for Argon2id, which
/// silently produced vaults that no other KeePass client could open. A native library is
/// therefore only trusted after it passes this check.
class NativeArgon2SelfTest {
  const NativeArgon2SelfTest({this.reference = const PointyCastleArgon2()});

  /// The implementation whose hashes are taken as the truth.
  final Argon2 reference;

  /// The Argon2 variants checked, numbered as in the reference implementation.
  static const List<int> _checkedTypes = [
    KeyEncrypterKdf.argon2TypeD,
    KeyEncrypterKdf.argon2TypeId,
  ];

  /// Deliberately small parameters: the check must stay fast at start-up.
  static const int _memoryKibibytes = 256;
  static const int _iterations = 1;
  static const int _parallelism = 1;
  static const int _hashLength = 32;

  /*=======*/
  /* CHECK */
  /*=======*/
  /// True when [candidate] derives the expected hash for every checked variant.
  /// A wrong hash or an exception is logged as a warning and makes the check fail.
  bool passes(Argon2 candidate) {
    return _checkedTypes.every(
      (type) => _derivesTheReferenceHash(candidate, type),
    );
  }

  /// The same check for an implementation that only derives asynchronously: the
  /// WebAssembly build of the web version, which runs in a Web Worker.
  Future<bool> passesAsync(
    Future<Uint8List> Function(Argon2Arguments arguments) derive,
  ) async {
    for (final type in _checkedTypes) {
      if (!await _derivesTheReferenceHashAsync(derive, type)) {
        return false;
      }
    }

    return true;
  }

  bool _derivesTheReferenceHash(Argon2 candidate, int type) {
    final arguments = _argumentsFor(type);

    try {
      return _isReferenceHash(candidate.argon2(arguments), arguments);
    } catch (error, stackTrace) {
      _logFailure(type, error, stackTrace);
      return false;
    }
  }

  Future<bool> _derivesTheReferenceHashAsync(
    Future<Uint8List> Function(Argon2Arguments arguments) derive,
    int type,
  ) async {
    final arguments = _argumentsFor(type);

    try {
      return _isReferenceHash(await derive(arguments), arguments);
    } catch (error, stackTrace) {
      _logFailure(type, error, stackTrace);
      return false;
    }
  }

  /// True when [candidateHash] is the hash the reference derives from [arguments].
  bool _isReferenceHash(Uint8List candidateHash, Argon2Arguments arguments) {
    final expectedHash = reference.argon2(arguments);
    if (listEquals(candidateHash, expectedHash)) {
      return true;
    }

    _logger.warning(
      'Argon2 self-test failed: wrong hash for Argon2 type ${arguments.type}',
    );
    return false;
  }

  void _logFailure(int type, Object error, StackTrace stackTrace) {
    _logger.warning(
      'Argon2 self-test failed for Argon2 type $type',
      error,
      stackTrace,
    );
  }

  /*===========*/
  /* ARGUMENTS */
  /*===========*/
  /// Fixed key and salt, so that the check is deterministic.
  Argon2Arguments _argumentsFor(int type) {
    final key = Uint8List.fromList(utf8.encode('SubRosa Argon2 self-test key'));
    final salt = Uint8List.fromList(List<int>.generate(16, (index) => index));

    return Argon2Arguments(
      key,
      salt,
      _memoryKibibytes,
      _iterations,
      _hashLength,
      _parallelism,
      type,
      Consts.DefaultKdfVersion,
    );
  }
}
