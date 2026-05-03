import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:medi_scan/view/loginScreen.dart';

class DoctorProfileScreen extends StatefulWidget {
  const DoctorProfileScreen({super.key});

  @override
  State<DoctorProfileScreen> createState() => _DoctorProfileScreenState();
}

class _DoctorProfileScreenState extends State<DoctorProfileScreen> {
  // --- Modern Aesthetic Dark Blue Theme Colors ---
  final Color _bgDarkest = const Color(0xFF020617); // Deep Slate
  final Color _bgLighter = const Color(0xFF0F172A); // Lighter Slate
  final Color _primaryBlue = const Color(0xFF3B82F6); // Vibrant Blue
  final Color _accentBlue = const Color(0xFF60A5FA); // Soft Light Blue
  final Color _glassBorder = const Color(0xFF1E3A8A).withOpacity(0.5); // Deep Blue Border
  final Color _dangerColor = const Color(0xFFEF4444); // Modern Red

  // --- State Variables ---
  bool _isEditing = false;
  bool _isSaving = false;
  bool _isLoading = true; // Added to show spinner on initial load

  // --- Data Variables (Default Placeholders) ---
  String _name = "Loading...";
  String _qualifications = "";
  String _exp = "";
  String _patients = "";
  String _rating = "";
  String _image = "";
  String _bio = "";
  List<String> _specializations = [];

  // --- Controllers ---
  late TextEditingController _bioController;
  late TextEditingController _specsController;
  late TextEditingController _aff1TitleCtrl;
  late TextEditingController _aff1RoleCtrl;
  late TextEditingController _aff2TitleCtrl;
  late TextEditingController _aff2RoleCtrl;

  @override
  void initState() {
    super.initState();
    // Initialize Controllers
    _bioController = TextEditingController();
    _specsController = TextEditingController();
    _aff1TitleCtrl = TextEditingController();
    _aff1RoleCtrl = TextEditingController();
    _aff2TitleCtrl = TextEditingController();
    _aff2RoleCtrl = TextEditingController();
    
    // Fetch Data Immediately
    _fetchDoctorData();
  }

