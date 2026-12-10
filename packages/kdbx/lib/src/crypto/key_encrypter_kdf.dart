import 'dart:convert';
import 'dart:typed_data';

import 'package:argon2_ffi_base/argon2_ffi_base.dart';
import 'package:crypto/crypto.dart' as crypto;
import 'package:isolates/isolate_runner.dart';
import 'package:kdbx/kdbx.dart';
import 'package:kdbx/src/kdbx_var_dictionary.dart';
import 'package:kdbx/src/utils/byte_utils.dart';
import 'package:logging/logging.dart';
import 'package:pointycastle/export.dart';

final _logger = Logger('key_encrypter_kdf');

enum KdfType {
  Argon2,
  Argon2id,
  Aes,
}

class KdfField<T extends Object> {
  KdfField(this.field, this.type);

  final String field;
  final ValueType<T> type;

  static final uuid = KdfField(r'$UUID', ValueType.typeBytes);
  static final salt = KdfField('S', ValueType.typeBytes);
  static final parallelism = KdfField('P', ValueType.typeUInt32);
  static final memory = KdfField('M', ValueType.typeUInt64);
  static final iterations = KdfField('I', ValueType.typeUInt64);
  static final version = KdfField('V', ValueType.typeUInt32);
  static final secretKey = KdfField('K', ValueType.typeBytes);
  static final assocData = KdfField('A', ValueType.typeBytes);

  /// SubRosa patch: KeePass declares the AES-KDF rounds as a UInt64, and
  /// KeePass 2.x refuses a file where they are stored with another type.
  /// Upstream wrote them as an Int64. Reading accepts both types.
  static final rounds = KdfField('R', ValueType.typeUInt64);

  static final fields = [
    salt,
    parallelism,
    memory,
    iterations,
    version,
    secretKey,
    assocData,
    rounds,
  ];

  static void debugAll(VarDictionary dict) {
    _logger.fine(
      'VarDictionary{\n${fields.map((f) => f.debug(dict)).join('\n')}',
    );
  }

  T? read(VarDictionary dict) => dict.get(type, field);
  void write(VarDictionary dict, T value) => dict.set(type, field, value);
  VarDictionaryItem<T> item(T value) =>
      VarDictionaryItem<T>(field, type, value);

  String debug(VarDictionary dict) {
    final value = dict.get(type, field);
    final strValue = type == ValueType.typeBytes
        ? ByteUtils.toHexList(value as Uint8List?)
        : value;
    return '$field=$strValue';
  }
}

class KeyEncrypterKdf {
  KeyEncrypterKdf(this.argon2);

  static const kdfUuids = <String, KdfType>{
    '72Nt34wpREuR96mkA+MKDA==': KdfType.Argon2,
    /* SubRosa patch: Argon2id, the default of KeePassXC and supported by KeePassDX */
    'nimLGVbbR3OyPfw+xvCh5g==': KdfType.Argon2id,
    'ydnzmmKKRGC/dA0IwYpP6g==': KdfType.Aes,
  };

  /// Argon2 variant identifiers, as defined by the reference implementation.
  static const int argon2TypeD = 0;
  static const int argon2TypeId = 2;
  static KdbxUuid kdfUuidForType(KdfType type) {
    final uuid = kdfUuids.entries
        .firstWhere((element) => element.value == type)
        .key;
    return KdbxUuid(uuid);
  }

  static KdfType kdfTypeFor(VarDictionary kdfParameters) {
    final uuid = KdfField.uuid.read(kdfParameters);
    if (uuid == null) {
      throw KdbxCorruptedFileException('No Kdf UUID');
    }
    final kdfUuid = base64.encode(uuid);
    return kdfUuids[kdfUuid] ??
        (() => throw KdbxCorruptedFileException(
          'Invalid KDF UUID ${uuid.encodeBase64()}',
        ))();
  }

  final Argon2 argon2;

  /// Bounds of the Argon2 parameters, as defined by the reference
  /// implementation. Its cost parameters are 32-bit unsigned integers.
  static const int _maxUint32 = 0xFFFFFFFF;
  static const int _minArgon2MemoryKibibytes = 8;
  static const int _maxArgon2Lanes = 0xFFFFFF;
  static const List<int> _argon2Versions = [0x10, 0x13];

  Future<Uint8List> encrypt(Uint8List key, VarDictionary kdfParameters) async {
    final kdfType = kdfTypeFor(kdfParameters);
    switch (kdfType) {
      case KdfType.Argon2:
        _logger.fine('Must be using argon2d');
        return await encryptArgon2(key, kdfParameters, argon2Type: argon2TypeD);
      case KdfType.Argon2id:
        _logger.fine('Must be using argon2id');
        return await encryptArgon2(
          key,
          kdfParameters,
          argon2Type: argon2TypeId,
        );
      case KdfType.Aes:
        _logger.fine('Must be using aes');
        return await encryptAes(key, kdfParameters);
    }
  }

