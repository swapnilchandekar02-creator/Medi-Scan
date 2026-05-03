import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:medi_scan/view/doctorProfileScreen.dart';

class DoctorDashboard extends StatefulWidget {
  const DoctorDashboard({super.key});

  @override
  State<DoctorDashboard> createState() => _DoctorDashboardState();
}

class _DoctorDashboardState extends State<DoctorDashboard> {
  // --- Modern Aesthetic Dark Blue Theme Colors ---
  final Color _bgDarkest = const Color(0xFF020617);
  final Color _bgLighter = const Color(0xFF0F172A);
  final Color _primaryBlue = const Color(0xFF3B82F6);
  final Color _accentBlue = const Color(0xFF60A5FA);
  final Color _glassBorder = const Color(0xFF1E3A8A).withOpacity(0.5);
  final Color _successGreen = const Color(0xFF10B981); 
  final Color _dangerRed = const Color(0xFFEF4444); // Added red for rejection

  // --- State Variables ---
  String _currentDoctorName = "";
  String _doctorImage = "";
  String _doctorSpecialty = "";
  bool _isLoadingProfile = true;
  String _selectedFilter = "pending"; // Default filter view

  @override
  void initState() {
    super.initState();
    _fetchCurrentDoctorProfile();
  }

  Future<void> _fetchCurrentDoctorProfile() async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        DocumentSnapshot doc = await FirebaseFirestore.instance
            .collection('Doctors')
            .doc(user.email)
            .get();

