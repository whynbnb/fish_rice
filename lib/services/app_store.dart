import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class AppStore {
  static const _key = 'fish_rice.data.v1';

  final SharedPreferences _prefs;

  AppStore(this._prefs);

  static Future<AppStore> open() async {
    final prefs = await SharedPreferences.getInstance();
    return AppStore(prefs);
  }

  String? read() => _prefs.getString(_key);

  Future<bool> write(String value) => _prefs.setString(_key, value);

  Future<bool> clear() => _prefs.remove(_key);

  String encode(Map<String, dynamic> data) => jsonEncode(data);

  Map<String, dynamic>? decode(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) return decoded.cast<String, dynamic>();
    } catch (_) {
      // 损坏的本地数据直接忽略，回到默认。
    }
    return null;
  }
}
