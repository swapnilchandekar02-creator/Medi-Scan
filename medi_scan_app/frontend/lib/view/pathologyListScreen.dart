import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:medi_scan/view/pathologydetailsscreen.dart'; 

// --- 1. DATA MODEL ---
class LabModel {
  final String id;
  final String name;
  final double rating;
  final String distance;
  final String image;
  final List<String> tags;
  final bool isOpenNow;
  final bool isPremium;
  
  final String address;
  final String operatingHours;
  final String phoneNumber;

  LabModel({
    required this.id,
    required this.name,
    required this.rating,
    required this.distance,
    required this.image,
    required this.tags,
    this.isOpenNow = false,
    this.isPremium = false,
    required this.address,
    required this.operatingHours,
    required this.phoneNumber,
  });
}

class PathologyLabsScreen extends StatefulWidget {
  const PathologyLabsScreen({super.key});

  @override
  State<PathologyLabsScreen> createState() => _PathologyLabsScreenState();
}

class _PathologyLabsScreenState extends State<PathologyLabsScreen> {
  // --- Theme Colors ---
  final Color _bgDark = const Color(0xFF0B1015);
  final Color _cardColor = const Color(0xFF13181E);
  final Color _primaryBlue = const Color(0xFF2563EB);
  final Color _greenOpen = const Color(0xFF22C55E);
  final Color _textSecondary = const Color(0xFF94A3B8);
  final Color _iconColor = const Color(0xFF64748B); 

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgDark,
      body: Stack(
        children: [
          // Background Gradient Mesh (Optional aesthetic touch)
          Positioned(
            top: -100,
            right: -100,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _primaryBlue.withOpacity(0.05),
                boxShadow: [
                  BoxShadow(color: _primaryBlue.withOpacity(0.1), blurRadius: 100, spreadRadius: 50),
                ],
              ),
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                _buildHeader(),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      children: [
                        const SizedBox(height: 16),
                        _buildSectionHeader("Labs near you", ""),
                        const SizedBox(height: 16),

                        // --- 2. STREAM BUILDER ---
                        StreamBuilder<QuerySnapshot>(
                          stream: FirebaseFirestore.instance.collection('Pathologists').snapshots(),
                          builder: (context, snapshot) {
                            if (snapshot.connectionState == ConnectionState.waiting) {
                              return const Center(child: CircularProgressIndicator());
                            }
                            if (snapshot.hasError) {
                              return const Text("Error loading labs", style: TextStyle(color: Colors.white));
                            }
                            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                              return Container(
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(color: _cardColor, borderRadius: BorderRadius.circular(16)),
                                child: const Text("No labs registered yet.", style: TextStyle(color: Colors.white70)),
                              );
                            }

                            var labDocs = snapshot.data!.docs;

                            return Column(
                              children: labDocs.map((doc) {
                                Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

                                // --- Extract & Map Data ---
                                String firstName = data['firstName'] ?? "";
                                String surname = data['surnameName'] ?? "";
                                String name = "$firstName $surname".trim();
                                if (name.isEmpty) name = "Unknown Lab";

                                String image = data['logoUrl'] ?? "IMAGE_URL";
                                double rating = (data['rating'] ?? 4.5).toDouble();
                                
                                String address = data['address'] ?? "Location Not Available";
                                String operatingHours = data['operatingHours'] ?? "09:00 AM - 05:00 PM";
                                String phoneNumber = data['phone'] ?? "N/A";

                                List<String> tags = ["PATHOLOGY"]; 
                                if (data['tags'] != null) {
                                  tags = List<String>.from(data['tags']);
                                }

                                LabModel lab = LabModel(
                                  id: doc.id,
                                  name: name,
                                  rating: rating,
                                  distance: "1.2 mi", 
                                  image: image,
                                  tags: tags,
                                  isOpenNow: true, 
                                  isPremium: false,
                                  address: address,
                                  operatingHours: operatingHours,
                                  phoneNumber: phoneNumber,
                                );

                                return Column(
                                  children: [
                                    _buildLabCard(lab),
                                    const SizedBox(height: 24), // Increased spacing for aesthetics
                                  ],
                                );
                              }).toList(),
                            );
                          },
                        ),
                        
                        const SizedBox(height: 100),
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

  // --- Header ---
  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          SizedBox(width: 135),
          Column(
            //mainAxisAlignment: MainAxisAlignment.center,
            //crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text("Pathology ", style: GoogleFonts.manrope(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
              //Text("Find the best labs near you", style: TextStyle(color: _textSecondary, fontSize: 14)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, String action) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
        Text(action, style: TextStyle(color: _primaryBlue, fontSize: 14, fontWeight: FontWeight.w600)),
      ],
    );
  }

