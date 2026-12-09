import 'package:fihirana/features/radio/domain/entities/radio_station.dart';

/// Hai Radio (Ambalavao, 97.6 MHz FM): a station this app carries itself
/// rather than reads from the Radio Browser directory.
///
/// The directory has no entry for Hai Radio, so without this the station
/// would never appear in the Malagasy listing, however well it broadcasts.
/// The stream address is the station's own Icecast mount, as published by
/// the station listings that carry it; the station's name, town and
/// frequency stay in the row so a listener can tell it from a stream that
/// only a number identifies.
///
/// The station is pinned: it leads the mixed listing (after the user's own
/// favorites), and the automatic tests that take dead stations out of the
/// listing leave it alone. A pinned station that is off air stays visible
/// and its row reports that it cannot play, which is the honest answer for
/// a local broadcaster between broadcasts; every other station keeps the
/// behaviour it had.
class HaiRadio {
  HaiRadio._();

  /// The stream to hand to the player: the station's Icecast mount.
  static const String streamUrl = 'http://51.75.120.46:8000/studio';

  /// The station itself, filed under the general Malagasy listing.
  static const RadioStation station = RadioStation(
    id: 'hai-radio-976-ambalavao',
    name: 'Hai Radio',
    streamUrl: streamUrl,
    faviconUrl: 'https://cdn.radoxo.com/images/madagascar/hai-radio.webp',
    tags: <String>['news', 'culture'],
    country: 'Madagascar · Ambalavao 97.6 FM',
    kind: RadioStationKind.mixed,
    isPinned: true,
  );

  /// The station's identifier, for the checks that single it out.
  static const String stationId = 'hai-radio-976-ambalavao';

  /// True when [candidate] is Hai Radio, pinned or a saved copy of it.
  static bool isHaiRadio(RadioStation candidate) => candidate.id == stationId;

  /// [stations] with Hai Radio in it, once.
  ///
  /// A listing that already carries the station — the directory learned of
  /// it, or a saved favorite was put back — keeps its own copy; only its
  /// pin is taken, so the station is still led by, never duplicated.
  static List<RadioStation> mergeInto(List<RadioStation> stations) {
    final List<RadioStation> merged = <RadioStation>[];
    bool placed = false;
    for (final RadioStation station in stations) {
      if (isHaiRadio(station)) {
        if (placed) continue;
        placed = true;
        merged.add(station.isPinned ? station : _pin(station));
      } else {
        merged.add(station);
      }
    }
    if (!placed) merged.add(HaiRadio.station);
    return merged;
  }

  static RadioStation _pin(RadioStation station) => RadioStation(
        id: station.id,
        name: station.name,
        streamUrl: station.streamUrl,
        faviconUrl: station.faviconUrl,
        tags: station.tags,
        country: station.country,
        codec: station.codec,
        bitrate: station.bitrate,
        clickCount: station.clickCount,
        isOnline: station.isOnline,
        kind: station.kind,
        isPinned: true,
      );
}
