import 'package:flutter/foundation.dart';

import 'models/keyword_map.dart';

/// True when [unit] is an ASCII letter or a Latin-1 supplement letter (FR).
@visibleForTesting
bool isWordChar(int unit) {
  if (unit >= 0x30 && unit <= 0x39) return true; // 0-9
  if (unit >= 0x41 && unit <= 0x5a) return true; // A-Z
  if (unit >= 0x61 && unit <= 0x7a) return true; // a-z
  if (unit >= 0xc0 && unit <= 0xff) return true; // À-ÿ
  return false;
}

RegExp _prefixRegexForSynonym(String synonymLower) {
  final parts = synonymLower
      .trim()
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty)
      .toList();
  final escaped = parts.map(RegExp.escape).join(r'\s+');
  return RegExp('^$escaped', caseSensitive: false);
}

/// Scans [normalizedText] left-to-right and returns [sign_id]s in order of
/// appearance. Uses word-boundary checks, prefers the **longest** synonym at
/// each position (synonyms must be pre-sorted longest-first in [keywordMap]).
///
/// [normalizedText] should already be lowercased (offline-normalized text is
/// fine after `.trim().toLowerCase()`).
List<String> extractSignsInOrder(
  String normalizedText,
  KeywordMap keywordMap,
) {
  final text = normalizedText.toLowerCase();
  if (text.isEmpty) return const [];

  final synonyms = keywordMap.sortedSynonymsDescending;
  final synToId = keywordMap.synonymToSignId;

  final out = <String>[];
  var i = 0;
  while (i < text.length) {
    if (i < text.length && !isWordChar(text.codeUnitAt(i))) {
      i++;
      continue;
    }

    String? pickedId;
    var pickedLen = 0;

    for (final syn in synonyms) {
      if (syn.isEmpty) continue;
      final re = _prefixRegexForSynonym(syn);
      final tail = text.substring(i);
      final m = re.matchAsPrefix(tail);
      if (m == null) continue;
      final matchLen = m.end - m.start;
      final end = i + matchLen;
      final beforeOk = i == 0 || !isWordChar(text.codeUnitAt(i - 1));
      final afterOk =
          end >= text.length || !isWordChar(text.codeUnitAt(end));
      if (!beforeOk || !afterOk) continue;

      pickedId = synToId[syn];
      pickedLen = matchLen;
      break;
    }

    if (pickedId != null && pickedLen > 0) {
      out.add(pickedId);
      i += pickedLen;
    } else if (i < text.length && isWordChar(text.codeUnitAt(i))) {
      while (i < text.length && isWordChar(text.codeUnitAt(i))) {
        i++;
      }
    } else {
      i++;
    }
  }
  return out;
}
