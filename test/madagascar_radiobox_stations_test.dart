import 'package:flutter_test/flutter_test.dart';

import 'package:fihirana/features/radio/data/services/madagascar_radiobox_stations.dart';
import 'package:fihirana/features/radio/domain/entities/radio_station.dart';

RadioStation _station(
  String id, {
  String streamUrl = 'https://example.com/stream.mp3',
  int clicks = 0,
}) =>
    RadioStation(
      id: id,
      name: id,
      streamUrl: streamUrl,
      kind: RadioStationKind.mixed,
      clickCount: clicks,
    );

void main() {
  group('Madagascar Radiobox stations', () {
    test('are all mixed, named, and carry a stream', () {
      expect(MadagascarRadioboxStations.stations, isNotEmpty);
      for (final RadioStation station in MadagascarRadioboxStations.stations) {
        expect(station.kind, RadioStationKind.mixed, reason: station.id);
        expect(station.name, isNotEmpty, reason: station.id);
        expect(station.streamUrl, startsWith('http'), reason: station.id);
        expect(station.isPinned, isFalse, reason: station.id);
      }
    });

    test('have no repeated id or stream address', () {
      final List<String> ids = MadagascarRadioboxStations.stations
          .map((RadioStation s) => s.id)
          .toList();
      expect(ids.toSet(), hasLength(ids.length));
      final List<String> streams = MadagascarRadioboxStations.stations
          .map((RadioStation s) => s.streamUrl)
          .toList();
      expect(streams.toSet(), hasLength(streams.length));
    });

    test('mergeInto adds every station to an empty listing once', () {
      final List<RadioStation> merged =
          MadagascarRadioboxStations.mergeInto(const <RadioStation>[]);
      expect(merged, hasLength(MadagascarRadioboxStations.stations.length));
      expect(
        merged.map((RadioStation s) => s.id).toSet(),
        hasLength(merged.length),
      );
    });

    test('mergeInto adds nothing twice and keeps the existing copy', () {
      final List<RadioStation> once =
          MadagascarRadioboxStations.mergeInto(const <RadioStation>[]);
      final List<RadioStation> twice =
          MadagascarRadioboxStations.mergeInto(once);
      expect(twice, hasLength(once.length));
    });

    test('a directory copy of the same stream is not duplicated', () {
      final RadioStation carried = MadagascarRadioboxStations.stations.first;
      // The directory may file the same station under its own id, with the
      // https address and a session query the listing added.
      final String twinUrl = carried.streamUrl.startsWith('http://')
          ? 'https://${carried.streamUrl.substring(7)}?session=1'
          : carried.streamUrl;
      final RadioStation directoryCopy = _station(
        'directory-id-for-the-same-station',
        streamUrl: twinUrl,
      );
      final List<RadioStation> merged =
          MadagascarRadioboxStations.mergeInto(<RadioStation>[directoryCopy]);
      expect(
        merged.where((RadioStation s) => s.id == carried.id),
        isEmpty,
        reason: 'the carried copy must not join a directory twin',
      );
      expect(merged, contains(directoryCopy));
    });

    test('unrelated directory stations are kept', () {
      final RadioStation other = _station('other');
      final List<RadioStation> merged =
          MadagascarRadioboxStations.mergeInto(<RadioStation>[other]);
      expect(merged, contains(other));
      expect(
        merged,
        hasLength(1 + MadagascarRadioboxStations.stations.length),
      );
    });
  });
}
