class Appointment {
  final String patientName;
  final String time;
  final String type;
  final String status; // 'Upcoming', 'Completed', 'Urgent', 'Scheduled'
  final String imageUrl;

  Appointment({
    required this.patientName,
    required this.time,
    required this.type,
    required this.status,
    required this.imageUrl,
  });
}