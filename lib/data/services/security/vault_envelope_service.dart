import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:argon2_ffi_base/argon2_ffi_base.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kdbx/kdbx.dart';
import 'package:kdbx/kdbx_advanced.dart';
import 'package:pointycastle/export.dart';
import 'package:subrosa_app/config/constantes.dart';
import 'package:subrosa_app/data/services/kdbx/kdbx_service.dart';

/// Provides the single [VaultEnvelopeService] of the application, with the key
/// derivation of the kdbx service (native Argon2 when available).
final vaultEnvelopeServiceProvider = Provider<VaultEnvelopeService>((ref) {
  return VaultEnvelopeService(argon2: ref.read(kdbxServiceProvider).argon2);
});

/// Thrown when bytes are not an envelope: wrong magic bytes, unknown version, truncated.
class VaultEnvelopeFormatException implements Exception {
  const VaultEnvelopeFormatException(this.message);

  final String message;

  @override
  String toString() => 'VaultEnvelopeFormatException: $message';
}

/// Thrown when the key does not open the envelope (other master password, or an envelope
/// altered on the server: the authentication tag covers everything).
class VaultEnvelopeKeyException implements Exception {
  const VaultEnvelopeKeyException();

  @override
  String toString() => 'VaultEnvelopeKeyException';
}

/// Argon2id parameters of the key derivation of the envelope. Fixed by the version of
/// the envelope in the application; the tests use lighter ones.
class VaultEnvelopeKdfParameters {
  const VaultEnvelopeKdfParameters({
    required this.memoryMebibytes,
    required this.iterations,
    required this.parallelism,
  });

  static const VaultEnvelopeKdfParameters production = VaultEnvelopeKdfParameters(
    memoryMebibytes: Constantes.envelopeKdfMemoryMebibytes,
    iterations: Constantes.envelopeKdfIterations,
    parallelism: Constantes.envelopeKdfParallelism,
  );

  final int memoryMebibytes;
  final int iterations;
  final int parallelism;
}

/// The key of the envelope of a vault, derived from the credentials of the vault and a
/// salt. Kept in memory while the vault is open, wiped with it.
class VaultEnvelopeKey {
  VaultEnvelopeKey({
    required this.salt,
    required this.key,
    required this.credentialsHash,
  });

  /// Salt of the derivation, stored in clear in the header of the envelope.
  final Uint8List salt;

  /// AES-256 key.
  final Uint8List key;

  /// Composite hash of the credentials the key was derived from, to detect a change
  /// of master password.
  final Uint8List credentialsHash;

  String get saltBase64 => base64.encode(salt);

  /// True when the key was derived from [credentials].
  bool matches(Credentials credentials) {
    return _sameBytes(credentialsHash, credentials.getHash());
  }

  bool hasSalt(Uint8List otherSalt) => _sameBytes(salt, otherSalt);

  /// Overwrites the key material with zeros, once the key is not needed anymore.
  void wipe() {
    salt.fillRange(0, salt.length, 0);
    key.fillRange(0, key.length, 0);
    credentialsHash.fillRange(0, credentialsHash.length, 0);
  }

  static bool _sameBytes(Uint8List left, Uint8List right) {
    if (left.length != right.length) {
      return false;
    }

    var difference = 0;
    for (var index = 0; index < left.length; index++) {
      difference |= left[index] ^ right[index];
    }

    return difference == 0;
  }
}

