import 'package:flutter_test/flutter_test.dart';
import 'package:signspeaks/data/models/keyword_map.dart';
import 'package:signspeaks/data/sign_extraction.dart';

void main() {
  group('extractSignsInOrder', () {
    test('prefers longer synonym (thank you vs thank)', () {
      final map = KeywordMap.tryParse({
        'thank you': 'THANK_YOU',
        'thank': 'THANK_YOU',
        'hello': 'HELLO',
      })!;
      expect(
        extractSignsInOrder('say thank you hello', map),
        ['THANK_YOU', 'HELLO'],
      );
    });

    test('keeps appearance order', () {
      final map = KeywordMap.tryParse({
        'please': 'PLEASE',
        'bonjour': 'HELLO',
        'merci': 'THANK_YOU',
        "s'il te plaît": 'PLEASE',
      })!;
      expect(
        extractSignsInOrder("merci bonjour s'il te plaît", map),
        ['THANK_YOU', 'HELLO', 'PLEASE'],
      );
    });

    test('word boundary avoids substring false positives', () {
      final map = KeywordMap.tryParse({
        'help': 'HELP',
        'hello': 'HELLO',
      })!;
      expect(extractSignsInOrder('shellow', map), isEmpty);
      expect(extractSignsInOrder('hello help', map), ['HELLO', 'HELP']);
    });
  });
}
