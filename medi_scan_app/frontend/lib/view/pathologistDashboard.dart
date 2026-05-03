import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart'; // Needed for date comparison
import 'package:medi_scan/view/pathologistProfileScreen.dart';

class Pathologistdashboard extends StatefulWidget {
  const Pathologistdashboard({super.key});

  @override
  State<Pathologistdashboard> createState() => _PathologistdashboardState();
}

class _PathologistdashboardState extends State<Pathologistdashboard> {
  // --- Aesthetic Theme Colors ---
  final Color _bgDark = const Color(0xFF0A1114);
  final Color _cardDark = const Color(0xFF121E23);
  final Color _accentCyan = const Color(0xFF22D3EE);
  final Color _accentRed = const Color(0xFFEF5350);
  final Color _accentGreen = const Color(0xFF22C55E); // Added for Accepted/Completed
  final Color _textGrey = const Color(0xFF94A3B8);

  // --- State Variables ---
  String _labName = "Loading...";
  String _labImage = "";
  int _selectedTabIndex = 0; // 0: Pending, 1: Accepted, 2: Completed, 3: Declined
  bool _isLoadingProfile = true;

  @override
  void initState() {
    super.initState();
    _fetchLabProfile();
  }

  // 1. Fetch Lab Profile (Fixed Surname Logic)
  Future<void> _fetchLabProfile() async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        DocumentSnapshot doc = await FirebaseFirestore.instance
            .collection('Pathologists') 
            .doc(user.email)
            .get();