/// Wraps the vault file in an envelope encrypted on the device before it is sent to the
/// synchronisation server, so that the server only ever stores bytes it cannot read:
/// neither the KeePass header (which is in clear in a `.kdbx` file and names the key
/// derivation parameters), nor the exact size of the file, nor two identical uploads.
///
/// Layout of an envelope, version 1 (every number is big-endian):
///
/// | Offset | Size | Content                                              |
/// |--------|------|------------------------------------------------------|
/// | 0      | 4    | Magic bytes `SRVE`                                   |
/// | 4      | 1    | Version of the envelope (1)                          |
/// | 5      | 32   | Salt of the key derivation                           |
/// | 37     | 12   | Nonce of AES-256-GCM, random for each envelope       |
/// | 49     | ...  | Ciphertext, then the 16-byte authentication tag      |
///
/// The 49 header bytes are authenticated as associated data. The plaintext is the
/// length of the vault file on 4 bytes, the file, then zeros up to a multiple of 64 KiB,
/// so that the server only learns the size to the nearest 64 KiB.
///
/// The key is derived from the composite hash of the credentials of the vault (master
/// password and key file, the same input as the KDF of the file itself) with Argon2id,
/// with parameters fixed by the version of the envelope and a random salt per vault, then
/// HKDF-SHA256 for the AES key. A thief of the server therefore faces the same brute force
/// cost on the envelope as on the file inside, whatever the parameters the user chose.
class VaultEnvelopeService {
  VaultEnvelopeService({
    required this.argon2,
    this.kdfParameters = VaultEnvelopeKdfParameters.production,
  });

  final Argon2 argon2;
  final VaultEnvelopeKdfParameters kdfParameters;

  static const int _magicLength = 4;
  static const int _versionLength = 1;
  static const int _lengthPrefixLength = 4;
  static const int _derivedKeyLength = 32;
  static const int _argon2TypeId = 2;

  /// `SRVE`: SubRosa Vault Envelope.
  static final Uint8List magicBytes = Uint8List.fromList(const [0x53, 0x52, 0x56, 0x45]);

  static const int headerLength = _magicLength +
      _versionLength +
      Constantes.envelopeSaltLength +
      Constantes.envelopeNonceLength;

  /// Smallest possible envelope: an empty padded block is still a full block.
  static const int minimumLength =
      headerLength + Constantes.envelopePaddingBlockBytes + Constantes.envelopeTagLength;

  static final Uint8List _hkdfInfo =
      Uint8List.fromList(utf8.encode('subrosa-vault-envelope-v1-aes-256-gcm'));

  /*================*/
  /* KEY DERIVATION */
  /*================*/
  /// Derives the key of the envelope from [credentials]. A random salt is drawn when
  /// [salt] is null (new remote vault); the salt read in a downloaded envelope is given
  /// otherwise. Takes a few hundred milliseconds on purpose (Argon2id).
  Future<VaultEnvelopeKey> deriveKey(Credentials credentials, {Uint8List? salt}) async {
    final credentialsHash = Uint8List.fromList(credentials.getHash());
    final keySalt = salt == null
        ? _randomBytes(Constantes.envelopeSaltLength)
        : Uint8List.fromList(salt);

    final derived = await argon2.argon2Async(
      Argon2Arguments(
        credentialsHash,
        keySalt,
        kdfParameters.memoryMebibytes * 1024,
        kdfParameters.iterations,
        _derivedKeyLength,
        kdfParameters.parallelism,
        _argon2TypeId,
        Consts.DefaultKdfVersion,
      ),
    );
    final key = _hkdfExpand(derived);
    derived.fillRange(0, derived.length, 0);

    return VaultEnvelopeKey(salt: keySalt, key: key, credentialsHash: credentialsHash);
  }

  /// HKDF-SHA256 (RFC 5869) with an empty salt and a fixed info, for one 32-byte key.
  static Uint8List _hkdfExpand(Uint8List inputKeyMaterial) {
    final emptySalt = Uint8List(32);
    final pseudoRandomKey = Hmac(sha256, emptySalt).convert(inputKeyMaterial).bytes;
    final firstBlock = Hmac(sha256, pseudoRandomKey).convert([..._hkdfInfo, 0x01]).bytes;

    return Uint8List.fromList(firstBlock);
  }

  /*======*/
  /* SEAL */
  /*======*/
  /// Encrypts [vaultBytes] into a new envelope with [key]. A fresh nonce is drawn every
  /// time: two envelopes of the same file never look alike.
  Uint8List seal(Uint8List vaultBytes, VaultEnvelopeKey key) {
    final header = _buildHeader(key.salt, _randomBytes(Constantes.envelopeNonceLength));
    final plaintext = _pad(vaultBytes);

    final cipher = GCMBlockCipher(AESEngine())
      ..init(true, _parametersOf(key, header));
    final sealed = cipher.process(plaintext);
    plaintext.fillRange(0, plaintext.length, 0);

    return Uint8List.fromList([...header, ...sealed]);
  }

