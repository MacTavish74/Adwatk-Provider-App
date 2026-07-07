import 'package:cloud_firestore/cloud_firestore.dart';

class OfferModel {
  final String id;
  final String requestId;
  final String customerId;
  final String workerId;
  final String workerName;
  final String shopName;
  final double price;
  final String condition;
  final String warrantyPeriod;
  final String status;
  final DateTime createdAt;
  final double? storeLat;
  final double? storeLng;

  const OfferModel({
    required this.id,
    required this.requestId,
    required this.customerId,
    required this.workerId,
    required this.workerName,
    required this.shopName,
    required this.price,
    required this.condition,
    required this.warrantyPeriod,
    this.status = 'pending',
    required this.createdAt,
    this.storeLat,
    this.storeLng,
  });

  factory OfferModel.fromMap(Map<String, dynamic> map, String id) {
    return OfferModel(
      id: id,
      requestId: map['requestId'] as String? ?? '',
      customerId: map['customerId'] as String? ?? '',
      workerId: map['workerId'] as String? ?? '',
      workerName: map['workerName'] as String? ?? '',
      shopName: map['shopName'] as String? ?? '',
      price: (map['price'] as num?)?.toDouble() ?? 0.0,
      condition: map['condition'] as String? ?? '',
      warrantyPeriod: map['warrantyPeriod'] as String? ?? '',
      status: map['status'] as String? ?? 'pending',
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      storeLat: (map['store_lat'] as num?)?.toDouble(),
      storeLng: (map['store_lng'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'requestId': requestId,
      'customerId': customerId,
      'workerId': workerId,
      'workerName': workerName,
      'shopName': shopName,
      'price': price,
      'condition': condition,
      'warrantyPeriod': warrantyPeriod,
      'status': status,
      'createdAt': Timestamp.fromDate(createdAt),
      if (storeLat != null) 'store_lat': storeLat,
      if (storeLng != null) 'store_lng': storeLng,
    };
  }
}
