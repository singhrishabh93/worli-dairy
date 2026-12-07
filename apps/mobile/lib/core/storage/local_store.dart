import 'package:hive_flutter/hive_flutter.dart';

/// Thin wrapper over a Hive box for simple app preferences (theme, flags).
/// The offline rider queue uses its own box (see rider feature).
class LocalStore {
  LocalStore(this._box);

  final Box _box;

  static const boxName = 'app_prefs';

  static Future<LocalStore> open() async {
    final box = await Hive.openBox(boxName);
    return LocalStore(box);
  }

  String? getString(String key) => _box.get(key) as String?;
  Future<void> setString(String key, String value) => _box.put(key, value);

  bool getBool(String key, {bool fallback = false}) =>
      _box.get(key, defaultValue: fallback) as bool;
  Future<void> setBool(String key, bool value) => _box.put(key, value);
}
