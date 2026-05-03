import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

// View Imports
import 'package:medi_scan/view/AI_assistanceScreen.dart';
import 'package:medi_scan/view/doctorConsultationScreen.dart';
import 'package:medi_scan/view/pathologyListScreen.dart';
import 'package:medi_scan/view/userprofileScreen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  final Color _backgroundColor = const Color(0xFF0F141F);
  final Color _accentBlue = const Color(0xFF00C2FF);

  final List<Widget> _screens = [
    const HomeTabContent(),
    const Doctorconsultationscreen(),
    const PathologyLabsScreen(),
    const UserProfileScreen(),
  ];

  void _onItemTapped(int index) {
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backgroundColor,
      extendBody: true,
      floatingActionButton:
          _selectedIndex == 0 ? _buildGlowingFAB(context) : null,
      body: IndexedStack(index: _selectedIndex, children: _screens),
      bottomNavigationBar: _buildOriginalNavbar(),
    );
  }

  Widget _buildOriginalNavbar() {
    return Container(
      height: 80,
      margin: const EdgeInsets.only(left: 20, right: 20, bottom: 24),
      decoration: BoxDecoration(
        color: const Color(0xFF13181E),
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.4),
            blurRadius: 25,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _buildGlowingNavItem(0, FontAwesomeIcons.houseChimneyUser, "Home"),
            _buildGlowingNavItem(1, FontAwesomeIcons.userDoctor, "Doctor"),
            _buildGlowingNavItem(2, FontAwesomeIcons.microscope, "Pathology"),
            _buildGlowingNavItem(3, FontAwesomeIcons.user, "Profile"),
          ],
        ),
      ),
    );
  }

  Widget _buildGlowingNavItem(int index, IconData icon, String label) {
    bool isSelected = _selectedIndex == index;
    return GestureDetector(
      onTap: () => _onItemTapped(index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: isSelected
            ? const EdgeInsets.symmetric(horizontal: 16, vertical: 10)
            : const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color:
              isSelected ? _accentBlue.withOpacity(0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                      color: _accentBlue.withOpacity(0.3),
                      blurRadius: 15,
                      spreadRadius: 2)
                ]
              : [],
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: isSelected ? _accentBlue : Colors.grey),
            if (isSelected) ...[
              const SizedBox(width: 8),
              Text(label,
                  style: TextStyle(
                      color: _accentBlue,
                      fontWeight: FontWeight.bold,
                      fontSize: 12)),
            ]
          ],
        ),
      ),
    );
  }

  Widget _buildGlowingFAB(BuildContext context) {
    return Container(
      height: 70,
      width: 70,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
            colors: [Color(0xFF0F55E6), Color(0xFF00C2FF)]),
        boxShadow: [
          BoxShadow(
              color: _accentBlue.withOpacity(0.6),
              blurRadius: 20,
              spreadRadius: 2,
              offset: const Offset(0, 4))
        ],
      ),
      child: FloatingActionButton(
        backgroundColor: Colors.transparent,
        elevation: 0,
        onPressed: () => Navigator.push(
            context, MaterialPageRoute(builder: (_) => const AiAssistant())),
        shape: const CircleBorder(),
        child:
            const Icon(Icons.smart_toy_outlined, color: Colors.white, size: 30),
      ),
    );
  }
}

class HomeTabContent extends StatefulWidget {
  const HomeTabContent({super.key});

  @override
  State<HomeTabContent> createState() => _HomeTabContentState();
}

class _HomeTabContentState extends State<HomeTabContent> {
  final ImagePicker _picker = ImagePicker();
  final Color _cardColor = const Color(0xFF1A2232);
  final Color _primaryBlue = const Color(0xFF2563EB);
  final Color _accentBlue = const Color(0xFF00C2FF);
  final Color _textSecondary = const Color(0xFF8A95A5);

  final String apiKey = "API_KEY";
  String? _latestModel;

