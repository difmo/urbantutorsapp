import 'package:shared_preferences/shared_preferences.dart';

/// Remembers the "Max Hits" chosen for each lead on this phone.
///
/// The server has no field for it: it drops the value without an error and
/// never returns it. Once it returns `max_hits`, that value is used instead.
class MaxHitsStore {
  static String _key(Object leadId) => 'lead_max_hits_$leadId';

  static Future<void> save(Object leadId, String value) async =>
      (await SharedPreferences.getInstance()).setString(_key(leadId), value);

  /// Adds the remembered value to each of the server's [leads].
  static Future<void> fill(Iterable<Object?> leads) async {
    final prefs = await SharedPreferences.getInstance();
    for (final lead in leads) {
      if (lead is! Map || lead['max_hits'] != null) continue;
      final saved = prefs.getString(_key('${lead['id'] ?? lead['lead_id']}'));
      if (saved != null) lead['max_hits'] = saved;
    }
  }
}
