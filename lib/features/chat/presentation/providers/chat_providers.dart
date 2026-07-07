import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:car_shop/features/auth/presentation/providers/auth_providers.dart';
import 'package:car_shop/features/chat/data/models/chat_message_model.dart';
import 'package:car_shop/features/chat/data/models/chat_room_model.dart';
import 'package:car_shop/features/chat/data/repositories/chat_repository.dart';

final chatRepositoryProvider = Provider<ChatRepository>((ref) {
  return ChatRepository();
});

/// Stream messages for a specific chat room
final chatMessagesProvider =
    StreamProvider.family<List<ChatMessageModel>, String>((ref, chatRoomId) {
  final repo = ref.watch(chatRepositoryProvider);
  return repo.getMessages(chatRoomId);
});

/// Stream all chat rooms for the current worker
final workerChatRoomsProvider =
    StreamProvider.autoDispose<List<ChatRoomModel>>((ref) {
  final authState = ref.watch(authNotifierProvider);
  final uid = authState.user?.uid;
  if (uid == null) return const Stream.empty();
  final repo = ref.watch(chatRepositoryProvider);
  return repo.getWorkerChatRooms(uid);
});
