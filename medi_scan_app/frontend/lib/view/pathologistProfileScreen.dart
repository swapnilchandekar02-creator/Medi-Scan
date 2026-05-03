import 'dart:io'; // Import for File
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart'; // Import Image Picker
import 'package:medi_scan/view/loginScreen.dart';

class Pathologyprofilescreen extends StatefulWidget {
  const Pathologyprofilescreen({super.key});

  @override
  State<Pathologyprofilescreen> createState() => _PathologyprofilescreenState();
}

class _PathologyprofilescreenState extends State<Pathologyprofilescreen> {
  // --- Theme Colors ---
  final Color _bgDark = const Color(0xFF071414);
  final Color _accentCyan = const Color(0xFF4EE2FF);
  final Color _glassBorder = const Color(0xFF263333);

  // --- State Variables ---
  bool _isEditing = false;
  bool _isLoading = true;
  bool _isSaving = false;

  // --- Data Variables ---
  String _firstName = "";
  String _surname = "";
  String _status = "CERTIFIED LABORATORY";
  String _rating = "0.0";
  String _reviews = "0";
  String _dailyCapacity = "0";
  String _totalTests = "0";
  String _operatingHours = "";
  String _phone = "";
  String _address = "";
  String _imageUrl = ""; 
  File? _pickedImage; // Variable to hold the picked image locally

  List<dynamic> _equipment = [];
  List<dynamic> _accreditations = [];

  // --- Controllers ---
  late TextEditingController _nameController; // Now combined name
  late TextEditingController _hoursController;
  late TextEditingController _phoneController;
  late TextEditingController _addressController;
  
  // Controllers for Equipment (List of Map Controllers)
  List<TextEditingController> _equipmentNameControllers = [];
  List<TextEditingController> _equipmentTypeControllers = []; // Added Type Controller

  @override
  void initState() {
    super.initState();
    _initializeControllers();
    _fetchLabData();
  }

  void _initializeControllers() {
    _nameController = TextEditingController();
    _hoursController = TextEditingController();
    _phoneController = TextEditingController();
    _addressController = TextEditingController();
  }

  // --- 1. FETCH DATA FROM FIREBASE ---
  Future<void> _fetchLabData() async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      DocumentSnapshot doc = await FirebaseFirestore.instance
          .collection('Pathologists')
          .doc(user.email)
          .get();

      if (doc.exists) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        
        setState(() {
          _firstName = data['firstName'] ?? "Lab";
          _surname = data['surnameName'] ?? "Name";
          _operatingHours = data['operatingHours'] ?? "09:00 AM - 09:00 PM";
          _phone = data['phone'] ?? "+91 0000000000";
          _address = data['address'] ?? "Add your location";
          _imageUrl = data['logoUrl'] ?? "IMAGE_URL";
          
          // Stats
          _rating = (data['rating'] ?? 4.9).toString();
          _reviews = (data['reviews'] ?? 120).toString();
          _dailyCapacity = (data['dailyCapacity'] ?? 500).toString();
          _totalTests = (data['totalTests'] ?? "12k").toString();
          
          _equipment = data['equipment'] ?? [];
          _accreditations = data['accreditations'] ?? ["ISO 15189", "NABL"];

          // Populate Controllers
          _nameController.text = "$_firstName $_surname"; // Combine Name
          _hoursController.text = _operatingHours;
          _phoneController.text = _phone;
          _addressController.text = _address;

          // Populate Equipment Controllers
          _equipmentNameControllers.clear();
          _equipmentTypeControllers.clear();
          for (var item in _equipment) {
            _equipmentNameControllers.add(TextEditingController(text: item['name']));
            _equipmentTypeControllers.add(TextEditingController(text: item['type'] ?? "Device"));
          }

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

  // --- IMAGE PICKER LOGIC ---
  Future<void> _pickImage() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);

    if (image != null) {
      setState(() {
        _pickedImage = File(image.path);
      });
    }
  }

  // --- ADD EQUIPMENT LOGIC ---
  void _addEquipmentField() {
    setState(() {
      _equipment.add({'name': '', 'type': '', 'spec': ''});
      _equipmentNameControllers.add(TextEditingController());
      _equipmentTypeControllers.add(TextEditingController());
    });
  }

