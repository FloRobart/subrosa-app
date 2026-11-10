import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/data/services/auth/auth_manager.dart';
import 'package:subrosa_app/data/services/interceptors/auth_interceptor.dart';

/// Provides an instance of [Dio] configured with the interceptors of the application.
final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(minutes: 2),
      sendTimeout: const Duration(minutes: 2),
      /* A redirection would carry the Authorization header to any other host */
      followRedirects: false,
    ),
  );
  dio.interceptors.add(
    AuthInterceptor(authNotifier: ref.read(authNotifierProvider.notifier)),
  );

  /* Debug builds only: in a release, these logs would show the JWT and the login codes */
  if (kDebugMode) {
    dio.interceptors.add(LogInterceptor(requestBody: false, responseBody: false));
  }

  return dio;
});

/// Provides an instance of [ApiClient].
final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(ref.read(dioProvider));
});

/// Enum to represent HTTP methods.
enum HttpMethod { get, post, put, patch, delete }

/// Thrown by [ApiClient.downloadBytes] when the server sends more than [maxBytes].
class DownloadTooLargeException implements Exception {
  const DownloadTooLargeException(this.maxBytes);

  final int maxBytes;
}

/// A simple API client that wraps HTTP requests: JSON requests, downloads and uploads
/// of raw bytes. The Authorization header is added by [AuthInterceptor].
class ApiClient {
  const ApiClient(this._dio);

  final Dio _dio;

  static const String _octetStream = 'application/octet-stream';
  static const String _tooLargeReason = 'download too large';

  /// Sends a JSON request.
  Future<Response<dynamic>> request(
    HttpMethod method,
    String url, {
    bool authenticated = true,
    Map<String, dynamic>? body,
    Map<String, String>? queryParameters,
  }) {
    return _dio.request<dynamic>(
      Uri.parse(url).toString(),
      data: body == null ? null : jsonEncode(body),
      queryParameters: queryParameters,
      options: Options(
        method: _methodName(method),
        contentType: Headers.jsonContentType,
        extra: {'authenticated': authenticated},
      ),
    );
  }

  /// Downloads raw bytes. The transfer is stopped as soon as the announced or the
  /// received size exceeds [maxBytes], with a [DownloadTooLargeException].
  Future<Response<List<int>>> downloadBytes(
    String url, {
    required int maxBytes,
    bool authenticated = true,
  }) async {
    final cancelToken = CancelToken();

    try {
      return await _dio.get<List<int>>(
        Uri.parse(url).toString(),
        cancelToken: cancelToken,
        onReceiveProgress: (received, total) {
          if (received > maxBytes || total > maxBytes) {
            cancelToken.cancel(_tooLargeReason);
          }
        },
        options: Options(
          responseType: ResponseType.bytes,
          extra: {'authenticated': authenticated},
        ),
      );
    } on DioException catch (error) {
      if (error.type == DioExceptionType.cancel && error.error == _tooLargeReason) {
        throw DownloadTooLargeException(maxBytes);
      }
      rethrow;
    }
  }

  /// Uploads raw bytes with extra headers, like the version expected by the server.
  Future<Response<dynamic>> uploadBytes(
    HttpMethod method,
    String url,
    Uint8List bytes, {
    Map<String, String> headers = const {},
    bool authenticated = true,
  }) {
    return _dio.request<dynamic>(
      Uri.parse(url).toString(),
      data: Stream.fromIterable([bytes]),
      options: Options(
        method: _methodName(method),
        contentType: _octetStream,
        headers: {
          ...headers,
          Headers.contentLengthHeader: bytes.length,
        },
        extra: {'authenticated': authenticated},
      ),
    );
  }

  String _methodName(HttpMethod method) => method.name.toUpperCase();
}
