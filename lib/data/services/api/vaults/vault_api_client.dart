import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/config/app_config.dart';
import 'package:subrosa_app/config/constantes.dart';
import 'package:subrosa_app/data/services/api/api_client.dart';

/// Provides an instance of [VaultApiClient].
final vaultApiClientProvider = Provider<VaultApiClient>((ref) {
  return VaultApiClient(apiClient: ref.read(apiClientProvider));
});

/// Thrown by [VaultApiClient.uploadContent] when the server no longer holds the bytes the
/// upload replaces. [currentVault] is the metadata of the bytes on the server.
class VaultVersionConflictException implements Exception {
  const VaultVersionConflictException(this.currentVault);

  final Map<String, dynamic> currentVault;
}

/// subrosa-api wrapper using the shared [ApiClient] transport. The server only stores
/// the encrypted KeePass files: it never receives the master password.
class VaultApiClient {
  const VaultApiClient({required this.apiClient});

  final ApiClient apiClient;

  static final String _baseUrl = '${AppConfig.syncUrl}/vaults';

  /*========*/
  /* SELECT */
  /*========*/
  /// The vaults of the current user. The server answers 204 without body when there is none.
  Future<List<Map<String, dynamic>>> getVaults() async {
    final response = await apiClient.request(HttpMethod.get, _baseUrl);
    final rawData = response.data;
    if (rawData is! List) {
      return [];
    }

    return rawData
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  Future<Map<String, dynamic>> getVault(String id) async {
    final response = await apiClient.request(HttpMethod.get, '$_baseUrl/$id');
    return Map<String, dynamic>.from(response.data as Map);
  }

  /// Downloads the encrypted file. Throws [DownloadTooLargeException] beyond the size
  /// the application accepts: a compromised server cannot make the device swallow anything.
  Future<Uint8List> downloadContent(String id) async {
    final response = await apiClient.downloadBytes(
      '$_baseUrl/$id/content',
      maxBytes: Constantes.maxVaultSizeBytes,
    );

    return Uint8List.fromList(response.data ?? const []);
  }

  /*========*/
  /* INSERT */
  /*========*/
  /// Creates a vault on the server from the encrypted file.
  Future<Map<String, dynamic>> createVault(String name, Uint8List bytes) async {
    final response = await apiClient.uploadBytes(
      HttpMethod.post,
      _baseUrl,
      bytes,
      headers: {'X-Vault-Name': encodeHeaderValue(name)},
    );

    return Map<String, dynamic>.from(response.data as Map);
  }

  /// An HTTP header carries bytes, not text: the UTF-8 bytes of [value] are mapped one
  /// to one on characters that the HTTP client writes untouched, and the server reads
  /// them back as UTF-8. Accents and other scripts arrive intact this way.
  static String encodeHeaderValue(String value) {
    return latin1.decode(utf8.encode(value));
  }

  /*========*/
  /* UPDATE */
  /*========*/
  /// Replaces the content of a vault, if the server still holds the bytes whose SHA-256
  /// is [expectedContentSha256]. The server refuses the upload with a 409 when it holds
  /// other bytes: another device saved in between.
  Future<Map<String, dynamic>> uploadContent(
    String id,
    Uint8List bytes,
    String expectedContentSha256,
  ) async {
    try {
      final response = await apiClient.uploadBytes(
        HttpMethod.put,
        '$_baseUrl/$id/content',
        bytes,
        headers: {'If-Match': '"$expectedContentSha256"'},
      );

      return Map<String, dynamic>.from(response.data as Map);
    } on DioException catch (error) {
      final responseData = error.response?.data;
      if (error.response?.statusCode == 409 && responseData is Map) {
        throw VaultVersionConflictException(
          Map<String, dynamic>.from(responseData),
        );
      }
      rethrow;
    }
  }

  Future<Map<String, dynamic>> renameVault(String id, String name) async {
    final response = await apiClient.request(
      HttpMethod.patch,
      '$_baseUrl/$id',
      body: {'name': name},
    );

    return Map<String, dynamic>.from(response.data as Map);
  }

  /*========*/
  /* DELETE */
  /*========*/
  Future<void> deleteVault(String id) async {
    await apiClient.request(HttpMethod.delete, '$_baseUrl/$id');
  }

  /// Deletes every vault of the account for good: the user deletes the account.
  Future<void> deleteAllVaults() async {
    await apiClient.request(HttpMethod.delete, _baseUrl);
  }
}
