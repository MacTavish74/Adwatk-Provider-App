import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:car_shop/features/chat/data/models/chat_message_model.dart';
import 'package:car_shop/features/chat/data/models/chat_room_model.dart';
import 'package:flutter/foundation.dart';

class ChatRepository {
  final FirebaseFirestore _firestore;

  ChatRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference get _chatsCollection => _firestore.collection('chats');

  /// Stream all chat rooms for a worker
  Stream<List<ChatRoomModel>> getWorkerChatRooms(String workerId) {
    return _chatsCollection
        .where('participants', arrayContains: workerId)
        .orderBy('lastMessageTime', descending: true)
        .snapshots()
        .asyncMap((snapshot) async {
      final rooms = snapshot.docs
          .map((doc) => ChatRoomModel.fromMap(
              doc.data() as Map<String, dynamic>, doc.id))
          .toList();

      // Fetch customer names for rooms where customerName is empty or "customer"
      for (var i = 0; i < rooms.length; i++) {
        final room = rooms[i];
        if (room.customerName.isEmpty || room.customerName.toLowerCase() == 'customer') {
          final customerDoc = await _firestore
              .collection('users')
              .doc(room.customerId)
              .get();
          if (customerDoc.exists) {
            final customerData = customerDoc.data() as Map<String, dynamic>;
            // Try multiple possible field names for customer name
            final name = customerData['fullName'] as String? ??
                         customerData['name'] as String? ??
                         customerData['shopName'] as String? ??
                         customerData['displayName'] as String? ??
                         customerData['username'] as String? ??
                         'Customer';
            debugPrint('Chat room ${room.id}: customerId=${room.customerId}, fetched name="$name", original customerName="${room.customerName}"');
            if (name != 'Customer') {
              rooms[i] = ChatRoomModel(
                id: room.id,
                offerId: room.offerId,
                customerId: room.customerId,
                customerName: name,
                workerId: room.workerId,
                shopName: room.shopName,
                lastMessage: room.lastMessage,
                lastMessageTime: room.lastMessageTime,
                participants: room.participants,
              );
              // Update Firestore document with the correct customer name
              await _chatsCollection.doc(room.id).update({'customerName': name});
              debugPrint('Updated Firestore chat room ${room.id} with customerName="$name"');
            }
          } else {
            debugPrint('Customer document not found for customerId=${room.customerId}');
          }
        }
      }

      return rooms;
    });
  }

  /// Stream messages for a chat room
  Stream<List<ChatMessageModel>> getMessages(String chatRoomId) {
    return _chatsCollection
        .doc(chatRoomId)
        .collection('messages')
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ChatMessageModel.fromMap(doc.data(), doc.id))
            .toList());
  }

  /// Send a message
  Future<void> sendMessage({
    required String chatRoomId,
    required String senderId,
    required String senderName,
    required String text,
  }) async {
    final message = ChatMessageModel(
      id: '',
      senderId: senderId,
      senderName: senderName,
      text: text,
      createdAt: DateTime.now(),
    );

    await _chatsCollection
        .doc(chatRoomId)
        .collection('messages')
        .add(message.toMap());

    // Update last message on chat room
    await _chatsCollection.doc(chatRoomId).update({
      'lastMessage': text,
      'lastMessageTime': FieldValue.serverTimestamp(),
    });
  }
}
