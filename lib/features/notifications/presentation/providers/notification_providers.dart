import 'package:car_shop/features/auth/presentation/providers/auth_providers.dart';
import 'package:car_shop/features/notifications/data/models/notification_model.dart';
import 'package:car_shop/features/notifications/data/repositories/notification_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  return NotificationRepository();
});

final workerNotificationsProvider =
    StreamProvider<List<WorkerNotificationModel>>((ref) {
  final user = ref.watch(authNotifierProvider).user;
  if (user == null) return const Stream.empty();
  return ref
      .watch(notificationRepositoryProvider)
      .getWorkerNotifications(user.uid);
});

final unreadNotificationCountProvider = StreamProvider<int>((ref) {
  final user = ref.watch(authNotifierProvider).user;
  if (user == null) return const Stream.empty();
  return ref.watch(notificationRepositoryProvider).getUnreadCount(user.uid);
});