  // --- REMOVE EQUIPMENT LOGIC ---
  void _removeEquipmentField(int index) {
    setState(() {
      _equipment.removeAt(index);
      _equipmentNameControllers[index].dispose();
      _equipmentTypeControllers[index].dispose();
      _equipmentNameControllers.removeAt(index);
      _equipmentTypeControllers.removeAt(index);
    });
  }

  // --- 2. SAVE DATA TO FIREBASE ---
  Future<void> _toggleEdit() async {
    if (_isEditing) {
      // --- SAVE MODE ---
      setState(() => _isSaving = true);
      
      try {
        User? user = FirebaseAuth.instance.currentUser;
        if (user != null) {
          
          // Split Name back to First/Sur (Simple split by space)
          List<String> nameParts = _nameController.text.trim().split(" ");
          String newFirst = nameParts.isNotEmpty ? nameParts.first : _firstName;
          String newSur = nameParts.length > 1 ? nameParts.sublist(1).join(" ") : _surname;

          // Reconstruct Equipment List
          List<Map<String, dynamic>> updatedEquipment = [];
          for (int i = 0; i < _equipmentNameControllers.length; i++) {
            if (_equipmentNameControllers[i].text.isNotEmpty) {
              updatedEquipment.add({
                'name': _equipmentNameControllers[i].text,
                'type': _equipmentTypeControllers[i].text.isNotEmpty ? _equipmentTypeControllers[i].text : "DEVICE",
                'spec': "Standard", // Default spec if not editable
              });
            }
          }

          // TODO: Add logic here to upload `_pickedImage` to Firebase Storage and get URL if `_pickedImage` is not null.

          // Update Firestore
          await FirebaseFirestore.instance.collection('Pathologists').doc(user.email).update({
            'firstName': newFirst,
            'surnameName': newSur,
            'operatingHours': _hoursController.text.trim(),
            'phone': _phoneController.text.trim(),
            'address': _addressController.text.trim(),
            'equipment': updatedEquipment,
            // 'logoUrl': uploadedImageUrl // Update this if you implement storage
          });

          setState(() {
            _firstName = newFirst;
            _surname = newSur;
            _operatingHours = _hoursController.text;
            _phone = _phoneController.text;
            _address = _addressController.text;
            _equipment = updatedEquipment;
            _isEditing = false;
          });

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Profile Updated Successfully!"), backgroundColor: Colors.green));
          }
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error updating: $e"), backgroundColor: Colors.red));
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
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(backgroundColor: _bgDark, body: Center(child: CircularProgressIndicator(color: _accentCyan)));
    }

    return Scaffold(
      backgroundColor: _bgDark,
      body: Stack(
        children: [
          _buildMeshBackground(),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  _buildTopNav(context),
                  _buildProfileHeader(),
                  const SizedBox(height: 30),
                  _buildStatsRow(),
                  const SizedBox(height: 30),
                  _buildSectionTitle("LAB INFORMATION", Icons.info_outline),
                  _buildInfoCard(),
                  const SizedBox(height: 30),
                  
                  // Equipment Header with Add Button
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text("AVAILABLE EQUIPMENT", style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
                      if (_isEditing)
                        IconButton(
                          onPressed: _addEquipmentField,
                          icon: Icon(Icons.add_circle, color: _accentCyan),
                          tooltip: "Add Equipment",
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _buildEquipmentList(), 
                  
                  const SizedBox(height: 30),
                  _buildSectionTitle("ACCREDITATIONS", null),
                  _buildAccreditationGrid(_accreditations),
                  const SizedBox(height: 30),
                  _buildSettingsList(context),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
          if (_isSaving)
            Container(
              color: Colors.black54,
              child: Center(child: CircularProgressIndicator(color: _accentCyan)),
            ),
        ],
      ),
    );
  }

  // --- WIDGETS ---

  Widget _buildMeshBackground() {
    return Container(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(0.5, -0.7),
          radius: 1.5,
          colors: [Color(0xFF0F2626), Color(0xFF071414)],
        ),
      ),
    );
  }

  Widget _buildTopNav(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: const Icon(Icons.chevron_left_rounded, size: 40, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
          Text("Pathology Profile", style: GoogleFonts.manrope(color: Colors.white, fontSize: 21, fontWeight: FontWeight.bold)),
          IconButton(
            icon: Icon(
              _isEditing ? Icons.check_circle : Icons.edit, 
              color: _isEditing ? Colors.greenAccent : Colors.white,
              size: 28,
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
            GestureDetector(
              // Allow image picking only in Edit mode
              onTap: _isEditing ? _pickImage : null, 
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: _accentCyan.withOpacity(0.15), blurRadius: 40, spreadRadius: 5)],
                ),
                child: CircleAvatar(
                  radius: 65,
                  backgroundColor: Colors.grey[900],
                  // Display Picked Image -> OR -> Network Image
                  backgroundImage: _pickedImage != null 
                      ? FileImage(_pickedImage!) as ImageProvider
                      : NetworkImage(_imageUrl),
                ),
              ),
            ),
            if (_isEditing)
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(color: _accentCyan, shape: BoxShape.circle),
                child: const Icon(Icons.camera_alt, color: Colors.black, size: 20),
              )
            else
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(color: _bgDark, shape: BoxShape.circle),
                child: Icon(Icons.verified, color: _accentCyan, size: 26),
              ),
          ],
        ),
        const SizedBox(height: 20),
        
        if (_isEditing)
          _buildEditableField(_nameController, "Lab Name", isHeader: true)
        else
          Text("$_firstName $_surname", style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
        
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(color: const Color(0xFF1E3A8A).withOpacity(0.3), borderRadius: BorderRadius.circular(20)),
          child: Text(_status, style: const TextStyle(color: Color(0xFF60A5FA), fontSize: 11, fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }

  Widget _buildStatsRow() {
    return Row(
      children: [
        _statCard("DAILY CAPACITY", _dailyCapacity, "Scans / Day", Icons.bar_chart),
        const SizedBox(width: 16),
        _statCard("TOTAL TESTS", _totalTests, "All time", Icons.biotech_outlined),
      ],
    );
  }

  Widget _statCard(String title, String val, String sub, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.03),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _glassBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(title, style: const TextStyle(color: Colors.grey, fontSize: 10, fontWeight: FontWeight.bold)),
                Icon(icon, color: Colors.white24, size: 18),
              ],
            ),
            const SizedBox(height: 8),
            Text(val, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
            Text(sub, style: TextStyle(color: _accentCyan, fontSize: 11)),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.03),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _glassBorder),
      ),
      child: Column(
        children: [
          _isEditing 
            ? _buildEditableField(_hoursController, "Operating Hours", icon: Icons.access_time)
            : _infoTile(Icons.access_time, "OPERATING HOURS", _operatingHours, "Open Now", isHighlight: true),
          
          const Divider(color: Colors.white10, height: 24),
          
          _isEditing 
            ? _buildEditableField(_phoneController, "Contact Number", icon: Icons.phone_outlined)
            : _infoTile(Icons.phone_outlined, "CONTACT NUMBER", _phone, "Call", isAction: true),
          
          const Divider(color: Colors.white10, height: 24),
          
          _isEditing 
            ? _buildEditableField(_addressController, "Location", icon: Icons.location_on_outlined, maxLines: 2)
            : _infoTile(Icons.location_on_outlined, "LOCATION", _address, "Map", isAction: true),
        ],
      ),
    );
  }

  Widget _buildEditableField(TextEditingController ctrl, String hint, {IconData? icon, int maxLines = 1, bool isHeader = false}) {
    return Row(
      children: [
        if (icon != null) ...[
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: _accentCyan, size: 22),
          ),
          const SizedBox(width: 16),
        ],
        Expanded(
          child: TextField(
            controller: ctrl,
            maxLines: maxLines,
            textAlign: isHeader ? TextAlign.center : TextAlign.start,
            style: TextStyle(color: Colors.white, fontSize: isHeader ? 22 : 14, fontWeight: isHeader ? FontWeight.bold : FontWeight.w500),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: TextStyle(color: Colors.grey.withOpacity(0.5)),
              border: isHeader ? InputBorder.none : const UnderlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
              focusedBorder: isHeader ? InputBorder.none : UnderlineInputBorder(borderSide: BorderSide(color: _accentCyan)),
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 8),
            ),
          ),
        ),
      ],
    );
  }

  Widget _infoTile(IconData icon, String label, String val, String actionLabel, {bool isHighlight = false, bool isAction = false}) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, color: _accentCyan, size: 22),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(color: Colors.grey, fontSize: 10, fontWeight: FontWeight.bold)),
              const SizedBox(height: 2),
              Text(val, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500)),
              if (isHighlight) Text(actionLabel, style: const TextStyle(color: Colors.green, fontSize: 12, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
        if (isAction)
          Text(actionLabel, style: TextStyle(color: const Color(0xFF6366F1), fontWeight: FontWeight.bold, fontSize: 13)),
      ],
    );
  }

  // --- Equipment List (With Add/Remove Logic) ---
  Widget _buildEquipmentList() {
    if (_equipmentNameControllers.isEmpty && !_isEditing) {
      return const Center(child: Text("No equipment listed", style: TextStyle(color: Colors.grey)));
    }

    return SizedBox(
      height: 120, // Increased height for edit fields
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _equipmentNameControllers.length,
        itemBuilder: (context, index) {
          return Container(
            width: 260,
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.03),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _glassBorder),
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network("IMAGE_URL", width: 60, height: 60, fit: BoxFit.cover),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Type Field
                      if (_isEditing)
                        TextField(
                          controller: _equipmentTypeControllers[index],
                          style: TextStyle(color: _accentCyan, fontSize: 10, fontWeight: FontWeight.bold),
                          decoration: const InputDecoration(isDense: true, border: InputBorder.none, hintText: "Type (e.g. DEVICE)", hintStyle: TextStyle(color: Colors.grey)),
                        )
                      else
                        Text(_equipmentTypeControllers[index].text, style: TextStyle(color: _accentCyan, fontSize: 10, fontWeight: FontWeight.bold)),
                      
                      // Name Field
                      if (_isEditing)
                        TextField(
                          controller: _equipmentNameControllers[index],
                          style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                          decoration: const InputDecoration(isDense: true, border: InputBorder.none, hintText: "Equip Name", hintStyle: TextStyle(color: Colors.grey)),
                        )
                      else
                        Text(_equipmentNameControllers[index].text, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
                // Delete Button (Only in Edit Mode)
                if (_isEditing)
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
                    onPressed: () => _removeEquipmentField(index),
                  )
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildAccreditationGrid(List<dynamic> accs) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: accs.map((a) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.03),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: _glassBorder),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.verified_user_outlined, color: _accentCyan, size: 16),
            const SizedBox(width: 8),
            Text(a.toString(), style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
          ],
        ),
      )).toList(),
    );
  }

  Widget _buildSettingsList(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.03),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _glassBorder),
      ),
      child: Column(
        children: [
          _settingsTile(Icons.settings_outlined, "Account Settings", Colors.white70, () {}),
          const Divider(color: Colors.white10, height: 1),
          _settingsTile(Icons.privacy_tip_outlined, "Privacy Policy", Colors.white70, () {}),
          const Divider(color: Colors.white10, height: 1),
          _settingsTile(Icons.logout, "Logout", Colors.redAccent, () async {
            await FirebaseAuth.instance.signOut();
            if (context.mounted) {
              Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const LoginScreen()), (r) => false);
            }
          }),
        ],
      ),
    );
  }

  Widget _settingsTile(IconData icon, String label, Color color, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon, color: color, size: 22),
      title: Text(label, style: TextStyle(color: color, fontSize: 15, fontWeight: FontWeight.w500)),
      trailing: const Icon(Icons.chevron_right, color: Colors.white24),
      onTap: onTap,
    );
  }

  Widget _buildSectionTitle(String title, IconData? icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
          if (icon != null) Icon(icon, color: const Color(0xFF6366F1), size: 20),
        ],
      ),
    );
  }
}