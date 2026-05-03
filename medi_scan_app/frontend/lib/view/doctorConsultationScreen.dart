import 'dart:ui';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:medi_scan/model/doctorConsultationModel.dart';
import 'package:medi_scan/view/doctorAppointment.dart';

class Doctorconsultationscreen extends StatefulWidget {
  const Doctorconsultationscreen({super.key});

  @override
  State<Doctorconsultationscreen> createState() => _DoctorconsultationscreenState();
}

class _DoctorconsultationscreenState extends State<Doctorconsultationscreen> {
  // --- Theme Colors ---
  final Color _bgDark = const Color(0xFF071414);
  final Color _accentCyan = const Color(0xFF4EE2FF);
  final Color _glassBorder = const Color(0xFF263333);
  final Color _cardColor = const Color(0xFF111D1D);
  final Color _primaryBlue = const Color(0xFF2563EB);

  // --- Dummy Data for Available Now ---
  // final List<Doctor> _availableNow = [
  //   Doctor(name: "Dr. James Wilson", specialty: "Internal Medicine", experience: "5 YRS", rating: 4.5, reviews: 40, imageUrl: "https://i.pravatar.cc/150?u=james", isOnline: true),
  //   Doctor(name: "Dr. Lisa Park", specialty: "Radiology", experience: "3 YRS", rating: 4.8, reviews: 20, imageUrl: "https://i.pravatar.cc/150?u=lisa", isOnline: true),
  // ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          _buildMeshBackground(),
          SafeArea(
            child: Column(
              children: [
                _buildHeader(context),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 20),
                        //_buildSearchBar(),
                        const SizedBox(height: 20),
                        const SizedBox(height: 25),
                        _buildSectionHeader("Top Specialists", "View All"),
                        const SizedBox(height: 15),

                        // --- REAL TIME FIREBASE LIST ---
                        _buildDoctorsList(), 
                        
                        const SizedBox(height: 25),
                        //_buildSectionHeader("Available Now", ""),
                        //const SizedBox(height: 15),
                        //_buildAvailableNowList(),
                        //const SizedBox(height: 100),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- Firebase Stream Builder ---
  Widget _buildDoctorsList() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('Doctors').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return const Text("Error loading doctors", style: TextStyle(color: Colors.white));
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: _cardColor, borderRadius: BorderRadius.circular(16)),
            child: const Text("No doctors registered yet.", style: TextStyle(color: Colors.white70)),
          );
        }

        var doctorDocs = snapshot.data!.docs;

        return Column(
          children: doctorDocs.map((doc) {
            Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

            // Extract Data
            String firstName = data['firstName'] ?? "Dr.";
            String surname = data['surnameName'] ?? "Unknown";
            String fullName = "Dr. $firstName $surname";
            String specialty = data['specialty'] ?? "MBBS"; 
            String exp = data['experience'] ?? "5 Yrs";
            double rating = (data['rating'] ?? 4.5).toDouble();
            int reviews = data['reviews'] ?? 0;
            String image = data['imageUrl'] ?? "https://cdn-icons-png.flaticon.com/512/3135/3135715.png"; 
            
            // Extract Extra Details for Expansion
            String bio = data['bio'] ?? "No biography available for this specialist.";
            String qualifications = data['qualifications'] ?? "MBBS";
            String patients = data['patients'] ?? "100+";

            Doctor doctorModel = Doctor(
              id: doc.id,
              name: fullName,
              specialty: specialty,
              experience: exp,
              rating: rating,
              reviews: reviews,
              imageUrl: image,
              isOnline: true,
              isAiRecommended: false,
            );

            // Use the new Stateful Widget here
            return SpecialistCard(
              doctor: doctorModel, 
              bio: bio,
              qualifications: qualifications,
              patients: patients,
            );
          }).toList(),
        );
      },
    );
  }

  // --- Background ---
  Widget _buildMeshBackground() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_bgDark, const Color(0xFF0C1F1F), _bgDark],
        ),
      ),
    );
  }

  // --- Header ---
  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          const SizedBox(width: 85),
          Text("Doctor Consultation", style: GoogleFonts.manrope(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  // --- Search Bar ---
  // Widget _buildSearchBar() {
  //   return Container(
  //     padding: const EdgeInsets.symmetric(horizontal: 15),
  //     height: 50,
  //     decoration: BoxDecoration(
  //       color: _cardColor,
  //       borderRadius: BorderRadius.circular(12),
  //       border: Border.all(color: _glassBorder),
  //     ),
  //     child: Row(
  //       children: [
  //         Icon(Icons.search, color: Colors.grey[600]),
  //         const SizedBox(width: 10),
  //         Expanded(
  //           child: TextField(
  //             style: const TextStyle(color: Colors.white),
  //             decoration: InputDecoration(
  //               hintText: "Search doctor name or specialty",
  //               hintStyle: TextStyle(color: Colors.grey[600], fontSize: 14),
  //               border: InputBorder.none,
  //             ),
  //           ),
  //         ),
  //       ],
  //     ),
  //   );
  // }

  // --- Section Header ---
  Widget _buildSectionHeader(String title, String action) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
        if (action.isNotEmpty)
          Text(action, style: TextStyle(color: _primaryBlue, fontSize: 14, fontWeight: FontWeight.bold)),
      ],
    );
  }

  // --- Available Now List ---
  // Widget _buildAvailableNowList() {
  //   return SingleChildScrollView(
  //     scrollDirection: Axis.horizontal,
  //     child: Row(
  //       children: _availableNow.map((doc) => Container(
  //         width: 140,
  //         margin: const EdgeInsets.only(right: 15),
  //         padding: const EdgeInsets.all(12),
  //         decoration: BoxDecoration(
  //           color: _cardColor,
  //           borderRadius: BorderRadius.circular(16),
  //           border: Border.all(color: _glassBorder),
  //         ),
  //         child: Column(
  //           children: [
  //             Stack(
  //               children: [
  //                 CircleAvatar(radius: 35, backgroundImage: NetworkImage(doc.imageUrl)),
  //                 if (doc.isOnline)
  //                   Positioned(bottom: 0, right: 0, child: Container(width: 12, height: 12, decoration: BoxDecoration(color: Colors.greenAccent, shape: BoxShape.circle, border: Border.all(color: _cardColor, width: 2)))),
  //               ],
  //             ),
  //             const SizedBox(height: 10),
  //             Text(doc.name, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold), textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis),
  //             const SizedBox(height: 4),
  //             Text(doc.specialty, style: const TextStyle(color: Colors.grey, fontSize: 10), textAlign: TextAlign.center),
  //             const SizedBox(height: 10),
  //             Container(
  //               width: double.infinity,
  //               padding: const EdgeInsets.symmetric(vertical: 6),
  //               decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(8)),
  //               child: const Text("Connect", style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
  //             ),
  //           ],
  //         ),
  //       )).toList(),
  //     ),
  //   );
  // }
}

