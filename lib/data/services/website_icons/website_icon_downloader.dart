import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:subrosa_app/config/constantes.dart';
import 'package:subrosa_app/data/services/autofill/domain_matching_providers.dart';
import 'package:subrosa_app/utils/domain_matcher.dart';
import 'package:subrosa_app/utils/html_icon_links.dart';

/// Provides an instance of [WebsiteIconDownloader].
final websiteIconDownloaderProvider = Provider<WebsiteIconDownloader>((ref) {
  final domainMatcher = ref.read(domainMatcherProvider);

  return WebsiteIconDownloader(
    dio: Dio(WebsiteIconDownloader.dioOptions()),
    isPublicWebsiteHost: domainMatcher.isPublicWebsiteHost,
  );
});

/// Thrown when a website cannot be reached at all: no network, unknown name, no
/// HTTPS, or no answer in time.
class WebsiteUnreachableException implements Exception {
  const WebsiteUnreachableException();
}

/// A resource downloaded by [WebsiteIconDownloader], with the address it was finally
/// served at, once the redirections followed.
class _DownloadedResource {
  const _DownloadedResource({
    required this.address,
    required this.bytes,
    required this.contentType,
  });

  final Uri address;
  final Uint8List bytes;
  final String contentType;

  bool get isHtml => contentType.isEmpty || contentType.contains('html');
}

/// Downloads the icon of a website directly from the website itself, the way a browser
/// finds the icon of a tab: the home page names its icons in `<link rel="icon">` tags,
/// and `/favicon.ico` is the historical place of the icon. No other server is involved,
/// and nothing of the vault is sent: only the name of the website, needed to reach it.
///
/// Every request is a plain GET over HTTPS, without cookie nor account (this [Dio] has
/// no interceptor). The redirections are followed by hand, only towards HTTPS addresses
/// of public websites, and each answer is cut at a few hundred kilobytes.
class WebsiteIconDownloader {
  WebsiteIconDownloader({required this.dio, required this.isPublicWebsiteHost});

  /// Without any interceptor: no header of the account ever reaches a website.
  final Dio dio;

  /// The hosts the downloader may reach, see [DomainMatcher.isPublicWebsiteHost].
  final bool Function(String host) isPublicWebsiteHost;

  static const String _httpsScheme = 'https';
  static const String _dataScheme = 'data';
  static const String _faviconPath = '/favicon.ico';
  static const String _tooLargeReason = 'website icon answer too large';
  static const String _timeoutReason = 'website icon answer too slow';
  static const Set<int> _redirectionStatuses = {301, 302, 303, 307, 308};

  static const String _htmlAccept =
      'text/html,application/xhtml+xml;q=0.9,*/*;q=0.5';
  static const String _imageAccept =
      'image/png,image/x-icon,image/webp,image/*;q=0.8,*/*;q=0.5';

  /// A common browser identity: the websites learn nothing about the application, and
  /// their protections against robots let the request through more often.
  static const String _userAgent =
      'Mozilla/5.0 (Linux; Android 14; Mobile) '
      'AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Mobile Safari/537.36';

  /// Options of the [Dio] given to the downloader: Dio itself follows no redirection,
  /// and hands every status to the downloader.
  static BaseOptions dioOptions() {
    return BaseOptions(
      connectTimeout: Constantes.websiteIconConnectTimeout,
      receiveTimeout: Constantes.websiteIconReceiveTimeout,
      followRedirects: false,
      responseType: ResponseType.bytes,
      validateStatus: (_) => true,
      headers: {'User-Agent': _userAgent},
    );
  }

  /*============*/
  /* CANDIDATES */
  /*============*/
  /// The addresses of the images that may be the icon of [host], the most suitable
  /// first: the icons named by its home page, then `/favicon.ico`.
  /// Throws [WebsiteUnreachableException] when the website cannot be reached.
  Future<List<Uri>> iconAddressesOf(String host) async {
    final homePage = Uri(scheme: _httpsScheme, host: host, path: '/');
    final page = await _get(
      homePage,
      maxBytes: Constantes.websiteIconMaxPageBytes,
      accept: _htmlAccept,
    );

    final addresses = <Uri>[
      if (page != null && page.isHtml)
        ...iconAddressesOfPage(
          utf8.decode(page.bytes, allowMalformed: true),
          pageAddress: page.address,
          targetSide: Constantes.websiteIconSide,
        ),
      _faviconAddressOf(page?.address ?? homePage),
    ];

    return addresses.toSet().take(Constantes.websiteIconMaxCandidates).toList();
  }

