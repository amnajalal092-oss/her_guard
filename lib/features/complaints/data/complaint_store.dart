import '../domain/complaint_model.dart';

class ComplaintStore {
  static final List<ComplaintModel> complaints = [];

  static void addComplaint(ComplaintModel complaint) {
    complaints.add(complaint);
  }

  static List<ComplaintModel> getAllComplaints() {
    return List.unmodifiable(complaints);
  }
}