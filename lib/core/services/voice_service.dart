import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Singleton wrapper around STT + TTS.
/// Call [initialize] before using; it is safe to call multiple times.
class VoiceService {
  VoiceService._();
  static final VoiceService instance = VoiceService._();

  final SpeechToText _stt = SpeechToText();
  final FlutterTts _tts = FlutterTts();

  bool _initialized = false;
  bool _sttAvailable = false;

  bool get isAvailable => _sttAvailable;
  bool get isListening => _stt.isListening;

  // ─── Initialization ─────────────────────────────────────────────────────────
  Future<bool> initialize() async {
    if (_initialized) return _sttAvailable;
    try {
      _sttAvailable = await _stt.initialize(
        onError: (err) => debugPrint('[VoiceService] STT error: $err'),
        onStatus: (s) => debugPrint('[VoiceService] STT status: $s'),
        debugLogging: false,
      );
    } catch (e) {
      debugPrint('[VoiceService] STT init failed: $e');
      _sttAvailable = false;
    }

    try {
      // Prefer Pakistani Urdu; fall back to base Urdu
      await _tts.setLanguage('ur-PK');
      await _tts.setSpeechRate(kIsWeb ? 0.8 : 0.55);
      await _tts.setPitch(1.05);
      await _tts.setVolume(1.0);
    } catch (e) {
      try { await _tts.setLanguage('ur'); } catch (_) {}
      debugPrint('[VoiceService] TTS setup: $e');
    }

    _initialized = true;
    return _sttAvailable;
  }

  // ─── Speech Recognition ─────────────────────────────────────────────────────
  Future<void> listen({
    required void Function(String words, bool isFinal) onResult,
    void Function(String status)? onStatus,
  }) async {
    await initialize();
    if (!_sttAvailable) {
      onResult('مائیکروفون دستیاب نہیں', true);
      return;
    }

    await _stt.listen(
      onResult: (r) => onResult(r.recognizedWords, r.finalResult),
      onSoundLevelChange: null,
      listenOptions: SpeechListenOptions(
        partialResults: true,
        cancelOnError: false,
        listenMode: ListenMode.dictation,
        listenFor: const Duration(seconds: 20),
        pauseFor: const Duration(seconds: 3),
        localeId: 'ur-PK',
      ),
    );
  }

  Future<void> stop() async {
    if (_stt.isListening) await _stt.stop();
  }

  Future<void> cancel() async {
    if (_stt.isListening) await _stt.cancel();
  }

  // ─── Text-to-Speech ─────────────────────────────────────────────────────────
  Future<void> speak(String text) async {
    await initialize();
    await _tts.stop();
    await _tts.speak(text);
  }

  Future<void> stopSpeaking() async => _tts.stop();

  /// Available locales for STT debugging
  Future<List<LocaleName>> availableLocales() async {
    await initialize();
    return _stt.locales();
  }
}
