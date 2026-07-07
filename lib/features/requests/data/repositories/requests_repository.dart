import 'package:car_shop/features/requests/data/models/offer_model.dart';
import 'package:car_shop/features/requests/data/models/request_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class RequestsRepository {
  final FirebaseFirestore _firestore;

  RequestsRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  Stream<List<RequestModel>> getAllRequests() {
    return _firestore
        .collection('requests')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => RequestModel.fromMap(d.data(), d.id))
            .toList());
  }

  Stream<List<OfferModel>> getWorkerOffers(String workerId) {
    return _firestore
        .collection('offers')
        .where('workerId', isEqualTo: workerId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => OfferModel.fromMap(d.data(), d.id))
            .toList());
  }

  Future<void> submitOffer({
    required String requestId,
    required String customerId,
    required String workerId,
    required String workerName,
    required String shopName,
    required double price,
    required String condition,
    required String warrantyPeriod,
    double? storeLat,
    double? storeLng,
  }) async {
    final batch = _firestore.batch();

    final offerRef = _firestore.collection('offers').doc();
    final offer = OfferModel(
      id: offerRef.id,
      requestId: requestId,
      customerId: customerId,
      workerId: workerId,
      workerName: workerName,
      shopName: shopName,
      price: price,
      condition: condition,
      warrantyPeriod: warrantyPeriod,
      createdAt: DateTime.now(),
      storeLat: storeLat,
      storeLng: storeLng,
    );
    batch.set(offerRef, offer.toMap());

    final requestRef = _firestore.collection('requests').doc(requestId);
    batch.update(requestRef, {'status': 'received', 'notificationSent': true});

    final notifRef = _firestore
        .collection('notifications')
        .doc(customerId)
        .collection('items')
        .doc();
    batch.set(notifRef, {
      'type': 'offer_received',
      'requestId': requestId,
      'offerId': offerRef.id,
      'shopName': shopName,
      'price': price,
      'condition': condition,
      'warrantyPeriod': warrantyPeriod,
      'read': false,
      'createdAt': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  Future<RequestModel?> getRequestById(String requestId) async {
    final doc = await _firestore.collection('requests').doc(requestId).get();
    if (!doc.exists || doc.data() == null) return null;
    return RequestModel.fromMap(doc.data()!, doc.id);
  }

  Future<void> deleteOffer(String offerId) async {
    await _firestore.collection('offers').doc(offerId).delete();
  }
}
