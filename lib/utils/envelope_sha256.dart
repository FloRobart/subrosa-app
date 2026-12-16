import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// SHA-256 of the bytes of an envelope, in lower case hexadecimal: the `content_sha256`
/// subrosa-api computes for them. It names the bytes an upload replaces, in its
/// `If-Match` header: unlike the version of the vault, a SHA-256 never names two
/// different contents, even once the server was restored from a backup.
String envelopeSha256(Uint8List envelope) =>
    sha256.convert(envelope).toString();
