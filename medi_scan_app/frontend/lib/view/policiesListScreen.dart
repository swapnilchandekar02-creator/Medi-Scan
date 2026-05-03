import 'dart:ui';
import 'package:flutter/material.dart';

// --- Data Model (Flexible for Firebase) ---
class PolicyModel {
  final String title;
  final String provider;
  final String price;
  final String coverage;
  final String deductible;
  final List<String> features;
  final bool isRecommended;
  final List<Color>? gradientColors; // For featured cards
  final String type; // 'Comprehensive', 'Family', 'Critical', etc.

  PolicyModel({
    required this.title,
    required this.provider,
    required this.price,
    this.coverage = "",
    this.deductible = "",
    required this.features,
    this.isRecommended = false,
    this.gradientColors,
    this.type = "General",
  });
}

class InsurancePoliciesScreen extends StatefulWidget {
  const InsurancePoliciesScreen({super.key});

  @override
  State<InsurancePoliciesScreen> createState() => _InsurancePoliciesScreenState();
}

class _InsurancePoliciesScreenState extends State<InsurancePoliciesScreen> {
  // --- Theme Colors ---
  final Color _bgDark = const Color(0xFF0B1015);
  final Color _cardColor = const Color(0xFF13181E);
  final Color _accentCyan = const Color(0xFF22D3EE); // Bright Cyan
  final Color _textSecondary = const Color(0xFF94A3B8);
  final Color _primaryBlue = const Color(0xFF2563EB);

  int _selectedFilterIndex = 0;

  // --- Mock Data (Replace with Firebase Stream) ---
  final List<PolicyModel> _featuredPolicies = [
    PolicyModel(
      title: "Platinum Health Shield",
      provider: "Global Med | Comprehensive",
      price: "45",
      coverage: "500k",
      deductible: "500",
      features: [],
      isRecommended: true,
      gradientColors: [const Color(0xFF0F172A), const Color(0xFF1E293B)],
    ),
    PolicyModel(
      title: "AI Critical Care",
      provider: "TechHealth | AI-Powered",
      price: "25",
      coverage: "250k",
      deductible: "1000",
      features: [],
      gradientColors: [const Color(0xFF111827), const Color(0xFF374151)],
    ),
  ];

