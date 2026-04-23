import 'package:shared_preferences/shared_preferences.dart';

import '../core/app_constants.dart';

/// Thin persistence layer (MVP) — all user toggles and NLP endpoint fields.
class PrefsService {
  PrefsService._(this._prefs);

  final SharedPreferences _prefs;

  static Future<PrefsService> create() async {
    final p = await SharedPreferences.getInstance();
    return PrefsService._(p);
  }

  String get uiLanguage => _prefs.getString(PrefsKeys.uiLanguage) ?? 'en';

  Future<void> setUiLanguage(String code) =>
      _prefs.setString(PrefsKeys.uiLanguage, code);

  String get signPack => _prefs.getString(PrefsKeys.signPack) ?? 'asl';

  Future<void> setSignPack(String pack) =>
      _prefs.setString(PrefsKeys.signPack, pack);

  bool get onlineNlpEnabled =>
      _prefs.getBool(PrefsKeys.onlineNlpEnabled) ?? false;

  Future<void> setOnlineNlpEnabled(bool v) =>
      _prefs.setBool(PrefsKeys.onlineNlpEnabled, v);

  String get nlpBaseUrl => _prefs.getString(PrefsKeys.nlpBaseUrl) ?? '';

  Future<void> setNlpBaseUrl(String v) =>
      _prefs.setString(PrefsKeys.nlpBaseUrl, v);

  String get nlpApiKey => _prefs.getString(PrefsKeys.nlpApiKey) ?? '';

  Future<void> setNlpApiKey(String v) =>
      _prefs.setString(PrefsKeys.nlpApiKey, v);

  String get profileName => _prefs.getString(PrefsKeys.profileName) ?? '';

  Future<void> setProfileName(String v) =>
      _prefs.setString(PrefsKeys.profileName, v);

  String get profilePhotoPath =>
      _prefs.getString(PrefsKeys.profilePhotoPath) ?? '';

  Future<void> setProfilePhotoPath(String v) =>
      _prefs.setString(PrefsKeys.profilePhotoPath, v);
}
