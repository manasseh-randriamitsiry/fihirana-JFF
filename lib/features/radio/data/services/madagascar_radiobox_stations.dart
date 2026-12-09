import 'package:fihirana/features/radio/domain/entities/radio_station.dart';

/// The Madagascar stations the Radio Browser directory does not carry,
/// taken from the Online Radio Box country list
/// (onlineradiobox.com/mg, all three pages, collected 2026-12-09).
///
/// That site has no public list to read from an app, but every station page
/// and every row of the country list carries the station's own direct
/// stream address, its name, its tags and its logo. This file is the
/// result of reading those addresses once, by hand, and testing each one:
/// of the 74 stations listed there, 49 answered with audio that day.
/// Sixteen of those 49 the Radio Browser directory already returns for
/// Madagascar (RDJ, Top Radio, Radio Oasis, ...), so they are not listed
/// here again; [mergeInto] also drops any station whose stream address
/// matches a directory station, so the mixed listing never shows the same
/// station twice. The other 25 did not answer or are off air and were
/// left out, except Hai Radio, which the app carries pinned in
/// `hai_radio.dart` for the same reason it has always been carried.
///
/// A station here is not pinned: the normal stream tests apply, so a
/// station that stops answering is taken out of the listing and offered
/// again once it passes a test, exactly like a directory station.
///
/// To refresh this list: open each country-list page, read the `stream`,
/// `radioId`, `radioImg` and `radioName` of every `station_play` button,
/// test each stream (a GET that returns audio bytes), and drop the ones
/// the directory already returns for country code MG.
class MadagascarRadioboxStations {
  MadagascarRadioboxStations._();

