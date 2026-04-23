import 'package:speech_to_text/speech_to_text.dart' as stt;

/// Thin wrapper around `speech_to_text` so screens stay small (students: swap STT here).
class SttService {
  final stt.SpeechToText _stt = stt.SpeechToText();

  bool _initialized = false;

  bool get isInitialized => _initialized;

  Future<bool> init() async {
    if (_initialized) return true;
    _initialized = await _stt.initialize(onError: (_) {}, onStatus: (_) {});
    return _initialized;
  }

  /// Maps UI language (`en`/`fr`) to STT locale id (device-dependent).
  String localeIdForUiLanguage(String uiLang) =>
      uiLang.toLowerCase() == 'fr' ? 'fr_FR' : 'en_US';

  Future<void> startListening({
    required String localeId,
    required void Function(String words) onResult,
    void Function(double level)? onSoundLevel,
  }) async {
    await _stt.listen(
      onResult: (r) => onResult(r.recognizedWords),
      localeId: localeId,
      onSoundLevelChange: onSoundLevel,
      listenOptions: stt.SpeechListenOptions(
        listenMode: stt.ListenMode.dictation,
        partialResults: true,
      ),
    );
  }

  Future<void> stop() => _stt.stop();

  Future<void> cancel() => _stt.cancel();

  bool get isListening => _stt.isListening;
}
