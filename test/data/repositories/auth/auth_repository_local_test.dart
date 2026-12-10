import 'package:flutter_test/flutter_test.dart';
import 'package:subrosa_app/config/secure_storage_keys.dart';
import 'package:subrosa_app/data/repositories/auth/auth_repository_local.dart';

import '../../../helpers/fake_services.dart';

void main() {
  test(
    'keeps the email and the login token in the secure storage only',
    () async {
      final storage = FakeSecureStorageService();
      final repository = AuthRepositoryLocal(storage);

      await repository.saveEmail('me@example.com');
      await repository.saveLoginToken('token-123');

      expect(storage.values[SecureStorageKeys.userEmail], 'me@example.com');
      expect(storage.values[SecureStorageKeys.loginToken], 'token-123');
      expect(await repository.getEmail(), 'me@example.com');
      expect(await repository.getLoginToken(), 'token-123');

      await repository.deleteLoginToken();
      expect(await repository.getLoginToken(), isNull);
      expect(await repository.getEmail(), 'me@example.com');
    },
  );
}
