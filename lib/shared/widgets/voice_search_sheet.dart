import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Opens a voice-search bottom sheet supporting English & Mongolian.
/// Returns the recognized text (or null if cancelled / nothing said).
Future<String?> showVoiceSearch(BuildContext context, {String lang = 'mn'}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _VoiceSearchSheet(initialLang: lang),
  );
}

class _VoiceSearchSheet extends StatefulWidget {
  final String initialLang;
  const _VoiceSearchSheet({required this.initialLang});

  @override
  State<_VoiceSearchSheet> createState() => _VoiceSearchSheetState();
}

class _VoiceSearchSheetState extends State<_VoiceSearchSheet> {
  final SpeechToText _speech = SpeechToText();
  bool _available = false;
  bool _listening = false;
  String _words = '';
  String _status = '';
  late String _lang; // 'mn' | 'en'
  List<LocaleName> _locales = [];

  // Common locale id candidates per language.
  static const _candidates = {
    'mn': ['mn_MN', 'mn-MN', 'mn'],
    'en': ['en_US', 'en-US', 'en_GB', 'en'],
  };

  @override
  void initState() {
    super.initState();
    _lang = widget.initialLang;
    _init();
  }

  Future<void> _init() async {
    final ok = await _speech.initialize(
      onStatus: (s) {
        if (!mounted) return;
        setState(() {
          _status = s;
          if (s == 'done' || s == 'notListening') _listening = false;
        });
      },
      onError: (e) {
        if (!mounted) return;
        setState(() {
          _status = 'error';
          _listening = false;
        });
      },
    );
    if (!mounted) return;
    _locales = ok ? await _speech.locales() : [];
    setState(() => _available = ok);
    if (ok) _startListening();
  }

  String? _resolveLocaleId() {
    final wanted = _candidates[_lang] ?? const [];
    for (final w in wanted) {
      final hit = _locales.where((l) => l.localeId.toLowerCase() == w.toLowerCase());
      if (hit.isNotEmpty) return hit.first.localeId;
    }
    // fallback: any locale whose id starts with the language code
    final pref = _locales.where((l) => l.localeId.toLowerCase().startsWith(_lang));
    if (pref.isNotEmpty) return pref.first.localeId;
    return null; // let the engine use device default
  }

  Future<void> _startListening() async {
    if (!_available) return;
    setState(() {
      _words = '';
      _listening = true;
    });
    await _speech.listen(
      listenOptions: SpeechListenOptions(
        partialResults: true,
        cancelOnError: true,
        localeId: _resolveLocaleId(),
      ),
      onResult: (r) {
        if (!mounted) return;
        setState(() => _words = r.recognizedWords);
        if (r.finalResult && _words.trim().isNotEmpty) {
          Navigator.of(context).pop(_words.trim());
        }
      },
    );
  }

  Future<void> _stopAndSubmit() async {
    await _speech.stop();
    if (!mounted) return;
    Navigator.of(context).pop(_words.trim().isEmpty ? null : _words.trim());
  }

  void _switchLang(String l) async {
    if (_lang == l) return;
    await _speech.stop();
    setState(() => _lang = l);
    _startListening();
  }

  @override
  void dispose() {
    _speech.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 40, height: 4, decoration: BoxDecoration(color: Theme.of(context).dividerColor, borderRadius: BorderRadius.circular(4))),
        const SizedBox(height: 18),

        // Language toggle EN / MN
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          _langChip('mn', 'Монгол'),
          const SizedBox(width: 8),
          _langChip('en', 'English'),
        ]),
        const SizedBox(height: 22),

        // Mic button
        GestureDetector(
          onTap: () {
            if (_listening) {
              _stopAndSubmit();
            } else {
              _startListening();
            }
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            width: 92,
            height: 92,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _listening ? primary : primary.withValues(alpha: 0.12),
              boxShadow: _listening
                  ? [BoxShadow(color: primary.withValues(alpha: 0.4), blurRadius: 24, spreadRadius: 6)]
                  : null,
            ),
            child: Icon(_listening ? Icons.mic_rounded : Icons.mic_none_rounded,
                size: 42, color: _listening ? Colors.white : primary),
          ),
        ),
        const SizedBox(height: 18),

        Text(
          !_available
              ? (_status == 'error'
                  ? (_lang == 'mn' ? 'Дуу хүлээн авах боломжгүй байна' : 'Speech recognition unavailable')
                  : (_lang == 'mn' ? 'Бэлдэж байна...' : 'Preparing...'))
              : _listening
                  ? (_lang == 'mn' ? 'Сонсож байна...' : 'Listening...')
                  : (_lang == 'mn' ? 'Дахин оролдох бол дар' : 'Tap to try again'),
          style: TextStyle(fontSize: 13, color: Theme.of(context).hintColor),
        ),
        const SizedBox(height: 10),

        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Text(
            _words.isEmpty ? (_lang == 'mn' ? 'Юу хайхаа хэлнэ үү' : 'Say what you are looking for') : _words,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: _words.isEmpty ? 14 : 18,
              fontWeight: _words.isEmpty ? FontWeight.normal : FontWeight.w700,
              color: _words.isEmpty ? Theme.of(context).hintColor : Theme.of(context).textTheme.titleLarge?.color,
            ),
          ),
        ),
        const SizedBox(height: 18),

        Row(children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(_lang == 'mn' ? 'Болих' : 'Cancel'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: FilledButton(
              onPressed: _words.trim().isEmpty ? null : _stopAndSubmit,
              child: Text(_lang == 'mn' ? 'Хайх' : 'Search'),
            ),
          ),
        ]),
      ]),
    );
  }

  Widget _langChip(String code, String label) {
    final active = _lang == code;
    final primary = Theme.of(context).colorScheme.primary;
    return GestureDetector(
      onTap: () => _switchLang(code),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: active ? primary : Theme.of(context).scaffoldBackgroundColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: active ? primary : Theme.of(context).dividerColor),
        ),
        child: Text(label,
            style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: active ? Colors.white : Theme.of(context).textTheme.bodyMedium?.color)),
      ),
    );
  }
}