  File? _scannedImage;
  Map<String, dynamic>? _scanResult;
  String? _detailedAiAnalysis;
  bool _isGeneratingAi = false;

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return "Good Morning,";
    if (hour < 17) return "Good Afternoon,";
    return "Good Evening,";
  }

  Future<String> _getLatestModel() async {
    if (_latestModel != null) return _latestModel!;
    try {
      final url = Uri.parse(
          "GOOGEL_GEMINI_URL");
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        final List<dynamic> models = json['models'];
        for (var model in models) {
          final List<dynamic>? methods = model['supportedGenerationMethods'];
          if (methods != null && methods.contains("generateContent")) {
            _latestModel = model['name'];
            return _latestModel!;
          }
        }
      }
    } catch (e) {
      debugPrint("Error fetching models: $e");
    }
    return "models/gemini-1.5-flash";
  }

  Future<void> _fetchDetailedAiAnalysis(String prediction) async {
    setState(() {
      _isGeneratingAi = true;
      _detailedAiAnalysis = null;
    });

    try {
      final modelName = await _getLatestModel();
      final url = Uri.parse(
          "GOOGEL_GEMINI_URL");

      bool isNormal = prediction.contains("Normal");

      final prompt = isNormal
          ? '''
          The AI scan result for this patient is: "NORMAL - No Fracture Detected".
          Provide a professional medical reassurance (150 words).
          Include:
          1. Explanation: What a normal scan signifies in simple terms.
          2. Maintenance: Tips for maintaining bone health and strength.
          3. Next Steps: When they should seek a doctor even if the scan is normal (e.g., persistent pain).
          Disclaimer: AI-generated info.
          '''
          : '''
          A patient's X-ray scan has detected: "$prediction". 
          Provide a professional medical overview (150 words).
          Include:
          1. Explanation: Simple+Professional terms for this fracture.
          2. Doctor: Type of specialist needed.
          3. Cost: Recovery cost range in India (INR) and no currency symbols use INR instead.
          4. Tips: 3 key recovery tips.
          Disclaimer: AI-generated info.
          ''';

      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          "contents": [
            {
              "parts": [
                {"text": prompt}
              ]
            }
          ]
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final String text =
            data['candidates'][0]['content']['parts'][0]['text'];

        if (mounted) {
          setState(() {
            _detailedAiAnalysis =
                text.replaceAll('**', '').replaceAll('__', '');
            _isGeneratingAi = false;
          });
        }
      } else {
        throw Exception("Status code: ${response.statusCode}");
      }
    } catch (e) {
      debugPrint("Gemini Error: $e");
      if (mounted) {
        setState(() {
          _detailedAiAnalysis =
              "Analysis failed. Please check your connection. ($e)";
          _isGeneratingAi = false;
        });
      }
    }
  }

  Future<void> _exportPdf() async {
    if (_scanResult == null ||
        _scannedImage == null ||
        _detailedAiAnalysis == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Analysis incomplete. Please wait for AI to finish."),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    try {
      final pdf = pw.Document();
      final Uint8List imageBytes = await _scannedImage!.readAsBytes();
      final pw.MemoryImage medicalImage = pw.MemoryImage(imageBytes);

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(32),
          build: (pw.Context context) {
            return [
              pw.Header(
                level: 0,
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text("MediScan Diagnostic Report",
                        style: pw.TextStyle(
                            fontSize: 22,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.blue900)),
                    pw.Text(
                        "Date: ${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}"),
                  ],
                ),
              ),
              pw.SizedBox(height: 20),
              pw.Text("1. RADIOLOGICAL VISUAL",
                  style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold, fontSize: 14)),
              pw.SizedBox(height: 10),
              pw.Center(
                child: pw.Container(
                  height: 250,
                  child: pw.Image(medicalImage, fit: pw.BoxFit.contain),
                ),
              ),
              pw.SizedBox(height: 25),
              pw.Text("2. CLASSIFICATION SUMMARY",
                  style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold, fontSize: 14)),
              pw.SizedBox(height: 10),
              pw.TableHelper.fromTextArray(
                headerStyle: pw.TextStyle(
                    fontWeight: pw.FontWeight.bold, color: PdfColors.white),
                headerDecoration:
                    const pw.BoxDecoration(color: PdfColors.blue900),
                data: <List<String>>[
                  <String>['Metric', 'Value'],
                  <String>[
                    'Fracture Detected',
                    _scanResult!['fracture_detected'] ? 'YES' : 'NO'
                  ],
                  <String>[
                    'Classification Type',
                    _scanResult!['fracture_type'] ?? 'N/A'
                  ],
                  <String>[
                    'Model Confidence',
                    '${(_scanResult!['confidence'] * 100).toStringAsFixed(2)}%'
                  ],
                ],
              ),
              pw.SizedBox(height: 25),
              pw.Text("3. AI MEDICAL INSIGHTS",
                  style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold, fontSize: 14)),
              pw.SizedBox(height: 10),
              pw.Paragraph(
                text: _detailedAiAnalysis!,
                style: const pw.TextStyle(fontSize: 11, lineSpacing: 1.5),
              ),
              pw.Spacer(),
              pw.Divider(color: PdfColors.grey400),
              pw.Text(
                "DISCLAIMER: This report is generated by an Artificial Intelligence system. It is intended for informational purposes only and does not constitute a formal medical diagnosis. Please consult with a certified Radiologist or Orthopedic specialist.",
                style:
                    const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
              ),
            ];
          },
        ),
      );

      await Printing.layoutPdf(
        onLayout: (PdfPageFormat format) async => pdf.save(),
        name: 'MediScan_Report_${DateTime.now().millisecondsSinceEpoch}.pdf',
      );
    } catch (e) {
      debugPrint("PDF Export Error: $e");
      _showError("Could not generate PDF: $e");
    }
  }

  Future<void> _analyzeImage(ImageSource? source) async {
    try {
      XFile? picked;
      if (source != null) {
        picked = await _picker.pickImage(source: source);
      } else {
        final result =
            await FilePicker.platform.pickFiles(type: FileType.image);
        if (result == null || result.files.isEmpty) return;
        picked = XFile(result.files.first.path!);
      }

      if (picked == null) return;
      File imageFile = File(picked.path);

      if (!mounted) return;
      showDialog(
          context: context,
          barrierDismissible: false,
          builder: (_) => const Center(child: CircularProgressIndicator()));

      var uri =
          Uri.parse("BACKEND_LINK");
      var request = http.MultipartRequest("POST", uri);
      request.files
          .add(await http.MultipartFile.fromPath("image", picked.path));

      var response = await request.send();
      var body = await response.stream.bytesToString();

      if (!mounted) return;
      Navigator.pop(context);

      if (response.statusCode == 200) {
        final Map<String, dynamic> result = jsonDecode(body);
        setState(() {
          _scannedImage = imageFile;
          _scanResult = result;
        });

        if (result["fracture_detected"] == true) {
          _fetchDetailedAiAnalysis(result["fracture_type"] ?? "Fracture");
        } else {
          _fetchDetailedAiAnalysis("Normal / No Fracture");
        }
      } else {
        _showError("Model Server Error: ${response.statusCode}");
      }
    } catch (e) {
      if (mounted) _showError("Scan failed: $e");
    }
  }

  void _showError(String msg) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: _cardColor,
        title: const Text("Error", style: TextStyle(color: Colors.redAccent)),
        content: Text(msg, style: const TextStyle(color: Colors.white)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("OK", style: TextStyle(color: Colors.white)))
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildTopBar(),
            const SizedBox(height: 30),
            Text(_getGreeting(),
                style: GoogleFonts.manrope(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 25),
            _buildHeroCard(),
            const SizedBox(height: 30),
            const Text("QUICK SCAN",
                style: TextStyle(
                    color: Colors.grey,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.0)),
            const SizedBox(height: 15),
            _buildQuickActions(),
            const SizedBox(height: 30),
            Text("Analysis Results",
                style: GoogleFonts.manrope(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 15),
            _buildAnalysisResult(),
            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }

  Widget _buildAnalysisResult() {
    if (_scannedImage == null || _scanResult == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(30),
        decoration: BoxDecoration(
            color: _cardColor, borderRadius: BorderRadius.circular(20)),
        child: Column(
          children: [
            Icon(Icons.biotech,
                size: 50, color: _textSecondary.withOpacity(0.5)),
            const SizedBox(height: 15),
            Text("No recent scans.\nUpload an image to start analysis.",
                textAlign: TextAlign.center,
                style: TextStyle(color: _textSecondary)),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
          color: _cardColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _accentBlue.withOpacity(0.3))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.file(_scannedImage!,
                width: double.infinity, height: 200, fit: BoxFit.cover),
          ),
          const SizedBox(height: 20),
          _predictionCard(
              "AI Detection Result",
              _scanResult!["fracture_type"],
              _scanResult!["confidence"],
              _scanResult!["fracture_detected"]
                  ? _accentBlue
                  : Colors.greenAccent,
              detected: _scanResult!["fracture_detected"],
              highlight: true),
          const SizedBox(height: 20),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
                color: const Color(0xFF13181E),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white10)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.auto_awesome, color: _accentBlue, size: 18),
                    const SizedBox(width: 8),
                    Text("AI Medical Insights",
                        style: GoogleFonts.manrope(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 14)),
                  ],
                ),
                const SizedBox(height: 12),
                if (_isGeneratingAi)
                  Center(
                      child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: CircularProgressIndicator(
                              color: _accentBlue, strokeWidth: 2)))
                else if (_detailedAiAnalysis != null)
                  Text(_detailedAiAnalysis!,
                      style: GoogleFonts.manrope(
                          color: Colors.white70, height: 1.6, fontSize: 13))
                else
                  const Text("Processing insights...",
                      style: TextStyle(color: Colors.grey)),
              ],
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _exportPdf,
              icon: const Icon(Icons.picture_as_pdf),
              label: const Text("Export Report in PDF format"),
              style: ElevatedButton.styleFrom(
                backgroundColor: _accentBlue.withOpacity(0.15),
                foregroundColor: _accentBlue,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _predictionCard(
      String title, String? fracture, double? confidence, Color color,
      {bool highlight = false, bool detected = false}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: highlight ? color.withOpacity(0.1) : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: highlight ? color.withOpacity(0.5) : Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title,
                  style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 11,
                      fontWeight: FontWeight.bold)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                    color: detected
                        ? Colors.redAccent.withOpacity(0.2)
                        : Colors.greenAccent.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(4)),
                child: Text(detected ? "FRACTURE" : "NORMAL",
                    style: TextStyle(
                        color: detected ? Colors.redAccent : Colors.greenAccent,
                        fontSize: 10,
                        fontWeight: FontWeight.bold)),
              )
            ],
          ),
          const SizedBox(height: 8),
          Text(fracture ?? "NO FRACTURE",
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text(
              confidence != null
                  ? "Confidence: ${(confidence * 100).toStringAsFixed(2)}%"
                  : "Confidence: N/A",
              style: TextStyle(
                  color: color, fontWeight: FontWeight.w600, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildTopBar() {
    return Row(
      children: [
        Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
                color: _cardColor, borderRadius: BorderRadius.circular(8)),
            child:
                Image.asset("assets/images/logo.png", height: 30, width: 30)),
        const SizedBox(width: 10),
        Text("MediScan",
            style: GoogleFonts.manrope(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 23)),
      ],
    );
  }

  Widget _buildHeroCard() {
    return GestureDetector(
      onTap: () => _analyzeImage(ImageSource.gallery),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 20),
        decoration: BoxDecoration(
          color: _primaryBlue.withOpacity(0.05),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _primaryBlue.withOpacity(0.5), width: 1.5),
        ),
        child: Column(
          children: [
            Container(
                padding: const EdgeInsets.all(15),
                decoration:
                    BoxDecoration(color: _cardColor, shape: BoxShape.circle),
                child: Icon(Icons.cloud_upload_outlined,
                    color: _accentBlue, size: 30)),
            const SizedBox(height: 15),
            const Text("Analyze Health Imagery",
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text("Upload X-Ray/MRI for a detailed AI report.",
                textAlign: TextAlign.center,
                style: TextStyle(color: _textSecondary, fontSize: 13)),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () => _analyzeImage(ImageSource.gallery),
              style: ElevatedButton.styleFrom(
                  backgroundColor: _primaryBlue, foregroundColor: Colors.white),
              icon: const Icon(Icons.add, size: 18),
              label: const Text("Upload Now"),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActions() {
    return Row(
      children: [
        _buildQuickCard("Camera", Icons.camera_alt_outlined,
            Colors.indigoAccent, () => _analyzeImage(ImageSource.camera)),
        _buildQuickCard("Gallery", Icons.image_outlined, Colors.pinkAccent,
            () => _analyzeImage(ImageSource.gallery)),
        _buildQuickCard("Files", Icons.folder_open_outlined, Colors.tealAccent,
            () => _analyzeImage(null)),
      ],
    );
  }

  Widget _buildQuickCard(
      String label, IconData icon, Color color, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 5),
          padding: const EdgeInsets.symmetric(vertical: 20),
          decoration: BoxDecoration(
              color: _cardColor, borderRadius: BorderRadius.circular(16)),
          child: Column(
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(height: 10),
              Text(label,
                  style: const TextStyle(color: Colors.white70, fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }
}
