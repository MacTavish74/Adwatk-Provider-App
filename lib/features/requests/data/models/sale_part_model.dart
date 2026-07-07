import 'package:cloud_firestore/cloud_firestore.dart';

class SalePartModel {
  final String id;
  final String uid;
  final String sellerName;
  final String partName;
  final String description;
  final double price;
  final String condition;
  final String carType;
  final String? imageUrl;
  final DateTime createdAt;

  const SalePartModel({
    required this.id,
    required this.uid,
    required this.sellerName,
    required this.partName,
    required this.description,
    required this.price,
    required this.condition,
    this.carType = '',
    this.imageUrl,
    required this.createdAt,
  });

  factory SalePartModel.fromMap(Map<String, dynamic> map, String id) {
    return SalePartModel(
      id: id,
      uid: map['uid'] as String? ?? '',
      sellerName: map['sellerName'] as String? ?? '',
      partName: map['partName'] as String? ?? '',
      description: map['description'] as String? ?? '',
      price: (map['price'] as num?)?.toDouble() ?? 0,
      condition: map['condition'] as String? ?? '',
      carType: map['carType'] as String? ?? '',
      imageUrl: map['imageUrl'] as String?,
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
