import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:subrosa_app/config/constantes.dart';
import 'package:subrosa_app/data/models/vaults/vault_dto.dart';
import 'package:subrosa_app/data/models/vaults/vault_dto_mapper.dart';
import 'package:subrosa_app/data/repositories/sync/sync_repository.dart';
import 'package:subrosa_app/data/repositories/sync/sync_repository_local.dart';
import 'package:subrosa_app/data/repositories/sync/sync_repository_remote.dart';
import 'package:subrosa_app/data/services/api/api_client.dart';
import 'package:subrosa_app/data/services/api/vaults/vault_api_client.dart';
import 'package:subrosa_app/domain/models/sync/remote_vault.dart';
import 'package:subrosa_app/domain/models/sync/sync_exceptions.dart';
import 'package:subrosa_app/domain/models/sync/sync_metadata.dart';

/// Repository of the synchronisation: metadata on the device, files on the server.
class SyncRepositoryImpl implements SyncRepository {
  const SyncRepositoryImpl({required this.remote, required this.local});

  final SyncRepositoryRemote remote;
  final SyncRepositoryLocal local;

  @override
  Future<SyncMetadata> getMetadata() => local.getMetadata();

  @override
  Future<void> saveMetadata(SyncMetadata metadata) => local.saveMetadata(metadata);

  @override
  Future<List<RemoteVault>> listRemoteVaults() {
    return _guard(() async {
      final vaults = await remote.getVaults();
      return vaults.map((vault) => vault.toDomain()).toList();
    });
  }

  @override
  Future<RemoteVault> getRemoteVault(String id) {
    return _guard(() async => (await remote.getVault(id)).toDomain());
  }

  @override
  Future<Uint8List> downloadRemoteVault(String id) {
    return _guard(() async {
      final bytes = await remote.downloadContent(id);
      if (bytes.length > Constantes.maxVaultSizeBytes) {
        throw const SyncRemoteFileTooLargeException(Constantes.maxVaultSizeBytes);
      }

      return bytes;
    });
  }

  @override
  Future<RemoteVault> createRemoteVault(String name, Uint8List bytes) {
    return _guard(() async => (await remote.createVault(name, bytes)).toDomain());
  }

  @override
  Future<RemoteVault> uploadRemoteVault(
    String id,
    Uint8List bytes,
    int expectedVersion,
  ) {
    return _guard(() async {
      try {
        final vault = await remote.uploadContent(id, bytes, expectedVersion);
        return vault.toDomain();
      } on VaultVersionConflictException catch (conflict) {
        throw SyncConflictException(
          VaultDto.fromJson(conflict.currentVault).toDomain(),
        );
      }
    });
  }

  @override
  Future<void> deleteRemoteVault(String id) {
    return _guard(() => remote.deleteVault(id));
  }

  /// Translates the transport errors into the exceptions of the domain.
  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on DioException catch (error) {
      throw _translate(error);
    } on DownloadTooLargeException catch (error) {
      throw SyncRemoteFileTooLargeException(error.maxBytes);
    }
  }

  Exception _translate(DioException error) {
    if (_isOffline(error)) {
      return const SyncOfflineException();
    }

    final statusCode = error.response?.statusCode;
    if (statusCode == 401) {
      return const SyncNotLoggedInException();
    }

    return SyncServerException(statusCode, error.message ?? 'Unknown error');
  }

  bool _isOffline(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionError:
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.sendTimeout:
        return true;
      case DioExceptionType.unknown:
        /* A rejected request (no account) carries no response either */
        return error.response == null &&
            error.error.toString().contains('AuthInterceptor') == false;
      default:
        return false;
    }
  }
}
