import 'package:shared_preferences/shared_preferences.dart';

/// The announcements this phone has already told the user about.
///
/// Two paths can show an announcement: the push the system draws, and the
/// one-minute in-app check. Both write their id here, so one announcement is
/// never shown twice. The same key is used from the push background isolate
/// and from the app, which is why this is a plain store and not a service.
class SeenAnnouncements {
  static const String prefsKey = 'last_seen_announcements';

  static Future<Set<String>> read() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(prefsKey) ?? const []).toSet();
  }

  static Future<void> markSeen(String id) async {
    if (id.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final seen = (prefs.getStringList(prefsKey) ?? const []).toSet();
    if (!seen.add(id)) return;
    await prefs.setStringList(prefsKey, seen.toList());
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(prefsKey);
  }
}
