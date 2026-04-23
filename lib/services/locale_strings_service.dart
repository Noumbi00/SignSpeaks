import '../core/app_constants.dart';
import '../data/loaders/asset_json_loader.dart';

/// Loads flat string maps from `assets/i18n/{en|fr}.json` for UI copy.
///
/// This is **not** Flutter `intl` codegen — just JSON for fast MVP iteration.
class LocaleStringsService {
  Map<String, String> _strings = {};

  Map<String, String> get strings => Map.unmodifiable(_strings);

  /// Loads strings for [languageCode] (`en` / `fr`). Missing file → empty map.
  Future<void> load(String languageCode) async {
    final path = AssetPaths.i18n(languageCode);
    final json = await loadJsonObject(path);
    if (json == null) {
      _strings = {};
      return;
    }
    _strings = json.map((k, v) => MapEntry(k, v.toString()));
  }

  String t(String key, {String fallback = ''}) => _strings[key] ?? fallback;
}
