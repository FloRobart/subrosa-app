import 'dart:convert';
import 'dart:typed_data';

import 'package:argon2_ffi_base/argon2_ffi_base.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kdbx/kdbx.dart';
import 'package:kdbx/kdbx_advanced.dart';
import 'package:logging/logging.dart';
import 'package:subrosa_app/data/services/kdbx/background_argon2.dart';
import 'package:subrosa_app/data/services/kdbx/native_argon2_self_test.dart';

/// A fake native implementation: correct for every variant except [brokenType],
/// for which it returns zeros instead of the hash.
///
/// With [brokenType] = Argon2id this is exactly the behaviour of argon2_ffi 1.0.0+2 on a
/// real device, where the C code only handled Argon2d and Argon2i.
class _FakeNativeArgon2 extends Argon2 {
  const _FakeNativeArgon2({this.brokenType});

  final int? brokenType;

  @override
  bool get isFfi => true;

  @override
  bool get isImplemented => true;

  @override
  Uint8List argon2(Argon2Arguments args) {
    if (args.type == brokenType) {
      return Uint8List(args.length);
    }

    return const PointyCastleArgon2().argon2(args);
  }

  @override
  Future<Uint8List> argon2Async(Argon2Arguments args) =>
      Future.value(argon2(args));
}

/// A fake native implementation whose every call fails, like a library with a missing symbol.
class _ThrowingArgon2 extends Argon2 {
  const _ThrowingArgon2();

  @override
  bool get isFfi => true;

  @override
  bool get isImplemented => true;

  @override
  Uint8List argon2(Argon2Arguments args) =>
      throw StateError('hp_argon2_hash failed');

  @override
  Future<Uint8List> argon2Async(Argon2Arguments args) =>
      Future.value(argon2(args));
}

void main() {
  /// The warnings logged during a test.
  late List<LogRecord> warnings;

  setUp(() {
    warnings = [];
    final subscription = Logger.root.onRecord
        .where((record) => record.level >= Level.WARNING)
        .listen(warnings.add);
    addTearDown(subscription.cancel);
  });

  group('BackgroundArgon2.detect', () {
    test(
      'keeps the native implementation when it derives the same hashes as Dart',
      () {
        final argon2 = BackgroundArgon2.detect(
          loadNative: () => const _FakeNativeArgon2(),
        );

        expect(argon2.useNative, isTrue);
        expect(argon2.isFfi, isTrue);
        expect(warnings, isEmpty);
      },
    );

    test('falls back to Dart when the native Argon2id hash is wrong', () {
      final argon2 = BackgroundArgon2.detect(
        loadNative: () =>
            const _FakeNativeArgon2(brokenType: KeyEncrypterKdf.argon2TypeId),
      );

      expect(argon2.useNative, isFalse);
      expect(argon2.isFfi, isFalse);
      expect(
        warnings.map((record) => record.message),
        contains(contains('wrong hash')),
      );
    });

    test('falls back to Dart when the native Argon2d hash is wrong', () {
      final argon2 = BackgroundArgon2.detect(
        loadNative: () =>
            const _FakeNativeArgon2(brokenType: KeyEncrypterKdf.argon2TypeD),
      );

      expect(argon2.useNative, isFalse);
    });

    test('falls back to Dart when the native call throws', () {
      final argon2 = BackgroundArgon2.detect(
        loadNative: () => const _ThrowingArgon2(),
      );

      expect(argon2.useNative, isFalse);
      expect(warnings, isNotEmpty);
    });

    test('falls back to Dart when the native library cannot be loaded', () {
      final argon2 = BackgroundArgon2.detect(
        loadNative: () => throw ArgumentError('libargon2_ffi.so not found'),
      );

      expect(argon2.useNative, isFalse);
      expect(warnings, isNotEmpty);
    });
  });

  group('NativeArgon2SelfTest', () {
    test('accepts the reference implementation itself', () {
      expect(
        const NativeArgon2SelfTest().passes(const PointyCastleArgon2()),
        isTrue,
      );
    });

    test('rejects an implementation that is only wrong for Argon2id', () {
      const onlyArgon2idBroken = _FakeNativeArgon2(
        brokenType: KeyEncrypterKdf.argon2TypeId,
      );

      expect(const NativeArgon2SelfTest().passes(onlyArgon2idBroken), isFalse);
    });
  });

  test(
    'the Dart fallback derives the same key as PointyCastle, in an isolate',
    () async {
      final arguments = Argon2Arguments(
        Uint8List.fromList(utf8.encode('correct horse battery staple')),
        Uint8List.fromList(List<int>.generate(32, (index) => index)),
        1024,
        1,
        32,
        1,
        KeyEncrypterKdf.argon2TypeId,
        Consts.DefaultKdfVersion,
      );

      final derived = await const BackgroundArgon2(
        useNative: false,
      ).argon2Async(arguments);

      expect(derived, const PointyCastleArgon2().argon2(arguments));
    },
  );
}
