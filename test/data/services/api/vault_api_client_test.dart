import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:subrosa_app/data/services/api/vaults/vault_api_client.dart';

void main() {
  test('sends the name of a vault as UTF-8 bytes in the header', () {
    for (final name in ['vault.kdbx', 'Mes clés.kdbx', '密码.kdbx']) {
      final encoded = VaultApiClient.encodeHeaderValue(name);

      /* Every character fits in one byte, so the HTTP client writes it untouched */
      expect(encoded.codeUnits.every((unit) => unit <= 0xFF), isTrue);
      expect(utf8.decode(latin1.encode(encoded)), name);
    }
  });
}