  // --- 3. AESTHETIC LAB CARD ---
  Widget _buildLabCard(LabModel lab) {
    return Container(
      decoration: BoxDecoration(
        // Enhanced Gradient Background
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF1E2736), // Lighter, blue-tinted dark
            _cardColor,              // Base dark color
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        // Subtle colored border for premium feel
        border: Border.all(color: _primaryBlue.withOpacity(0.15), width: 1),
        // Aesthetic Glow Shadow
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.4),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
          BoxShadow(
            color: _primaryBlue.withOpacity(0.05), // Subtle colored glow
            blurRadius: 20,
            spreadRadius: -5,
            offset: const Offset(0, 0),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // --- Image Section ---
          Stack(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                child: ShaderMask(
                  // Gradient mask for seamless text overlay integration
                  shaderCallback: (rect) {
                    return const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.black, Colors.transparent],
                    ).createShader(Rect.fromLTRB(0, 0, rect.width, rect.height * 1.3));
                  },
                  blendMode: BlendMode.dstIn,
                  child: Image.network(
                    lab.image,
                    height: 170,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      height: 170,
                      color: Colors.grey[900],
                      child: const Center(child: Icon(Icons.broken_image, color: Colors.white24)),
                    ),
                  ),
                ),
              ),
              
              // Rating Badge (Glassmorphism)
              Positioned(
                top: 12, left: 12,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.4),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white.withOpacity(0.1)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.star_rounded, color: Color(0xFFFFD700), size: 16),
                          const SizedBox(width: 4),
                          Text("${lab.rating}", style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // Open Badge (Green Gradient)
              if (lab.isOpenNow)
                Positioned(
                  top: 12, right: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF22C55E), Color(0xFF16A34A)],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(color: const Color(0xFF22C55E).withOpacity(0.4), blurRadius: 8, offset: const Offset(0, 2))
                      ]
                    ),
                    child: const Text("OPEN NOW", style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
                  ),
                ),
            ],
          ),

          // --- Content Section ---
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Name & Save Button
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        lab.name,
                        style: GoogleFonts.manrope(
                          color: Colors.white, 
                          fontSize: 20, 
                          fontWeight: FontWeight.w700,
                          height: 1.2
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: _primaryBlue.withOpacity(0.1),
                        shape: BoxShape.circle,
                        border: Border.all(color: _primaryBlue.withOpacity(0.2)),
                      ),
                      child: Icon(Icons.bookmark_border_rounded, color: _primaryBlue, size: 20),
                    )
                  ],
                ),
                const SizedBox(height: 16),

                // Info Rows
                _buildInfoRow(Icons.location_on_outlined, lab.address),
                const SizedBox(height: 10),
                _buildInfoRow(Icons.access_time_rounded, lab.operatingHours),
                const SizedBox(height: 10),
                _buildInfoRow(Icons.phone_outlined, lab.phoneNumber),
                
                const SizedBox(height: 20),

                // Tags (Styled Chips)
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: lab.tags.take(3).map((tag) => Container(
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: _primaryBlue.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: _primaryBlue.withOpacity(0.2)),
                      ),
                      child: Text(
                        tag, 
                        style: TextStyle(color: _primaryBlue.withOpacity(0.9), fontSize: 11, fontWeight: FontWeight.w600)
                      ),
                    )).toList(),
                  ),
                ),
                const SizedBox(height: 24),

                // Buttons
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => Pathologydetailsscreen(
                                labId: lab.id,
                                labName: lab.name,
                              )
                            )
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _primaryBlue,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          elevation: 10,
                          shadowColor: _primaryBlue.withOpacity(0.5),
                        ),
                        child: const Text("Book Appointment", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.white.withOpacity(0.1)),
                      ),
                      child: IconButton(
                        onPressed: () {
                          // Call Logic Here
                        },
                        icon: const Icon(Icons.call, color: Colors.white, size: 22),
                        padding: const EdgeInsets.all(12),
                        constraints: const BoxConstraints(),
                      ),
                    ),
                  ],
                )
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Helper for cleaner info rows
  Widget _buildInfoRow(IconData icon, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: _iconColor, size: 16),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: TextStyle(color: _textSecondary, fontSize: 13, height: 1.3),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}