  /*======*/
  /* OPEN */
  /*======*/
  /// Decrypts an envelope with [key] and returns the vault file it holds.
  /// Throws [VaultEnvelopeFormatException] when [envelope] is not an envelope and
  /// [VaultEnvelopeKeyException] when the key does not open it.
  Uint8List open(Uint8List envelope, VaultEnvelopeKey key) {
    _checkFormat(envelope);
    final header = Uint8List.sublistView(envelope, 0, headerLength);
    final sealed = Uint8List.sublistView(envelope, headerLength);

    final cipher = GCMBlockCipher(AESEngine())
      ..init(false, _parametersOf(key, header));
    final Uint8List plaintext;
    try {
      plaintext = cipher.process(sealed);
    } on InvalidCipherTextException {
      throw const VaultEnvelopeKeyException();
    }

    final vaultBytes = _unpad(plaintext);
    plaintext.fillRange(0, plaintext.length, 0);

    return vaultBytes;
  }

  /// Reads the salt of the key derivation in the header of an envelope.
  /// Throws [VaultEnvelopeFormatException] when [envelope] is not an envelope.
  Uint8List saltOf(Uint8List envelope) {
    _checkFormat(envelope);
    const saltOffset = _magicLength + _versionLength;

    return Uint8List.fromList(
      envelope.sublist(saltOffset, saltOffset + Constantes.envelopeSaltLength),
    );
  }

  /// True when [bytes] start like an envelope of a known version.
  bool isEnvelope(Uint8List bytes) {
    if (bytes.length < headerLength) {
      return false;
    }

    for (var index = 0; index < _magicLength; index++) {
      if (bytes[index] != magicBytes[index]) {
        return false;
      }
    }

    return bytes[_magicLength] == Constantes.envelopeVersion;
  }

  /*===========*/
  /* UTILITIES */
  /*===========*/
  void _checkFormat(Uint8List envelope) {
    if (!isEnvelope(envelope)) {
      throw const VaultEnvelopeFormatException('not a SubRosa envelope');
    }

    if (envelope.length < minimumLength) {
      throw const VaultEnvelopeFormatException('truncated envelope');
    }
  }

  static Uint8List _buildHeader(Uint8List salt, Uint8List nonce) {
    return Uint8List.fromList([...magicBytes, Constantes.envelopeVersion, ...salt, ...nonce]);
  }

  static AEADParameters<KeyParameter> _parametersOf(VaultEnvelopeKey key, Uint8List header) {
    final nonceOffset = headerLength - Constantes.envelopeNonceLength;
    final nonce = Uint8List.fromList(header.sublist(nonceOffset, headerLength));

    return AEADParameters(
      KeyParameter(key.key),
      Constantes.envelopeTagLength * 8,
      nonce,
      header,
    );
  }

  /// Length prefix, the bytes, then zeros up to a multiple of the padding block.
  static Uint8List _pad(Uint8List vaultBytes) {
    const block = Constantes.envelopePaddingBlockBytes;
    final contentLength = _lengthPrefixLength + vaultBytes.length;
    final paddedLength = ((contentLength + block - 1) ~/ block) * block;

    final plaintext = Uint8List(paddedLength);
    ByteData.sublistView(plaintext).setUint32(0, vaultBytes.length);
    plaintext.setRange(_lengthPrefixLength, contentLength, vaultBytes);

    return plaintext;
  }

  static Uint8List _unpad(Uint8List plaintext) {
    if (plaintext.length < _lengthPrefixLength) {
      throw const VaultEnvelopeFormatException('truncated content');
    }

    final length = ByteData.sublistView(plaintext).getUint32(0);
    if (length > plaintext.length - _lengthPrefixLength) {
      throw const VaultEnvelopeFormatException('inconsistent content length');
    }

    return Uint8List.fromList(
      plaintext.sublist(_lengthPrefixLength, _lengthPrefixLength + length),
    );
  }

  static Uint8List _randomBytes(int length) {
    final random = Random.secure();

    return Uint8List.fromList(List.generate(length, (_) => random.nextInt(256)));
  }
}
