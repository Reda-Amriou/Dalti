import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Client preferences stored LOCALLY on the phone (shared_preferences),
/// never in the database: theme (light/dark/system), language, alert
/// threshold, SMS fallback, demo mode, plus the saved session so the user
/// stays signed in between launches.
class LocalPrefs {
  LocalPrefs(this._p);

  final SharedPreferences _p;

  static Future<LocalPrefs> load() async =>
      LocalPrefs(await SharedPreferences.getInstance());

  // ---- keys ----
  static const _kTheme = 'pref.theme_mode';
  static const _kLang = 'pref.language';
  static const _kThreshold = 'pref.alert_threshold';
  static const _kSms = 'pref.sms_fallback';
  static const _kDemo = 'pref.demo_mode';
  static const _kProfileId = 'session.profile_id';
  static const _kName = 'session.full_name';
  static const _kPhone = 'session.phone';
  static const _kRole = 'session.role';
  static const _kManaged = 'session.managed_establishment';

  // ---- preferences ----
  ThemeMode get themeMode => switch (_p.getString(_kTheme)) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };
  Future<void> setThemeMode(ThemeMode m) => _p.setString(_kTheme, m.name);

  String get language => _p.getString(_kLang) ?? 'fr';
  Future<void> setLanguage(String l) => _p.setString(_kLang, l);

  int get alertThreshold => _p.getInt(_kThreshold) ?? 3;
  Future<void> setAlertThreshold(int v) => _p.setInt(_kThreshold, v);

  bool get smsFallback => _p.getBool(_kSms) ?? true;
  Future<void> setSmsFallback(bool v) => _p.setBool(_kSms, v);

  bool get demoMode => _p.getBool(_kDemo) ?? true;
  Future<void> setDemoMode(bool v) => _p.setBool(_kDemo, v);

  // ---- session ----
  String? get profileId => _p.getString(_kProfileId);
  String? get fullName => _p.getString(_kName);
  String? get phone => _p.getString(_kPhone);
  String? get role => _p.getString(_kRole);
  String? get managedEstablishment => _p.getString(_kManaged);

  Future<void> saveSession({
    String? profileId,
    required String fullName,
    required String phone,
  }) async {
    if (profileId != null) {
      await _p.setString(_kProfileId, profileId);
    } else {
      await _p.remove(_kProfileId);
    }
    await _p.setString(_kName, fullName);
    await _p.setString(_kPhone, phone);
  }

  Future<void> saveRole(String? role, {String? managedEstablishment}) async {
    if (role == null) {
      await _p.remove(_kRole);
    } else {
      await _p.setString(_kRole, role);
    }
    if (managedEstablishment != null) {
      await _p.setString(_kManaged, managedEstablishment);
    }
  }

  Future<void> clearSession() async {
    for (final k in [_kProfileId, _kName, _kPhone, _kRole, _kManaged]) {
      await _p.remove(k);
    }
  }
}
