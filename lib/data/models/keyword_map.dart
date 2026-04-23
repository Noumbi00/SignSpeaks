/// Keyword → `sign_id` mapping loaded from `keyword_map_{en|fr}.json`.
///
/// Matching strategy (MVP): longest keyword first to prefer phrases over short tokens.
class KeywordMap {
  KeywordMap._(this._keywordToSignId, this._sortedKeywords);

  final Map<String, String> _keywordToSignId;
  final List<String> _sortedKeywords;

  /// Longest synonym first (used by `extractSignsInOrder`).
  List<String> get sortedSynonymsDescending =>
      List<String>.unmodifiable(_sortedKeywords);

  Map<String, String> get synonymToSignId =>
      Map<String, String>.unmodifiable(_keywordToSignId);

  static KeywordMap? tryParse(Map<String, dynamic>? json) {
    if (json == null) return null;
    final map = <String, String>{};
    for (final e in json.entries) {
      final k = e.key.toString().trim().toLowerCase();
      final v = e.value.toString().trim();
      if (k.isEmpty || v.isEmpty) continue;
      map[k] = v;
    }
    if (map.isEmpty) return null;
    final sorted = map.keys.toList()
      ..sort((a, b) => b.length.compareTo(a.length));
    return KeywordMap._(map, sorted);
  }

  /// First keyword hit in [normalizedLowerText] wins (substring search).
  String? firstMatchSignId(String normalizedLowerText) {
    final hay = normalizedLowerText.toLowerCase();
    for (final kw in _sortedKeywords) {
      if (hay.contains(kw)) return _keywordToSignId[kw];
    }
    return null;
  }
}
