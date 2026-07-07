import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String email;
  final String address;
  final String role;
  final String shopName;
  final String phoneNumber;
  final List<String> specializations;
  final DateTime createdAt;
  final double? shopLat;
  final double? shopLng;

  const UserModel({
    required this.uid,
    required this.email,
    required this.address,
    required this.role,
    required this.shopName,
    required this.phoneNumber,
    this.specializations = const [],
    required this.createdAt,
    this.shopLat,
    this.shopLng,
  });

  factory UserModel.fromFirestore(Map<String, dynamic> data, String uid) {
    return UserModel(
      uid: uid,
      email: data['email'] as String? ?? '',
      address: data['address'] as String? ?? '',
      role: data['role'] as String? ?? '',
      shopName: data['shopName'] as String? ?? '',
      phoneNumber: data['phoneNumber'] as String? ?? '',
      specializations: List<String>.from(data['specializations'] ?? []),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      shopLat: data['shopLat'] as double?,
      shopLng: data['shopLng'] as double?,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'uid': uid,
      'email': email,
      'address': address,
      'role': role,
      'shopName': shopName,
      'phoneNumber': phoneNumber,
      'specializations': specializations,
      'createdAt': Timestamp.fromDate(createdAt),
      if (shopLat != null) 'shopLat': shopLat,
      if (shopLng != null) 'shopLng': shopLng,
    };
  }
}
