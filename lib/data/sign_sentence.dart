/// Rule-based phrases for auto-TTS (MVP four-sign catalog).
String sentenceFromSignIds(List<String> ids, String uiLang) {
  if (ids.isEmpty) return '';
  final fr = uiLang.toLowerCase() == 'fr';
  final parts = <String>[];
  for (final id in ids) {
    final p = fr ? _fr(id) : _en(id);
    if (p.isNotEmpty) parts.add(p);
  }
  if (parts.isEmpty) return '';
  return '${parts.join('. ')}.';
}

String _en(String id) {
  switch (id) {
    case 'HELLO':
      return 'Hello';
    case 'THANK_YOU':
      return 'Thank you';
    case 'PLEASE':
      return 'Please';
    case 'HELP':
      return 'Help';
    default:
      return '';
  }
}

String _fr(String id) {
  switch (id) {
    case 'HELLO':
      return 'Bonjour';
    case 'THANK_YOU':
      return 'Merci';
    case 'PLEASE':
      return "S'il te plaît";
    case 'HELP':
      return "À l'aide";
    default:
      return '';
  }
}
