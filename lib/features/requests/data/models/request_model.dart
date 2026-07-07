import 'package:cloud_firestore/cloud_firestore.dart';

class RequestModel {
  final String id;
  final String uid;
  final String partName;
  final String description;
  final String vin;
  final String carType;
  final String carBrand;
  final String? imageUrl;
  final String status;
  final bool notificationSent;
  final DateTime createdAt;

  const RequestModel({
    required this.id,
    required this.uid,
    required this.partName,
    required this.description,
    required this.vin,
    this.carType = '',
    this.carBrand = '',
    this.imageUrl,
    this.status = 'pending',
    this.notificationSent = false,
    required this.createdAt,
  });

  factory RequestModel.fromMap(Map<String, dynamic> map, String id) {
    return RequestModel(
      id: id,
      uid: map['uid'] as String? ?? '',
      partName: map['partName'] as String? ?? '',
      description: map['description'] as String? ?? '',
      vin: map['vin'] as String? ?? '',
      carType: map['carType'] as String? ?? '',
      carBrand: map['carBrand'] as String? ?? '',
      imageUrl: map['imageUrl'] as String?,
      status: map['status'] as String? ?? 'pending',
      notificationSent: map['notificationSent'] as bool? ?? false,
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
