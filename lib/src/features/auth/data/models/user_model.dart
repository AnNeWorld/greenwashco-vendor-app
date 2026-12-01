import '../../domain/entities/user.dart';

class UserModel extends User {
  UserModel({
    required super.id,
    required super.name,
    required super.email,
    super.phone,
    required super.role,
    super.shopName,
    super.avatar,
    super.status,
    super.rejectionReason,
    super.businessDetails,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['_id'] ?? json['id'] ?? '',
      name: json['name'] ?? '',
      email: json['email'] ?? '',
      phone: json['phone'] ?? json['phoneNumber'] ?? json['whatsappNumber'] ?? json['mobile'],
      role: json['role'] ?? 'retailer',
      shopName: json['shopName'],
      avatar: json['avatar'],
      status: json['status'],
      rejectionReason: json['rejectionReason'],
      businessDetails: json['businessDetails'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'phone': phone,
      'role': role,
      'shopName': shopName,
      'avatar': avatar,
      'status': status,
      'rejectionReason': rejectionReason,
      'businessDetails': businessDetails,
    };
  }
}
