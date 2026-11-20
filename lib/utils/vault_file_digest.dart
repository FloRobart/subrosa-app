import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// SHA-256 of the bytes of a vault file, in hexadecimal. The session compares it with
/// the file before writing, to notice a change saved by another writer in between.
String vaultFileDigest(Uint8List bytes) => sha256.convert(bytes).toString();
