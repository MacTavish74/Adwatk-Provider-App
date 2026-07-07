import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rxdart/rxdart.dart';
import 'package:car_shop/features/auth/presentation/notifiers/auth_notifier.dart';
import 'package:car_shop/features/auth/presentation/providers/auth_providers.dart';
import 'package:car_shop/features/incentive/data/repositories/incentive_repository.dart';

// Re-export so incentive screens can read the dynamic commission %
export 'package:car_shop/features/requests/presentation/providers/requests_providers.dart'
    show appCommissionProvider;

final incentiveRepositoryProvider = Provider<IncentiveRepository>((ref) {
  return IncentiveRepository();
});

/// Streams all unclaimed provider_commission docs for the current worker
/// where the linked shipment_offer status is "done".
/// Listens to both provider_commission AND shipment_offers for real-time updates.
final unclaimedSalesProvider =
    StreamProvider<List<Map<String, dynamic>>>((ref) {
  final authState = ref.watch(authNotifierProvider);
  if (authState.status != AuthStatus.authenticated || authState.user == null) {
    return Stream.value([]);
  }
  final uid = authState.user!.uid;
  final firestore = FirebaseFirestore.instance;

  // Listen to provider_commission, then switchMap to also listen to shipment_offers
  return firestore
      .collection('provider_commission')
      .where('workerId', isEqualTo: uid)
      .snapshots()
      .switchMap((commissionSnap) {
    // Filter unclaimed docs
    final unclaimedDocs = commissionSnap.docs.where((doc) {
      final claimed = doc.data()['incentiveClaimed'];
      return claimed == null || claimed == false;
    }).toList();

    if (unclaimedDocs.isEmpty) {
      return Stream.value(<Map<String, dynamic>>[]);
    }

    // Get offerIds to listen for
    final offerIds = unclaimedDocs
        .map((d) => d.data()['offerId'] as String? ?? '')
        .where((id) => id.isNotEmpty)
        .toList();

    if (offerIds.isEmpty) {
      return Stream.value(<Map<String, dynamic>>[]);
    }

    // Listen to shipment_offers for these offerIds (batch in groups of 30)
    final batches = <List<String>>[];
    for (var i = 0; i < offerIds.length; i += 30) {
      batches.add(offerIds.sublist(
          i, i + 30 > offerIds.length ? offerIds.length : i + 30));
    }

    final shipmentStreams = batches.map((batch) => firestore
        .collection('shipment_offers')
        .where('offerId', whereIn: batch)
        .where('status', isEqualTo: 'done')
        .snapshots());

    return CombineLatestStream.list(shipmentStreams.toList()).map((snapshots) {
      final doneOfferIds = <String>{};
      for (final snap in snapshots) {
        for (final doc in snap.docs) {
          doneOfferIds.add(doc['offerId'] as String);
        }
      }

      return unclaimedDocs
          .where((doc) => doneOfferIds.contains(doc.data()['offerId']))
          .map((doc) {
        final data = doc.data();
        data['docId'] = doc.id;
        return data;
      }).toList();
    });
  });
});

/// The minimum number of sales required to request incentive payment.
const int incentiveMinSales = 3;
