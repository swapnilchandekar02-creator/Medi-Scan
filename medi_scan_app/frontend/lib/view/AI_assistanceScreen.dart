import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:font_awesome_flutter/font_awesome_flutter.dart'; // Optional: for better icons, standard Icons used below if you don't have this.

class AiAssistant extends StatefulWidget {
  const AiAssistant({super.key});

  @override
  State<AiAssistant> createState() => _AiAssistantState();
}

class _AiAssistantState extends State<AiAssistant> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  
  // Stores the chat history
  final List<Map<String, String>> messages = [];
  
  // Loading state
  bool isLoading = false;

  // ⚠️ REPLACE WITH YOUR ACTUAL API KEY
  final String apiKey = "API_KEY";

  // Cache for the dynamic model name
  String? _latestModel;

  // Theme Colors
  final Color _bgDark = const Color(0xFF0B121A);
  final Color _cardDark = const Color(0xFF141B26); // Slightly lighter for cards
  final Color _accentCyan = const Color(0xFF00C2FF);

  @override
  void initState() {
    super.initState();
    // NOTE: I removed the auto-greeting in initState so the "Hello, Alex" 
    // dashboard shows up first. The chat starts when the user interacts.
  }

  // Helper to update UI with a new message
  void _addMessage(String role, String text) {
    setState(() {
      messages.add({"role": role, "text": text});
    });
    _scrollToBottom();
  }

  // API Logic (Kept exactly as provided)
  Future<String> _getLatestModel() async {
    if (_latestModel != null) return _latestModel!;
    try {
      final url = Uri.parse("GOOGLE_GEMINI_URL");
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
      print("Error fetching models: $e");
    }
    return "models/gemini-1.5-flash";
  }

  Future<void> sendMessage({String? customText}) async {
    final text = customText ?? _controller.text.trim();
    if (text.isEmpty) return;

    _controller.clear();
    _addMessage("user", text);
    
    setState(() {
      isLoading = true;
    });

    try {
      String modelName = await _getLatestModel();
      final url = Uri.parse("GOOGLE_GEMINI_URL");

      List<Map<String, dynamic>> apiContents = messages.map((m) {
        return {
          "role": m["role"] == "user" ? "user" : "model",
          "parts": [{"text": m["text"]}]
        };
      }).toList();

      final response = await http.post(
        url,
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"contents": apiContents}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data["candidates"] != null && 
            data["candidates"].isNotEmpty && 
            data["candidates"][0]["content"] != null) {
          String botReply = data["candidates"][0]["content"]["parts"][0]["text"];
          _addMessage("bot", botReply);
        } else {
          _addMessage("bot", "⚠️ The AI sent an empty response.");
        }
      } else {
        _addMessage("bot", "Error: ${response.statusCode}\n${response.body}");
      }
    } catch (e) {
      _addMessage("bot", "Exception: $e");
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
        _scrollToBottom();
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgDark,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.chevron_left_rounded, size: 40, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "MediScan ASSISTANT", 
          style: GoogleFonts.manrope(color: Colors.white, fontSize: 20, letterSpacing: 1.2, fontWeight: FontWeight.bold)
        ),
        centerTitle: true,
        // actions: [
        //   IconButton(icon: const Icon(Icons.history, color: Colors.white), onPressed: () {}),
        // ],
      ),
      body: Column(
        children: [
          // 1. MAIN CONTENT AREA (Switch between Dashboard & Chat)
          Expanded(
            child: messages.isEmpty 
              ? _buildZeroStateDashboard() // Show beautiful dashboard if no chat yet
              : _buildChatList(),          // Show chat bubbles if conversation started
          ),

          // 2. INPUT AREA (Always visible)
          _buildInputArea(),
        ],
      ),
    );
  }

  // --- UI PART 1: The "Hello, Alex" Dashboard ---
  Widget _buildZeroStateDashboard() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          const SizedBox(height: 40),
          // Glowing Avatar
          Container(
            height: 120, width: 120,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(color: _accentCyan.withOpacity(0.2), blurRadius: 60, spreadRadius: 10),
              ],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 120, height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white10),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft, end: Alignment.bottomRight,
                      colors: [Colors.white.withOpacity(0.05), Colors.transparent],
                    ),
                  ),
                ),
                const Icon(Icons.smart_toy, size: 50, color: Color(0xFF00C2FF)),
              ],
            ),
          ),
          const SizedBox(height: 30),
          
          // Greeting Text
          const Text("Hello there", style: TextStyle(color: Color(0xFF00C2FF), fontSize: 28, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Text(
            "I’m ready to analyze your health data.\nWhat would you like to check today?",
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 14, height: 1.5),
          ),
          const SizedBox(height: 50),

          // Action Cards
          // _buildActionCard(
          //   icon: Icons.monitor_heart_outlined, 
          //   title: "Analyze X-Ray", 
          //   subtitle: "Upload scan for AI diagnosis",
          //   onTap: () => sendMessage(customText: "I want to analyze an X-Ray."),
          // ),
          // const SizedBox(height: 16),
          // _buildActionCard(
          //   icon: Icons.medical_services_outlined, 
          //   title: "Symptom Checker", 
          //   subtitle: "Describe how you're feeling",
          //   onTap: () => sendMessage(customText: "I want to check my symptoms."),
          // ),
          // const SizedBox(height: 16),
          // _buildActionCard(
          //   icon: Icons.receipt_long_outlined, 
          //   title: "Lab Reports", 
          //   subtitle: "Interpret complex blood work",
          //   onTap: () => sendMessage(customText: "Can you help me interpret a lab report?"),
          // ),
        ],
      ),
    );
  }

  // Widget _buildActionCard({required IconData icon, required String title, required String subtitle, required VoidCallback onTap}) {
  //   return GestureDetector(
  //     onTap: onTap,
  //     child: Container(
  //       padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
  //       decoration: BoxDecoration(
  //         color: _cardDark,
  //         borderRadius: BorderRadius.circular(20),
  //         border: Border.all(color: Colors.white.withOpacity(0.05)),
  //       ),
  //       child: Row(
  //         children: [
  //           Container(
  //             padding: const EdgeInsets.all(12),
  //             decoration: BoxDecoration(color: _bgDark, borderRadius: BorderRadius.circular(12)),
  //             child: Icon(icon, color: const Color(0xFFC68CFF), size: 24),
  //           ),
  //           const SizedBox(width: 20),
  //           Expanded(
  //             child: Column(
  //               crossAxisAlignment: CrossAxisAlignment.start,
  //               children: [
  //                 Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
  //                 const SizedBox(height: 4),
  //                 Text(subtitle, style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 12)),
  //               ],
  //             ),
  //           ),
  //           Icon(Icons.arrow_forward_ios, color: Colors.white.withOpacity(0.3), size: 16),
  //         ],
  //       ),
  //     ),
  //   );
  // }

  // --- UI PART 2: The Chat List ---
  Widget _buildChatList() {
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      itemCount: messages.length + (isLoading ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == messages.length) {
          // Loading Indicator bubble
          return Align(
            alignment: Alignment.centerLeft,
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 4),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: _cardDark, borderRadius: BorderRadius.circular(12)),
              child: const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF00C2FF))),
            ),
          );
        }

        final msg = messages[index];
        bool isUser = msg["role"] == "user";

        return Align(
          alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
            margin: const EdgeInsets.symmetric(vertical: 6),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isUser ? _accentCyan : _cardDark,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(16),
                topRight: const Radius.circular(16),
                bottomLeft: isUser ? const Radius.circular(16) : Radius.zero,
                bottomRight: isUser ? Radius.zero : const Radius.circular(16),
              ),
            ),
            child: Text(
              msg["text"]!,
              style: TextStyle(color: isUser ? Colors.black : Colors.white, fontSize: 15, height: 1.4),
            ),
          ),
        );
      },
    );
  }

  // --- UI PART 3: The Input Area ---
  Widget _buildInputArea() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 30), // Extra bottom padding for safe area
      decoration: BoxDecoration(
        color: _bgDark,
        border: Border(top: BorderSide(color: Colors.white.withOpacity(0.05))),
      ),
      child: Row(
        children: [
          // Plus Button
          // Container(
          //   height: 48, width: 48,
          //   decoration: BoxDecoration(color: _cardDark, shape: BoxShape.circle, border: Border.all(color: Colors.white.withOpacity(0.1))),
          //   child: const Icon(Icons.add, color: Colors.white70),
          // ),
          const SizedBox(width: 12),
          
          // Text Field
          Expanded(
            child: Container(
              height: 50,
              decoration: BoxDecoration(color: _cardDark, borderRadius: BorderRadius.circular(25)),
              child: TextField(
                controller: _controller,
                style: const TextStyle(color: Colors.white),
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => sendMessage(),
                decoration: InputDecoration(
                  hintText: "Ask anything...",
                  hintStyle: TextStyle(color: Colors.white.withOpacity(0.3)),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  //suffixIcon: Icon(Icons.mic, color: Colors.white.withOpacity(0.5), size: 20),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),

          // Send Button
          GestureDetector(
            onTap: isLoading ? null : () => sendMessage(),
            child: Container(
              height: 50, width: 50,
              decoration: BoxDecoration(
                color: _accentCyan,
                borderRadius: BorderRadius.circular(26),
                boxShadow: [BoxShadow(color: _accentCyan.withOpacity(0.4), blurRadius: 12, offset: const Offset(0, 4))],
              ),
              child: isLoading 
                ? const Padding(padding: EdgeInsets.all(14), child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2))
                : const Icon(Icons.send_rounded, color: Colors.black, size: 22),
            ),
          ),
        ],
      ),
    );
  }
}