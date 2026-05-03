class PathologyRequest {
  final String patientName;
  final String testType;
  final String time;
  final String urgency; // e.g., 'In 30 mins', 'Today'
  final String imageUrl;
  final bool isNew;

  PathologyRequest({
    required this.patientName,
    required this.testType,
    required this.time,
    required this.urgency,
    required this.imageUrl,
    this.isNew = false,
  });
}