// =============================================================================
// NEW STATEFUL WIDGET: SPECIALIST CARD (HANDLES EXPANSION)
// =============================================================================

class SpecialistCard extends StatefulWidget {
  final Doctor doctor;
  final String bio;
  final String qualifications;
  final String patients;

  const SpecialistCard({
    super.key, 
    required this.doctor, 
    required this.bio, 
    required this.qualifications,
    required this.patients,
  });

  @override
  State<SpecialistCard> createState() => _SpecialistCardState();
}

class _SpecialistCardState extends State<SpecialistCard> {
  bool _isExpanded = false; // Tracks if "More" is clicked

  // Theme constants reused locally
  final Color _cardColor = const Color(0xFF111D1D);
  final Color _glassBorder = const Color(0xFF263333);
  final Color _primaryBlue = const Color(0xFF2563EB);

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _glassBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // --- Top Row (Always Visible) ---
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.star, color: Colors.amber[600], size: 14),
                        const SizedBox(width: 5),
                        Text("${widget.doctor.rating} (${widget.doctor.reviews} reviews)", style: const TextStyle(color: Colors.grey, fontSize: 12)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(widget.doctor.name, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text("${widget.doctor.specialty} • ${widget.doctor.experience}", style: TextStyle(color: Colors.grey[400], fontSize: 11, fontWeight: FontWeight.bold)),
                    
                    if (widget.doctor.isAiRecommended) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(color: _primaryBlue.withOpacity(0.2), borderRadius: BorderRadius.circular(8)),
                        child: Text("AI RECOMMENDED", style: TextStyle(color: _primaryBlue, fontSize: 9, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 15),
              // Doctor Image
              Expanded(
                flex: 2,
                child: Stack(
                  children: [
                    Container(
                      height: 100,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        image: DecorationImage(image: NetworkImage(widget.doctor.imageUrl), fit: BoxFit.cover),
                      ),
                    ),
                    if (widget.doctor.isOnline)
                      Positioned(
                        bottom: 8, right: 8,
                        child: Container(
                          width: 12, height: 12,
                          decoration: BoxDecoration(
                            color: Colors.greenAccent,
                            shape: BoxShape.circle,
                            border: Border.all(color: _cardColor, width: 2),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),

          // --- Expanded Information (Visible on Click) ---
          if (_isExpanded) ...[
            const SizedBox(height: 15),
            const Divider(color: Colors.white10),
            const SizedBox(height: 10),
            
            // Qualifications
            Row(
              children: [
                const Icon(Icons.school, color: Colors.white54, size: 16),
                const SizedBox(width: 8),
                Text(widget.qualifications, style: const TextStyle(color: Colors.white70, fontSize: 13)),
              ],
            ),
            const SizedBox(height: 8),
            
            // Patients
            Row(
              children: [
                const Icon(Icons.people, color: Colors.white54, size: 16),
                const SizedBox(width: 8),
                Text("${widget.patients} Patients Treated", style: const TextStyle(color: Colors.white70, fontSize: 13)),
              ],
            ),
            const SizedBox(height: 12),
            
            // Bio
            const Text("About", style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(widget.bio, style: const TextStyle(color: Colors.grey, fontSize: 12, height: 1.4)),
          ],

          const SizedBox(height: 15),

          // --- Actions Row (Consult Button + More Button) ---
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(context, MaterialPageRoute(builder: (context) => DoctorAppointment(doctor: widget.doctor)));
                  },
                  icon: const Icon(Icons.videocam, size: 16, color: Colors.white),
                  label: const Text("Consult"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primaryBlue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 0, horizontal: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    minimumSize: const Size(0, 40),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              
              // --- THE "MORE" TEXT BUTTON ---
              TextButton(
                onPressed: () {
                  setState(() {
                    _isExpanded = !_isExpanded;
                  });
                },
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  side: BorderSide(color: Colors.white.withOpacity(0.1)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                child: Row(
                  children: [
                    Text(
                      _isExpanded ? "Less" : "More", 
                      style: TextStyle(color: _primaryBlue, fontWeight: FontWeight.bold, fontSize: 13)
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      _isExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down, 
                      color: _primaryBlue, 
                      size: 16
                    )
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}