  /// The stations Radio Browser lacks, most listened first as listed.
  static const List<RadioStation> stations = <RadioStation>[
    RadioStation(
      id: 'orb.mg.mtv',
      name: 'Radio MTV Madagascar',
      streamUrl:
          'https://a9.asurahosting.com/listen/radio_mtv_madagacar/radio.mp3',
      faviconUrl: 'https://cdn.onlineradiobox.com/img/l/8/84788.v31.png',
      tags: <String>['hits'],
      country: 'Madagascar',
      clickCount: 3041,
      kind: RadioStationKind.mixed,
    ),
    RadioStation(
      id: 'orb.mg.radioparadisagasy',
      name: 'Radio Paradisagasy',
      streamUrl: 'https://stream.deevaradio.net:10443/paradisagasy',
      faviconUrl: 'https://cdn.onlineradiobox.com/img/l/1/43361.v8.png',
      tags: <String>['folk', 'african', 'zouk'],
      country: 'Madagascar',
      clickCount: 62,
      kind: RadioStationKind.mixed,
    ),
    RadioStation(
      id: 'orb.mg.kidona',
      name: 'Kidona Radio',
      streamUrl: 'https://a10.asurahosting.com:7770/radio.mp3',
      faviconUrl: 'https://cdn.onlineradiobox.com/img/l/8/123898.v55.png',
      tags: <String>['top40'],
      country: 'Madagascar',
      clickCount: 3035,
      kind: RadioStationKind.mixed,
    ),
    RadioStation(
      id: 'orb.mg.tsiryfianara',
      name: 'Radio Tsiry Fianara',
      streamUrl: 'http://109.123.251.210:8000/radio_tsiry',
      faviconUrl: 'https://cdn.onlineradiobox.com/img/l/1/135011.v30.png',
      tags: <String>['christian'],
      country: 'Madagascar',
      clickCount: 2028,
      kind: RadioStationKind.mixed,
    ),
    RadioStation(
      id: 'orb.mg.ankoay',
      name: 'Radio Ankoay 105 FM',
      streamUrl: 'https://a12.my-control-panel.com/listen/ankoay/radio.mp3',
      faviconUrl: 'https://cdn.onlineradiobox.com/img/l/8/147218.v15.png',
      tags: <String>['top40'],
      country: 'Madagascar',
      clickCount: 11,
      kind: RadioStationKind.mixed,
    ),
    RadioStation(
      id: 'orb.mg.unyc',
      name: 'Radio Unyc NOSY- BÉ 93 FM',
      streamUrl: 'https://a6.asurahosting.com:7470/radio.mp3',
      faviconUrl: 'https://cdn.onlineradiobox.com/img/l/1/148361.v18.png',
      tags: <String>[],
      country: 'Madagascar',
      clickCount: 1009,
      kind: RadioStationKind.mixed,
    ),
    RadioStation(
      id: 'orb.mg.rla',
      name: 'RLA',
      streamUrl: 'https://a6.asurahosting.com:7510/radio.mp3',
      faviconUrl: 'https://cdn.onlineradiobox.com/img/l/0/154340.v5.png',
      tags: <String>['hip-hop', 'top40'],
      country: 'Madagascar',
      clickCount: 1008,
      kind: RadioStationKind.mixed,
    ),
    RadioStation(
      id: 'orb.mg.alliance92',
      name: 'Alliance 92 Fm',
      streamUrl: 'http://41.188.43.211:8000/alliance92.mp3',
      faviconUrl: 'https://cdn.onlineradiobox.com/img/l/9/43369.v4.png',
      tags: <String>['news', 'culture'],
      country: 'Madagascar',
      clickCount: 1012,
      kind: RadioStationKind.mixed,
    ),
    RadioStation(
      id: 'orb.mg.mampita',
      name: 'Radio Mampita',
      streamUrl: 'http://146.59.157.199:8000/3',
      faviconUrl: 'https://cdn.onlineradiobox.com/img/l/0/150000.v1.png',
      tags: <String>['news', 'talk', 'chanson', 'culture'],
      country: 'Madagascar',
      clickCount: 1011,
      kind: RadioStationKind.mixed,
    ),
    RadioStation(
      id: 'orb.mg.feonnymaevarano',
      name: 'Radio Feon\'ny Maevarano',
      streamUrl: 'https://s38.myradiostream.com:16771/;',
      faviconUrl: 'https://cdn.onlineradiobox.com/img/l/2/160092.v1.png',
      tags: <String>[],
      country: 'Madagascar',
      clickCount: 1001,
      kind: RadioStationKind.mixed,
    ),
    RadioStation(
      id: 'orb.mg.sourcedegrace',
      name: 'Source de Grace',
      streamUrl: 'https://rcast.pro-fhi.net:9044/stream',
      faviconUrl: 'https://cdn.onlineradiobox.com/img/l/7/153717.v1.png',
      tags: <String>['gospel'],
      country: 'Madagascar',
      clickCount: 1000,
      kind: RadioStationKind.mixed,
    ),
    RadioStation(
      id: 'orb.mg.kay',
      name: 'Kay FM Fitahiantsoa',
      streamUrl: 'http://146.59.157.199:8000/1',
      faviconUrl: 'https://cdn.onlineradiobox.com/img/l/6/149506.v1.png',
      tags: <String>['dance', 'pop', 'hits'],
      country: 'Madagascar',
      clickCount: 1010,
      kind: RadioStationKind.mixed,
    ),
    RadioStation(
      id: 'orb.mg.foi',
      name: 'Radio FMFOI',
      streamUrl: 'https://stream.zeno.fm/tc6qiq23sz2uv',
      faviconUrl: 'https://cdn.onlineradiobox.com/img/l/6/139446.v1.png',
      tags: <String>['gospel'],
      country: 'Madagascar',
      clickCount: 11,
      kind: RadioStationKind.mixed,
    ),
    RadioStation(
      id: 'orb.mg.novamadagascar',
      name: 'Radio Nova Madagascar',
      streamUrl: 'http://173.249.16.205:8000/radio.mp3',
      faviconUrl: 'https://cdn.onlineradiobox.com/img/l/4/149994.v1.png',
      tags: <String>['pop'],
      country: 'Madagascar',
      clickCount: 7,
      kind: RadioStationKind.mixed,
    ),
    RadioStation(
      id: 'orb.mg.rejf',
      name: 'Jiro sy Fanasina - REJF',
      streamUrl: 'http://54.38.81.22:6777/;',
      faviconUrl: 'https://cdn.onlineradiobox.com/img/l/5/150055.v2.png',
      tags: <String>['christian', 'chanson'],
      country: 'Madagascar',
      clickCount: 7,
      kind: RadioStationKind.mixed,
    ),
    RadioStation(
      id: 'orb.mg.soaimadagasikara',
      name: 'Soa i Madagasikara',
      streamUrl: 'http://planner.soaimadagasikara.org:8080/streaming',
      faviconUrl: 'https://cdn.onlineradiobox.com/img/l/7/74277.v2.png',
      tags: <String>['culture', 'variety'],
      country: 'Madagascar',
      clickCount: 20,
      kind: RadioStationKind.mixed,
    ),
    RadioStation(
      id: 'orb.mg.fiami',
      name: 'Fiami Radio',
      streamUrl: 'https://stream.zeno.fm/56v03bnh6ehvv',
      faviconUrl: 'https://cdn.onlineradiobox.com/img/l/4/112184.v8.png',
      tags: <String>['talk', 'gospel'],
      country: 'Madagascar',
      clickCount: 3,
      kind: RadioStationKind.mixed,
    ),
    RadioStation(
      id: 'orb.mg.olivasoa',
      name: 'Olivasoa Radio 91Fm',
      streamUrl: 'https://live.webradio.mg/listen/olivasoa/radio.mp3',
      faviconUrl: 'https://cdn.onlineradiobox.com/img/l/4/73144.v9.png',
      tags: <String>['pop', 'blues', 'christian', 'funk', 'gospel'],
      country: 'Madagascar',
      clickCount: 14,
      kind: RadioStationKind.mixed,
    ),
    RadioStation(
      id: 'orb.mg.ucgmada',
      name: 'UCG Mada',
      streamUrl: 'https://stream.zeno.fm/mp24wpdh6ehvv',
      faviconUrl: 'https://cdn.onlineradiobox.com/img/l/1/117291.v4.png',
      tags: <String>['talk', 'gospel'],
      country: 'Madagascar',
      clickCount: 3,
      kind: RadioStationKind.mixed,
    ),
    RadioStation(
      id: 'orb.mg.rfimusique',
      name: 'Radio RFI Musique',
      streamUrl: 'http://live02.rfi.fr/rfimusiquemonde-96k.mp3',
      faviconUrl: 'https://cdn.onlineradiobox.com/img/l/7/43367.v3.png',
      tags: <String>['news', 'culture'],
      country: 'Madagascar',
      clickCount: 21,
      kind: RadioStationKind.mixed,
    ),
    RadioStation(
      id: 'orb.mg.hajamic',
      name: 'Haja MIC',
      streamUrl: 'https://stream.zeno.fm/cv0rw3a6cxhvv',
      faviconUrl: 'https://cdn.onlineradiobox.com/img/l/0/123590.v8.png',
      tags: <String>['rock', 'pop', 'rap', 'top40'],
      country: 'Madagascar',
      clickCount: 3,
      kind: RadioStationKind.mixed,
    ),
    RadioStation(
      id: 'orb.mg.tsaravibe',
      name: 'Tsara Vibe Radio',
      streamUrl: 'https://stream.zeno.fm/squ603a6cxhvv',
      faviconUrl: 'https://cdn.onlineradiobox.com/img/l/3/156483.v3.png',
      tags: <String>['90s', '00s'],
      country: 'Madagascar',
      clickCount: 0,
      kind: RadioStationKind.mixed,
    ),
    RadioStation(
      id: 'orb.mg.soafy',
      name: 'Radio Soafy',
      streamUrl: 'https://listen.radioking.com/radio/963616/stream/1036041',
      faviconUrl: 'https://cdn.onlineradiobox.com/img/l/8/161818.v2.png',
      tags: <String>[],
      country: 'Madagascar',
      clickCount: 1,
      kind: RadioStationKind.mixed,
    ),
    RadioStation(
      id: 'orb.mg.rtvsoafia',
      name: 'RTV Soafia',
      streamUrl: 'http://102.16.44.51:8000/radiosoafia',
      faviconUrl: 'https://cdn.onlineradiobox.com/img/l/9/124889.v1.png',
      tags: <String>['pop', 'retro'],
      country: 'Madagascar',
      clickCount: 17,
      kind: RadioStationKind.mixed,
    ),
    RadioStation(
      id: 'orb.mg.rfba',
      name: 'RFBA - Radio Feon\'i Belalona Amparihy',
      streamUrl: 'https://s46.myradiostream.com/12758/listen.mp3',
      faviconUrl: 'https://cdn.onlineradiobox.com/img/l/3/159443.v1.png',
      tags: <String>[],
      country: 'Madagascar',
      clickCount: 0,
      kind: RadioStationKind.mixed,
    ),
    RadioStation(
      id: 'orb.mg.mariamadagascar',
      name: 'Radio Maria Madagascar',
      streamUrl: 'http://dreamsiteradiocp4.com:8110/stream.mp3',
      faviconUrl: 'https://cdn.onlineradiobox.com/img/l/6/147316.v1.png',
      tags: <String>['gospel'],
      country: 'Madagascar',
      clickCount: 1,
      kind: RadioStationKind.mixed,
    ),
    RadioStation(
      id: 'orb.mg.antsonnyfilazantsara',
      name: 'Antson\'ny Filazantsara Antsiranana 97 FM',
      streamUrl: 'https://hopefy.fanantenanahoanao.org/listen/raf/radio.mp3',
      faviconUrl: 'https://cdn.onlineradiobox.com/img/l/1/153541.v1.png',
      tags: <String>['talk', 'gospel', 'spiritual'],
      country: 'Madagascar',
      clickCount: 0,
      kind: RadioStationKind.mixed,
    ),
    RadioStation(
      id: 'orb.mg.lasincleiblesaventurasdelaprincesadaisy',
      name: 'Las Incleibles Aventuras De La Princesa Daisy',
      streamUrl: 'https://stream.zeno.fm/za3roygi1gyuv',
      faviconUrl: 'https://cdn.onlineradiobox.com/img/l/2/140352.v2.png',
      tags: <String>['variety'],
      country: 'Madagascar',
      clickCount: 0,
      kind: RadioStationKind.mixed,
    ),
    RadioStation(
      id: 'orb.mg.manabalsama',
      name: 'Radio Mana Balsama',
      streamUrl: 'http://54.38.81.22:7710/;',
      faviconUrl: 'https://cdn.onlineradiobox.com/img/l/4/107154.v4.png',
      tags: <String>['gospel'],
      country: 'Madagascar',
      clickCount: 1,
      kind: RadioStationKind.mixed,
    ),
    RadioStation(
      id: 'orb.mg.kultura',
      name: 'Kultura Fm',
      streamUrl: 'http://146.59.157.199:8000/4',
      faviconUrl: 'https://cdn.onlineradiobox.com/img/l/2/153442.v2.png',
      tags: <String>['news', 'culture'],
      country: 'Madagascar',
      clickCount: 2,
      kind: RadioStationKind.mixed,
    ),
    RadioStation(
      id: 'orb.mg.gnmadagascar',
      name: 'Gn Radio - Madagascar',
      streamUrl: 'https://a11.asurahosting.com:7360/madagascar.mp3',
      faviconUrl: 'https://cdn.onlineradiobox.com/img/l/8/150078.v1.png',
      tags: <String>['gospel'],
      country: 'Madagascar',
      clickCount: 1,
      kind: RadioStationKind.mixed,
    ),
  ];

