import 'package:hive_flutter/hive_flutter.dart';

class UserSession {
  static const String boxName = 'user_session';

  static Future<void> init() async {
    await Hive.openBox(boxName);
  }

  static Future<void> setLoggedIn({
    required String uid,
    String? name,
    String? email,
    String? phone,
  }) async {
    final box = await Hive.openBox(boxName);
    await box.put('logged_in', true);
    await box.put('uid', uid);
    if (name != null) await box.put('name', name);
    if (email != null) await box.put('email', email);
    if (phone != null) await box.put('phone', phone);
  }

  static Future<bool> isLoggedIn() async {
    final box = await Hive.openBox(boxName);
    final value = box.get('logged_in', defaultValue: false);
    return value is bool ? value : false;
  }

  static Future<void> clear() async {
    final box = await Hive.openBox(boxName);
    await box.clear();
  }
}