  /// The historical address of the icon, on the website that finally served the home
  /// page: `twitter.com` redirects to `x.com`, whose icon is the one to show.
  Uri _faviconAddressOf(Uri pageAddress) {
    return Uri(
      scheme: _httpsScheme,
      host: pageAddress.host,
      port: pageAddress.port,
      path: _faviconPath,
    );
  }

  /*========*/
  /* IMAGES */
  /*========*/
  /// The bytes found at [address], null when the website answers without them or
  /// cannot be reached. A `data:` address holds its bytes itself.
  Future<Uint8List?> downloadImage(Uri address) async {
    if (address.scheme == _dataScheme) {
      return _bytesOfDataAddress(address);
    }

    try {
      final image = await _get(
        address,
        maxBytes: Constantes.websiteIconMaxImageBytes,
        accept: _imageAccept,
      );

      return image?.bytes;
    } on WebsiteUnreachableException {
      return null;
    }
  }

  Uint8List? _bytesOfDataAddress(Uri address) {
    try {
      final bytes = address.data?.contentAsBytes();
      if (bytes == null || bytes.length > Constantes.websiteIconMaxImageBytes) {
        return null;
      }

      return bytes;
    } on FormatException {
      return null;
    }
  }

  /*==========*/
  /* REQUESTS */
  /*==========*/
  /// GET of [address], following at most [Constantes.websiteIconMaxRedirects]
  /// redirections, only towards HTTPS addresses of public websites. Null when the
  /// answer is not a success, leads somewhere refused, or exceeds [maxBytes].
  /// Throws [WebsiteUnreachableException] when the website cannot be reached.
  Future<_DownloadedResource?> _get(
    Uri address, {
    required int maxBytes,
    required String accept,
  }) async {
    var currentAddress = address;

    for (
      var redirection = 0;
      redirection <= Constantes.websiteIconMaxRedirects;
      redirection++
    ) {
      if (!_isAllowedAddress(currentAddress)) {
        return null;
      }

      final response = await _getOnce(
        currentAddress,
        maxBytes: maxBytes,
        accept: accept,
      );
      if (response == null) {
        return null;
      }

      if (!_redirectionStatuses.contains(response.statusCode)) {
        return _resourceOf(response, currentAddress);
      }

      final nextAddress = _redirectionTargetOf(response, currentAddress);
      if (nextAddress == null) {
        return null;
      }
      currentAddress = nextAddress;
    }

    return null;
  }

  bool _isAllowedAddress(Uri address) {
    return address.scheme == _httpsScheme && isPublicWebsiteHost(address.host);
  }

  Uri? _redirectionTargetOf(Response<List<int>> response, Uri currentAddress) {
    final location = response.headers.value('location');
    if (location == null || location.trim().isEmpty) {
      return null;
    }

    try {
      return currentAddress.resolve(location.trim());
    } on FormatException {
      return null;
    }
  }

  _DownloadedResource? _resourceOf(Response<List<int>> response, Uri address) {
    final data = response.data;
    if (response.statusCode != 200 || data == null || data.isEmpty) {
      return null;
    }

    return _DownloadedResource(
      address: address,
      bytes: Uint8List.fromList(data),
      contentType: (response.headers.value(Headers.contentTypeHeader) ?? '')
          .toLowerCase(),
    );
  }

  /// One GET, without following any redirection. Null when the answer exceeds
  /// [maxBytes]: the transfer is stopped as soon as it is known.
  /// Throws [WebsiteUnreachableException] when the website cannot be reached in time.
  Future<Response<List<int>>?> _getOnce(
    Uri address, {
    required int maxBytes,
    required String accept,
  }) async {
    final cancelToken = CancelToken();

    try {
      final response = await dio
          .getUri<List<int>>(
            address,
            cancelToken: cancelToken,
            options: Options(headers: {'Accept': accept}),
            onReceiveProgress: (received, total) {
              if (received > maxBytes || total > maxBytes) {
                cancelToken.cancel(_tooLargeReason);
              }
            },
          )
          .timeout(
            Constantes.websiteIconRequestTimeout,
            onTimeout: () {
              cancelToken.cancel(_timeoutReason);
              throw const WebsiteUnreachableException();
            },
          );

      /* An answer received in one piece may end before the transfer could be stopped */
      final receivedBytes = response.data?.length ?? 0;
      return receivedBytes > maxBytes ? null : response;
    } on DioException catch (error) {
      if (error.type == DioExceptionType.cancel &&
          error.error == _tooLargeReason) {
        return null;
      }

      throw const WebsiteUnreachableException();
    }
  }
}