  Future<Uint8List> encryptArgon2(
    Uint8List key,
    VarDictionary kdfParameters, {
    int argon2Type = argon2TypeD,
  }) async {
    return await argon2.argon2Async(
      _argon2ArgumentsOf(key, kdfParameters, argon2Type),
    );
  }

  /// The arguments of the derivation, read from the header of the file.
  ///
  /// SubRosa patch: anybody can craft the header of a file. A UInt64 above
  /// 2^63 reads as a negative Dart integer, and a value beyond 32 bits was
  /// truncated by the native library into an enormous cost: the derivation
  /// froze the device. Missing or out of range parameters now make the file
  /// corrupted, before anything is derived.
  Argon2Arguments _argon2ArgumentsOf(
    Uint8List key,
    VarDictionary kdfParameters,
    int argon2Type,
  ) {
    final salt = KdfField.salt.read(kdfParameters);
    final memoryBytes = KdfField.memory.read(kdfParameters);
    final iterations = KdfField.iterations.read(kdfParameters);
    final parallelism = KdfField.parallelism.read(kdfParameters);
    final version = KdfField.version.read(kdfParameters);
    if (salt == null ||
        memoryBytes == null ||
        iterations == null ||
        parallelism == null ||
        version == null) {
      throw KdbxCorruptedFileException('Missing Argon2 parameter.');
    }

    final memoryKibibytes = memoryBytes ~/ 1024;
    _requireInRange(
      'Argon2 memory (KiB)',
      memoryKibibytes,
      _minArgon2MemoryKibibytes,
      _maxUint32,
    );
    _requireInRange('Argon2 iterations', iterations, 1, _maxUint32);
    _requireInRange('Argon2 parallelism', parallelism, 1, _maxArgon2Lanes);
    if (!_argon2Versions.contains(version)) {
      throw KdbxCorruptedFileException('Unknown Argon2 version $version.');
    }

    return Argon2Arguments(
      key,
      salt,
      memoryKibibytes,
      iterations,
      32,
      parallelism,
      argon2Type,
      version,
    );
  }

  /// Throws [KdbxCorruptedFileException] when [value] is outside
  /// [minimum]..[maximum].
  static void _requireInRange(
    String parameterName,
    int value,
    int minimum,
    int maximum,
  ) {
    if (value >= minimum && value <= maximum) {
      return;
    }

    throw KdbxCorruptedFileException(
      '$parameterName $value is outside $minimum..$maximum.',
    );
  }

  Future<Uint8List> encryptAes(
    Uint8List key,
    VarDictionary kdfParameters,
  ) async {
    final encryptionKey = KdfField.salt.read(kdfParameters)!;
    final rounds = KdfField.rounds.read(kdfParameters);
    assert(encryptionKey.length == 32);

    /* SubRosa patch: a UInt64 above 2^63 reads as a negative Dart integer */
    if (rounds == null || rounds < 0) {
      throw KdbxCorruptedFileException('Invalid AES-KDF rounds $rounds.');
    }
    return await encryptAesAsync(EncryptAesArgs(encryptionKey, key, rounds));
  }

  static Future<Uint8List> encryptAesAsync(EncryptAesArgs args) async {
    if (KdbxFormat.dartWebWorkaround) {
      return _encryptAesSync(args);
    }
    final runner = await IsolateRunner.spawn();
    final s = Stopwatch()..start();
    try {
      _logger.finest(
        'Starting encryptAes for ${args.rounds} '
        'rounds in isolate. ${args.encryptionKey!.length} ${args.key.length}',
      );
      return await runner.run(_encryptAesSync, args);
    } finally {
      _logger.finest('Done aes encrypt. ${s.elapsed}');
      await runner.kill();
    }
  }

  static Uint8List _encryptAesSync(EncryptAesArgs args) {
    final cipher = ECBBlockCipher(AESEngine())
      ..init(true, KeyParameter(args.encryptionKey!));
    var out1 = Uint8List.fromList(args.key);
    var out2 = Uint8List(args.key.length);

    final rounds = args.rounds!;
    for (var i = 0; i < rounds; i++) {
      for (var j = 0; j < out1.lengthInBytes;) {
        j += cipher.processBlock(out1, j, out2, j);
      }
      final tmp = out1;
      out1 = out2;
      out2 = tmp;
    }
    return crypto.sha256.convert(out1).bytes as Uint8List;
  }
}

class EncryptAesArgs {
  EncryptAesArgs(this.encryptionKey, this.key, this.rounds);

  final Uint8List? encryptionKey;
  final Uint8List key;
  final int? rounds;
}
