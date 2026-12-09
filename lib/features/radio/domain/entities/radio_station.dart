/// The two listings the radio page offers.
///
/// The directory is a single pile of stations; this app splits it into the
/// gospel broadcasters and everything else, which is what a Malagasy listener
/// wants next to the hymns.
enum RadioStationKind {
  /// Preaching and Christian music.
  gospel,

  /// General Malagasy radio: news, talk, music.
  mixed,
}

/// One internet radio station from the Radio Browser directory
/// (radio-browser.info).
///
/// The directory describes far more than this app wants to show; a station keeps
/// only what a row and the player need.
class RadioStation {
  const RadioStation({
    required this.id,
    required this.name,
    required this.streamUrl,
    this.faviconUrl,
    this.tags = const <String>[],
    this.country = '',
    this.codec = '',
    this.bitrate = 0,
    this.clickCount = 0,
    this.isOnline = true,
    this.kind = RadioStationKind.gospel,
    this.isPinned = false,
  });

  /// The directory's own identifier (`stationuuid`).
  final String id;
  final String name;

  /// The stream to hand to the player: the resolved URL when the directory
  /// gives one, the submitted URL otherwise.
  final String streamUrl;
  final String? faviconUrl;
  final List<String> tags;
  final String country;
  final String codec;
  final int bitrate;
  final int clickCount;

  /// The directory's last health check. A station that failed it is not offered.
  final bool isOnline;

  /// Which listing the station belongs to.
  final RadioStationKind kind;

  /// A station the app carries itself, ahead of the directory's listings.
  ///
  /// A pinned station leads its listing and is never taken out by the
  /// automatic stream tests: when it is off air, its row stays and reports
  /// that it cannot play.
  final bool isPinned;

  /// What a row says under the name: where the station is, and how it is sent.
  String get subtitle {
    final parts = <String>[
      if (country.isNotEmpty) country,
      if (codec.isNotEmpty) codec,
      if (bitrate > 0) '$bitrate kbps',
    ];
    return parts.join(' · ');
  }

  factory RadioStation.fromJson(Map<String, dynamic> json) {
    final resolved = (json['url_resolved'] as String?)?.trim() ?? '';
    final submitted = (json['url'] as String?)?.trim() ?? '';
    return RadioStation(
      id: (json['stationuuid'] as String?)?.trim() ?? '',
      name: (json['name'] as String?)?.trim() ?? '',
      streamUrl: resolved.isNotEmpty ? resolved : submitted,
      faviconUrl: _optional(json['favicon']),
      tags: (json['tags'] as String? ?? '')
          .split(',')
          .map((tag) => tag.trim())
          .where((tag) => tag.isNotEmpty)
          .toList(growable: false),
      country: (json['country'] as String?)?.trim() ?? '',
      codec: (json['codec'] as String?)?.trim() ?? '',
      bitrate: (json['bitrate'] as num?)?.toInt() ?? 0,
      clickCount: (json['clickcount'] as num?)?.toInt() ?? 0,
      isOnline: (json['lastcheckok'] as num?)?.toInt() != 0,
      kind: json['kind'] == RadioStationKind.mixed.name
          ? RadioStationKind.mixed
          : RadioStationKind.gospel,
      isPinned: json['pinned'] == true,
    );
  }

  /// The same station, filed under [kind].
  RadioStation withKind(RadioStationKind kind) => RadioStation(
        id: id,
        name: name,
        streamUrl: streamUrl,
        faviconUrl: faviconUrl,
        tags: tags,
        country: country,
        codec: codec,
        bitrate: bitrate,
        clickCount: clickCount,
        isOnline: isOnline,
        kind: kind,
        isPinned: isPinned,
      );

  /// The station as the directory described it, so a saved favorite can be
  /// shown again before the directory answers.
  Map<String, dynamic> toJson() => <String, dynamic>{
        'stationuuid': id,
        'name': name,
        'url': streamUrl,
        'favicon': faviconUrl ?? '',
        'tags': tags.join(','),
        'country': country,
        'codec': codec,
        'bitrate': bitrate,
        'clickcount': clickCount,
        'lastcheckok': isOnline ? 1 : 0,
        'kind': kind.name,
        'pinned': isPinned,
      };

  static String? _optional(Object? value) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? null : text;
  }
}
