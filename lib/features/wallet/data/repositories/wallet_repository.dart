import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:rxdart/rxdart.dart';

class WalletRepository {
  final FirebaseFirestore _firestore;

  WalletRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  /// Streams wallet data by listening to provider_commission, shipment_offers,
  /// wallets, and money_requests. Updates in real-time when any of them change.
  Stream<WalletData> streamWalletData(String workerId) {
    final walletStream =
        _firestore.collection('wallets').doc(workerId).snapshots();

    final moneyDoneStream = _firestore
        .collection('money_requests')
        .where('workerId', isEqualTo: workerId)
        .where('status', isEqualTo: 'done')
        .snapshots();

    final moneyPendingStream = _firestore
        .collection('money_requests')
        .where('workerId', isEqualTo: workerId)
        .where('status', isEqualTo: 'pending')
        .snapshots();

    // Listen to provider_commission, then switchMap to listen to shipment_offers
    final commissionStream = _firestore
        .collection('provider_commission')
        .where('workerId', isEqualTo: workerId)
        .snapshots();

    return commissionStream.switchMap((commissionSnap) {
      // Extract offerIds from commission docs
      final offerIds = commissionSnap.docs
          .map((d) => (d.data()['offerId'] as String?) ?? '')
          .where((id) => id.isNotEmpty)
          .toList();

      // Create shipment_offers stream for relevant offerIds
      Stream<Set<String>> shipmentDoneStream;
      if (offerIds.isEmpty) {
        shipmentDoneStream = Stream.value(<String>{});
      } else {
        // Batch offerIds in groups of 30 (Firestore whereIn limit)
        final batches = <List<String>>[];
        for (var i = 0; i < offerIds.length; i += 30) {
          batches.add(offerIds.sublist(
              i, i + 30 > offerIds.length ? offerIds.length : i + 30));
        }

        final batchStreams = batches.map((batch) => _firestore
            .collection('shipment_offers')
            .where('offerId', whereIn: batch)
            .where('status', isEqualTo: 'done')
            .snapshots());

        shipmentDoneStream =
            CombineLatestStream.list(batchStreams.toList()).map((snapshots) {
          final doneIds = <String>{};
          for (final snap in snapshots) {
            for (final doc in snap.docs) {
              doneIds.add(doc['offerId'] as String);
            }
          }
          return doneIds;
        });
      }

      // Combine shipment_offers stream with wallet and money_requests streams
      return CombineLatestStream.combine4(
        shipmentDoneStream,
        walletStream,
        moneyDoneStream,
        moneyPendingStream,
        (Set<String> doneOfferIds, DocumentSnapshot walletDoc,
            QuerySnapshot doneSnap, QuerySnapshot pendingSnap) {
          double completedEarnings = 0.0;
          double pendingEarnings = 0.0;
          int completedCount = 0;
          int pendingCount = 0;

          for (final doc in commissionSnap.docs) {
            final data = doc.data();
            final providerCommission =
                (data['providerCommission'] as num?)?.toDouble() ?? 0.0;
            final offerId = data['offerId'] as String? ?? '';
            if (offerId.isEmpty) continue;

            if (doneOfferIds.contains(offerId)) {
              completedEarnings += providerCommission;
              completedCount++;
            } else {
              pendingEarnings += providerCommission;
              pendingCount++;
            }
          }

          double incentiveBalance = 0.0;
          if (walletDoc.exists) {
            final wData = walletDoc.data() as Map<String, dynamic>?;
            incentiveBalance =
                (wData?['incentiveBalance'] as num?)?.toDouble() ?? 0.0;
          }

          double totalWithdrawn = 0.0;
          for (final doc in doneSnap.docs) {
            final data = doc.data() as Map<String, dynamic>;
            totalWithdrawn += (data['amount'] as num?)?.toDouble() ?? 0.0;
          }

          double pendingWithdraw = 0.0;
          for (final doc in pendingSnap.docs) {
            final data = doc.data() as Map<String, dynamic>;
            pendingWithdraw += (data['amount'] as num?)?.toDouble() ?? 0.0;
          }

          return WalletData(
            completedEarnings: completedEarnings,
            pendingEarnings: pendingEarnings,
            incentiveBalance: incentiveBalance,
            completedCount: completedCount,
            pendingCount: pendingCount,
            totalWithdrawn: totalWithdrawn,
            pendingWithdraw: pendingWithdraw,
          );
        },
      );
    });
  }

