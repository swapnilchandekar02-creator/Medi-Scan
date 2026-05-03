
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart'; // Import Shared Preferences
import 'package:medi_scan/view/loginScreen.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();

  // Controllers
  final TextEditingController firstNameController = TextEditingController();
  final TextEditingController surnameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController usernameController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController ageController = TextEditingController();

  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // State
  bool _isPasswordVisible = false;
  bool _isLoading = false; // To show loading indicator
  String _selectedGender = 'Male';
  String _selectedBloodGroup = 'O+';
  String _selectedSignupType = 'Users'; // Default type

  // Styles
  final Color _accentColor = const Color(0xFF00BFFF);
  final Color _inputFillColor = const Color(0xFF161D2B);
  final Color _textColorSecondary = const Color(0xFF8A95A5);

  @override
  void dispose() {
    firstNameController.dispose();
    surnameController.dispose();
    emailController.dispose();
    usernameController.dispose();
    passwordController.dispose();
    phoneController.dispose();
    ageController.dispose();
    super.dispose();
  }

  Future<void> _handleSignUp() async {
    if (_formKey.currentState!.validate()) {
      FocusScope.of(context).unfocus();

      String emailId = emailController.text.trim();
      String phone = phoneController.text.trim();

      // Basic Validation
      if (!emailId.endsWith("@gmail.com")) {
        CustomSnackbar.show(context, "Please use a valid Gmail address.", isError: true);
        return;
      }
      if (phone.length != 10 || int.tryParse(phone) == null) {
        CustomSnackbar.show(context, "Enter a valid 10-digit mobile number.", isError: true);
        return;
      }

      _isLoading = true;

      try {
        // 1. Create User in Firebase Auth
        print("Step 1: Creating Auth User...");
        UserCredential userCredentialObj = await _firebaseAuth.createUserWithEmailAndPassword(
          email: emailId, 
          password: passwordController.text
        );

        String uid = userCredentialObj.user!.uid;
        print("Step 1 Success. UID: $uid");

        // 2. Prepare Data Object
        Map<String, dynamic> dataObj = {
          "firstName": firstNameController.text.trim(),
          "surnameName": surnameController.text.trim(),
          "userEmail": emailId,
          "userNumber": phone,
          "age": ageController.text.trim(),
          "gender": _selectedGender,
          "bloodGroup": _selectedBloodGroup,
          "createdAt": FieldValue.serverTimestamp(),
        };

        // 3. Save to Firestore
        print("Step 3: Saving to Firestore...");
        await _firestore.collection(_selectedSignupType.trim()).doc(emailId).set(dataObj);
        print("Step 3 Success.");

        // 4. Save to Shared Preferences (Local Storage)
        print("Step 4: Saving to SharedPrefs...");
        SharedPreferences prefs = await SharedPreferences.getInstance();
        await prefs.setString('uid', uid);
        await prefs.setString('userType', _selectedSignupType);
        await prefs.setString('userName', firstNameController.text.trim());
        await prefs.setBool('isLoggedIn', true);
        print("Step 4 Success.");

        // 5. Navigate
        if (mounted) {
          // STOP loading before navigating
          setState(() => _isLoading = false); 
          
          CustomSnackbar.show(context, "Account Created Successfully!", isError: false);
          
          print("Step 5: Navigating to Login...");
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (context) => const LoginScreen()),
            (route) => false, 
          );
        }

      } on FirebaseAuthException catch (e) {
        print("Auth Error: ${e.code}"); // See error in console
        String errorMessage = "An error occurred";
        if (e.code == 'weak-password') {
          errorMessage = 'The password provided is too weak.';
        } else if (e.code == 'email-already-in-use') {
          errorMessage = 'The account already exists for that email.';
        }
        if (mounted) {
          setState(() => _isLoading = false);
          CustomSnackbar.show(context, errorMessage, isError: true);
        }
      } catch (e) {
        print("General Error: $e"); // THIS IS LIKELY WHERE YOUR ERROR IS
        if (mounted) {
          setState(() => _isLoading = false);
          CustomSnackbar.show(context, "Error: $e", isError: true);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // appBar: AppBar(
      //   backgroundColor: Colors.transparent,
      //   elevation: 0,
      //   // leading: IconButton(
      //   //   icon: const Icon(Icons.arrow_back_ios_new, size: 20),
      //   //   onPressed: () {
      //   //     if (Navigator.canPop(context)) {
      //   //       Navigator.pop(context);
      //   //     }
      //   //   },
      //   // ),
      //   centerTitle: true,
      //   title: Text(
      //     "Create Account",
      //     style: GoogleFonts.manrope(fontWeight: FontWeight.w600, fontSize: 20),
      //   ),
      // ),
      
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 10),
              Text(
                "Create Account",
              style: GoogleFonts.manrope(fontWeight: FontWeight.w600, fontSize: 20),
              ),              
              Text(
                "Join MediScan",
                style: GoogleFonts.manrope(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white),
              ),
              const SizedBox(height: 8),
              Text(
                "Complete your medical profile to start AI-powered diagnostics and health monitoring.",
                style: TextStyle(fontSize: 14, color: _textColorSecondary, height: 1.5),
              ),
              const SizedBox(height: 30),

              // --- First Name & Surname ---
              Row(
                children: [
                  Expanded(child: _buildTextField(label: "FIRST NAME", controller: firstNameController, hint: "John")),
                  const SizedBox(width: 16),
                  Expanded(child: _buildTextField(label: "SURNAME", controller: surnameController, hint: "Doe")),
                ],
              ),
              const SizedBox(height: 20),

              // --- Email ---
              _buildTextField(
                label: "EMAIL ADDRESS", 
                controller: emailController, 
                hint: "name@example.com", 
                suffixIcon: Icons.email_outlined,
                inputType: TextInputType.emailAddress
              ),
              const SizedBox(height: 20),

              // --- Username & Password ---
              Row(
                children: [
                  Expanded(child: _buildTextField(label: "USERNAME", controller: usernameController, hint: "johndoe88")),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildTextField(
                      label: "PASSWORD",
                      controller: passwordController,
                      hint: "••••••••",
                      isPassword: true,
                      isPasswordVisible: _isPasswordVisible,
                      onVisibilityToggle: () => setState(() => _isPasswordVisible = !_isPasswordVisible),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // --- Phone ---
              _buildTextField(
                label: "PHONE NUMBER", 
                controller: phoneController, 
                hint: "+1 (555) 000-0000", 
                suffixIcon: Icons.phone_outlined, 
                inputType: TextInputType.phone
              ),
              const SizedBox(height: 20),

              // --- Age ---
              _buildTextField(
                label: "AGE", 
                controller: ageController, 
                hint: "YEARS", 
                suffixIcon: Icons.date_range, 
                inputType: TextInputType.datetime
              ),
              const SizedBox(height: 25),

              // --- Gender ---
              _buildLabel("GENDER IDENTIFICATION"),
              const SizedBox(height: 10),
              Row(
                children: [
                  _buildGenderChip("Male"),
                  const SizedBox(width: 12),
                  _buildGenderChip("Female"),
                  const SizedBox(width: 12),
                  _buildGenderChip("Other"),
                ],
              ),
              const SizedBox(height: 25),

              // --- Blood Group ---
              _buildLabel("BLOOD GROUP"),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildBloodGroupChip("A+"),
                    _buildBloodGroupChip("A-"),
                    _buildBloodGroupChip("B+"),
                    _buildBloodGroupChip("B-"),
                    _buildBloodGroupChip("O+"),
                    _buildBloodGroupChip("O-"),
                  ],
                ),
              ),
              const SizedBox(height: 25),

              // --- NEW SECTION: Account Type ---
              _buildLabel("CHOOSE ROLE"),
              const SizedBox(height: 10),
              Row(
                children: [
                  _buildSignupTypeChip("Users", Icons.person_outline),
                  const SizedBox(width: 12),
                  _buildSignupTypeChip("Doctors", FontAwesomeIcons.stethoscope),
                  const SizedBox(width: 12),
                  _buildSignupTypeChip("Pathologists", Icons.analytics_outlined),
                ],
              ),

              const SizedBox(height: 30),

              // --- Create Account Button ---
              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _handleSignUp,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _accentColor,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                    elevation: 5,
                    shadowColor: _accentColor.withOpacity(0.4),
                  ),
                  child: _isLoading 
                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) 
                    : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                      Text(
                        "Create Account", 
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)
                      ),
                      SizedBox(width: 8),
                      Icon(Icons.rocket_launch, color: Colors.white, size: 20),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // --- Footer: Navigate to Log in ---
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text("Already have an account? ", style: TextStyle(color: Colors.grey)),
                  GestureDetector(
                    onTap: () {
                      Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const LoginScreen()),
                        );
                    },
                    child: Text("Log in", style: TextStyle(color: _accentColor, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  // --- Helpers ---
  
  Widget _buildLabel(String text) {
    return Text(text, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 0.5, color: Colors.white70));
  }

  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    required String hint,
    IconData? suffixIcon,
    bool isPassword = false,
    bool isPasswordVisible = false,
    VoidCallback? onVisibilityToggle,
    TextInputType inputType = TextInputType.text,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel(label),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: _inputFillColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white10),
          ),
          child: TextFormField(
            controller: controller,
            obscureText: isPassword && !isPasswordVisible,
            keyboardType: inputType,
            style: const TextStyle(color: Colors.white),
            validator: (value) {
               if (value == null || value.isEmpty) {
                 return 'Required'; // Shortened for cleaner UI
               }
               return null;
            },
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: TextStyle(color: Colors.grey.shade700),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              suffixIcon: isPassword
                  ? IconButton(
                      icon: Icon(isPasswordVisible ? Icons.visibility_outlined : Icons.visibility_off_outlined, color: Colors.grey, size: 20),
                      onPressed: onVisibilityToggle,
                    )
                  : suffixIcon != null ? Icon(suffixIcon, color: Colors.grey, size: 20) : null,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildGenderChip(String gender) {
    bool isSelected = _selectedGender == gender;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedGender = gender),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: _inputFillColor,
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: isSelected ? _accentColor : Colors.white10, width: isSelected ? 1.5 : 1),
          ),
          alignment: Alignment.center,
          child: Text(gender, style: TextStyle(color: isSelected ? _accentColor : Colors.grey, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
        ),
      ),
    );
  }

  // Helper for Signup Type (New)
  Widget _buildSignupTypeChip(String type, IconData icon) {
    bool isSelected = _selectedSignupType == type;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedSignupType = type),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: isSelected ? _accentColor.withOpacity(0.15) : _inputFillColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: isSelected ? _accentColor : Colors.white10, width: isSelected ? 1.5 : 1),
          ),
          child: Column(
            children: [
              Icon(icon, color: isSelected ? _accentColor : Colors.grey, size: 20),
              const SizedBox(height: 5),
              Text(
                type, 
                style: TextStyle(
                  color: isSelected ? _accentColor : Colors.grey, 
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  fontSize: 12
                )
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBloodGroupChip(String group) {
    bool isSelected = _selectedBloodGroup == group;
    return GestureDetector(
      onTap: () => setState(() => _selectedBloodGroup = group),
      child: Container(
        margin: const EdgeInsets.only(right: 12),
        width: 55,
        height: 55,
        decoration: BoxDecoration(
          color: _inputFillColor,
          shape: BoxShape.circle,
          border: Border.all(color: isSelected ? _accentColor : Colors.white10, width: isSelected ? 1.5 : 1),
        ),
        alignment: Alignment.center,
        child: Text(group, style: TextStyle(color: isSelected ? _accentColor : Colors.grey, fontWeight: FontWeight.bold, fontSize: 16)),
      ),
    );
  }
}

// --- Custom Aesthetic Snackbar Class ---
class CustomSnackbar {
  static void show(BuildContext context, String message, {bool isError = false}) {
    final snackBar = SnackBar(
      elevation: 0,
      behavior: SnackBarBehavior.floating,
      backgroundColor: Colors.transparent,
      content: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
        decoration: BoxDecoration(
          color: isError ? const Color(0xFF3B1D1D) : const Color(0xFF1D3B25), // Dark Red or Dark Green bg
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isError ? Colors.redAccent : Colors.greenAccent,
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.3),
              blurRadius: 10,
              offset: const Offset(0, 4),
            )
          ]
        ),
        child: Row(
          children: [
            Icon(
              isError ? Icons.error_outline : Icons.check_circle_outline,
              color: isError ? Colors.redAccent : Colors.greenAccent,
              size: 24,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(snackBar);
  }
}

