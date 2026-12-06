import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'package:fihirana/features/radio/domain/entities/radio_station.dart';

/// Reads the stations the radio page offers from the free Radio Browser
/// directory (radio-browser.info).
///
/// The directory is served by several mirrors over one database. It needs no
/// key; it only asks clients to send a descriptive `User-Agent`, to keep the
/// broken stations out of listing, and to count a click when a user tunes in.
class RadioBrowserService {
  RadioBrowserService({Dio? dio}) : _dio = dio ?? Dio();

  static const String _userAgent = 'Fihirana/1.0 (Flutter gospel radio)';

  /// Mirrors that answered when this was written. A mirror that fails is
  /// skipped, and the next call starts from the one that worked.
  static const List<String> _mirrors = <String>[
    'https://de1.api.radio-browser.info',
    'https://de2.api.radio-browser.info',
    'https://all.api.radio-browser.info',
  ];

  /// This is a hymn app: only the tags that name Christian music are read.
  static const List<String> _gospelTags = <String>['gospel', 'christian'];

  /// The mixed listing is what a Malagasy listener asked for: the country's
  /// own broadcasters, which the directory files by country rather than tag.
  static const String _mixedCountryCode = 'MG';

  final Dio _dio;
  String? _mirror;

  /// The stations under the gospel tags, de-duplicated, online and most
  /// listened first.
  Future<List<RadioStation>> fetchGospelStations({int limit = 120}) async {
    final byId = <String, RadioStation>{};
    Object? lastError;

    for (final tag in _gospelTags) {
      try {
        for (final station in await _search(
          '/json/stations/bytag/${Uri.encodeComponent(tag)}',
          limit,
        )) {
          byId.putIfAbsent(station.id, () => station);
        }
      } catch (error) {
        // One tag may answer while the other does not; only give up when
        // neither produced anything.
        lastError = error;
      }
    }

    final stations = byId.values
        .where((station) =>
            station.isOnline &&
            station.id.isNotEmpty &&
            station.name.isNotEmpty &&
            station.streamUrl.isNotEmpty)
        .toList()
      ..sort((a, b) => b.clickCount.compareTo(a.clickCount));

    if (stations.isEmpty) {
      throw RadioBrowserException(
        lastError?.toString() ?? 'No gospel stations were returned.',
      );
    }

    return stations.take(limit).toList(growable: false);
  }

  /// The general stations of Madagascar: news, talk and music, from the same
  /// directory. Tagging is unreliable for them, so the country is the query.
  Future<List<RadioStation>> fetchMixedStations({int limit = 120}) async {
    final List<RadioStation> stations = await _search(
      '/json/stations/search',
      limit,
      query: <String, dynamic>{'countrycode': _mixedCountryCode},
    );
    final List<RadioStation> offered = stations
        .where((station) =>
            station.isOnline &&
            station.id.isNotEmpty &&
            station.name.isNotEmpty &&
            station.streamUrl.isNotEmpty)
        .toList()
      ..sort((a, b) => b.clickCount.compareTo(a.clickCount));
    return offered.take(limit).toList(growable: false);
  }

  /// Tells the directory that this station was listened to. Counting is
  /// optional courtesy, so a failure here is never surfaced.
  Future<void> countClick(String stationId) async {
    final host = _mirror;
    if (host == null || stationId.isEmpty) return;
    try {
      await _dio.post<void>(
        '$host/json/url/${Uri.encodeComponent(stationId)}',
        options: Options(headers: {'User-Agent': _userAgent}),
      );
    } catch (error) {
      if (kDebugMode) debugPrint('RadioBrowser: click not counted: $error');
    }
  }

  /// Reads one directory path, trying the mirrors in turn.
  Future<List<RadioStation>> _search(
    String path,
    int limit, {
    Map<String, dynamic> query = const <String, dynamic>{},
  }) async {
    final hosts = <String>[
      if (_mirror != null) _mirror!,
      ..._mirrors.where((mirror) => mirror != _mirror),
    ];
    Object? lastError;

    for (final host in hosts) {
      try {
        final response = await _dio.get<List<dynamic>>(
          '$host$path',
          queryParameters: <String, dynamic>{
            ...query,
            'hidebroken': 'true',
            'order': 'clickcount',
            'reverse': 'true',
            'limit': limit,
          },
          options: Options(
            headers: {'User-Agent': _userAgent},
            responseType: ResponseType.json,
          ),
        );
        final rows = response.data ?? const <dynamic>[];
        _mirror = host;
        return rows
            .whereType<Map<String, dynamic>>()
            .map(RadioStation.fromJson)
            .toList(growable: false);
      } catch (error) {
        lastError = error;
        if (kDebugMode) {
          debugPrint('RadioBrowser: mirror $host did not answer: $error');
        }
      }
    }

    throw RadioBrowserException(
      'No Radio Browser mirror answered: $lastError',
    );
  }
}

/// The directory could not be read. The message is shown to the user, so it
/// stays a sentence rather than a stack trace.
class RadioBrowserException implements Exception {
  const RadioBrowserException(this.message);

  final String message;

  @override
  String toString() => message;
}
