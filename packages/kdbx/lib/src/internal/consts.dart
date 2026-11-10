import 'dart:typed_data';

import 'package:kdbx/src/kdbx_object.dart';

enum Cipher {
  /// the only cipher supported in kdbx <= 3
  aes,

  /// Support since kdbx 4.
  chaCha20,

  /// Twofish, as written by KeePassXC, KeePassDX and others.
  ///
  /// SubRosa patch: the cipher is only known so that a Twofish file is
  /// refused with a clear [KdbxUnsupportedException] before any key
  /// derivation, instead of failing deep inside the decryption. Reading or
  /// writing Twofish files is not implemented, see [isImplemented].
  twofish;

  /// Whether this package can encrypt and decrypt with this cipher.
  bool get isImplemented => this == Cipher.aes || this == Cipher.chaCha20;
}

class CryptoConsts {
  static const CIPHER_IDS = <Cipher, KdbxUuid>{
    Cipher.aes: KdbxUuid('McHy5r9xQ1C+WAUhavxa/w=='),
    Cipher.chaCha20: KdbxUuid('1gOKK4tvTLWlJDOaMdu1mg=='),
    // AD68F29F-576F-4BB9-A36A-D47AF965346C
    Cipher.twofish: KdbxUuid('rWjyn1dvS7mjatR6+WU0bA=='),
  };
  static final cipherByUuid = CIPHER_IDS.map(
    (key, value) => MapEntry(value, key),
  );

  static Cipher? cipherFromBytes(Uint8List bytes) =>
      cipherByUuid[KdbxUuid.fromBytes(bytes)];
}
