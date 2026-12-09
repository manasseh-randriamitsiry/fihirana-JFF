import 'package:flutter_test/flutter_test.dart';

import 'package:fihirana/features/radio/data/services/hai_radio.dart';
import 'package:fihirana/features/radio/domain/entities/radio_station.dart';

RadioStation _station(
  String id, {
  String streamUrl = 'https://example.com/stream.mp3',
  RadioStationKind kind = RadioStationKind.mixed,
  int clicks = 0,
}) =>
    RadioStation(
      id: id,
      name: id,
      streamUrl: streamUrl,
      kind: kind,
      clickCount: clicks,
    );

void main() {
  group('Hai Radio', () {
    test('is a pinned mixed station with the station stream address', () {
      expect(HaiRadio.station.isPinned, isTrue);
      expect(HaiRadio.station.kind, RadioStationKind.mixed);
      expect(HaiRadio.station.streamUrl, HaiRadio.streamUrl);
      expect(HaiRadio.station.name, contains('Hai'));
      expect(HaiRadio.station.country, contains('Ambalavao'));
      expect(HaiRadio.isHaiRadio(HaiRadio.station), isTrue);
    });

    test('mergeInto adds it once and never duplicates an existing copy', () {
      final RadioStation other = _station('other');
      final List<RadioStation> merged =
          HaiRadio.mergeInto(<RadioStation>[other]);
      expect(merged.map((RadioStation s) => s.id),
          containsAll(<String>['other', HaiRadio.stationId]));
      expect(
        merged.where((RadioStation s) => HaiRadio.isHaiRadio(s)).length,
        1,
      );

      final List<RadioStation> twice = HaiRadio.mergeInto(merged);
      expect(
        twice.where((RadioStation s) => HaiRadio.isHaiRadio(s)).length,
        1,
      );
      expect(twice.firstWhere(HaiRadio.isHaiRadio).isPinned, isTrue);
    });

    test('mergeInto pins an existing unpinned copy of the station', () {
      final RadioStation copy = _station(
        HaiRadio.stationId,
        streamUrl: 'https://fixed.example/stream',
      );
      final List<RadioStation> merged =
          HaiRadio.mergeInto(<RadioStation>[copy]);
      expect(merged, hasLength(1));
      expect(merged.single.isPinned, isTrue);
      expect(merged.single.streamUrl, 'https://fixed.example/stream');
    });

    test('the pin survives a saved favorite round trip', () {
      final RadioStation restored =
          RadioStation.fromJson(HaiRadio.station.toJson());
      expect(restored.isPinned, isTrue);
      expect(restored.id, HaiRadio.stationId);
      expect(restored.kind, RadioStationKind.mixed);
    });

    test('withKind keeps the pin', () {
      expect(
          HaiRadio.station.withKind(RadioStationKind.gospel).isPinned, isTrue);
    });
  });
}