  /// Calculates the total wallet balance for a worker.
  /// Balance = sum of providerCommission from provider_commission docs
  ///           where the linked shipment_offer status is "done"
  ///         + incentive earnings (from wallet doc)
  ///         - withdrawn amounts (money_requests with status "done")
  Future<WalletData> getWalletData(String workerId) async {
    // 1. Fetch all provider_commission docs for this worker
    final commissionSnap = await _firestore
        .collection('provider_commission')
        .where('workerId', isEqualTo: workerId)
        .get();

    double completedEarnings = 0.0;
    double pendingEarnings = 0.0;
    int completedCount = 0;
    int pendingCount = 0;

    // 2. For each commission doc, check shipment_offers status
    for (final doc in commissionSnap.docs) {
      final data = doc.data();
      final providerCommission =
          (data['providerCommission'] as num?)?.toDouble() ?? 0.0;
      final offerId = data['offerId'] as String? ?? '';

      if (offerId.isEmpty) continue;

      // Check shipment_offers for this offerId with status "done"
      final shipmentSnap = await _firestore
          .collection('shipment_offers')
          .where('offerId', isEqualTo: offerId)
          .where('status', isEqualTo: 'done')
          .limit(1)
          .get();

      if (shipmentSnap.docs.isNotEmpty) {
        completedEarnings += providerCommission;
        completedCount++;
      } else {
        pendingEarnings += providerCommission;
        pendingCount++;
      }
    }

    // 3. Fetch incentive balance from wallets collection
    final walletDoc =
        await _firestore.collection('wallets').doc(workerId).get();
    double incentiveBalance = 0.0;
    if (walletDoc.exists) {
      incentiveBalance =
          (walletDoc.data()?['incentiveBalance'] as num?)?.toDouble() ?? 0.0;
    }

    // 4. Fetch total withdrawn amount (money_requests with status "done")
    final moneyRequestsSnap = await _firestore
        .collection('money_requests')
        .where('workerId', isEqualTo: workerId)
        .where('status', isEqualTo: 'done')
        .get();

    double totalWithdrawn = 0.0;
    for (final doc in moneyRequestsSnap.docs) {
      totalWithdrawn +=
          (doc.data()['amount'] as num?)?.toDouble() ?? 0.0;
    }

    // 5. Fetch pending withdrawal amount
    final pendingWithdrawSnap = await _firestore
        .collection('money_requests')
        .where('workerId', isEqualTo: workerId)
        .where('status', isEqualTo: 'pending')
        .get();

    double pendingWithdraw = 0.0;
    for (final doc in pendingWithdrawSnap.docs) {
      pendingWithdraw +=
          (doc.data()['amount'] as num?)?.toDouble() ?? 0.0;
    }

    return WalletData(
      completedEarnings: completedEarnings,
      pendingEarnings: pendingEarnings,
      incentiveBalance: incentiveBalance,
      completedCount: completedCount,
      pendingCount: pendingCount,
      totalWithdrawn: totalWithdrawn,
      pendingWithdraw: pendingWithdraw,
    );
  }

  /// Adds incentive amount to wallet balance when provider requests payment.
  Future<void> addIncentiveToWallet({
    required String workerId,
    required double amount,
  }) async {
    final walletRef = _firestore.collection('wallets').doc(workerId);
    final walletDoc = await walletRef.get();

    if (walletDoc.exists) {
      await walletRef.update({
        'incentiveBalance': FieldValue.increment(amount),
        'lastUpdated': FieldValue.serverTimestamp(),
      });
    } else {
      await walletRef.set({
        'workerId': workerId,
        'incentiveBalance': amount,
        'lastUpdated': FieldValue.serverTimestamp(),
      });
    }
  }

  /// Creates a withdrawal request in money_requests collection.
  Future<void> requestWithdrawal({
    required String workerId,
    required String shopName,
    required double amount,
  }) async {
    await _firestore.collection('money_requests').add({
      'workerId': workerId,
      'shopName': shopName,
      'amount': amount,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}

class WalletData {
  final double completedEarnings;
  final double pendingEarnings;
  final double incentiveBalance;
  final int completedCount;
  final int pendingCount;
  final double totalWithdrawn;
  final double pendingWithdraw;

  double get totalBalance =>
      completedEarnings + incentiveBalance - totalWithdrawn;

  double get availableBalance =>
      completedEarnings + incentiveBalance - totalWithdrawn - pendingWithdraw;

  const WalletData({
    required this.completedEarnings,
    required this.pendingEarnings,
    required this.incentiveBalance,
    required this.completedCount,
    required this.pendingCount,
    required this.totalWithdrawn,
    required this.pendingWithdraw,
  });
}

