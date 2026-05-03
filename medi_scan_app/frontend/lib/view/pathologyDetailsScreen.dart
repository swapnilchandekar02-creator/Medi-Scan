import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class Pathologydetailsscreen extends StatefulWidget {
  final String labId; 
  final String labName;

  const Pathologydetailsscreen({
    super.key, 
    required this.labId, 
    required this.labName
  });

  @override
  State<Pathologydetailsscreen> createState() => _PathologydetailsscreenState();
}

class _PathologydetailsscreenState extends State<Pathologydetailsscreen> {
  // --- Theme Colors ---
  final Color _bgDark = const Color(0xFF0B1015);
  final Color _cardColor = const Color(0xFF151B29);
  final Color _primaryBlue = const Color(0xFF3B82F6);
  final Color _cyanAccent = const Color(0xFF00C2FF);
  final Color _textSecondary = const Color(0xFF94A3B8);
  final Color _badgeBlue = const Color(0xFF2563EB);

  // --- State Variables ---
  CalendarFormat _calendarFormat = CalendarFormat.week;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  TimeOfDay? _selectedTime;
  bool _isBooking = false;

  final Set<int> _selectedServiceIndices = {};
  
  // 1. ADDED: Controller for custom test input
  final TextEditingController _otherTestController = TextEditingController();

  final List<Map<String, String>> _services = [
    {'icon': 'assets/icons/blood.png', 'name': 'Blood Test', 'price': '\$45'},
    {'icon': 'assets/icons/mri.png', 'name': 'MRI Scan', 'price': '\$350'},
    {'icon': 'assets/icons/xray.png', 'name': 'X-ray', 'price': '\$85'},
    {'icon': 'assets/icons/biopsy.png', 'name': 'Biopsy', 'price': '\$120'},
  ];

