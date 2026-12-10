import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:subrosa_app/data/services/website_icons/website_icon_downloader.dart';
import 'package:subrosa_app/utils/domain_matcher.dart';

import 'test_container.dart';

/// The websites reached by a [Dio] in the tests: each address answers what its function
/// returns, and an address without answer cannot be reached, as an unknown host.
class FakeWebsites implements HttpClientAdapter {
  FakeWebsites(this.answers);

  final Map<String, FutureOr<ResponseBody> Function()> answers;

  /// Every request received, in order.
  final List<RequestOptions> requests = [];

  List<String> get requestedAddresses {
    return requests.map((request) => request.uri.toString()).toList();
  }

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);

    final answer = answers[options.uri.toString()];
    if (answer == null) {
      throw const SocketException('Failed host lookup');
    }

    return answer();
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody htmlAnswer(String html) {
  return ResponseBody.fromBytes(
    utf8.encode(html),
    200,
    headers: {
      Headers.contentTypeHeader: ['text/html; charset=utf-8'],
    },
  );
}

ResponseBody imageAnswer(List<int> bytes, {String contentType = 'image/png'}) {
  return ResponseBody.fromBytes(
    bytes,
    200,
    headers: {
      Headers.contentTypeHeader: [contentType],
    },
  );
}

ResponseBody redirectionAnswer(String location, {int statusCode = 301}) {
  return ResponseBody.fromString(
    '',
    statusCode,
    headers: {
      'location': [location],
    },
  );
}

ResponseBody statusAnswer(int statusCode) =>
    ResponseBody.fromString('', statusCode);

/// A [WebsiteIconDownloader] that reaches [websites] only, with the public suffix list
/// bundled with the application.
WebsiteIconDownloader createTestDownloader(FakeWebsites websites) {
  final dio = Dio(WebsiteIconDownloader.dioOptions())
    ..httpClientAdapter = websites;

  return WebsiteIconDownloader(
    dio: dio,
    isPublicWebsiteHost: DomainMatcher(
      testPublicSuffixList,
    ).isPublicWebsiteHost,
  );
}
