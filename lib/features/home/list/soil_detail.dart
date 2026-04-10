import 'package:flutter/material.dart';
import 'package:gap/gap.dart';

class SowDetailsForm extends StatefulWidget {
  const SowDetailsForm({super.key});

  @override
  State<SowDetailsForm> createState() => _SowDetailsFormState();
}

class _SowDetailsFormState extends State<SowDetailsForm> {
  bool knowsSoilType = false;

  String? selectedCrop1;
  String? selectedCrop2;

  // For the "No" branch
  String? moistureLevel;
  String? drainage;
  String? phLevel;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        margin: const EdgeInsets.symmetric(horizontal: 24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withValues(alpha: 0.3),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              "Sow Details",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const Gap(16),

            /// Existing dropdowns
            CustomDropdownTextField(
              label: 'Select Crop',
              items: ['Wheat', 'Rice', 'Corn', 'Soybean'],
              onChanged: (value) {
                setState(() => selectedCrop1 = value);
              },
            ),
            const Gap(20),
            CustomDropdownTextField(
              label: 'Select Crop',
              items: ['Wheat', 'Rice', 'Corn', 'Soybean'],
              onChanged: (value) {
                setState(() => selectedCrop2 = value);
              },
            ),
            const Gap(30),

            /// Toggle question
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  "Do you know the soil type?",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                ),
                Switch(
                  value: knowsSoilType,
                  onChanged: (val) {
                    setState(() => knowsSoilType = val);
                  },
                ),
              ],
            ),

            const Gap(16),

            /// Conditional part
            if (knowsSoilType) ...[
              TextField(
                decoration: InputDecoration(
                  labelText: "Enter Soil Type",
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ] else ...[
              const Text(
                "Answer a few questions to help us detect soil type",
                style: TextStyle(fontWeight: FontWeight.w500),
              ),
              const Gap(12),
              CustomDropdownTextField(
                label: 'Moisture Level',
                items: ['Dry', 'Moderate', 'Wet'],
                onChanged: (val) => setState(() => moistureLevel = val),
              ),
              const Gap(12),
              CustomDropdownTextField(
                label: 'Drainage Capacity',
                items: ['Poor', 'Average', 'Good'],
                onChanged: (val) => setState(() => drainage = val),
              ),
              const Gap(12),
              CustomDropdownTextField(
                label: 'pH Level',
                items: ['Acidic', 'Neutral', 'Alkaline'],
                onChanged: (val) => setState(() => phLevel = val),
              ),
            ]
          ],
        ),
      ),
    );
  }
}

/// Dummy widget for demonstration
class CustomDropdownTextField extends StatelessWidget {
  final String label;
  final List<String> items;
  final ValueChanged<String> onChanged;

  const CustomDropdownTextField({
    super.key,
    required this.label,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
      ),
      items: items
          .map((item) => DropdownMenuItem(value: item, child: Text(item)))
          .toList(),
      onChanged: (val) => onChanged(val!),
    );
  }
}