        if (doc.exists) {
          Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
          setState(() {
            _currentDoctorName = "Dr. ${data['firstName']} ${data['surnameName']}";
            _doctorImage = data['imageUrl'] ?? "";
            _doctorSpecialty = data['specialty'] ?? "Specialist";
            _isLoadingProfile = false;
          });
        } else {
          setState(() => _isLoadingProfile = false);
        }
      } catch (e) {
        print("Error fetching profile: $e");
        setState(() => _isLoadingProfile = false);
      }
    }
  }

  // --- ACTION: Update Appointment Status ---
  Future<void> _updateAppointmentStatus(String docId, String newStatus) async {
    try {
      await FirebaseFirestore.instance
          .collection('Appointments')
          .doc(docId)
          .update({'status': newStatus});
          
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Appointment $newStatus", style: GoogleFonts.poppins()),
          backgroundColor: newStatus == 'accepted' ? _successGreen : _dangerRed,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      print("Error updating status: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgDarkest,
      body: Stack(
        children: [
          _buildBackgroundGradient(),
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(context),
                _buildFilterBar(), // NEW: Added Filter Bar
                _buildSectionTitle(),
                
                // --- APPOINTMENTS STREAM ---
                Expanded(
                  child: _isLoadingProfile
                      ? Center(child: CircularProgressIndicator(color: _primaryBlue))
                      : StreamBuilder<QuerySnapshot>(
                          stream: FirebaseFirestore.instance
                              .collection('Appointments')
                              .where('doctorId', isEqualTo: FirebaseAuth.instance.currentUser?.email)
                              .orderBy('createdAt', descending: true)
                              .snapshots(),
                          builder: (context, snapshot) {
                            if (snapshot.connectionState == ConnectionState.waiting) {
                              return Center(child: CircularProgressIndicator(color: _primaryBlue));
                            }
                            if (snapshot.hasError) {
                              return Center(
                                child: Text("Error loading data: ${snapshot.error}",
                                  style: GoogleFonts.poppins(color: Colors.redAccent)),
                              );
                            }
                            
                            // Filter docs based on selected tab locally to avoid composite index errors
                            var allDocs = snapshot.data?.docs ?? [];
                            var filteredDocs = allDocs.where((doc) {
                              var data = doc.data() as Map<String, dynamic>;
                              String status = (data['status'] ?? "pending").toString().toLowerCase();
                              return status == _selectedFilter;
                            }).toList();

                            if (filteredDocs.isEmpty) {
                              return Center(
                                child: Text(
                                  "No ${_selectedFilter.toUpperCase()} appointments.",
                                  style: GoogleFonts.poppins(
                                    color: Colors.white.withOpacity(0.4),
                                    fontSize: 16,
                                  ),
                                ),
                              );
                            }

                            return ListView.builder(
                              physics: const BouncingScrollPhysics(),
                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                              itemCount: filteredDocs.length,
                              itemBuilder: (context, index) {
                                var doc = filteredDocs[index];
                                var data = doc.data() as Map<String, dynamic>;
                                return _buildAestheticCard(data, doc.id, index == filteredDocs.length - 1);
                              },
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- BACKGROUND GRADIENT ---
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

  // --- HEADER ---
  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
      child: Row(
        children: [
          GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const DoctorProfileScreen()),
              );
            },
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: _primaryBlue, width: 2),
                boxShadow: [
                  BoxShadow(color: _primaryBlue.withOpacity(0.3), blurRadius: 10, spreadRadius: 1)
                ],
              ),
              child: CircleAvatar(
                radius: 26,
                backgroundColor: const Color(0xFF1E293B),
                backgroundImage: _doctorImage.isNotEmpty ? NetworkImage(_doctorImage) : null,
                child: _doctorImage.isEmpty 
                    ? const Icon(Icons.person_outline, color: Colors.white70) 
                    : null,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Welcome back,",
                style: GoogleFonts.poppins(color: Colors.white.withOpacity(0.6), fontSize: 14),
              ),
              Text(
                _currentDoctorName.isNotEmpty ? _currentDoctorName : "Doctor",
                style: GoogleFonts.poppins(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // --- FILTER BAR ---
  Widget _buildFilterBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Row(
        children: [
          _buildFilterChip("Pending", "pending"),
          const SizedBox(width: 10),
          _buildFilterChip("Accepted", "accepted"),
          const SizedBox(width: 10),
          _buildFilterChip("Rejected", "rejected"),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, String statusKey) {
    bool isSelected = _selectedFilter == statusKey;
    return GestureDetector(
      onTap: () => setState(() => _selectedFilter = statusKey),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? _primaryBlue.withOpacity(0.2) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? _primaryBlue : _glassBorder,
            width: 1.5,
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.poppins(
            color: isSelected ? _accentBlue : Colors.white54,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  // --- SECTION TITLE ---
  Widget _buildSectionTitle() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Text(
        "Today's Schedule",
        style: GoogleFonts.poppins(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w600),
      ),
    );
  }

  // --- GLASSMORPHIC TIMELINE CARD ---
  Widget _buildAestheticCard(Map<String, dynamic> appointment, String docId, bool isLast) {
    String status = (appointment['status'] ?? "pending").toString().toLowerCase();
    
    Color statusColor;
    if (status == "accepted") statusColor = _successGreen;
    else if (status == "rejected") statusColor = _dangerRed;
    else statusColor = _primaryBlue; // Pending
    
    String patientName = appointment['patientEmail'] ?? "Unknown Patient"; 
    String time = appointment['appointmentTime'] ?? "TBD";
    String reason = appointment['reason'] ?? "Consultation";
    String date = appointment['appointmentDate'] ?? "TBD";

    return IntrinsicHeight(
      child: Row(
        children: [
          // Timeline Line
          Column(
            children: [
              const SizedBox(height: 12),
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: statusColor,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(color: statusColor.withOpacity(0.6), blurRadius: 8, spreadRadius: 2)
                  ],
                ),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [statusColor.withOpacity(0.5), statusColor.withOpacity(0.1)],
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 20),

          // Glass Card
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
                  child: Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.04),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: _glassBorder, width: 1.2),
                      boxShadow: [
                        BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10, spreadRadius: 2)
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Card Header
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.calendar_today_rounded, size: 14, color: _accentBlue),
                                const SizedBox(width: 6),
                                Text(date, style: GoogleFonts.poppins(color: _accentBlue, fontSize: 13, fontWeight: FontWeight.w500)),
                                const SizedBox(width: 12),
                                Icon(Icons.access_time_rounded, size: 14, color: _accentBlue),
                                const SizedBox(width: 6),
                                Text(time, style: GoogleFonts.poppins(color: _accentBlue, fontSize: 13, fontWeight: FontWeight.w500)),
                              ],
                            ),
                            _buildStatusBadge(status, statusColor),
                          ],
                        ),
                        const SizedBox(height: 16),
                        
                        // Patient Details
                        Row(
                          children: [
                            Container(
                              width: 50,
                              height: 50,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(14),
                                color: _primaryBlue.withOpacity(0.15),
                                border: Border.all(color: _primaryBlue.withOpacity(0.3), width: 1),
                              ),
                              child: Center(
                                child: Text(
                                  patientName.isNotEmpty ? patientName[0].toUpperCase() : "P",
                                  style: GoogleFonts.poppins(color: _accentBlue, fontSize: 22, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(patientName, style: GoogleFonts.poppins(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis),
                                  const SizedBox(height: 4),
                                  Text(reason, style: GoogleFonts.poppins(color: Colors.white.withOpacity(0.5), fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis),
                                ],
                              ),
                            ),
                          ],
                        ),
                        
                        // NEW: Action Buttons (Only show if pending)
                        if (status == 'pending') ...[
                          const SizedBox(height: 20),
                          Row(
                            children: [
                              Expanded(
                                child: _buildActionButton(
                                  label: "Reject", 
                                  color: _dangerRed, 
                                  icon: Icons.close_rounded,
                                  onTap: () => _updateAppointmentStatus(docId, "rejected"),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _buildActionButton(
                                  label: "Accept", 
                                  color: _successGreen, 
                                  icon: Icons.check_rounded,
                                  onTap: () => _updateAppointmentStatus(docId, "accepted"),
                                ),
                              ),
                            ],
                          )
                        ]
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- ACTION BUTTON BUILDER ---
  Widget _buildActionButton({required String label, required Color color, required IconData icon, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          border: Border.all(color: color.withOpacity(0.5)),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 16),
            const SizedBox(width: 6),
            Text(
              label,
              style: GoogleFonts.poppins(
                color: color,
                fontSize: 13,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- STATUS BADGE ---
  Widget _buildStatusBadge(String status, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(
        status.toUpperCase(),
        style: GoogleFonts.poppins(color: color, fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 0.5),
      ),
    );
  }
}