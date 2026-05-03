import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';
import 'package:medi_scan/model/doctorConsultationModel.dart'; // Import your Doctor Model

class DoctorAppointment extends StatefulWidget {
  final Doctor doctor; // 1. Receive the Doctor Data

  const DoctorAppointment({super.key, required this.doctor});

  @override
  State<DoctorAppointment> createState() => DoctorAppointmentState();
}

class DoctorAppointmentState extends State<DoctorAppointment> {
  // --- Theme Colors ---
  final Color _bgDark = const Color(0xFF0B1015);
  final Color _cardColor = const Color(0xFF151B29);
  final Color _primaryBlue = const Color(0xFF3B82F6);
  final Color _cyanAccent = const Color(0xFF00C2FF);
  final Color _textSecondary = const Color(0xFF94A3B8);

  // --- State Variables ---
  CalendarFormat _calendarFormat = CalendarFormat.week;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay = DateTime.now();
  TimeOfDay _selectedTime = const TimeOfDay(hour: 9, minute: 0);
  final TextEditingController _reasonController = TextEditingController();
  bool _isBooking = false; // Loading state

  // --- Logic: Show Time Picker ---
  Future<void> _selectTime(BuildContext context) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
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
    if (picked != null && picked != _selectedTime) {
      setState(() {
        _selectedTime = picked;
      });
    }
  }

  // --- LOGIC: SEND TO FIREBASE ---
  Future<void> _confirmAppointment() async {
    final User? user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please login to book.")));
      return;
    }

    setState(() => _isBooking = true);

    try {
      // 1. Prepare Data
      final appointmentData = {

        //User details
        "patientId": user.uid,
        "patientEmail": user.email,


        //Doctor Details
        "doctorId": widget.doctor.id,
        "doctorName": widget.doctor.name,
        "doctorSpecialty": widget.doctor.specialty,
        "doctorImage": widget.doctor.imageUrl,

        //Appointment Details
        //"appointmentDate": _selectedDay!.toIso8601String(),
        "appointmentDate": DateFormat('dd-MM-yyyy').format(_selectedDay!),
        "appointmentTime": _selectedTime.format(context),
        "reason": _reasonController.text.trim(),
        "status": "pending", // pending, confirmed, completed
        "createdAt": FieldValue.serverTimestamp(),
      };

      // 2. Write to Firebase "Appointments" collection
      await FirebaseFirestore.instance.collection('Appointments').add(appointmentData);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Appointment Requested Successfully!"), backgroundColor: Colors.green),
        );
        Navigator.pop(context); // Go back to list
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
    final localizations = MaterialLocalizations.of(context);
    final formattedTime = localizations.formatTimeOfDay(_selectedTime);

    return Scaffold(
      backgroundColor: _bgDark,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Book Appointment",
          style: GoogleFonts.manrope(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. DOCTOR CARD (Dynamic Data)
            _buildDoctorCard(),
            const SizedBox(height: 30),

            // 2. CALENDAR
            Text("Select Date", style: _headerStyle),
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

            // 3. TIME PICKER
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
                          style: GoogleFonts.manrope(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    Text("Change", style: TextStyle(color: _primaryBlue, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 30),

            // 4. REASON INPUT
            Text("Reason for Visit", style: _headerStyle),
            const SizedBox(height: 15),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              decoration: BoxDecoration(
                color: _cardColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white10),
              ),
              child: TextField(
                controller: _reasonController,
                maxLines: 4,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  border: InputBorder.none,
                  hintText: "Briefly describe your symptoms...",
                  hintStyle: TextStyle(color: _textSecondary, fontSize: 14),
                ),
              ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),

      // 5. CONFIRM BUTTON
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: _bgDark,
          border: Border(top: BorderSide(color: Colors.white.withOpacity(0.05))),
        ),
        child: Container(
          height: 55,
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [_primaryBlue, _cyanAccent]),
            borderRadius: BorderRadius.circular(16),
          ),
          child: ElevatedButton(
            onPressed: _isBooking ? null : _confirmAppointment, // Connects to Logic
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.transparent,
              shadowColor: Colors.transparent,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            child: _isBooking 
              ? const CircularProgressIndicator(color: Colors.white)
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text("Confirm Appointment", style: GoogleFonts.manrope(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                    const SizedBox(width: 8),
                    const Icon(Icons.arrow_forward, color: Colors.white, size: 20),
                  ],
                ),
          ),
        ),
      ),
    );
  }

  // --- Dynamic Doctor Card ---
  Widget _buildDoctorCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Row(
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              image: DecorationImage(
                image: NetworkImage(widget.doctor.imageUrl), // Dynamic Image
                fit: BoxFit.cover,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.doctor.name, style: GoogleFonts.manrope(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Text("${widget.doctor.specialty} • ${widget.doctor.experience}", style: TextStyle(color: _textSecondary, fontSize: 12)),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(Icons.star_rounded, color: Colors.amber, size: 16),
                    const SizedBox(width: 4),
                    Text("${widget.doctor.rating}", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  TextStyle get _headerStyle => GoogleFonts.manrope(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold);
}