  /// [existing] with the stations above in it, once each.
  ///
  /// A station already present — by id, or by stream address under the
  /// directory's own id — is kept from [existing] and not added again.
  static List<RadioStation> mergeInto(List<RadioStation> existing) {
    final Set<String> ids = <String>{};
    final Set<String> streams = <String>{};
    for (final RadioStation station in existing) {
      ids.add(station.id);
      streams.add(_streamKey(station.streamUrl));
    }
    final List<RadioStation> merged = List<RadioStation>.of(existing);
    for (final RadioStation station in stations) {
      if (ids.contains(station.id)) continue;
      if (streams.contains(_streamKey(station.streamUrl))) continue;
      merged.add(station);
      ids.add(station.id);
      streams.add(_streamKey(station.streamUrl));
    }
    return merged;
  }

  /// The part of a stream address that names the station: scheme, a
  /// trailing `;` or `/`, and any query (a token a listing adds for one
  /// visit) do not make two addresses different stations.
  static String _streamKey(String url) {
    String key = url.trim().toLowerCase();
    for (final String scheme in <String>['https://', 'http://']) {
      if (key.startsWith(scheme)) key = key.substring(scheme.length);
    }
    final int query = key.indexOf('?');
    if (query >= 0) key = key.substring(0, query);
    while (key.endsWith(';') || key.endsWith('/')) {
      key = key.substring(0, key.length - 1);
    }
    return key;
  }
}
