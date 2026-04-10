// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:gap/gap.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import '../../../widgets/translated_text.dart';
import '../../service/translation_services.dart';

class ProfitCalculatorScreen extends StatefulWidget {
  const ProfitCalculatorScreen({super.key});

  @override
  State<ProfitCalculatorScreen> createState() => _ProfitCalculatorScreenState();
}

class _ProfitCalculatorScreenState extends State<ProfitCalculatorScreen> {
  final TextEditingController cropNameController = TextEditingController();
  final TextEditingController expenditureController = TextEditingController();
  final TextEditingController sellingPriceController = TextEditingController();
  final _translationService = TranslationService();

  stt.SpeechToText? _speech;
  bool _isListening = false;
  bool _speechAvailable = false;

  double? profitOrLoss;
  bool? isProfit;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _initSpeech();
  }

  Future<void> _initSpeech() async {
    try {
      _speech = stt.SpeechToText();
      _speechAvailable = await _speech!.initialize(
        onError: (error) {
          debugPrint("Speech error: ${error.errorMsg}");
          if (mounted) {
            setState(() => _isListening = false);
          }
        },
        onStatus: (status) {
          if (status == 'done' || status == 'notListening') {
            if (mounted) {
              setState(() => _isListening = false);
            }
          }
        },
      );

      if (!_speechAvailable && mounted) {
        setState(() => _speechAvailable = false);
      }
    } catch (e) {
      debugPrint("Speech initialization failed: $e");
      setState(() => _speechAvailable = false);
    }
  }

  @override
  void dispose() {
    cropNameController.dispose();
    expenditureController.dispose();
    sellingPriceController.dispose();
    _speech?.stop();
    super.dispose();
  }

  Future<void> _startListening() async {
    if (!_speechAvailable || _speech == null) {
      _showSnackBar(
        "Speech recognition is not available on this device",
        Colors.orange,
      );
      return;
    }

    try {
      setState(() => _isListening = true);

      await _speech!.listen(
        onResult: (result) {
          if (mounted) {
            setState(() {
              cropNameController.text = result.recognizedWords;
            });
          }
        },
        listenFor: const Duration(seconds: 30),
        pauseFor: const Duration(seconds: 3),
        partialResults: true,
        cancelOnError: true,
      );
    } catch (e) {
      debugPrint("Error starting listening: $e");
      setState(() => _isListening = false);
      _showSnackBar("Error: Speech recognition not supported", Colors.red);
    }
  }

  Future<void> _stopListening() async {
    try {
      await _speech?.stop();
      if (mounted) {
        setState(() => _isListening = false);
      }
    } catch (e) {
      debugPrint("Error stopping: $e");
    }
  }

  void _calculateProfit() {
    if (cropNameController.text.isEmpty ||
        expenditureController.text.isEmpty ||
        sellingPriceController.text.isEmpty) {
      _showSnackBar("Please fill all fields", Colors.red);
      return;
    }

    try {
      double expenditure = double.parse(expenditureController.text);
      double sellingPrice = double.parse(sellingPriceController.text);
      double result = sellingPrice - expenditure;

      setState(() {
        profitOrLoss = result.abs();
        isProfit = result >= 0;
      });

      _saveToFirebase();
    } catch (e) {
      _showSnackBar("Invalid number format", Colors.red);
    }
  }

  Future<void> _saveToFirebase() async {
    if (_isSaving) return;

    setState(() => _isSaving = true);

    try {
      final User? currentUser = FirebaseAuth.instance.currentUser;

      if (currentUser == null) {
        _showSnackBar("Please login to save data", Colors.orange);
        setState(() => _isSaving = false);
        return;
      }

      final now = DateTime.now();

      final data = {
        'userId': currentUser.uid,
        'userEmail': currentUser.email ?? 'no-email',
        'userName': currentUser.displayName ?? 'Anonymous',
        'cropName': cropNameController.text.trim(),
        'expenditure': double.parse(expenditureController.text),
        'sellingPrice': double.parse(sellingPriceController.text),
        'profitOrLoss': profitOrLoss,
        'isProfit': isProfit,
        'createdAt': now,
        'timestamp': FieldValue.serverTimestamp(),
        'year': now.year,
        'month': now.month,
        'day': now.day,
      };

      await FirebaseFirestore.instance
          .collection('crop_profit_or_lose')
          .add(data);

      setState(() => _isSaving = false);

      _showSnackBar(
        "✅ Data saved successfully!",
        Colors.green,
      );

      _showSuccessDialog();
    } on FirebaseException catch (e) {
      setState(() => _isSaving = false);
      String errorMessage = "Error saving data";

      if (e.code == 'permission-denied') {
        errorMessage = "Permission denied. Please check Firestore rules.";
      } else if (e.code == 'unavailable') {
        errorMessage = "Network error. Please check your connection.";
      } else {
        errorMessage = "Error: ${e.message}";
      }

      _showSnackBar(errorMessage, Colors.red);
    } catch (e) {
      setState(() => _isSaving = false);
      _showSnackBar("Unexpected error: $e", Colors.red);
    }
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.check_circle,
              color: Colors.green,
              size: 64,
            ),
            const Gap(16),
            TranslatedText(
              "Data Saved!",
              style: GoogleFonts.poppins(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const Gap(8),
            TranslatedText(
              "Your profit/loss data has been saved successfully.",
              style: GoogleFonts.poppins(fontSize: 14),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: TranslatedText(
              "OK",
              style: GoogleFonts.poppins(
                color: Colors.green.shade700,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showSnackBar(String message, Color color) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: TranslatedText(
            message,
            style: GoogleFonts.poppins(color: Colors.white),
          ),
          backgroundColor: color,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.green.shade700, Colors.green.shade500],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.green.withValues(alpha: 0.3),
                    blurRadius: 10,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.calculate_outlined,
                      color: Colors.white,
                      size: 32,
                    ),
                  ),
                  const Gap(16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TranslatedText(
                          "Profit Calculator",
                          style: GoogleFonts.poppins(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const Gap(4),
                        TranslatedText(
                          "Track your farming expenses and earnings",
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: Colors.white.withValues(alpha: 0.9),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Gap(24),

            // ✅ Crop Name with Voice Input ONLY
            _buildCropNameFieldWithMic(),

            if (_isListening)
              Padding(
                padding: const EdgeInsets.only(top: 12.0),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.red.shade100),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 12,
                        height: 12,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.red),
                        ),
                      ),
                      const Gap(8),
                      TranslatedText(
                        "Listening... Speak now",
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: Colors.red.shade700,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            if (!_speechAvailable && _speech != null)
              Padding(
                padding: const EdgeInsets.only(top: 8.0),
                child: TranslatedText(
                  "Note: Voice input not available on this device",
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    color: Colors.orange,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
            const Gap(20),

            // ✅ Total Expenditure WITHOUT Voice
            _buildNormalTextField(
              controller: expenditureController,
              label: "Total Expenditure (₹)",
              keyboardType: TextInputType.numberWithOptions(decimal: true),
              prefixIcon: Icon(
                Icons.currency_rupee,
                color: Colors.green.shade700,
              ),
            ),
            const Gap(20),

            // ✅ Selling Price WITHOUT Voice
            _buildNormalTextField(
              controller: sellingPriceController,
              label: "Total Selling Price (₹)",
              keyboardType: TextInputType.numberWithOptions(decimal: true),
              prefixIcon: Icon(
                Icons.currency_rupee,
                color: Colors.green.shade700,
              ),
            ),
            const Gap(32),

            // Calculate Button
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.green.withValues(alpha: 0.3),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ElevatedButton(
                onPressed: _isSaving ? null : _calculateProfit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green.shade700,
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 0,
                ),
                child: _isSaving
                    ? const SizedBox(
                  height: 24,
                  width: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    valueColor:
                    AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                )
                    : TranslatedText(
                  "Calculate Profit/Loss",
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),
            const Gap(32),

            // Result Display
            if (profitOrLoss != null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: isProfit! ? Colors.green.shade100 : Colors.red.shade100,
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: (isProfit! ? Colors.green : Colors.red)
                          .withValues(alpha: 0.1),
                      spreadRadius: 5,
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: (isProfit! ? Colors.green : Colors.red).withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isProfit! ? Icons.trending_up : Icons.trending_down,
                        size: 40,
                        color: isProfit! ? Colors.green : Colors.red,
                      ),
                    ),
                    const Gap(16),
                    TranslatedText(
                      isProfit! ? "Net Profit" : "Net Loss",
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey.shade600,
                        letterSpacing: 1,
                      ),
                    ),
                    const Gap(8),
                    Text(
                      "₹${profitOrLoss!.toStringAsFixed(2)}",
                      style: GoogleFonts.poppins(
                        fontSize: 36,
                        fontWeight: FontWeight.bold,
                        color: isProfit! ? Colors.green.shade700 : Colors.red.shade700,
                      ),
                    ),
                    const Gap(20),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.agriculture, size: 16, color: Colors.grey.shade600),
                          const Gap(8),
                          Text(
                            cropNameController.text,
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Colors.grey.shade800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            const Gap(50),
          ],
        ),
      ),
    );
  }

  // ✅ Crop Name Field with Microphone ONLY
  Widget _buildCropNameFieldWithMic() {
    return FutureBuilder<String>(
      future: _translationService.translate("Crop Name"),
      builder: (context, snapshot) {
        final translatedLabel = snapshot.data ?? "Crop Name";

        return TextField(
          controller: cropNameController,
          keyboardType: TextInputType.text,
          style: GoogleFonts.poppins(fontSize: 15, color: Colors.black87),
          decoration: InputDecoration(
            labelText: translatedLabel,
            labelStyle:
            GoogleFonts.poppins(fontSize: 14, color: Colors.grey[700]),
            hintText: _speechAvailable
                ? "Type or tap mic to speak"
                : "Enter crop name",
            hintStyle: GoogleFonts.poppins(
              fontSize: 12,
              color: Colors.grey,
            ),
            suffixIcon: _speechAvailable
                ? Container(
              margin: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color:
                _isListening ? Colors.red.shade50 : Colors.green.shade50,
                shape: BoxShape.circle,
              ),
              child: IconButton(
                icon: Icon(
                  _isListening ? Icons.mic : Icons.mic_none,
                  color: _isListening ? Colors.red : Colors.green.shade700,
                ),
                onPressed:
                _isListening ? _stopListening : _startListening,
                tooltip: _isListening ? "Stop Recording" : "Start Recording",
              ),
            )
                : null,
            filled: true,
            fillColor: Colors.grey[50],
            contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: Colors.green.shade700,
                width: 2,
              ),
            ),
          ),
        );
      },
    );
  }

  // ✅ Normal TextField WITHOUT Microphone
  Widget _buildNormalTextField({
    required TextEditingController controller,
    required String label,
    TextInputType? keyboardType,
    Widget? prefixIcon,
  }) {
    return FutureBuilder<String>(
      future: _translationService.translate(label),
      builder: (context, snapshot) {
        final translatedLabel = snapshot.data ?? label;

        return TextField(
          controller: controller,
          keyboardType: keyboardType,
          style: GoogleFonts.poppins(fontSize: 15, color: Colors.black87),
          decoration: InputDecoration(
            labelText: translatedLabel,
            labelStyle:
            GoogleFonts.poppins(fontSize: 14, color: Colors.grey[700]),
            hintStyle: GoogleFonts.poppins(
              fontSize: 12,
              color: Colors.grey,
            ),
            prefixIcon: prefixIcon,
            filled: true,
            fillColor: Colors.grey[50],
            contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: Colors.green.shade700,
                width: 2,
              ),
            ),
          ),
        );
      },
    );
  }
}
