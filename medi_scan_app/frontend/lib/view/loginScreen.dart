import 'package:cloud_firestore/cloud_firestore.dart'; // Import Firestore
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:medi_scan/view/doctorDashboard.dart';
import 'package:medi_scan/view/homeScreen.dart';
import 'package:medi_scan/view/pathologistDashboard.dart';
import 'package:medi_scan/view/signupScreen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // --- Controllers ---
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  // --- State Variables ---
  int _selectedRoleIndex = 0; // 0: User, 1: Doctor, 2: Pathologist
  bool _isPasswordVisible = false;
  bool _isLoading = false;

  // --- Theme Colors ---
  final Color _backgroundColor = const Color(0xFF0B1015);
  final Color _cardColor = const Color(0xFF13181E);
  final Color _primaryBlue = const Color(0xFF2563EB);
  final Color _selectedBorderColor = const Color(0xFF3B82F6);
  final Color _textColorSecondary = const Color(0xFF94A3B8);

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // ===========================================================================
  // SECTION: AUTHENTICATION & NAVIGATION LOGIC
  // ===========================================================================

  // Helper to match the EXACT collection names used in SignUpScreen
  String _getCollectionNameFromIndex(int index) {
    switch (index) {
      case 0: return "Users";
      case 1: return "Doctors";
      case 2: return "Pathologists"; // Matching the spelling from your SignUp code
      default: return "Users";
    }
  }

  Future<void> _handleSignIn() async {
    setState(() => _isLoading = true);

    final String email = _emailController.text.trim();
    final String password = _passwordController.text.trim();

    // 1. Basic Validation
    if (email.isEmpty || password.isEmpty) {
      _showErrorSnackbar("Please fill in all fields");
      setState(() => _isLoading = false);
      return;
    }

    try {
      // 2. Firebase Authentication (Check Email/Pass)
      // This checks if the account exists globally in Firebase
      await FirebaseAuth.instance.signInWithEmailAndPassword(email: email, password: password);
      
      // 3. ROLE VERIFICATION (The Critical Step)
      // We check if this email exists in the specifically selected collection
      String collectionToCheck = _getCollectionNameFromIndex(_selectedRoleIndex);
      
      // Note: In your SignUp code, you used .doc(emailId), so we query by .doc(email)
      DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection(collectionToCheck)
          .doc(email)
          .get();

      if (!userDoc.exists) {
        // --- ACCESS DENIED ---
        // The credentials are correct, BUT they selected the wrong role card.
        await FirebaseAuth.instance.signOut(); // Log them out immediately
        throw FirebaseAuthException(
          code: 'wrong-role', 
          message: 'Access Denied: You are not registered as a ${_getRoleName(_selectedRoleIndex)}.'
        );
      }

      // --- ACCESS GRANTED ---

      // 4. Shared Preferences (Save Role)
      SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setInt('userRole', _selectedRoleIndex);
      await prefs.setBool('isLoggedIn', true); // Helpful for Splash Screen
      await prefs.setString('uid', FirebaseAuth.instance.currentUser!.uid);

      print("Logged in successfully as: ${_getRoleName(_selectedRoleIndex)}");

      // 5. Navigate based on Role
      if (mounted) {
        Widget nextScreen = const HomeScreen(); 
        
        switch (_selectedRoleIndex) {
          case 0:
            nextScreen = HomeScreen();
            break;
          case 1:
            nextScreen = DoctorDashboard();
            break;
          case 2:
            nextScreen = Pathologistdashboard();
            break;
        }

        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => nextScreen),
          (route) => false, 
        );
      }

    } on FirebaseAuthException catch (e) {
      String message = "Login Failed";
      if (e.code == 'user-not-found') {
        message = "No user found for that email.";
      } else if (e.code == 'wrong-password') {
        message = "Wrong password provided.";
      } else if (e.code == 'wrong-role') {
        message = e.message ?? "Role mismatch.";
      } else {
        message = e.message ?? "An error occurred.";
      }
      _showErrorSnackbar(message);
    } catch (e) {
      _showErrorSnackbar("Error: ${e.toString()}");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showErrorSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(color: Colors.white)),
        backgroundColor: Colors.redAccent,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  String _getRoleName(int index) {
    switch (index) {
      case 0: return "User";
      case 1: return "Doctor";
      case 2: return "Pathologist";
      default: return "User";
    }
  }

  // ===========================================================================
  // SECTION: UI BUILD
  // ===========================================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // --- Header ---
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const SizedBox(width: 40),
                ],
              ),
              const SizedBox(height: 30),

              // --- Logo ---
              Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: _cardColor, borderRadius: BorderRadius.circular(8)),
                  child: Image.asset("assets/images/logo.png", height: 80, width: 80,)
                ),
              const SizedBox(height: 20),
              Text("MediScan", style: GoogleFonts.manrope(color: Colors.white, fontSize: 30, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text("Empowering diagnostics through AI", style: TextStyle(color: _textColorSecondary, fontSize: 14)),
              const SizedBox(height: 40),

              // --- Role Selection ---
              Align(
                alignment: Alignment.centerLeft,
                child: const Text("Choose Your Role", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
              ),
              const SizedBox(height: 15),
              Row(
                children: [
                  Expanded(child: _buildRoleCard(0, "USER", Icons.person)),
                  const SizedBox(width: 12),
                  Expanded(child: _buildRoleCard(1, "DOCTOR", FontAwesomeIcons.stethoscope)),
                  const SizedBox(width: 12),
                  Expanded(child: _buildRoleCard(2, "PATHOLOGIST", Icons.analytics_outlined)),
                ],
              ),
              const SizedBox(height: 30),

              // --- Inputs ---
              _buildLabel("Email / Hospital ID"),
              const SizedBox(height: 10),
              _buildTextField(controller: _emailController, hint: "name@.com", icon: Icons.email_outlined),
              const SizedBox(height: 20),

              _buildLabel("Security Password"),
              const SizedBox(height: 10),
              _buildTextField(controller: _passwordController, hint: "••••••••••••", icon: Icons.lock_outline, isPassword: true),
              
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () {},
                  child: const Text("Forgot password?", style: TextStyle(color: Color(0xFF3B82F6))),
                ),
              ),
              const SizedBox(height: 20),

              // --- Log in Button ---
              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _handleSignIn,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primaryBlue,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 5,
                    shadowColor: _primaryBlue.withOpacity(0.5),
                  ),
                  child: _isLoading 
                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text("Log in", style: GoogleFonts.manrope(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
                          const SizedBox(width: 8),
                          const Icon(Icons.chevron_right_rounded, size: 35, color: Colors.white),
                        ],
                      ),
                ),
              ),
              const SizedBox(height: 30),

              // --- Social & Footer ---
              Row(
                children: [
                  Expanded(child: Divider(color: Colors.grey.shade800)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Text("OR CONTINUE WITH", style: TextStyle(color: Colors.grey.shade600, fontSize: 11, fontWeight: FontWeight.bold)),
                  ),
                  Expanded(child: Divider(color: Colors.grey.shade800)),
                ],
              ),
              const SizedBox(height: 25),
              Row(
                children: [
                  Expanded(child: _buildSocialButton("Google", Icons.g_mobiledata)),
                  const SizedBox(width: 15),
                  Expanded(child: _buildSocialButton("Apple ID", Icons.apple)),
                ],
              ),
              const SizedBox(height: 30),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text("New to MediScan? ", style: TextStyle(color: _textColorSecondary)),
                  GestureDetector(
                    onTap: () {
                      Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => SignUpScreen()),
                        );
                    }, // Navigate to SignUp
                    child: const Text("Create Account", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  // --- Helpers ---
  Widget _buildRoleCard(int index, String label, IconData icon) {
    bool isSelected = _selectedRoleIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _selectedRoleIndex = index),
      child: Container(
        height: 100,
        decoration: BoxDecoration(
          color: _cardColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isSelected ? _selectedBorderColor : Colors.white10, width: isSelected ? 2 : 1),
          boxShadow: isSelected ? [BoxShadow(color: _selectedBorderColor.withOpacity(0.2), blurRadius: 8, offset: const Offset(0, 4))] : [],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: isSelected ? _selectedBorderColor : Colors.grey, size: 28),
            const SizedBox(height: 10),
            Text(label, style: TextStyle(color: isSelected ? Colors.white : Colors.grey, fontSize: 12, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Widget _buildLabel(String text) => Align(alignment: Alignment.centerLeft, child: Text(text, style: TextStyle(color: Colors.grey.shade400, fontSize: 13)));

  Widget _buildTextField({required TextEditingController controller, required String hint, required IconData icon, bool isPassword = false}) {
    return Container(
      decoration: BoxDecoration(color: _cardColor, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white10)),
      child: TextField(
        controller: controller,
        obscureText: isPassword && !_isPasswordVisible,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: Colors.grey.shade700),
          prefixIcon: Icon(icon, color: Colors.grey.shade600, size: 20),
          suffixIcon: isPassword ? IconButton(icon: Icon(_isPasswordVisible ? Icons.visibility : Icons.visibility_off, color: Colors.grey.shade600, size: 20), onPressed: () => setState(() => _isPasswordVisible = !_isPasswordVisible)) : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 16),
        ),
      ),
    );
  }

  Widget _buildSocialButton(String text, IconData icon) {
    return Container(
      height: 50,
      decoration: BoxDecoration(color: Colors.transparent, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white24)),
      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(icon, color: Colors.white, size: 20), const SizedBox(width: 10), Text(text, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500))]),
    );
  }
}