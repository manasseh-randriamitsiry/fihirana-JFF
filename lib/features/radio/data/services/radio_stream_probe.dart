import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

/// Asks a stream whether it really plays before the app offers it.
///
/// The directory's own health check only records that a server answered once. A
/// station can still hand back a web page, a playlist file the phone cannot
/// open, or a connection that never sends audio. This opens the stream, reads
/// the first bytes and closes, which is the first thing the player would do.
class RadioStreamProbe {
  RadioStreamProbe({Dio? dio}) : _dio = dio ?? Dio();

  static const String _userAgent = 'Fihirana/1.0 (Flutter gospel radio)';

  final Dio _dio;
  static const Duration _timeout = Duration(seconds: 8);

  Future<bool> isPlayable(String url) async {
    final String target = url.trim();
    final String lower = target.toLowerCase();
    if (!lower.startsWith('http://') && !lower.startsWith('https://')) {
      return false;
    }
    // A `.pls`/`.m3u` file points at another stream; the media stack does not
    // follow it, so the row would only ever fail.
    if (lower.endsWith('.pls') || lower.endsWith('.m3u')) return false;

    final CancelToken cancelToken = CancelToken();
    try {
      final Response<ResponseBody> response = await _dio.get<ResponseBody>(
        target,
        cancelToken: cancelToken,
        options: Options(
          responseType: ResponseType.stream,
          headers: <String, String>{
            'User-Agent': _userAgent,
            'Icy-MetaData': '0',
          },
          receiveTimeout: _timeout,
          sendTimeout: _timeout,
          followRedirects: true,
          validateStatus: (int? status) =>
              status != null && status >= 200 && status < 400,
        ),
      );

      final String contentType =
          (response.headers.value('content-type') ?? '').toLowerCase();
      // A page or an error document is not a stream, whatever its status said.
      if (contentType.contains('text/html') ||
          contentType.contains('application/json')) {
        return false;
      }

      final Stream<List<int>>? stream = response.data?.stream;
      if (stream == null) return false;
      // Read one chunk: a working station sends audio at once, a dead one can
      // answer 200 and then stay silent.
      await stream.take(1).first.timeout(_timeout);
      return true;
    } catch (error) {
      if (kDebugMode) {
        debugPrint('RadioStreamProbe: $target is not playable: $error');
      }
      return false;
    } finally {
      if (!cancelToken.isCancelled) cancelToken.cancel();
    }
  }
}
