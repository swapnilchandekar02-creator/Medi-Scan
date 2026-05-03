import 'dart:io';
import 'dart:ui'; 

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:medi_scan/view/loginScreen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';

class UserProfileScreen extends StatefulWidget {
  const UserProfileScreen({super.key});

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  // --- Theme Colors ---
  final Color _bgDark = const Color(0xFF020617); // Almost Black Blue
  final Color _bgLight = const Color(0xFF0F172A); // Slate Blue
  final Color _accentCyan = const Color(0xFF38BDF8); // Sky Blue
  final Color _accentBlue = const Color(0xFF3B82F6); // Primary Blue
  final Color _textSecondary = const Color(0xFF94A3B8);
  final Color _dangerColor = const Color(0xFFFF4B4B);

  // --- State Variables ---
  bool _notificationsEnabled = true;
  bool _isLoading = true;

  // --- User Data ---
  String _firstName = "User";
  String _surname = "Profile";
  String _email = "Loading...";
  String _gender = "-";
  String _bloodGroup = "-";
  String _dob = "";
  String _age = "-";
  XFile? _imageFile;

  @override
  void initState() {
    super.initState();
    _fetchUserData();
  }

  // --- LOGIC (UPDATED) ---
  Future<void> _fetchUserData() async {
    try {
      User? currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) return;
      
      SharedPreferences prefs = await SharedPreferences.getInstance();
      int roleIndex = prefs.getInt('userRole') ?? 0;
      String collectionName = _getCollectionName(roleIndex);
      
      DocumentSnapshot doc = await FirebaseFirestore.instance.collection(collectionName).doc(currentUser.email).get();
      
      if (doc.exists) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        setState(() {
          _firstName = data['firstName'] ?? "User";
          _surname = data['surnameName'] ?? "";
          _email = data['userEmail'] ?? currentUser.email;
          _gender = data['gender'] ?? "-";
          _bloodGroup = data['bloodGroup'] ?? "-";
          
          // --- FIX START: Prioritize direct 'age' field ---
          if (data['age'] != null && data['age'].toString().trim().isNotEmpty) {
            // If age is stored directly (e.g. "5"), use it
            _age = data['age'].toString();
          } 
          else {
            // Fallback: Try to calculate from 'dob' if 'age' is missing
            _age = _calculateAge(data['age'] ?? "");
          }
          // --- FIX END ---

          _isLoading = false;
        });
      } else { 
        setState(() => _isLoading = false); 
      }
    } catch (e) { 
      print("Error fetching data: $e");
      setState(() => _isLoading = false); 
    }
  }

  String _getCollectionName(int index) {
     switch (index) { case 0: return "Users"; case 1: return "Doctors"; case 2: return "Pathelogists"; default: return "Users"; }
  }
  
  String _calculateAge(String dobString) {
    if (dobString.isEmpty) return "-";
    try {
      DateTime dob = dobString.contains('/') ? DateFormat("MM/dd/yyyy").parseLoose(dobString) : DateTime.now();
      DateTime now = DateTime.now();
      int age = now.year - dob.year;
      if (now.month < dob.month || (now.month == dob.month && now.day < dob.day)) age--;
      return age.toString();
    } catch (e) { return "-"; }
  }

  Future<void> _handleLogout() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();
      await FirebaseAuth.instance.signOut();
    } catch (e) { print("Error: $e"); }
    if (mounted) Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (context) => const LoginScreen()), (route) => false);
  }

  Future<void> _pickImage() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? pickedFile = await picker.pickImage(source: ImageSource.gallery);
      if (pickedFile != null) setState(() => _imageFile = pickedFile);
    } catch (e) { print("Error picking image: $e"); }
  }

  // ===========================================================================
  // SECTION: UI BUILD
  // ===========================================================================

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: _bgDark,
        body: Center(child: CircularProgressIndicator(color: _accentBlue)),
      );
    }

    return Scaffold(
      extendBodyBehindAppBar: true, 
      backgroundColor: _bgDark,
      body: Stack(
        children: [
          // 1. FORMAL BACKGROUND (Subtle Radial Gradient)
          Container(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment.topCenter, 
                radius: 1.5,
                colors: [
                  const Color(0xFF1E293B), // Slate Blue
                  _bgDark,                 // Deep Navy
                  Colors.black,            // Black edges
                ],
                stops: const [0.0, 0.5, 1.0],
              ),
            ),
          ),
          
          // 2. MAIN SCROLL VIEW
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 10),
              child: Column(
                children: [
                  // --- Header ---
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text("My Profile", style: GoogleFonts.manrope(fontWeight: FontWeight.bold, fontSize: 24, color: Colors.white)),
                      IconButton(
                        icon: const Icon(Icons.edit, size: 25, color: Colors.white),
                        onPressed: () {}, 
                      ),
                      ],
                  ),
                  const SizedBox(height: 35),

                  // --- Avatar ---
                  GestureDetector(
                    onTap: _pickImage,
                    child: Stack(
                      alignment: Alignment.bottomCenter,
                      children: [
                        // Avatar Border Ring
                        Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: [_accentCyan, _accentBlue],
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                            ),
                            boxShadow: [
                              BoxShadow(color: _accentBlue.withOpacity(0.2), blurRadius: 15, offset: const Offset(0, 5))
                            ]
                          ),
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(shape: BoxShape.circle, color: _bgDark),
                            child: CircleAvatar(
                              radius: 55,
                              backgroundColor: _bgLight,
                              backgroundImage: _imageFile != null ? FileImage(File(_imageFile!.path)) : null,
                              child: _imageFile == null
                                  ? Text(
                                    _firstName.isNotEmpty ? _firstName[0].toUpperCase() : "U",
                                    style: GoogleFonts.manrope(fontSize: 40, color: Colors.white, fontWeight: FontWeight.bold),
                                  )
                                  : null,
                            ),
                          ),
                        ),
                        // Verified Badge
                        Positioned(
                          bottom: 0,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                            decoration: BoxDecoration(
                              color: _bgLight,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: _accentBlue.withOpacity(0.3)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.verified, size: 12, color: _accentBlue),
                                const SizedBox(width: 5),
                                Text("VERIFIED", style: TextStyle(color: _accentBlue, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
                              ],
                            ),
                          ),
                        ),
                        // Camera Icon
                         Positioned(
                          top: 0,
                          right: 0,
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: _bgLight,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white24),
                            ),
                            child: const Icon(Icons.camera_alt, color: Colors.white, size: 14),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // --- Name info ---
                  Text(
                    "$_firstName $_surname",
                    style: GoogleFonts.manrope(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold),
                  ),
                  Text(_email, style: TextStyle(color: _textSecondary, fontSize: 14)),
                  const SizedBox(height: 40),

                  // --- VITALS (Uniform Cards) ---
                  _buildSectionHeader("VITALS"),
                  const SizedBox(height: 15),
                  Row(
                    children: [
                      Expanded(child: _buildVitalCard("AGE", _age, "yrs")),
                      const SizedBox(width: 12),
                      Expanded(child: _buildVitalCard("GENDER", _gender.isNotEmpty ? _gender[0].toUpperCase() : "-", "")),
                      const SizedBox(width: 12),
                      Expanded(child: _buildVitalCard("BLOOD", _bloodGroup, "")),
                    ],
                  ),
                  const SizedBox(height: 35),

                  // --- MEDICAL RECORDS ---
                  _buildSectionHeader("MEDICAL RECORDS"),
                  const SizedBox(height: 15),
                  _buildGlassContainer(
                    child: Column(
                      children: [
                          _buildGlassListTile(
                          icon: FontAwesomeIcons.notesMedical,
                          iconColor: _accentCyan,
                          title: "Chronic Conditions",
                          subtitle: "None reported",
                          isFirst: true,
                        ),
                        Divider(color: Colors.white.withOpacity(0.05), height: 1, indent: 60),
                        _buildGlassListTile(
                          icon: Icons.water_drop_outlined,
                          iconColor: _accentBlue,
                          title: "Allergies",
                          subtitle: "Tap to view details",
                          isLast: true,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 35),

                  // --- PREFERENCES ---
                  _buildSectionHeader("PREFERENCES"),
                  const SizedBox(height: 15),
                  _buildGlassContainer(
                    child: Column(
                      children: [
                        _buildGlassListTile(
                          icon: Icons.notifications_active_outlined,
                          iconColor: Colors.amberAccent,
                          title: "Notifications",
                          subtitle: "Push alerts active",
                          isSwitch: true,
                          switchValue: _notificationsEnabled,
                          onSwitchChanged: (val) => setState(() => _notificationsEnabled = val),
                          isFirst: true,
                        ),
                         Divider(color: Colors.white.withOpacity(0.05), height: 1, indent: 60),
                        _buildGlassListTile(
                          icon: Icons.shield_outlined,
                          iconColor: Colors.white70,
                          title: "Privacy & Security",
                          subtitle: "Manage account data",
                          isLast: true,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 40),

                  // --- LOGOUT ---
                   SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: OutlinedButton(
                      onPressed: _handleLogout,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _dangerColor,
                        side: BorderSide(color: _dangerColor.withOpacity(0.3)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        backgroundColor: _dangerColor.withOpacity(0.05),
                      ),
                      child: const Text("Log Out", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(height: 30),
                  Text("Version 2.4.1", style: TextStyle(color: Colors.white.withOpacity(0.2), fontSize: 12)),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // SECTION: WIDGETS
  // ===========================================================================

  Widget _buildSectionHeader(String title) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        title,
        style: TextStyle(color: _accentBlue, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.5),
      ),
    );
  }

  Widget _buildVitalCard(String label, String value, String unit) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20),
      decoration: BoxDecoration(
        color: _bgLight.withOpacity(0.6),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Column(
        children: [
          Text(label, style: TextStyle(color: _textSecondary, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1)),
          const SizedBox(height: 10),
          RichText(
            text: TextSpan(
              children: [
                TextSpan(
                  text: value,
                  style: GoogleFonts.manrope(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
                ),
                if (unit.isNotEmpty)
                  TextSpan(
                    text: " $unit",
                    style: TextStyle(color: _textSecondary, fontSize: 12),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGlassContainer({required Widget child}) {
    return Container(
      decoration: BoxDecoration(
        color: _bgLight.withOpacity(0.5),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: child,
    );
  }

  Widget _buildGlassListTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    VoidCallback? onTap,
    bool isSwitch = false,
    bool switchValue = false,
    Function(bool)? onSwitchChanged,
    bool isFirst = false,
    bool isLast = false,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: isSwitch ? null : onTap,
        borderRadius: BorderRadius.vertical(top: isFirst ? const Radius.circular(24) : Radius.zero, bottom: isLast ? const Radius.circular(24) : Radius.zero),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: iconColor.withOpacity(0.1), shape: BoxShape.circle),
                child: Icon(icon, color: iconColor, size: 18),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 15)),
                    const SizedBox(height: 2),
                    Text(subtitle, style: TextStyle(color: _textSecondary, fontSize: 12)),
                  ],
                ),
              ),
              if (isSwitch)
                Transform.scale(
                  scale: 0.8,
                  child: Switch(
                    value: switchValue,
                    onChanged: onSwitchChanged,
                    activeColor: _accentBlue,
                    activeTrackColor: _accentBlue.withOpacity(0.3),
                    inactiveThumbColor: Colors.white,
                    inactiveTrackColor: Colors.white10,
                  ),
                )
              else
                Icon(Icons.chevron_right, color: Colors.white10, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}