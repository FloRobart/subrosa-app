import 'dart:typed_data';

import 'package:argon2_ffi_base/argon2_ffi_base.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kdbx/kdbx.dart';
import 'package:kdbx/kdbx_advanced.dart';
import 'package:subrosa_app/config/constantes.dart';
import 'package:subrosa_app/data/services/kdbx/argon2_factory.dart'
    if (dart.library.js_interop) 'package:subrosa_app/data/services/kdbx/web_argon2.dart';
import 'package:subrosa_app/data/services/kdbx/kdbx_header_limits.dart';
import 'package:subrosa_app/domain/models/vault/vault_security_settings.dart';

/// Provides the single [KdbxService] of the application.
final kdbxServiceProvider = Provider<KdbxService>((ref) {
  /* A browser has neither the isolates, the gzip of dart:io nor the 64-bit integers the
     kdbx package uses elsewhere: its pure Dart replacements are switched on */
  KdbxFormat.dartWebWorkaround = kIsWeb;

  return KdbxService(KdbxFormat(createPlatformArgon2()));
});

/// Creates, opens, saves and merges KeePass files through the kdbx package.
class KdbxService {
  KdbxService(this._format);

  final KdbxFormat _format;

  /// True when the key derivation runs with the native Argon2 library.
  bool get usesNativeArgon2 => _format.argon2.isFfi;

  /// The Argon2 implementation of the files, shared with the envelope of the synchronisation.
  Argon2 get argon2 => _format.argon2;

  /// Builds the credentials of a vault from its master password and an optional key file.
  static Credentials buildCredentials(
    String masterPassword, {
    Uint8List? keyFile,
  }) {
    return Credentials.composite(
      ProtectedValue.fromString(masterPassword),
      keyFile,
    );
  }

  /*========*/
  /* CREATE */
  /*========*/
  /// Creates an empty KeePass 4 database protected by [credentials].
  KdbxFile create({
    required String databaseName,
    required Credentials credentials,
    required VaultSecuritySettings security,
  }) {
    final file = _format.create(
      credentials,
      databaseName,
      generator: Constantes.databaseGenerator,
    );
    applySecuritySettings(file, security);

    return file;
  }

  /*======*/
  /* OPEN */
  /*======*/
  /// Opens a KeePass file. Throws [KdbxInvalidKeyException] when the credentials are
  /// wrong, [KdbxUnsafeHeaderException] when the header asks for a key derivation
  /// beyond the limits of the application (nothing is derived in that case).
  Future<KdbxFile> open(Uint8List bytes, Credentials credentials) async {
    KdbxHeaderLimits.check(bytes);

    return _format.read(bytes, credentials);
  }

  /*======*/
  /* SAVE */
  /*======*/
  /// Serializes and encrypts the file. New salts are generated at every save.
  Future<Uint8List> save(KdbxFile file) {
    return file.save();
  }

  /// Serializes and encrypts the file, then hands the bytes to [write]. The file is
  /// marked as saved only once [write] completed: a failed write keeps the changes
  /// pending. Two saves of the same file never run at the same time.
  Future<Uint8List> saveTo(
    KdbxFile file,
    Future<void> Function(Uint8List bytes) write,
  ) {
    return file.saveTo((bytes) async {
      await write(bytes);
      return bytes;
    });
  }

  /*=======*/
  /* MERGE */
  /*=======*/
  /// Merges [incoming] into [local]. An account changed in both files keeps what was
  /// typed in each of them; for a value changed in both, the last one typed wins and
  /// the other one stays in the history of the account.
  /// Both files must come from the same database (same root folder).
  ///
  /// [hasLocalChanges] is false when [local] holds nothing that [incoming] never had.
  MergeContext merge(
    KdbxFile local,
    KdbxFile incoming, {
    bool hasLocalChanges = true,
  }) {
    return local.merge(incoming, hasOwnChanges: hasLocalChanges);
  }

  /*===================*/
  /* SECURITY SETTINGS */
  /*===================*/
  /// Writes the key derivation function and the cipher chosen by the user in the header.
  /// A KeePass 3 file is upgraded to KeePass 4 first, which is required by Argon2.
  void applySecuritySettings(KdbxFile file, VaultSecuritySettings security) {
    if (file.header.version.major < KdbxVersion.V4.major) {
      file.upgrade(KdbxVersion.V4.major);
    }

    file.header.writeKdfParameters(_buildKdfParameters(security));
    file.header.cipher = _cipherOf(security.cipher);
    file.body.meta.settingsChanged.setToNow();
  }

  /// Reads the key derivation function and the cipher of the file.
  VaultSecuritySettings readSecuritySettings(KdbxFile file) {
    final header = file.header;
    final cipher = header.cipher == Cipher.chaCha20
        ? VaultCipher.chaCha20
        : VaultCipher.aes256;

    /* KeePass 3 files only support AES-KDF, whose rounds live in a dedicated header field */
    if (header.version.major < KdbxVersion.V4.major) {
      return VaultSecuritySettings(
        keyDerivation: KeyDerivationKind.aesKdf,
        aesKdfRounds: header.v3KdfTransformRounds,
        cipher: cipher,
      );
    }

    final parameters = header.readKdfParameters;
    final kdfType = KeyEncrypterKdf.kdfTypeFor(parameters);
    if (kdfType == KdfType.Aes) {
      return VaultSecuritySettings(
        keyDerivation: KeyDerivationKind.aesKdf,
        aesKdfRounds:
            KdfField.rounds.read(parameters) ?? Constantes.defaultAesKdfRounds,
        cipher: cipher,
      );
    }

    final memoryBytes = KdfField.memory.read(parameters);
    return VaultSecuritySettings(
      keyDerivation: kdfType == KdfType.Argon2id
          ? KeyDerivationKind.argon2id
          : KeyDerivationKind.argon2d,
      memoryMebibytes: memoryBytes == null
          ? Constantes.defaultKdfMemoryMebibytes
          : memoryBytes ~/ (1024 * 1024),
      iterations:
          KdfField.iterations.read(parameters) ??
          Constantes.defaultKdfIterations,
      parallelism:
          KdfField.parallelism.read(parameters) ??
          Constantes.defaultKdfParallelism,
      cipher: cipher,
    );
  }

  /// Builds the KDF dictionary of the header, with a fresh random salt.
  VarDictionary _buildKdfParameters(VaultSecuritySettings security) {
    final salt = ByteUtils.randomBytes(Consts.DefaultKdfSaltLength);

    if (security.keyDerivation == KeyDerivationKind.aesKdf) {
      return VarDictionary([
        KdfField.uuid.item(
          KeyEncrypterKdf.kdfUuidForType(KdfType.Aes).toBytes(),
        ),
        KdfField.salt.item(salt),
        KdfField.rounds.item(security.aesKdfRounds),
      ]);
    }

    final argon2Type = security.keyDerivation == KeyDerivationKind.argon2d
        ? KdfType.Argon2
        : KdfType.Argon2id;
    return VarDictionary([
      KdfField.uuid.item(KeyEncrypterKdf.kdfUuidForType(argon2Type).toBytes()),
      KdfField.salt.item(salt),
      KdfField.parallelism.item(security.parallelism),
      KdfField.iterations.item(security.iterations),
      KdfField.memory.item(security.memoryMebibytes * 1024 * 1024),
      KdfField.version.item(Consts.DefaultKdfVersion),
    ]);
  }

  Cipher _cipherOf(VaultCipher cipher) {
    if (cipher == VaultCipher.chaCha20) {
      return Cipher.chaCha20;
    }

    return Cipher.aes;
  }
}
