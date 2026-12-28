class ComplaintModel {
  final String id;
  final String category;
  final String location;
  final String description;
  final String status;
  final DateTime date;

  ComplaintModel({
    required this.id,
    required this.category,
    required this.location,
    required this.description,
    this.status = 'Submitted',
    DateTime? date,
  }) : date = date ?? DateTime.now();
}