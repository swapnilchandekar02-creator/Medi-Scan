class Doctor {
  final String id; // <--- ADD THIS (This will store the doctor's email)
  final String name;
  final String specialty;
  final String experience;
  final double rating;
  final int reviews;
  final String imageUrl;
  final bool isOnline;
  final bool isAiRecommended;

  Doctor({
    required this.id, // <--- ADD THIS
    required this.name,
    required this.specialty,
    required this.experience,
    required this.rating,
    required this.reviews,
    required this.imageUrl,
    required this.isOnline,
    this.isAiRecommended = false,
  });
}