import 'package:flutter/material.dart';
import '../../service/translation_services.dart';

class CustomDropdownTextField extends StatefulWidget {
  final String label;
  final List<String> items;
  final Function(String?) onChanged;
  final String? value;

  const CustomDropdownTextField({
    super.key,
    required this.label,
    required this.items,
    required this.onChanged,
    this.value,
  });

  @override
  State<CustomDropdownTextField> createState() => _CustomDropdownTextFieldState();
}

class _CustomDropdownTextFieldState extends State<CustomDropdownTextField> {
  final _translationService = TranslationService();
  String? _selectedValue;
  String _currentLanguage = '';

  @override
  void initState() {
    super.initState();
    _selectedValue = widget.value;
    _currentLanguage = _translationService.currentLanguage;
    _translationService.addListener(_onLanguageChanged);
  }

  @override
  void dispose() {
    _translationService.removeListener(_onLanguageChanged);
    super.dispose();
  }

  void _onLanguageChanged() {
    if (_currentLanguage != _translationService.currentLanguage) {
      setState(() {
        _currentLanguage = _translationService.currentLanguage;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, String>>(
      key: ValueKey(_currentLanguage),
      future: _loadAllTranslations(),
      builder: (context, snapshot) {
        final translatedLabel = snapshot.data?['_label'] ?? widget.label;
        final translatedItems = snapshot.data ?? {};

        return DropdownButtonFormField<String>(
          initialValue: _selectedValue,
          decoration: InputDecoration(
            labelText: translatedLabel,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.green, width: 2),
            ),
          ),
          items: widget.items.map((String item) {
            return DropdownMenuItem<String>(
              value: item,
              child: Text(translatedItems[item] ?? item),
            );
          }).toList(),
          onChanged: (String? newValue) {
            setState(() {
              _selectedValue = newValue;
            });
            widget.onChanged(newValue);
          },
        );
      },
    );
  }

  Future<Map<String, String>> _loadAllTranslations() async {
    final Map<String, String> translations = {};

    // Translate label
    translations['_label'] = await _translationService.translate(widget.label);

    // Translate all items
    for (String item in widget.items) {
      translations[item] = await _translationService.translate(item);
    }

    return translations;
  }
}
