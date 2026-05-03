import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:medi_scan/database/scan_database.dart';
import 'package:medi_scan/view/ResultScreen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<Map<String, dynamic>> scans = [];

  @override
  void initState() {
    super.initState();
    _loadScans();
  }

  Future<void> _loadScans() async {
    scans = await ScanDatabase.instance.getAllScans();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F141F),

      appBar: AppBar(
        backgroundColor: const Color(0xFF0F141F),
        elevation: 0,
        title: Text(
          "Scan History",
          style: GoogleFonts.manrope(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      body: scans.isEmpty
          ? const Center(
              child: Text(
                "No scans yet",
                style: TextStyle(color: Colors.white70),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: scans.length,
              itemBuilder: (context, index) {
                final scan = scans[index];

                return _historyCard(scan);
              },
            ),
    );
  }

  Widget _historyCard(Map<String, dynamic> scan) {
    final date = DateFormat("dd MMM yyyy, hh:mm a")
        .format(DateTime.parse(scan["createdAt"]));

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ResultScreen(
              imageFile: File(scan["imagePath"]),
              result: {
                "Ensemble_prediction": {
                  "fracture_type": scan["fractureType"],
                  "confidence": scan["confidence"],
                },
                "record_hash": scan["recordHash"],
                "blockchain_tx": scan["blockchainTx"],
              },
            ),
          ),
        );
      },

      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF1A2232),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white10),
        ),

        child: Row(
          children: [

            /// IMAGE
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.file(
                File(scan["imagePath"]),
                width: 70,
                height: 70,
                fit: BoxFit.cover,
              ),
            ),

            const SizedBox(width: 14),

            /// DETAILS
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  Text(
                    scan["fractureType"],
                    style: GoogleFonts.manrope(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),

                  const SizedBox(height: 4),

                  Text(
                    "Confidence: ${(scan["confidence"] * 100).toStringAsFixed(1)}%",
                    style: const TextStyle(color: Colors.white70),
                  ),

                  const SizedBox(height: 6),

                  Text(
                    date,
                    style: const TextStyle(
                      color: Colors.grey,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),

            const Icon(Icons.arrow_forward_ios,
                color: Colors.white38, size: 16),
          ],
        ),
      ),
    );
  }
}