  Future<void> _selectTime(BuildContext context) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 9, minute: 0),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.dark(
              primary: _cyanAccent,
              onPrimary: Colors.black,
              surface: _cardColor,
              onSurface: Colors.white,
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(foregroundColor: _cyanAccent),
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _selectedTime = picked;
      });
    }
  }

  // --- Booking Logic ---
  Future<void> _confirmBooking() async {
    final user = FirebaseAuth.instance.currentUser;
    String otherTest = _otherTestController.text.trim();

    // Validation
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please log in to book.")));
      return;
    }
    if (_selectedDay == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please select a date.")));
      return;
    }
    if (_selectedTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please select a time slot.")));
      return;
    }
    // Allow booking if EITHER a service is selected OR custom text is entered
    if (_selectedServiceIndices.isEmpty && otherTest.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please select a test or specify one below.")));
      return;
    }

    setState(() => _isBooking = true);

    try {
      // 2. UPDATED: Combine selected chips + custom text
      List<String> testsList = _selectedServiceIndices.map((i) => _services[i]['name']!).toList();
      if (otherTest.isNotEmpty) {
        testsList.add(otherTest); // Add the custom test
      }
      String finalTestString = testsList.join(", ");

      final requestData = {
        "labId": widget.labId,
        "labName": widget.labName,
        "patientId": user.uid,
        "patientEmail": user.email,
        "testType": finalTestString, // Sends combined string
        "date": DateFormat('MMM dd, yyyy').format(_selectedDay!),
        "time": _selectedTime!.format(context),
        "createdAt": FieldValue.serverTimestamp(),
      };

      await FirebaseFirestore.instance.collection('PathologyRequests').add(requestData);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Booking Request Sent Successfully!"), backgroundColor: Colors.green),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) setState(() => _isBooking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    String formattedTime = _selectedTime != null 
        ? MaterialLocalizations.of(context).formatTimeOfDay(_selectedTime!) 
        : "Select Time";

    return Scaffold(
      backgroundColor: _bgDark,
      appBar: AppBar(
        backgroundColor: _bgDark,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        centerTitle: true,
        title: Text(
          "Lab Details",
          style: GoogleFonts.manrope(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
        ),
      ),
      
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: _bgDark,
          border: Border(top: BorderSide(color: Colors.white.withOpacity(0.05))),
        ),
        child: SizedBox(
          height: 56,
          child: ElevatedButton(
            onPressed: _isBooking ? null : _confirmBooking,
            style: ElevatedButton.styleFrom(
              backgroundColor: _primaryBlue,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              elevation: 10,
              shadowColor: _primaryBlue.withOpacity(0.4),
            ),
            child: _isBooking 
              ? const CircularProgressIndicator(color: Colors.white)
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.calendar_today_rounded, color: Colors.white, size: 20),
                    const SizedBox(width: 10),
                    Text(
                      "Confirm Booking",
                      style: GoogleFonts.manrope(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                  ],
                ),
          ),
        ),
      ),

      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 10),
            
            _buildLabHeroCard(),
            const SizedBox(height: 20),

            _buildAiBanner(),
            const SizedBox(height: 30),

            _buildSectionHeader("Select Services", ""),
            const SizedBox(height: 15),
            _buildServicesGrid(),
            const SizedBox(height: 20),

            // 3. ADDED: Custom Test Input Field
            Text("Other Tests (Optional)", style: TextStyle(color: _textSecondary, fontSize: 14, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: _cardColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withOpacity(0.1)),
              ),
              child: TextField(
                controller: _otherTestController,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  border: InputBorder.none,
                  hintText: "Type specific test name here...",
                  hintStyle: TextStyle(color: Colors.white.withOpacity(0.3), fontSize: 14),
                  icon: Icon(Icons.edit_note, color: _primaryBlue),
                ),
              ),
            ),

            const SizedBox(height: 30),

            Text("Schedule an Appointment", style: _headerStyle),
            const SizedBox(height: 15),
            Container(
              decoration: BoxDecoration(
                color: _cardColor,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white.withOpacity(0.05)),
              ),
              child: TableCalendar(
                focusedDay: _focusedDay,
                firstDay: DateTime.now(),
                lastDay: DateTime.utc(2030, 12, 31),
                calendarFormat: _calendarFormat,
                selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
                onDaySelected: (selectedDay, focusedDay) {
                  setState(() {
                    _selectedDay = selectedDay;
                    _focusedDay = focusedDay;
                  });
                },
                onFormatChanged: (format) {
                  if (_calendarFormat != format) setState(() => _calendarFormat = format);
                },
                onPageChanged: (focusedDay) => _focusedDay = focusedDay,
                headerStyle: HeaderStyle(
                  titleCentered: true,
                  formatButtonVisible: false,
                  titleTextStyle: GoogleFonts.manrope(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                  leftChevronIcon: Icon(Icons.chevron_left, color: _cyanAccent),
                  rightChevronIcon: Icon(Icons.chevron_right, color: _cyanAccent),
                ),
                calendarStyle: CalendarStyle(
                  defaultTextStyle: const TextStyle(color: Colors.white),
                  weekendTextStyle: const TextStyle(color: Colors.white70),
                  todayDecoration: BoxDecoration(color: _primaryBlue.withOpacity(0.3), shape: BoxShape.circle),
                  selectedDecoration: BoxDecoration(
                    gradient: LinearGradient(colors: [_primaryBlue, _cyanAccent]),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 30),

            Text("Select Time", style: _headerStyle),
            const SizedBox(height: 15),
            GestureDetector(
              onTap: () => _selectTime(context),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 20),
                decoration: BoxDecoration(
                  color: _cardColor,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white.withOpacity(0.05)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.access_time_filled, color: _cyanAccent),
                        const SizedBox(width: 15),
                        Text(
                          formattedTime,
                          style: GoogleFonts.manrope(
                            color: _selectedTime == null ? _textSecondary : Colors.white, 
                            fontSize: 22, 
                            fontWeight: FontWeight.bold
                          ),
                        ),
                      ],
                    ),
                    Text("Change", style: TextStyle(color: _primaryBlue, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  // --- Widgets ---
  Widget _buildLabHeroCard() {
    return Container(
      height: 220,
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        image: const DecorationImage(
          image: NetworkImage("IMAGE_URL"), 
          fit: BoxFit.cover,
        ),
      ),
      child: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.transparent, Colors.black.withOpacity(0.9)],
                stops: const [0.4, 1.0],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(color: _badgeBlue, borderRadius: BorderRadius.circular(6)),
                      child: Text("AI VERIFIED", style: GoogleFonts.manrope(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                    ),
                    const SizedBox(width: 10),
                    const Icon(Icons.star, color: Colors.amber, size: 16),
                    const SizedBox(width: 4),
                    Text("4.9", style: GoogleFonts.manrope(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  widget.labName,
                  style: GoogleFonts.manrope(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAiBanner() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B).withOpacity(0.5),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _primaryBlue.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: _primaryBlue.withOpacity(0.2), borderRadius: BorderRadius.circular(12)),
            child: Icon(Icons.psychology, color: _primaryBlue, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("AI-Ready Results", style: TextStyle(color: _primaryBlue, fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 4),
                Text(
                  "Reports from this lab are automatically simplified by our AI engine.",
                  style: TextStyle(color: _textSecondary, fontSize: 12, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildServicesGrid() {
    final List<IconData> icons = [Icons.water_drop, Icons.accessibility_new, Icons.document_scanner, Icons.bug_report];
    
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        childAspectRatio: 1.4,
      ),
      itemCount: _services.length,
      itemBuilder: (context, index) {
        final isSelected = _selectedServiceIndices.contains(index);

        return GestureDetector(
          onTap: () {
            setState(() {
              if (isSelected) {
                _selectedServiceIndices.remove(index);
              } else {
                _selectedServiceIndices.add(index);
              }
            });
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isSelected ? _primaryBlue.withOpacity(0.15) : _cardColor,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isSelected ? _primaryBlue : Colors.white.withOpacity(0.05),
                width: isSelected ? 2 : 1
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(10)),
                      child: Icon(icons[index], color: isSelected ? _cyanAccent : _primaryBlue, size: 24),
                    ),
                    if(isSelected) Icon(Icons.check_circle, color: _cyanAccent, size: 20)
                  ],
                ),
                const Spacer(),
                Text(_services[index]['name']!, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 4),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSectionHeader(String title, String action) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: _headerStyle),
      ],
    );
  }

  TextStyle get _headerStyle => GoogleFonts.manrope(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold);
}