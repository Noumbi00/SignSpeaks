/// Central constants for SignSpeaks MVP (prefs keys, NLP, signing demo).
library;

/// Keys used with [SharedPreferences] — keep stable so user settings survive updates.
abstract final class PrefsKeys {
  static const String uiLanguage = 'ui_language'; // 'en' | 'fr'
  static const String signPack = 'sign_pack'; // 'asl' | 'lsf'
  static const String onlineNlpEnabled = 'online_nlp_enabled';
  static const String nlpBaseUrl = 'nlp_base_url';
  static const String nlpApiKey = 'nlp_api_key';
  static const String profileName = 'profile_name';
  static const String profilePhotoPath = 'profile_photo_path';
}

/// NLP / network tuning (MVP).
abstract final class NlpConstants {
  /// Online rewrite must fail fast so the UI never feels stuck.
  static const Duration onlineTimeout = Duration(seconds: 7);
}

/// Signing mode: demo predictions and stabilization window.
abstract final class SigningConstants {
  /// How many recent demo labels we keep for majority voting (anti-flicker).
  static const int majorityWindowSize = 7;

  /// How often the demo source invents a new prediction (milliseconds).
  static const int demoTickMs = 900;

  /// After the last new sign id, wait this long before speaking the sentence.
  static const int autoTtsDebounceMs = 1200;

  /// Minimum gap between TTS utterances (anti-repeat / chatter).
  static const int autoTtsCooldownMs = 2200;

  /// MVP sign ids used by demo + auto-TTS validation.
  static const Set<String> mvpSignIds = {
    'HELLO',
    'THANK_YOU',
    'PLEASE',
    'HELP',
  };
}

/// Asset paths declared in [pubspec.yaml].
abstract final class AssetPaths {
  static String i18n(String lang) => 'assets/i18n/$lang.json';

  static const String signCatalog = 'assets/data/sign_catalog.json';
  static const String keywordMapEn = 'assets/data/keyword_map_en.json';
  static const String keywordMapFr = 'assets/data/keyword_map_fr.json';
  static const String placeholderLottie =
      'assets/signs/placeholder/placeholder.json';
}
