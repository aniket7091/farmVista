import 'package:flutter/material.dart';
import '../features/service/translation_services.dart';

class TranslatedText extends StatefulWidget {
  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;

  const TranslatedText(
      this.text, {
        super.key,
        this.style,
        this.textAlign,
        this.maxLines,
        this.overflow,
      });

  @override
  State<TranslatedText> createState() => _TranslatedTextState();
}

class _TranslatedTextState extends State<TranslatedText> {
  final _translationService = TranslationService();
  String _translatedText = '';
  String _currentLanguage = '';

  @override
  void initState() {
    super.initState();
    _currentLanguage = _translationService.currentLanguage;
    _translationService.addListener(_onLanguageChanged);
    _loadTranslation();
  }

  @override
  void dispose() {
    _translationService.removeListener(_onLanguageChanged);
    super.dispose();
  }

  @override
  void didUpdateWidget(TranslatedText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) {
      _loadTranslation();
    }
  }

  void _onLanguageChanged() {
    if (_currentLanguage != _translationService.currentLanguage) {
      _currentLanguage = _translationService.currentLanguage;
      _translatedText = ''; // Clear old translation
      _loadTranslation();
    }
  }

  Future<void> _loadTranslation() async {
    final translated = await _translationService.translate(widget.text);

    if (mounted) {
      setState(() {
        _translatedText = translated;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Text(
      _translatedText.isEmpty ? widget.text : _translatedText,
      style: widget.style,
      textAlign: widget.textAlign,
      maxLines: widget.maxLines,
      overflow: widget.overflow,
      key: ValueKey('${widget.text}_${_translationService.currentLanguage}'), // ✅ Force rebuild
    );
  }
}
