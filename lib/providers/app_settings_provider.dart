import 'package:flutter/foundation.dart';

import '../services/locale_strings_service.dart';
import '../services/prefs_service.dart';

/// Global app settings (UI language, sign pack, online NLP fields).
///
/// Persists via [PrefsService] and reloads i18n JSON when UI language changes.
class AppSettingsProvider extends ChangeNotifier {
  AppSettingsProvider(this._prefs, this._localeStrings);

  final PrefsService _prefs;
  final LocaleStringsService _localeStrings;

  String _uiLang = 'en';
  String _signPack = 'asl';
  bool _onlineNlp = false;
  String _nlpBaseUrl = '';
  String _nlpApiKey = '';
  String _profileName = '';
  String _profilePhotoPath = '';

  String get uiLang => _uiLang;
  String get signPack => _signPack;
  bool get onlineNlpEnabled => _onlineNlp;
  String get nlpBaseUrl => _nlpBaseUrl;
  String get nlpApiKey => _nlpApiKey;
  String get profileName => _profileName;
  String get profilePhotoPath => _profilePhotoPath;
  bool get hasProfile =>
      _profileName.trim().isNotEmpty && _profilePhotoPath.trim().isNotEmpty;

  LocaleStringsService get localeStrings => _localeStrings;

  Future<void> hydrate() async {
    _uiLang = _prefs.uiLanguage;
    _signPack = _prefs.signPack;
    _onlineNlp = _prefs.onlineNlpEnabled;
    _nlpBaseUrl = _prefs.nlpBaseUrl;
    _nlpApiKey = _prefs.nlpApiKey;
    _profileName = _prefs.profileName;
    _profilePhotoPath = _prefs.profilePhotoPath;
    await _localeStrings.load(_uiLang);
    notifyListeners();
  }

  Future<void> setUiLang(String code) async {
    final c = code.toLowerCase();
    if (c != 'en' && c != 'fr') return;
    _uiLang = c;
    await _prefs.setUiLanguage(c);
    await _localeStrings.load(c);
    notifyListeners();
  }

  Future<void> setSignPack(String pack) async {
    final p = pack.toLowerCase();
    if (p != 'asl' && p != 'lsf') return;
    _signPack = p;
    await _prefs.setSignPack(p);
    notifyListeners();
  }

  Future<void> setOnlineNlpEnabled(bool v) async {
    _onlineNlp = v;
    await _prefs.setOnlineNlpEnabled(v);
    notifyListeners();
  }

  Future<void> setNlpBaseUrl(String v) async {
    _nlpBaseUrl = v;
    await _prefs.setNlpBaseUrl(v);
    notifyListeners();
  }

  Future<void> setNlpApiKey(String v) async {
    _nlpApiKey = v;
    await _prefs.setNlpApiKey(v);
    notifyListeners();
  }

  Future<void> setProfile({
    required String name,
    required String photoPath,
  }) async {
    _profileName = name.trim();
    _profilePhotoPath = photoPath.trim();
    await _prefs.setProfileName(_profileName);
    await _prefs.setProfilePhotoPath(_profilePhotoPath);
    notifyListeners();
  }
}
