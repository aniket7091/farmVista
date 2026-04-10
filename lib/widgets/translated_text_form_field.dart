import 'package:flutter/material.dart';
import '../features/service/translation_services.dart';

class TranslatedTextFormField extends StatefulWidget {
  final TextEditingController? controller;
  final String labelText;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final bool obscureText;
  final TextInputType keyboardType;
  final String? Function(String?)? validator;
  final Color? textColor;  // ✅ Optional parameter
  final Color? labelColor;  // ✅ Optional parameter
  final Color? fillColor;  // ✅ Optional parameter
  final Color? borderColor;  // ✅ Optional parameter
  final Color? focusedBorderColor;  // ✅ Optional parameter

  const TranslatedTextFormField({
    super.key,
    required this.controller,
    required this.labelText,
    this.prefixIcon,
    this.suffixIcon,
    this.obscureText = false,
    this.keyboardType = TextInputType.text,
    this.validator,
    this.textColor,  // ✅ Default will be black
    this.labelColor,  // ✅ Default will be gray
    this.fillColor,  // ✅ Default will be transparent
    this.borderColor,  // ✅ Default will be gray
    this.focusedBorderColor,  // ✅ Default will be green
  });

  @override
  State<TranslatedTextFormField> createState() => _TranslatedTextFormFieldState();
}

class _TranslatedTextFormFieldState extends State<TranslatedTextFormField> {
  final _translationService = TranslationService();
  String _translatedLabel = '';
  String _currentLanguage = '';

  @override
  void initState() {
    super.initState();
    _translatedLabel = widget.labelText;
    _currentLanguage = _translationService.currentLanguage;
    _translationService.addListener(_onLanguageChanged);
    _loadTranslation();
  }

  @override
  void dispose() {
    _translationService.removeListener(_onLanguageChanged);
    super.dispose();
  }

  void _onLanguageChanged() {
    if (_currentLanguage != _translationService.currentLanguage) {
      _currentLanguage = _translationService.currentLanguage;
      _loadTranslation();
    }
  }

  Future<void> _loadTranslation() async {
    final translated = await _translationService.translate(widget.labelText);
    if (mounted) {
      setState(() {
        _translatedLabel = translated;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      obscureText: widget.obscureText,
      keyboardType: widget.keyboardType,
      validator: widget.validator,
      style: TextStyle(
        color: widget.textColor ?? Colors.black,
      ),
      decoration: InputDecoration(
        labelText: _translatedLabel,
        labelStyle: TextStyle(
          color: widget.labelColor ?? Colors.grey.shade700,
        ),
        prefixIcon: widget.prefixIcon,
        suffixIcon: widget.suffixIcon,
        filled: true,
        fillColor: widget.fillColor ?? Colors.transparent,
        contentPadding: const EdgeInsets.symmetric(
          vertical: 16,
          horizontal: 20,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: widget.borderColor ?? Colors.grey.shade300,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: widget.focusedBorderColor ?? Colors.green,
            width: 2,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.red),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.red, width: 2),
        ),
      ),
    );
  }
}
