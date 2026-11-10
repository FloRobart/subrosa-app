import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:subrosa_app/config/constantes.dart';

part 'vault_security_settings.freezed.dart';

/// Key derivation functions supported by the KeePass format.
enum KeyDerivationKind { argon2id, argon2d, aesKdf }

/// Ciphers of the KeePass file body.
enum VaultCipher { aes256, chaCha20 }

/// Cryptographic settings of a KeePass file, editable in "Paramètres > Avancé".
@freezed
abstract class VaultSecuritySettings with _$VaultSecuritySettings {
  const factory VaultSecuritySettings({
    @Default(KeyDerivationKind.argon2id) KeyDerivationKind keyDerivation,

    /* Argon2 parameters */
    @Default(Constantes.defaultKdfMemoryMebibytes) int memoryMebibytes,
    @Default(Constantes.defaultKdfIterations) int iterations,
    @Default(Constantes.defaultKdfParallelism) int parallelism,

    /* AES-KDF parameter */
    @Default(Constantes.defaultAesKdfRounds) int aesKdfRounds,

    @Default(VaultCipher.aes256) VaultCipher cipher,
  }) = _VaultSecuritySettings;
}
