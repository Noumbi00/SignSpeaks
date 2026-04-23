/// Always-on offline cleanup for transcripts (EN + FR fillers).
///
/// Pipeline: normalize whitespace → tokenize → drop fillers → collapse repeats
/// → rejoin → light punctuation → capitalize first letter.
class NlpOfflineService {
  static final Set<String> _fillers = {
    'uh',
    'um',
    'erm',
    'ah',
    'hmm',
    'hm',
    'euh',
    'heu',
    'hum',
    'ben',
    'bah',
  };

  String normalize(String input) {
    var s = input.trim();
    if (s.isEmpty) return '';

    // Unify apostrophes for FR matching (STT / keyboards vary).
    s = s.replaceAll('’', "'").replaceAll('‘', "'");

    s = s.replaceAll(RegExp(r'\s+'), ' ');

    final tokens = s
        .split(' ')
        .map((t) => t.trim())
        .where((t) => t.isNotEmpty)
        .toList();

    final kept = <String>[];
    for (final t in tokens) {
      final lower = _stripEdgePunct(t).toLowerCase();
      if (_fillers.contains(lower)) continue;
      if (kept.isNotEmpty && _sameToken(kept.last, t)) continue;
      kept.add(t);
    }

    if (kept.isEmpty) return '';

    var out = kept.join(' ');
    out = _ensureSentenceCase(out);
    out = _ensureTrailingPunctuation(out);
    return out;
  }

  /// Removes common leading/trailing punctuation (MVP, ASCII-biased).
  static String _stripEdgePunct(String t) {
    var x = t;
    while (x.isNotEmpty && _isPunct(x.codeUnitAt(0))) {
      x = x.substring(1);
    }
    while (x.isNotEmpty && _isPunct(x.codeUnitAt(x.length - 1))) {
      x = x.substring(0, x.length - 1);
    }
    return x;
  }

  static bool _isPunct(int unit) {
    const open = '([{"«';
    const close = ')]}"».,;:!?';
    final ch = String.fromCharCode(unit);
    return open.contains(ch) || close.contains(ch);
  }

  static bool _sameToken(String a, String b) =>
      _stripEdgePunct(a).toLowerCase() == _stripEdgePunct(b).toLowerCase();

  static String _ensureSentenceCase(String s) {
    if (s.isEmpty) return s;
    for (var i = 0; i < s.length;) {
      final ch = s[i];
      if (RegExp(r'[A-Za-zÀ-ÿ]').hasMatch(ch)) {
        return s.substring(0, i) + ch.toUpperCase() + s.substring(i + 1);
      }
      i += ch.length;
    }
    return s;
  }

  static String _ensureTrailingPunctuation(String s) {
    if (s.isEmpty) return s;
    if (RegExp(r'[.!?…]\s*$').hasMatch(s)) return s;
    return '$s.';
  }
}
