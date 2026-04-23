import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Thin TTS wrapper — locale follows UI language (MVP).
class TtsService {
  TtsService() {
    _tts.setSpeechRate(0.48);
    _tts.setVolume(1.0);
    _tts.setPitch(1.0);
  }

  final FlutterTts _tts = FlutterTts();

  /// Called when the engine finishes the current utterance (Android/iOS).
  void setUtteranceCompletionHandler(VoidCallback? onComplete) {
    _tts.setCompletionHandler(() {
      onComplete?.call();
    });
  }

  Future<void> speakForUiLanguage(String text, String uiLang) async {
    final lang = uiLang.toLowerCase() == 'fr' ? 'fr-FR' : 'en-US';
    await _tts.setLanguage(lang);
    await _tts.speak(text);
  }

  Future<void> stop() => _tts.stop();
}
