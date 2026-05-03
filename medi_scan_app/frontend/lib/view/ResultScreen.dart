import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:medi_scan/database/scan_database.dart';

class ResultScreen extends StatefulWidget {
  final File imageFile;
  final Map<String, dynamic> result;

  const ResultScreen({ super.key, required this.imageFile, required this.result, });

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    _saveScan();
  }

  /// ================= SAVE SCAN LOCALLY =================
  Future<void> _saveScan() async {
    if (_saved) return;

    try {
      await ScanDatabase.instance.insertScan({
        "imagePath": widget.imageFile.path,
        "fractureType": widget.result["prediction"] ?? "Unknown",
        "confidence": widget.result["confidence"] ?? 0.0,
        "createdAt": DateTime.now().toIso8601String(),
      });

      _saved = true;
    } catch (e) {
      debugPrint("DB Save Error: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final prediction = widget.result["prediction"];
    final confidence = widget.result["confidence"];

    return Scaffold(
      backgroundColor: const Color(0xFF0F141F),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F141F),
        elevation: 0,
        title: Text(
          "Scan Result",
          style: GoogleFonts.manrope(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            /// IMAGE
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.file(widget.imageFile),
            ),

            const SizedBox(height: 25),

            /// TITLE
            Text(
              "AI Analysis",
              style: GoogleFonts.manrope(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 15),

            /// RESULT CARD (B0 ONLY)
            _predictionCard(
              "EfficientNet B0",
              prediction,
              confidence,
              const Color(0xFF00C2FF),
              highlight: true,
            ),

            const SizedBox(height: 30),

            /// BUTTONS
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.home),
                    label: const Text("Back Home"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2563EB),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text("PDF Export coming soon"),
                        ),
                      );
                    },
                    icon: const Icon(Icons.picture_as_pdf),
                    label: const Text("Export"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00C2FF),
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// ================= PREDICTION CARD =================
  Widget _predictionCard(
    String title,
    String? fracture,
    double? confidence,
    Color color, {
    bool highlight = false,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: highlight ? color.withOpacity(0.15) : const Color(0xFF1A2232),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: highlight ? color : Colors.white10,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.manrope(
              color: Colors.white70,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            fracture ?? "Unknown",
            style: GoogleFonts.manrope(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            confidence != null
                ? "Confidence: ${(confidence * 100).toStringAsFixed(2)}%"
                : "Confidence: N/A",
            style: GoogleFonts.manrope(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}