import 'package:cloud_firestore/cloud_firestore.dart';

class ChatRoomModel {
  final String id;
  final String offerId;
  final String customerId;
  final String customerName;
  final String workerId;
  final String shopName;
  final String lastMessage;
  final DateTime lastMessageTime;
  final List<String> participants;

  const ChatRoomModel({
    required this.id,
    required this.offerId,
    required this.customerId,
    required this.customerName,
    required this.workerId,
    required this.shopName,
    this.lastMessage = '',
    required this.lastMessageTime,
    required this.participants,
  });

  factory ChatRoomModel.fromMap(Map<String, dynamic> map, String id) {
    return ChatRoomModel(
      id: id,
      offerId: map['offerId'] as String? ?? '',
      customerId: map['customerId'] as String? ?? '',
      customerName: map['customerName'] as String? ?? '',
      workerId: map['workerId'] as String? ?? '',
      shopName: map['shopName'] as String? ?? '',
      lastMessage: map['lastMessage'] as String? ?? '',
      lastMessageTime:
          (map['lastMessageTime'] as Timestamp?)?.toDate() ?? DateTime.now(),
      participants: List<String>.from(map['participants'] ?? []),
    );
  }
}
