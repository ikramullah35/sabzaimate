import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_colors.dart';
import '../../core/services/app_settings.dart';
import '../../core/services/gemini_voice_parser.dart';
import '../../core/services/lang_controller.dart';
import '../../core/services/voice_command_parser.dart';
import '../../core/services/voice_service.dart';
import '../../core/utils/formatters.dart';

enum _VState { idle, listening, partial, processing, result, error }

/// Full-featured voice command bottom sheet.
/// Opens with [show], returns a [VoiceIntent] on confirmation (or null on cancel).
class VoiceSheet extends StatefulWidget {
  const VoiceSheet({super.key});

  static Future<VoiceIntent?> show(BuildContext context) {
    return showModalBottomSheet<VoiceIntent>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const VoiceSheet(),
    );
  }

  @override
  State<VoiceSheet> createState() => _VoiceSheetState();
}

class _VoiceSheetState extends State<VoiceSheet> with SingleTickerProviderStateMixin {
  final _voice = VoiceService.instance;
  _VState _state = _VState.idle;
  String _partial = '';
  String _final = '';
  VoiceIntent? _intent;
  String _errorMsg = '';
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat(reverse: true);
    _startListening();
  }

  @override
  void dispose() {
    _pulse.dispose();
    _voice.cancel();
    _voice.stopSpeaking();
    super.dispose();
  }

  Future<void> _startListening() async {
    if (!mounted) return;
    setState(() { _state = _VState.listening; _partial = ''; _final = ''; _intent = null; _errorMsg = ''; });

    final ok = await _voice.initialize();
    if (!mounted) return;
    if (!ok) {
      setState(() { _state = _VState.error; _errorMsg = 'Grant microphone permission'; });
      return;
    }

    await _voice.listen(
      onResult: (words, isFinal) {
        if (!mounted) return;
        if (!isFinal) {
          setState(() { _state = _VState.partial; _partial = words; });
        } else {
          if (words.trim().isEmpty) {
            if (mounted) setState(() { _state = _VState.error; _errorMsg = 'No speech detected — try again'; });
            return;
          }
          setState(() { _state = _VState.processing; _final = words; });
          _process(words); // ignore: discarded_futures
        }
      },
      onStatus: (status) {
        if (!mounted) return;
        // STT done without a final result → show error
        if ((status == 'done' || status == 'notListening') &&
            (_state == _VState.listening || _state == _VState.partial)) {
          if (_partial.isNotEmpty) {
            // Treat accumulated partial text as final
            final text = _partial;
            setState(() { _state = _VState.processing; _final = text; });
            _process(text); // ignore: discarded_futures
          } else {
            setState(() { _state = _VState.error; _errorMsg = 'No speech detected — try again'; });
          }
        }
      },
    );
  }

  Future<void> _process(String text) async {
    // Try Gemini first if API key is set, then fall back to keyword parser
    final apiKey = await AppSettings.getGeminiKey();
    VoiceIntent intent;
    if (apiKey.isNotEmpty) {
      intent = await GeminiVoiceParser.parse(text, apiKey);
    } else {
      intent = VoiceCommandParser.parse(text);
    }
    if (!mounted) return;
    setState(() { _state = _VState.result; _intent = intent; });
    if (intent.isKnown) {
      _voice.speak(intent.displayText);
    } else {
      _voice.speak('سمجھ نہیں آیا۔ دوبارہ کوشش کریں۔');
    }
  }

  void _confirm() {
    _voice.stopSpeaking();
    Navigator.of(context).pop(_intent);
  }

  void _retry() {
    _voice.stopSpeaking();
    _startListening();
  }

  void _cancel() {
    _voice.cancel();
    _voice.stopSpeaking();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.15), blurRadius: 30, offset: const Offset(0, -4))],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(width: 36, height: 4, decoration: BoxDecoration(color: const Color(0xFFCDD5D0), borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 20),
            _buildMicCircle(),
            const SizedBox(height: 20),
            _buildStatusText(),
            const SizedBox(height: 16),
            if (_state == _VState.result) _buildResultCard(),
            const SizedBox(height: 16),
            _buildActions(),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildMicCircle() {
    final isListening = _state == _VState.listening || _state == _VState.partial;
    return AnimatedBuilder(
      animation: _pulse,
      builder: (_, _) {
        final scale = isListening ? 1.0 + _pulse.value * 0.12 : 1.0;
        return Transform.scale(
          scale: scale,
          child: Container(
            width: 90, height: 90,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isListening ? AppColors.primary : (_state == _VState.error ? AppColors.error : const Color(0xFFEAF6EE)),
              boxShadow: isListening ? [BoxShadow(color: AppColors.primary.withValues(alpha: 0.35), blurRadius: 24, spreadRadius: 6)] : [],
            ),
            child: Icon(_stateIcon(), size: 40, color: isListening ? Colors.white : (_state == _VState.error ? Colors.white : AppColors.primary)),
          ),
        );
      },
    );
  }

  IconData _stateIcon() {
    switch (_state) {
      case _VState.idle: return Icons.mic_none_rounded;
      case _VState.listening: return Icons.mic_rounded;
      case _VState.partial: return Icons.mic_rounded;
      case _VState.processing: return Icons.autorenew_rounded;
      case _VState.result: return _intent?.isKnown == true ? Icons.check_circle_outline_rounded : Icons.help_outline_rounded;
      case _VState.error: return Icons.mic_off_rounded;
    }
  }

  Widget _buildStatusText() {
    String title;
    String sub;
    switch (_state) {
      case _VState.idle:
        title = 'Ready'; sub = 'Press the microphone button';
      case _VState.listening:
        title = 'Listening...'; sub = 'Speak in Urdu, Roman Urdu or English';
      case _VState.partial:
        title = _partial.isNotEmpty ? _partial : 'Listening...';
        sub = 'Keep going...';
      case _VState.processing:
        title = 'Processing...'; sub = '"$_final"';
      case _VState.result:
        title = _intent?.isKnown == true ? 'Got it!' : 'Not understood';
        sub = '"${_final.isNotEmpty ? _final : (_intent?.rawText ?? '')}"';
      case _VState.error:
        title = 'Error'; sub = _errorMsg.isNotEmpty ? _errorMsg : 'Microphone unavailable';
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(children: [
        TrText(title, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Theme.of(context).colorScheme.onSurface), textAlign: TextAlign.center),
        const SizedBox(height: 6),
        TrText(sub, style: const TextStyle(fontSize: 13, color: Color(0xFF6B7A71)), textAlign: TextAlign.center, maxLines: 3, overflow: TextOverflow.ellipsis),
      ]),
    );
  }

  Widget _buildResultCard() {
    final intent = _intent;
    if (intent == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: intent.isKnown ? AppColors.lightGreen : const Color(0xFFFFF1E8),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: intent.isKnown ? AppColors.primary.withValues(alpha: 0.3) : const Color(0xFFF3DFC8)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(intent.isKnown ? Icons.check_circle_rounded : Icons.warning_amber_rounded,
                color: intent.isKnown ? AppColors.primary : const Color(0xFFE07A2F), size: 18),
            const SizedBox(width: 8),
            TrText(intent.isKnown ? _actionLabel(intent.action) : 'Not recognised',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14,
                    color: intent.isKnown ? AppColors.primaryDark : const Color(0xFFE07A2F))),
          ]),
          const SizedBox(height: 10),
          Text(_summary(intent), style: TextStyle(fontSize: 15, height: 1.6, color: Theme.of(context).colorScheme.onSurface)),
        ]),
      ),
    );
  }

  /// The parser describes commands in Urdu only, so other languages build the
  /// same summary from the recognised fields.
  String _summary(VoiceIntent intent) {
    final mode = LangScope.modeOf(context);
    if (mode == 'ur') return intent.displayText;
    final String en;
    if (!intent.isKnown) {
      en = 'Try: "5 kg potato 100 rupees" or "500 rupees expense"';
    } else {
      final f = intent.fields;
      double? number(String key) => (f[key] as num?)?.toDouble();
      final qty = number('qty');
      final rate = number('rate');
      final amount = number('amount') ?? number('total');
      en = [
        if (f['title'] != null) '${f['title']}',
        if (f['item'] != null || qty != null) [if (qty != null) fmtQty(qty), f['unit'] ?? '', f['item'] ?? ''].join(' ').trim(),
        if (rate != null) 'Rate: ${fmtPkr(context, rate)}',
        if (amount != null) 'Amount: ${fmtPkr(context, amount)}',
        if (f.isEmpty) _actionLabel(intent.action),
      ].join('\n');
    }
    return mode == 'both' ? '$en\n${intent.displayText}' : en;
  }

  String _actionLabel(String action) {
    switch (action) {
      case 'addSale': return 'Sale';
      case 'addUdhar': return 'Udhar';
      case 'addPayment': return 'Payment';
      case 'addWaste': return 'Waste';
      case 'addExpense': return 'Expense';
      case 'addCustomer': return 'Customer';
      case 'addPurchase': return 'Purchase';
      default: return 'Unknown';
    }
  }

  Widget _buildActions() {
    if (_state == _VState.result && _intent?.isKnown == true) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(children: [
          Expanded(child: OutlinedButton.icon(onPressed: _retry, icon: const Icon(Icons.refresh_rounded), label: const TrText('Retry'))),
          const SizedBox(width: 12),
          Expanded(flex: 2, child: FilledButton.icon(
            onPressed: _confirm,
            icon: const Icon(Icons.check_rounded),
            label: const TrText('Confirm'),
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
          )),
        ]),
      );
    }

    if (_state == _VState.result && _intent?.isKnown == false) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(children: [
          Expanded(child: OutlinedButton(onPressed: _cancel, child: const TrText('Cancel'))),
          const SizedBox(width: 12),
          Expanded(child: FilledButton.icon(onPressed: _retry, icon: const Icon(Icons.mic_rounded), label: const TrText('Retry'))),
        ]),
      );
    }

    if (_state == _VState.error) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(children: [
          Expanded(child: OutlinedButton(onPressed: _cancel, child: const TrText('Close'))),
          const SizedBox(width: 12),
          Expanded(child: FilledButton.icon(
            onPressed: () { _voice.reinitialize(); _retry(); },
            icon: const Icon(Icons.mic_rounded),
            label: const TrText('Retry'),
          )),
        ]),
      );
    }

    // Listening or processing
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: OutlinedButton.icon(onPressed: _cancel, icon: const Icon(Icons.stop_rounded), label: const TrText('Stop')),
    );
  }
}

/// Compact mic button that opens VoiceSheet and returns a VoiceIntent.
class VoiceMicButton extends StatelessWidget {
  const VoiceMicButton({super.key, required this.onIntent, this.tooltip = 'Voice Command'});
  final void Function(VoiceIntent) onIntent;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tr(context, tooltip),
      child: Material(
        color: AppColors.lightGreen,
        shape: const CircleBorder(),
        child: InkWell(
          onTap: () async {
            final intent = await VoiceSheet.show(context);
            if (intent != null && intent.isKnown) onIntent(intent);
          },
          customBorder: const CircleBorder(),
          child: const SizedBox(width: 44, height: 44, child: Icon(Icons.mic_rounded, color: AppColors.primary, size: 22)),
        ),
      ),
    );
  }
}
