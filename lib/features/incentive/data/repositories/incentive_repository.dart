import 'package:cloud_firestore/cloud_firestore.dart';

class IncentiveRepository {
  final FirebaseFirestore _firestore;

  IncentiveRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  /// Streams unclaimed provider_commission docs for this worker.
  Stream<List<Map<String, dynamic>>> streamUnclaimedSales(String workerId) {
    return _firestore
        .collection('provider_commission')
        .where('workerId', isEqualTo: workerId)
        .where('incentiveClaimed', isEqualTo: false)
        .snapshots()
        .map((snap) => snap.docs.map((d) {
              final data = d.data();
              data['docId'] = d.id;
              return data;
            }).toList());
  }

  /// Counts unclaimed sales. Also counts docs where incentiveClaimed field
  /// doesn't exist yet (backward compat).
  Future<List<Map<String, dynamic>>> getUnclaimedSales(String workerId) async {
    // Docs with incentiveClaimed == false
    final q1 = await _firestore
        .collection('provider_commission')
        .where('workerId', isEqualTo: workerId)
        .where('incentiveClaimed', isEqualTo: false)
        .get();

    // Docs where incentiveClaimed doesn't exist (old docs)
    // Firestore doesn't support "field not exists" queries,
    // so we fetch all for this worker and filter locally.
    final allDocs = await _firestore
        .collection('provider_commission')
        .where('workerId', isEqualTo: workerId)
        .get();

    final claimedFalseIds = q1.docs.map((d) => d.id).toSet();
    final result = <Map<String, dynamic>>[];

    for (final doc in allDocs.docs) {
      final data = doc.data();
      final claimed = data['incentiveClaimed'];
      if (claimed == null || claimed == false) {
        if (!claimedFalseIds.contains(doc.id)) {
          data['docId'] = doc.id;
          result.add(data);
        }
      }
    }

    // Merge
    for (final doc in q1.docs) {
      final data = doc.data();
      data['docId'] = doc.id;
      result.add(data);
    }

    return result;
  }

  /// Requests the incentive payment:
  /// 1. Creates an incentive_requests document
  /// 2. Marks all unclaimed provider_commission docs as claimed
  Future<void> requestIncentivePayment({
    required String workerId,
    required String shopName,
    required int salesCount,
    required double totalAppCommission,
    required double incentiveAmount,
    required double incentivePercent,
    required List<String> commissionDocIds,
  }) async {
    final batch = _firestore.batch();

    // Create incentive request document
    final requestRef = _firestore.collection('incentive_requests').doc();
    batch.set(requestRef, {
      'workerId': workerId,
      'shopName': shopName,
      'salesCount': salesCount,
      'totalAppCommission': totalAppCommission,
      'incentivePercent': incentivePercent,
      'incentiveAmount': incentiveAmount,
      'commissionDocIds': commissionDocIds,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });

    // Mark all unclaimed commission docs as claimed
    for (final docId in commissionDocIds) {
      final ref = _firestore.collection('provider_commission').doc(docId);
      batch.update(ref, {'incentiveClaimed': true});
    }

    await batch.commit();
  }
}
