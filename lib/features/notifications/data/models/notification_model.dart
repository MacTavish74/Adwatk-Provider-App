import 'package:cloud_firestore/cloud_firestore.dart';

class WorkerNotificationModel {
  final String id;
  final String type;
  final String title;
  final String body;
  final String? requestId;
  final bool read;
  final DateTime createdAt;
  final String? partName;
  final String? description;
  final String? shopName;
  final String? status;

  const WorkerNotificationModel({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    this.requestId,
    this.read = false,
    required this.createdAt,
    this.partName,
    this.description,
    this.shopName,
    this.status,
  });

  factory WorkerNotificationModel.fromMap(Map<String, dynamic> map, String id) {
    return WorkerNotificationModel(
      id: id,
      type: map['type'] as String? ?? '',
      title: map['title'] as String? ?? '',
      body: map['body'] as String? ?? '',
      requestId: map['requestId'] as String?,
      read: map['read'] as bool? ?? false,
      createdAt:
          (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      partName: map['partName'] as String?,
      description: map['description'] as String?,
      shopName: map['shopName'] as String?,
      status: map['status'] as String?,
    );
  }
}
