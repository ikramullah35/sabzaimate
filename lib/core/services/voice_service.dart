import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Singleton wrapper around STT + TTS.
class VoiceService {
  VoiceService._();
  static final VoiceService instance = VoiceService._();

  final SpeechToText _stt = SpeechToText();
  final FlutterTts _tts = FlutterTts();

  bool _initialized = false;
  bool _sttAvailable = false;
  String _localeId = 'ur-PK';

  bool get isAvailable => _sttAvailable;
  bool get isListening => _stt.isListening;

  // ─── Initialization ──────────────────────────────────────────────────────────
  Future<bool> initialize() async {
    if (_initialized && _sttAvailable) return true;

    // Reset to allow re-try after prior failure
    _initialized = false;
    _sttAvailable = false;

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

    if (_sttAvailable) {
      // Pick best available Urdu locale; fall back to English
      try {
        final locales = await _stt.locales();
        final ids = locales.map((l) => l.localeId).toList();
        if (ids.contains('ur-PK')) {
          _localeId = 'ur-PK';
        } else if (ids.contains('ur_PK')) {
          _localeId = 'ur_PK';
        } else if (ids.any((id) => id.startsWith('ur'))) {
          _localeId = ids.firstWhere((id) => id.startsWith('ur'));
        } else {
          _localeId = ids.isNotEmpty ? ids.first : 'en-US';
        }
        debugPrint('[VoiceService] Using locale: $_localeId');
      } catch (e) {
        _localeId = 'ur-PK';
        debugPrint('[VoiceService] Locale pick failed: $e');
      }
    }

    try {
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

  // ─── Speech Recognition ──────────────────────────────────────────────────────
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
        localeId: _localeId,
      ),
    );

    // Monitor status changes so caller knows when listening ends
    if (onStatus != null) {
      _stt.statusListener = (status) {
        onStatus(status);
        debugPrint('[VoiceService] status: $status');
      };
    }
  }

  Future<void> stop() async {
    if (_stt.isListening) await _stt.stop();
  }

  Future<void> cancel() async {
    if (_stt.isListening) await _stt.cancel();
  }

  void reinitialize() {
    _initialized = false;
    _sttAvailable = false;
  }

  // ─── Text-to-Speech ──────────────────────────────────────────────────────────
  Future<void> speak(String text) async {
    await initialize();
    await _tts.stop();
    await _tts.speak(text);
  }

  Future<void> stopSpeaking() async => _tts.stop();

  Future<List<LocaleName>> availableLocales() async {
    await initialize();
    return _stt.locales();
  }
}