  final List<PolicyModel> _availablePlans = [
    PolicyModel(
      title: "Family Total Guard",
      provider: "United Healthcare",
      price: "120",
      features: ["Full Family Coverage (Up to 4)", "Pediatric Specialist Access"],
      type: "Family Plan",
    ),
    PolicyModel(
      title: "Cardiac Care Plus",
      provider: "HeartSafe Alliance",
      price: "55",
      features: ["Unlimited ECG & AI Analysis", "Direct Specialist Referrals"],
      type: "Critical Illness",
    ),
    PolicyModel(
      title: "Accident Shield",
      provider: "SecureLife Inc.",
      price: "18",
      features: ["Emergency Room Coverage", "Ambulance Fees Included"],
      type: "Accident",
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgDark,
      body: Stack(
        children: [
          SafeArea(
            child: Column(
              children: [
                _buildHeader(),
                Expanded(
                  child: ListView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.only(bottom: 100),
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: _buildSearchBar(),
                      ),
                      const SizedBox(height: 25),
                      
                      // Featured Section
                      _buildSectionHeader("Featured Policies", "View All"),
                      const SizedBox(height: 15),
                      _buildFeaturedList(),
                      
                      const SizedBox(height: 25),
                      
                      // Filter Section
                      Padding(
                        padding: const EdgeInsets.only(left: 20),
                        child: _buildFilterChips(),
                      ),
                      
                      const SizedBox(height: 25),

                      // Available Plans Section
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text("Available Plans", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                            Text("${_availablePlans.length} results", style: TextStyle(color: _textSecondary, fontSize: 12)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 15),
                      _buildAvailablePlansList(),
                    ],
                  ),
                ),
              ],
            ),
          ),
          
          // Bottom Navigation
          Positioned(bottom: 0, left: 0, right: 0, child: _buildBottomNav()),
        ],
      ),
    );
  }

  // --- Header ---
  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
            onPressed: () => Navigator.pop(context),
          ),
          const Text("Insurance Policies", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
          const Icon(Icons.filter_list, color: Colors.cyanAccent),
        ],
      ),
    );
  }

  // --- Search Bar ---
  Widget _buildSearchBar() {
    return Container(
      height: 50,
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white10),
      ),
      child: TextField(
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          prefixIcon: Icon(Icons.search, color: _textSecondary),
          hintText: "Search policies, providers...",
          hintStyle: TextStyle(color: _textSecondary, fontSize: 14),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
        ),
      ),
    );
  }

  // --- Featured List ---
  Widget _buildFeaturedList() {
    return SizedBox(
      height: 240,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.only(left: 20),
        physics: const BouncingScrollPhysics(),
        itemCount: _featuredPolicies.length,
        itemBuilder: (context, index) {
          return _buildFeaturedCard(_featuredPolicies[index]);
        },
      ),
    );
  }

  Widget _buildFeaturedCard(PolicyModel policy) {
    return Container(
      width: 300,
      margin: const EdgeInsets.only(right: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: policy.gradientColors ?? [_cardColor, _cardColor],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white12),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 10, offset: const Offset(0, 5))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(Icons.verified_user_outlined, color: _accentCyan.withOpacity(0.8), size: 40),
              if (policy.isRecommended)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: _accentCyan.withOpacity(0.2), borderRadius: BorderRadius.circular(8)),
                  child: Text("RECOMMENDED", style: TextStyle(color: _accentCyan, fontSize: 10, fontWeight: FontWeight.bold)),
                ),
            ],
          ),
          const Spacer(),
          Text(policy.title, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(policy.provider, style: TextStyle(color: _textSecondary, fontSize: 12)),
          const SizedBox(height: 20),
          Row(
            children: [
              _buildStat("COVERAGE", "\$${policy.coverage}"),
              const SizedBox(width: 20),
              _buildStat("DEDUCTIBLE", "\$${policy.deductible}"),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              RichText(
                text: TextSpan(
                  children: [
                    TextSpan(text: "\$${policy.price}", style: TextStyle(color: _accentCyan, fontSize: 24, fontWeight: FontWeight.bold)),
                    TextSpan(text: " /mo", style: TextStyle(color: _textSecondary, fontSize: 12)),
                  ],
                ),
              ),
              ElevatedButton(
                onPressed: () {},
                style: ElevatedButton.styleFrom(
                  backgroundColor: _accentCyan,
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                ),
                child: const Text("View Details", style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStat(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: _textSecondary, fontSize: 10, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
      ],
    );
  }

  // --- Filter Chips ---
  Widget _buildFilterChips() {
    final filters = ["All Plans", "Critical Illness", "Family Plan", "Dental"];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: List.generate(filters.length, (index) {
          bool isSelected = _selectedFilterIndex == index;
          return GestureDetector(
            onTap: () => setState(() => _selectedFilterIndex = index),
            child: Container(
              margin: const EdgeInsets.only(right: 12),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                color: isSelected ? _accentCyan : Colors.transparent,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: isSelected ? _accentCyan : Colors.white24),
              ),
              child: Text(
                filters[index],
                style: TextStyle(
                  color: isSelected ? Colors.black : Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 13
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  // --- Available Plans List ---
  Widget _buildAvailablePlansList() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: _availablePlans.map((plan) => _buildPlanListCard(plan)).toList(),
      ),
    );
  }

  Widget _buildPlanListCard(PolicyModel plan) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: const Color(0xFF1E293B), borderRadius: BorderRadius.circular(12)),
                    child: Icon(_getIconForType(plan.type), color: _getIconColor(plan.type), size: 24),
                  ),
                  const SizedBox(width: 15),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(plan.title, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      Text(plan.provider, style: TextStyle(color: _textSecondary, fontSize: 12)),
                    ],
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text("\$${plan.price}", style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                  Text("per month", style: TextStyle(color: _textSecondary, fontSize: 10)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(color: Colors.black26, borderRadius: BorderRadius.circular(12)),
            child: Column(
              children: plan.features.map((feature) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle, color: Colors.cyanAccent, size: 16),
                    const SizedBox(width: 10),
                    Expanded(child: Text(feature, style: const TextStyle(color: Colors.white70, fontSize: 13))),
                  ],
                ),
              )).toList(),
            ),
          ),
          const SizedBox(height: 15),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () {},
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Colors.white24),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text("View Plan Details", style: TextStyle(color: Colors.white)),
                  SizedBox(width: 8),
                  Icon(Icons.arrow_forward, size: 16, color: Colors.white),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- Helpers ---
  Widget _buildSectionHeader(String title, String action) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
          Text(action, style: const TextStyle(color: Colors.cyanAccent, fontSize: 14)),
        ],
      ),
    );
  }

  IconData _getIconForType(String type) {
    switch (type) {
      case "Family Plan": return Icons.verified_user;
      case "Critical Illness": return Icons.favorite;
      case "Accident": return Icons.accessible;
      default: return Icons.shield;
    }
  }

  Color _getIconColor(String type) {
    switch (type) {
      case "Family Plan": return Colors.blueAccent;
      case "Critical Illness": return Colors.tealAccent;
      case "Accident": return Colors.purpleAccent;
      default: return Colors.cyan;
    }
  }

  // --- Bottom Navigation ---
  Widget _buildBottomNav() {
    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          height: 85,
          color: _bgDark.withOpacity(0.85),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _navItem(Icons.home, "Home", false),
              _navItem(Icons.document_scanner, "Scan", false), 
              _navItem(Icons.security, "Policies", true), // Active
              _navItem(Icons.person, "Profile", false),
            ],
          ),
        ),
      ),
    );
  }

  Widget _navItem(IconData icon, String label, bool isActive) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, color: isActive ? _accentCyan : _textSecondary),
        const SizedBox(height: 4),
        Text(label, style: TextStyle(color: isActive ? _accentCyan : _textSecondary, fontSize: 10, fontWeight: FontWeight.bold)),
      ],
    );
  }
}