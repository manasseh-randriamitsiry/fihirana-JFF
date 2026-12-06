import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'package:fihirana/features/radio/domain/entities/radio_station.dart';

/// What this phone has learned about the radio: the stations the user saved,
/// and the ones that would not play the last time they were tried.
///
/// Both live in SharedPreferences so they survive a restart without a server.
class RadioStationStore {
  static const String _favoritesKey = 'radio_favorites';
  static const String _healthKey = 'radio_stream_health';

  /// A test ages out: a station that was down last week may be back today.
  static const Duration _freshness = Duration(hours: 24);

  SharedPreferences? _prefs;
  Map<String, dynamic>? _health;

  Future<SharedPreferences> get _store async =>
      _prefs ??= await SharedPreferences.getInstance();

  static String _key(RadioStation station) =>
      '${station.id}|${station.streamUrl}';

  Future<Map<String, dynamic>> _readHealth() async {
    final Map<String, dynamic>? cached = _health;
    if (cached != null) return cached;

    final SharedPreferences prefs = await _store;
    final String raw = prefs.getString(_healthKey) ?? '';
    Map<String, dynamic> decoded = <String, dynamic>{};
    if (raw.isNotEmpty) {
      try {
        final Object? json = jsonDecode(raw);
        if (json is Map<String, dynamic>) decoded = json;
      } catch (_) {
        // A corrupt cache is just a cache; it is rebuilt by the next test.
      }
    }
    return _health = decoded;
  }

  bool _isFresh(Map<String, dynamic> entry) {
    final int at = (entry['at'] as num?)?.toInt() ?? 0;
    final DateTime checkedAt = DateTime.fromMillisecondsSinceEpoch(at);
    return DateTime.now().difference(checkedAt) < _freshness;
  }

  bool _isOk(Map<String, dynamic> entry) => entry['ok'] == true;

  /// True only when a recent test failed. A stream that was never tested is
  /// still offered, because it has not been tried yet.
  Future<bool> isKnownBroken(RadioStation station) async {
    final Map<String, dynamic> health = await _readHealth();
    final Object? entry = health[_key(station)];
    if (entry is! Map<String, dynamic>) return false;
    return !_isOk(entry) && _isFresh(entry);
  }

  /// True only when a recent test succeeded, so the stream can skip the next
  /// round of testing.
  Future<bool> isKnownPlayable(RadioStation station) async {
    final Map<String, dynamic> health = await _readHealth();
    final Object? entry = health[_key(station)];
    if (entry is! Map<String, dynamic>) return false;
    return _isOk(entry) && _isFresh(entry);
  }

  Future<void> markPlayable(RadioStation station) => _write(station, true);

  Future<void> markUnavailable(RadioStation station) => _write(station, false);

  Future<void> _write(RadioStation station, bool ok) async {
    final Map<String, dynamic> health = await _readHealth();
    health[_key(station)] = <String, dynamic>{
      'ok': ok,
      'at': DateTime.now().millisecondsSinceEpoch,
    };
    final SharedPreferences prefs = await _store;
    await prefs.setString(_healthKey, jsonEncode(health));
  }

  Future<List<RadioStation>> loadFavorites() async {
    final SharedPreferences prefs = await _store;
    final String raw = prefs.getString(_favoritesKey) ?? '';
    if (raw.isEmpty) return const <RadioStation>[];

    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! List<dynamic>) return const <RadioStation>[];
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(RadioStation.fromJson)
          .where((RadioStation station) => station.id.isNotEmpty)
          .toList(growable: false);
    } catch (_) {
      return const <RadioStation>[];
    }
  }

  Future<void> saveFavorites(List<RadioStation> stations) async {
    final SharedPreferences prefs = await _store;
    await prefs.setString(
      _favoritesKey,
      jsonEncode(stations.map((RadioStation s) => s.toJson()).toList()),
    );
  }
}
