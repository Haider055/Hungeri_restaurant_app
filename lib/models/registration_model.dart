/// A restaurant's application to join, as the applicant may see it.
class RegistrationModel {
  final String id;
  final String businessName;
  final String status;
  const RegistrationModel(
      {required this.id, required this.businessName, required this.status});

  bool get isApproved => status == 'approved';
  bool get isRejected => status == 'rejected';

  /// Still has steps to finish on the web.
  bool get isUnfinished =>
      status == 'pending_verification' || status == 'verified';

  factory RegistrationModel.fromJson(Map<String, dynamic> j) =>
      RegistrationModel(
        id: '${j['id']}',
        businessName: '${j['business_name'] ?? ''}',
        status: '${j['status'] ?? ''}',
      );
}