        if (doc.exists) {
          Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
          setState(() {
            // FIX: Safely concatenate First and Surname
            String first = data['firstName'] ?? "Central";
            String last = data['surnameName'] ?? "Pathology";
            _labName = "$first $last";
            _labImage = data['logoUrl'] ?? "";
            _isLoadingProfile = false;
          });
        } else {
           setState(() {
             _labName = "Central Pathology";
             _isLoadingProfile = false;
           });
        }
      } catch (e) {
        print("Error fetching profile: $e");
        setState(() => _isLoadingProfile = false);
      }
    }
  }

  // Helper to map tab index to status string
  String get _currentStatusFilter {
    switch (_selectedTabIndex) {
      case 0: return "pending";
      case 1: return "accepted";
      case 2: return "completed";
      case 3: return "rejected";
      default: return "pending";
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: _bgDark,
      body: Stack(
        children: [
          // Background Gradient
          Positioned(
            top: -100,
            right: -50,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _accentCyan.withOpacity(0.05),
                boxShadow: [
                  BoxShadow(color: _accentCyan.withOpacity(0.08), blurRadius: 100, spreadRadius: 20),
                ],
              ),
            ),
          ),

          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(),
                const SizedBox(height: 10),

                // --- MAIN DATA STREAM ---
                // We wrap the rest of the body in one StreamBuilder to calculate stats dynamically
                Expanded(
                  child: user == null 
                    ? const Center(child: Text("Please login", style: TextStyle(color: Colors.white)))
                    : StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('PathologyRequests')
                          .where('labId', isEqualTo: user.email)
                          .orderBy('createdAt', descending: true)
                          .snapshots(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return Center(child: CircularProgressIndicator(color: _accentCyan));
                        }
                        if (snapshot.hasError) {
                          return Center(child: Text("Error: ${snapshot.error}", style: const TextStyle(color: Colors.red)));
                        }

                        // --- 1. PROCESS DATA ---
                        final allDocs = snapshot.data?.docs ?? [];
                        
                        // Calculate Counts
                        int pendingCount = 0;
                        int acceptedCount = 0;
                        int completedCount = 0;
                        int rejectedCount = 0;
                        int todayScheduleCount = 0;

                        final String todayStr = DateFormat('MMM dd, yyyy').format(DateTime.now());

                        // List for the currently selected tab
                        List<DocumentSnapshot> filteredList = [];

                        for (var doc in allDocs) {
                          final data = doc.data() as Map<String, dynamic>;
                          final status = (data['status'] ?? 'pending').toString().toLowerCase();
                          final date = data['date'] ?? '';

                          // Update Stats
                          if (status == 'pending') pendingCount++;
                          if (status == 'accepted') acceptedCount++;
                          if (status == 'completed') completedCount++;
                          if (status == 'rejected') rejectedCount++;
                          
                          // Check if appointment is today
                          if (date == todayStr && status != 'rejected' && status != 'completed') {
                            todayScheduleCount++;
                          }

                          // Filter for List View
                          if (status == _currentStatusFilter) {
                            filteredList.add(doc);
                          }
                        }

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // --- 2. DYNAMIC STATS CARDS ---
                            _buildStatsRow(pendingCount, todayScheduleCount),
                            
                            const SizedBox(height: 24),
                            
                            // --- 3. DYNAMIC TABS ---
                            _buildStatusTabs(pendingCount, acceptedCount, completedCount, rejectedCount),
                            
                            const SizedBox(height: 24),
                            
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 24),
                              child: Text(
                                "${_currentStatusFilter.toUpperCase()} REQUESTS",
                                style: GoogleFonts.manrope(
                                  color: _textGrey, 
                                  fontSize: 12, 
                                  fontWeight: FontWeight.bold, 
                                  letterSpacing: 1.2
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),

                            // --- 4. DYNAMIC LIST VIEW ---
                            Expanded(
                              child: filteredList.isEmpty 
                                ? Center(
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.inbox_outlined, size: 40, color: _textGrey.withOpacity(0.5)),
                                        const SizedBox(height: 10),
                                        Text("No ${_currentStatusFilter} requests", style: TextStyle(color: _textGrey)),
                                      ],
                                    ),
                                  )
                                : ListView.builder(
                                    physics: const BouncingScrollPhysics(),
                                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 100),
                                    itemCount: filteredList.length,
                                    itemBuilder: (context, index) {
                                      final data = filteredList[index].data() as Map<String, dynamic>;
                                      return _buildRequestCard(data, filteredList[index].id);
                                    },
                                  ),
                            ),
                          ],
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

  // --- WIDGETS ---

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
      child: Row(
        children: [
          GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const Pathologyprofilescreen()),
              );
            },
            child: CircleAvatar(
              radius: 26,
              backgroundColor: _cardDark,
              backgroundImage: _labImage.isNotEmpty ? NetworkImage(_labImage) : null,
              child: _labImage.isEmpty ? const Icon(Icons.science, color: Colors.white70) : null,
            ),
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("LAB DASHBOARD", style: TextStyle(color: _accentCyan, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1)),
              Text(_labName, style: GoogleFonts.manrope(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatsRow(int pendingCount, int todayCount) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        children: [
          Expanded(child: _buildStatCard("Total Pending", "$pendingCount", Icons.pending_actions, false)),
          const SizedBox(width: 16),
          Expanded(child: _buildStatCard("Today's Schedule", "$todayCount", Icons.calendar_today, true)),
        ],
      ),
    );
  }

  Widget _buildStatCard(String title, String count, IconData icon, bool isHighlighted) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _cardDark,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: isHighlighted ? _accentCyan.withOpacity(0.1) : Colors.transparent),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(color: _textGrey, fontSize: 12)),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(count, style: GoogleFonts.manrope(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)),
              Icon(icon, color: isHighlighted ? _accentCyan : _textGrey, size: 20),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildStatusTabs(int pending, int accepted, int completed, int rejected) {
    // We pass the dynamic counts here
    final List<Map<String, dynamic>> tabs = [
      {"label": "Pending", "count": pending},
      {"label": "Accepted", "count": accepted},
      {"label": "Completed", "count": completed},
      {"label": "Declined", "count": rejected},
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        children: List.generate(tabs.length, (index) {
          bool isSelected = _selectedTabIndex == index;
          return GestureDetector(
            onTap: () => setState(() => _selectedTabIndex = index),
            child: Container(
              margin: const EdgeInsets.only(right: 12),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                color: isSelected ? _accentCyan : _cardDark,
                borderRadius: BorderRadius.circular(30),
                boxShadow: isSelected ? [BoxShadow(color: _accentCyan.withOpacity(0.2), blurRadius: 10, offset: const Offset(0, 4))] : [],
                border: isSelected ? null : Border.all(color: Colors.white.withOpacity(0.05)),
              ),
              child: Row(
                children: [
                  Text(
                    tabs[index]["label"],
                    style: TextStyle(
                      color: isSelected ? Colors.black : _textGrey,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: isSelected ? Colors.black.withOpacity(0.1) : Colors.white.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      "${tabs[index]["count"]}",
                      style: TextStyle(
                        color: isSelected ? Colors.black : Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  )
                ],
              ),
            ),
          );
        }),
      ),
    );
  }

  // --- REQUEST CARD ---
  Widget _buildRequestCard(Map<String, dynamic> data, String docId) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: _cardDark,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Top Row
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundImage: NetworkImage(data['imageUrl'] ?? "https://i.pravatar.cc/150"),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(data['patientName'] ?? "Unknown", style: GoogleFonts.manrope(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      Text("ID: ${data['patientEmail'] ?? '---'}", style: TextStyle(color: _accentCyan, fontSize: 12, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: _bgDark,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _accentCyan.withOpacity(0.3)),
                  ),
                  child: Text(
                    // Truncate test type if too long
                    (data['testType'] != null && data['testType'].length > 15) 
                        ? "${data['testType'].substring(0, 12)}..." 
                        : (data['testType'] ?? "GENERAL"),
                    style: TextStyle(color: _accentCyan, fontSize: 10, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            
            // Info Row
            Row(
              children: [
                Icon(Icons.access_time_filled_rounded, size: 18, color: _accentCyan),
                const SizedBox(width: 8),
                Text(data['time'] ?? "--:--", style: const TextStyle(color: Colors.white70)),
                const SizedBox(width: 20),
                Icon(Icons.calendar_month_rounded, size: 18, color: _accentCyan),
                const SizedBox(width: 8),
                Text(data['date'] ?? "--/--", style: const TextStyle(color: Colors.white70)),
              ],
            ),
            const SizedBox(height: 24),

            // Action Buttons Logic
            if (_selectedTabIndex == 0) // PENDING TAB: Show Accept/Reject
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      FirebaseFirestore.instance.collection('PathologyRequests').doc(docId).update({'status': 'accepted'});
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _accentCyan,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    ),
                    icon: const Icon(Icons.check_circle, size: 20),
                    label: const Text("Accept", style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      FirebaseFirestore.instance.collection('PathologyRequests').doc(docId).update({'status': 'rejected'});
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      foregroundColor: _accentRed,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                        side: BorderSide(color: _accentRed.withOpacity(0.3)),
                      ),
                      elevation: 0,
                    ),
                    icon: const Icon(Icons.cancel, size: 20),
                    label: const Text("Reject", style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),

            if (_selectedTabIndex == 1) // ACCEPTED TAB: Show "Mark Completed"
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  FirebaseFirestore.instance.collection('PathologyRequests').doc(docId).update({'status': 'completed'});
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: _accentGreen,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                ),
                icon: const Icon(Icons.task_alt, size: 20),
                label: const Text("Mark as Completed", style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),

            if (_selectedTabIndex == 2) // COMPLETED TAB: Show Status Only
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: _accentGreen.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _accentGreen.withOpacity(0.3)),
              ),
              child: const Center(child: Text("Test Completed", style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold))),
            ),

            if (_selectedTabIndex == 3) // REJECTED TAB: Show Status Only
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: _accentRed.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _accentRed.withOpacity(0.3)),
              ),
              child: const Center(child: Text("Request Declined", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold))),
            ),
          ],
        ),
      ),
    );
  }
}