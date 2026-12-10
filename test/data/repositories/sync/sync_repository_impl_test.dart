import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subrosa_app/config/constantes.dart';
import 'package:subrosa_app/data/repositories/sync/sync_repository_impl.dart';
import 'package:subrosa_app/data/repositories/sync/sync_repository_local.dart';
import 'package:subrosa_app/data/repositories/sync/sync_repository_remote.dart';
import 'package:subrosa_app/data/services/api/api_client.dart';
import 'package:subrosa_app/data/services/api/vaults/vault_api_client.dart';
import 'package:subrosa_app/domain/models/sync/sync_exceptions.dart';

/// A server answering a download with whatever the test decides.
class FakeSyncRepositoryRemote extends SyncRepositoryRemote {
  FakeSyncRepositoryRemote(this.download)
    : super(vaultApiClient: VaultApiClient(apiClient: ApiClient(Dio())));

  final Future<Uint8List> Function() download;

  @override
  Future<Uint8List> downloadContent(String id) => download();
}

void main() {
  SyncRepositoryImpl repositoryAnswering(
    Future<Uint8List> Function() download,
  ) {
    return SyncRepositoryImpl(
      remote: FakeSyncRepositoryRemote(download),
      local: const SyncRepositoryLocal(),
    );
  }

  group('SyncRepositoryImpl.downloadRemoteVault', () {
    test('returns a file within the accepted size', () async {
      final bytes = Uint8List(1024);
      final repository = repositoryAnswering(() async => bytes);

      expect(await repository.downloadRemoteVault('vault-1'), bytes);
    });

    test('refuses a file larger than the accepted size', () async {
      final repository = repositoryAnswering(
        () async => Uint8List(Constantes.maxVaultSizeBytes + 1),
      );

      await expectLater(
        repository.downloadRemoteVault('vault-1'),
        throwsA(isA<SyncRemoteFileTooLargeException>()),
      );
    });

    test(
      'translates the refusals of the server into what the screens explain',
      () async {
        DioException refusal(int statusCode) {
          final request = RequestOptions(path: '/vaults/vault-1/content');
          return DioException(
            requestOptions: request,
            response: Response(requestOptions: request, statusCode: statusCode),
            type: DioExceptionType.badResponse,
          );
        }

        Future<void> expectTranslation<T>(int statusCode) {
          final repository = repositoryAnswering(
            () async => throw refusal(statusCode),
          );
          return expectLater(
            repository.downloadRemoteVault('vault-1'),
            throwsA(isA<T>()),
          );
        }

        await expectTranslation<SyncRemoteVaultNotFoundException>(404);
        await expectTranslation<SyncUploadTooSlowException>(408);
        await expectTranslation<SyncLocalFileTooLargeException>(413);
        await expectTranslation<SyncServerBusyException>(429);
        await expectTranslation<SyncServerBusyException>(503);
        await expectTranslation<SyncAccountStorageFullException>(507);
      },
    );

    test('translates a transfer stopped by the API client', () async {
      final repository = repositoryAnswering(
        () async =>
            throw const DownloadTooLargeException(Constantes.maxVaultSizeBytes),
      );

      await expectLater(
        repository.downloadRemoteVault('vault-1'),
        throwsA(isA<SyncRemoteFileTooLargeException>()),
      );
    });
  });
}
