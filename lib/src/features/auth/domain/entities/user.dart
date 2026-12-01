class User {
  final String id;
  final String name;
  final String email;
  final String? phone;
  final String role;
  final String? shopName;
  final String? avatar;
  final String? status;
  final String? rejectionReason;
  final Map<String, dynamic>? businessDetails;

  User({
    required this.id,
    required this.name,
    required this.email,
    this.phone,
    required this.role,
    this.shopName,
    this.avatar,
    this.status,
    this.rejectionReason,
    this.businessDetails,
  });
}
