import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:subrosa_app/config/constantes.dart';
import 'package:subrosa_app/data/models/vaults/vault_dto.dart';
import 'package:subrosa_app/data/models/vaults/vault_dto_mapper.dart';
import 'package:subrosa_app/data/repositories/sync/sync_link_archive_local.dart';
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
  const SyncRepositoryImpl({
    required this.remote,
    required this.local,
    this.linkArchive = const SyncLinkArchiveLocal(),
  });

  final SyncRepositoryRemote remote;
  final SyncRepositoryLocal local;
  final SyncLinkArchiveLocal linkArchive;

  @override
  Future<SyncMetadata> getMetadata() => local.getMetadata();

  @override
  Future<void> saveMetadata(SyncMetadata metadata) =>
      local.saveMetadata(metadata);

  @override
  Future<void> saveMetadataKeepingLocalChanges(SyncMetadata metadata) {
    return local.saveMetadataKeepingLocalChanges(metadata);
  }

  @override
  Future<void> markLocalChanges() => local.markLocalChanges();

  @override
  Future<void> archiveLink(SyncMetadata link) => linkArchive.archive(link);

  @override
  Future<SyncMetadata?> takeArchivedLink(String localVaultUuid) =>
      linkArchive.take(localVaultUuid);

  @override
  Future<void> forgetArchivedLinksTo(String remoteVaultId) =>
      linkArchive.forgetLinksTo(remoteVaultId);

  @override
  Future<void> forgetArchivedLinks() => linkArchive.forgetAll();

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
        throw const SyncRemoteFileTooLargeException(
          Constantes.maxVaultSizeBytes,
        );
      }

      return bytes;
    });
  }

  /// Throws [SyncNameTakenException] when the account already has a vault with this
  /// name, and [SyncVaultLimitException] when it has the maximum number of vaults.
  @override
  Future<RemoteVault> createRemoteVault(String name, Uint8List bytes) {
    return _guard(() async {
      try {
        return (await remote.createVault(name, bytes)).toDomain();
      } on DioException catch (error) {
        throw _translateCreationError(error);
      }
    });
  }

  @override
  Future<RemoteVault> uploadRemoteVault(
    String id,
    Uint8List bytes,
    String expectedContentSha256,
  ) {
    return _guard(() async {
      try {
        final vault = await remote.uploadContent(
          id,
          bytes,
          expectedContentSha256,
        );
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

  @override
  Future<void> deleteAllRemoteVaults() {
    return _guard(() => remote.deleteAllVaults());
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
    switch (statusCode) {
      case 401:
        return const SyncNotLoggedInException();
      case 404:
        return const SyncRemoteVaultNotFoundException();
      case 408:
        return const SyncUploadTooSlowException();
      case 413:
        return const SyncLocalFileTooLargeException();
      case 507:
        return const SyncAccountStorageFullException();
      case 429:
      case 503:
        /* Rate limit, too many uploads in progress or authentication server down */
        return SyncServerBusyException(_retryAfterOf(error.response));
      default:
        return SyncServerException(
          statusCode,
          error.message ?? 'Unknown error',
        );
    }
  }

  /// The creation of a vault answers 409 for a name already used by the account, and
  /// 403 when the account has the maximum number of vaults. The other errors are the
  /// ones of every request, translated by [_guard].
  Object _translateCreationError(DioException error) {
    final statusCode = error.response?.statusCode;
    if (statusCode == 409) {
      return const SyncNameTakenException();
    }
    if (statusCode == 403) {
      return const SyncVaultLimitException();
    }

    return error;
  }

  /// The delay of the Retry-After header, which subrosa-api gives in seconds.
  Duration? _retryAfterOf(Response<dynamic>? response) {
    final value = response?.headers.value('retry-after');
    final seconds = value == null ? null : int.tryParse(value.trim());
    if (seconds == null || seconds < 0) {
      return null;
    }

    return Duration(seconds: seconds);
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
