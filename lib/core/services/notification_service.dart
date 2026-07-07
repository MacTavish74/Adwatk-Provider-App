import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  static StreamSubscription? _requestsSubscription;
  static StreamSubscription? _salePartsSubscription;
  static String? _workerId;

  static Future<void> initialize() async {
    // Request permission
    await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    // Initialize local notifications for foreground
    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidSettings);
    await _localNotifications.initialize(initSettings);

    // Create notification channel for Android
    const channel = AndroidNotificationChannel(
      'new_requests_channel',
      'New Requests',
      description: 'Notifications for new spare part requests',
      importance: Importance.high,
    );
    await _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);

    // Handle foreground messages
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);
  }

  static List<String> _specializations = [];

  /// Start listening for new customer requests in Firestore.
  /// Only requests created after [startTime] trigger a notification.
  /// Persists each notification to Firestore for history.
  /// [specializations] is the list of car types this shop specializes in.
  static void listenForNewRequests(String workerId, {List<String> specializations = const []}) {
    stopListening();
    _workerId = workerId;
    _specializations = specializations;
    final startTime = Timestamp.now();
    _requestsSubscription = FirebaseFirestore.instance
        .collection('requests')
        .where('createdAt', isGreaterThan: startTime)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .listen((snapshot) {
      for (final change in snapshot.docChanges) {
        if (change.type == DocumentChangeType.added) {
          final data = change.doc.data();
          if (data == null) continue;

          // Filter by specialization
          final carType = data['carType'] as String? ?? '';
          if (carType.isNotEmpty && _specializations.isNotEmpty) {
            final normalized = carType[0].toUpperCase() + carType.substring(1).toLowerCase();
            if (!_specializations.contains(normalized)) continue;
          }

          final partName = data['partName'] as String? ?? 'Unknown part';
          final description = data['description'] as String? ?? '';
          _showLocalNotification(
            id: change.doc.id.hashCode,
            title: 'New Request: $partName',
            body: description.isNotEmpty ? description : 'A customer is looking for $partName',
          );
          // Persist to Firestore for notification history (idempotent via requestId)
          _persistNotification(
            requestId: change.doc.id,
            type: 'new_request',
            partName: partName,
            description: description,
          );
        }
      }
    });

  }

  static Future<void> _persistNotification({
    required String requestId,
    required String type,
    String? partName,
    String? description,
    String? shopName,
    String? status,
  }) async {
    if (_workerId == null) return;
    final ref = FirebaseFirestore.instance
        .collection('notifications')
        .doc(_workerId)
        .collection('items')
        .doc('req_$requestId');
    // Use set to avoid duplicates
    final data = {
      'type': type,
      'requestId': requestId,
      'read': false,
      'createdAt': FieldValue.serverTimestamp(),
    };
    if (partName != null) data['partName'] = partName;
    if (description != null) data['description'] = description;
    if (shopName != null) data['shopName'] = shopName;
    if (status != null) data['status'] = status;
    await ref.set(data, SetOptions(merge: true));
  }

  static StreamSubscription? _offerResponseSubscription;

  /// Listen for offer acceptance/rejection notifications for this worker.
  static void listenForOfferResponses(String workerId) {
    _offerResponseSubscription?.cancel();
    final startTime = Timestamp.now();
    _offerResponseSubscription = FirebaseFirestore.instance
        .collection('notifications')
        .doc(workerId)
        .collection('items')
        .where('createdAt', isGreaterThan: startTime)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .listen((snapshot) {
      for (final change in snapshot.docChanges) {
        if (change.type == DocumentChangeType.added) {
          final data = change.doc.data();
          if (data == null) continue;
          final type = data['type'] as String? ?? '';
          if (type == 'offer_accepted' || type == 'offer_rejected') {
            _showLocalNotification(
              id: change.doc.id.hashCode,
              title: data['title'] as String? ?? 'Offer Update',
              body: data['body'] as String? ?? '',
            );
          }
        }
      }
    });
  }

  /// Stop listening for new requests.
  static void stopListening() {
    _requestsSubscription?.cancel();
    _requestsSubscription = null;
    _salePartsSubscription?.cancel();
    _salePartsSubscription = null;
    _offerResponseSubscription?.cancel();
    _offerResponseSubscription = null;
  }

  static void _showLocalNotification({
    required int id,
    required String title,
    required String body,
  }) {
    _localNotifications.show(
      id,
      title,
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'new_requests_channel',
          'New Requests',
          channelDescription: 'Notifications for new spare part requests',
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
      ),
    );
  }

  static Future<void> saveTokenToFirestore() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final token = await _messaging.getToken();
    if (token == null) return;

    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .update({'fcmToken': token});

    // Listen for token refresh
    _messaging.onTokenRefresh.listen((newToken) async {
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) return;
      await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser.uid)
          .update({'fcmToken': newToken});
    });
  }

  static Future<void> removeToken() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .update({'fcmToken': null});
  }

  static void _handleForegroundMessage(RemoteMessage message) {
    final notification = message.notification;
    if (notification == null) return;

    _showLocalNotification(
      id: notification.hashCode,
      title: notification.title ?? '',
      body: notification.body ?? '',
    );
  }
}
