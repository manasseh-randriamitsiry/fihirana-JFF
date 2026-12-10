import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fihirana/features/announcement/data/services/seen_announcements.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('a pushed announcement is reported as seen', () async {
    await SeenAnnouncements.markSeen('abc');

    expect(await SeenAnnouncements.read(), {'abc'});
  });

  test('marking the same announcement twice keeps one entry', () async {
    await SeenAnnouncements.markSeen('abc');
    await SeenAnnouncements.markSeen('abc');

    expect(await SeenAnnouncements.read(), {'abc'});
  });

  test('an empty id is ignored', () async {
    await SeenAnnouncements.markSeen('');

    expect(await SeenAnnouncements.read(), isEmpty);
  });

  test('clearing the list is what the settings action relies on', () async {
    await SeenAnnouncements.markSeen('abc');
    await SeenAnnouncements.clear();

    expect(await SeenAnnouncements.read(), isEmpty);
  });
}