  // ===========================================================================
  // 1. FETCH DATA (LOGIC TO GET PARTICULAR DOCTOR)
  // ===========================================================================
  Future<void> _fetchDoctorData() async {
    User? currentUser = FirebaseAuth.instance.currentUser;
    
    if (currentUser == null) {
        // Handle case where user is not logged in
        setState(() => _isLoading = false);
        return;
    }

    try {
      // Fetch the document matching the logged-in user's EMAIL
      DocumentSnapshot doc = await FirebaseFirestore.instance
          .collection('Doctors') // Ensure this matches your Signup collection name exactly
          .doc(currentUser.email) 
          .get();

      if (doc.exists) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        
        setState(() {
          // 1. Basic Info
          _name = "Dr. ${data['firstName'] ?? ''} ${data['surnameName'] ?? ''}";
          _bio = data['bio'] ?? "Senior Specialist dedicated to patient care.";
          
          // 2. Specializations (Convert List<dynamic> to List<String>)
          if (data['specializations'] != null) {
            _specializations = List<String>.from(data['specializations']);
          } else {
            _specializations = ["General"];
          }

          // 3. Affiliations (Handling the Map list)
          List<dynamic> affiliations = data['affiliations'] ?? [];
          if (affiliations.isNotEmpty) {
             if (affiliations.length > 0) {
               _aff1TitleCtrl.text = affiliations[0]['title'] ?? "";
               _aff1RoleCtrl.text = affiliations[0]['role'] ?? "";
             }
             if (affiliations.length > 1) {
               _aff2TitleCtrl.text = affiliations[1]['title'] ?? "";
               _aff2RoleCtrl.text = affiliations[1]['role'] ?? "";
             }
          } else {
             // Defaults if empty
             _aff1TitleCtrl.text = "Hospital Name";
             _aff1RoleCtrl.text = "Position";
          }

          // 4. Aesthetic Fields (Fallbacks if not in DB yet)
          _qualifications = data['qualifications'] ?? "MBBS, MD"; 
          _exp = data['experience'] ?? "5 Yrs";
          _patients = data['patients'] ?? "100+";
          _rating = (data['rating'] ?? 4.5).toString();
          _image = data['imageUrl'] ?? "https://cdn-icons-png.flaticon.com/512/3135/3135715.png";
          // 5. Populate Text Controllers for Editing
          _bioController.text = _bio;
          _specsController.text = _specializations.join(", ");
          
          _isLoading = false;
        });
      } else {
        print("Doctor profile not found in DB");
        setState(() => _isLoading = false);
      }
    } catch (e) {
      print("Error fetching data: $e");
      setState(() => _isLoading = false);
    }
  }

  // ===========================================================================
  // 2. SAVE DATA (UPDATE FIRESTORE)
  // ===========================================================================
  Future<void> _toggleEdit() async {
    if (_isEditing) {
      // --- SAVE MODE ---
      setState(() => _isSaving = true);

      try {
        User? currentUser = FirebaseAuth.instance.currentUser;
        if (currentUser != null) {
          
          // Prepare Data for Update
          String newBio = _bioController.text.trim();
          List<String> newSpecs = _specsController.text
              .split(',')
              .map((e) => e.trim())
              .where((e) => e.isNotEmpty)
              .toList();
          
          // Create Affiliations List
          List<Map<String, String>> newAffiliations = [
            {'title': _aff1TitleCtrl.text.trim(), 'role': _aff1RoleCtrl.text.trim()},
            {'title': _aff2TitleCtrl.text.trim(), 'role': _aff2RoleCtrl.text.trim()},
          ];

          // Perform Update
          await FirebaseFirestore.instance
              .collection('Doctors')
              .doc(currentUser.email)
              .update({
            'bio': newBio,
            'specializations': newSpecs,
            'affiliations': newAffiliations, // Saving structured data
          });

          // Update UI
          setState(() {
            _bio = newBio;
            _specializations = newSpecs;
            _isEditing = false;
          });

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("Profile Updated Successfully!")),
            );
          }
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Update Failed: $e"), backgroundColor: Colors.red),
          );
        }
      } finally {
        if (mounted) setState(() => _isSaving = false);
      }
    } else {
      // --- ENTER EDIT MODE ---
      setState(() {
        _isEditing = true;
      });
    }
  }

  @override
  void dispose() {
    _bioController.dispose();
    _specsController.dispose();
    _aff1TitleCtrl.dispose();
    _aff1RoleCtrl.dispose();
    _aff2TitleCtrl.dispose();
    _aff2RoleCtrl.dispose();
    super.dispose();
  }

  // --- Logout Logic ---
  Future<void> _handleLogout() async {
    await FirebaseAuth.instance.signOut();
    if (mounted) {
      Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const LoginScreen()), (r) => false);
    }
  }

  // ===========================================================================
  // UI BUILD
  // ===========================================================================

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(backgroundColor: _bgDarkest, body: Center(child: CircularProgressIndicator(color: _primaryBlue)));
    }

    return Scaffold(
      backgroundColor: _bgDarkest,
      body: Stack(
        children: [
          _buildBackgroundGradient(),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  _buildTopNav(context),
                  
                  // Profile Header (Dynamic)
                  _buildProfileHeader(), 
                  const SizedBox(height: 24),
                  
                  // Stats (Dynamic)
                  _buildStatsRow(),
                  const SizedBox(height: 32),
                  
                  // --- Bio Section ---
                  _buildSectionTitle("Professional Bio"),
                  _isEditing 
                      ? _buildEditableTextField(_bioController, maxLines: 4)
                      : _buildBioCard(_bio),
                  
                  const SizedBox(height: 24),
                  
                  // --- Specializations Section ---
                  _buildSectionTitle("Specializations"),
                  _isEditing
                      ? _buildEditableTextField(_specsController, hint: "Separate with commas")
                      : _buildSpecializationChips(_specializations),
                  
                  const SizedBox(height: 24),
                  
                  // --- Affiliations Section ---
                  _buildSectionTitle("Affiliations"),
                  _isEditing 
                      ? Column(
                          children: [
                            _buildEditableAffiliationTile(_aff1TitleCtrl, _aff1RoleCtrl, Icons.local_hospital_rounded),
                            const SizedBox(height: 12),
                            _buildEditableAffiliationTile(_aff2TitleCtrl, _aff2RoleCtrl, Icons.business_rounded),
                          ],
                        )
                      : Column(
                          children: [
                            _buildAffiliationTile(_aff1TitleCtrl.text, _aff1RoleCtrl.text, Icons.local_hospital_rounded),
                            _buildAffiliationTile(_aff2TitleCtrl.text, _aff2RoleCtrl.text, Icons.business_rounded),
                          ],
                        ),

                  const SizedBox(height: 32),
                  _buildLogoutButton(),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
          
          // Saving Indicator Overlay
          if (_isSaving)
            Container(
              color: Colors.black54,
              child: Center(child: CircularProgressIndicator(color: _primaryBlue)),
            )
        ],
      ),
    );
  }

  // --- UPDATED UI WIDGETS TO MATCH DASHBOARD THEME ---

  Widget _buildBackgroundGradient() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _bgDarkest,
            _bgLighter,
            const Color(0xFF172554).withOpacity(0.4),
          ],
        ),
      ),
    );
  }

  Widget _buildTopNav(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: const Icon(Icons.chevron_left_rounded, size: 36, color: Colors.white),
            onPressed: () => Navigator.canPop(context) ? Navigator.pop(context) : null,
          ),
          Text("Profile", style: GoogleFonts.poppins(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600)),
          IconButton(
            icon: Icon(
              _isEditing ? Icons.check_circle_rounded : Icons.edit_rounded, 
              color: _isEditing ? const Color(0xFF10B981) : _accentBlue, // Emerald for save, Accent Blue for edit
              size: 26,
            ),
            onPressed: _toggleEdit,
          ),
        ],
      ),
    );
  }

  Widget _buildProfileHeader() {
    return Column(
      children: [
        Stack(
          alignment: Alignment.bottomRight,
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: _primaryBlue.withOpacity(0.5), width: 2),
                boxShadow: [
                  BoxShadow(color: _primaryBlue.withOpacity(0.2), blurRadius: 30, spreadRadius: 5)
                ],
              ),
              child: CircleAvatar(
                radius: 65, 
                backgroundColor: const Color(0xFF1E293B),
                backgroundImage: _image.isNotEmpty && _image.startsWith('http') ? NetworkImage(_image) : null,
                onBackgroundImageError: (exception, stackTrace) {
                  debugPrint("Image failed to load: $exception"); // Logs the error but doesn't crash the app
                  
                  // Optional: You could setState here to switch to a local asset image if the network fails entirely
                },
                child: (!_image.startsWith('http')) 
                    ? Text(_name.length > 4 ? _name[4] : "D", style: GoogleFonts.poppins(fontSize: 40, color: _accentBlue)) 
                    : null,
              ),
            ),
            Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(color: _bgDarkest, shape: BoxShape.circle),
              child: Icon(Icons.verified_rounded, color: _primaryBlue, size: 30),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Text(
          _name, 
          style: GoogleFonts.poppins(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold), 
          textAlign: TextAlign.center
        ),
        const SizedBox(height: 6),
        Text(
          _qualifications, 
          style: GoogleFonts.poppins(color: _accentBlue, fontSize: 14, fontWeight: FontWeight.w500)
        ),
      ],
    );
  }

  Widget _buildStatsRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _statItem(_patients, "Patients"),
        _statItem(_exp, "Experience"),
        _statItem("$_rating ★", "Rating"),
      ],
    );
  }

  Widget _statItem(String value, String label) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 6),
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.04),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _glassBorder, width: 1.2),
        ),
        child: Column(
          children: [
            Text(value, style: GoogleFonts.poppins(color: _primaryBlue, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(label, style: GoogleFonts.poppins(color: Colors.white.withOpacity(0.6), fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _buildBioCard(String bio) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.04),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _glassBorder, width: 1.2),
      ),
      child: Text(
        bio, 
        style: GoogleFonts.poppins(color: Colors.white.withOpacity(0.8), fontSize: 14, height: 1.6)
      ),
    );
  }

  Widget _buildEditableTextField(TextEditingController controller, {int maxLines = 1, String? hint}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.2),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _primaryBlue.withOpacity(0.6)),
      ),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        style: GoogleFonts.poppins(color: Colors.white),
        decoration: InputDecoration(
          border: InputBorder.none,
          hintText: hint,
          hintStyle: GoogleFonts.poppins(color: Colors.white.withOpacity(0.4)),
        ),
      ),
    );
  }

  Widget _buildSpecializationChips(List<String> specs) {
    return Container(
      width: double.infinity,
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        children: specs.map((s) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: _primaryBlue.withOpacity(0.15),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: _primaryBlue.withOpacity(0.3)),
          ),
          child: Text(
            s, 
            style: GoogleFonts.poppins(color: _accentBlue, fontSize: 12, fontWeight: FontWeight.w600)
          ),
        )).toList(),
      ),
    );
  }

  Widget _buildEditableAffiliationTile(TextEditingController titleCtrl, TextEditingController roleCtrl, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.2),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _primaryBlue.withOpacity(0.6)),
      ),
      child: Row(
        children: [
          Icon(icon, color: _accentBlue, size: 24),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              children: [
                TextField(
                  controller: titleCtrl,
                  style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.bold),
                  decoration: InputDecoration(
                    isDense: true, 
                    contentPadding: EdgeInsets.zero, 
                    border: InputBorder.none, 
                    hintText: "Hospital Name", 
                    hintStyle: GoogleFonts.poppins(color: Colors.white.withOpacity(0.4))
                  ),
                ),
                const Divider(color: Colors.white12, height: 16),
                TextField(
                  controller: roleCtrl,
                  style: GoogleFonts.poppins(color: Colors.white.withOpacity(0.7), fontSize: 13),
                  decoration: InputDecoration(
                    isDense: true, 
                    contentPadding: EdgeInsets.zero, 
                    border: InputBorder.none, 
                    hintText: "Role / Position", 
                    hintStyle: GoogleFonts.poppins(color: Colors.white.withOpacity(0.4))
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAffiliationTile(String title, String subtitle, IconData icon) {
    if (title.isEmpty) return const SizedBox.shrink(); // Don't show empty tiles
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.04),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _glassBorder, width: 1.2),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _primaryBlue.withOpacity(0.15), 
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _primaryBlue.withOpacity(0.3))
            ),
            child: Icon(icon, color: _accentBlue, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title, 
                  style: GoogleFonts.poppins(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600)
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle, 
                  style: GoogleFonts.poppins(color: Colors.white.withOpacity(0.6), fontSize: 13)
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Align(
        alignment: Alignment.centerLeft, 
        child: Text(
          title, 
          style: GoogleFonts.poppins(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600)
        )
      ),
    );
  }

  Widget _buildLogoutButton() {
    return Container(
      width: double.infinity,
      height: 56,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(color: _dangerColor.withOpacity(0.2), blurRadius: 15, offset: const Offset(0, 4))
        ],
        gradient: LinearGradient(
          colors: [_dangerColor, const Color(0xFFB91C1C)], // Modern red gradient
        ),
      ),
      child: ElevatedButton(
        onPressed: _handleLogout,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        ),
        child: Text(
          "Log Out", 
          style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 16, letterSpacing: 0.5)
        ),
      ),
    );
  }
}