import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:car_shop/features/auth/presentation/notifiers/auth_notifier.dart';
import 'package:car_shop/features/auth/presentation/providers/auth_providers.dart';
import 'package:car_shop/features/requests/data/models/offer_model.dart';
import 'package:car_shop/features/requests/data/models/request_model.dart';
import 'package:car_shop/features/requests/data/models/sale_part_model.dart';
import 'package:car_shop/features/requests/data/repositories/requests_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final requestsRepositoryProvider = Provider<RequestsRepository>((ref) {
  return RequestsRepository();
});

/// Fetches the latest app commission percentage from Firestore.
/// Only starts listening once the user is authenticated.
final appCommissionProvider = StreamProvider<double>((ref) {
  final authState = ref.watch(authNotifierProvider);
  if (authState.status != AuthStatus.authenticated) {
    return Stream.value(0.0);
  }
  return FirebaseFirestore.instance
      .collection('app_commission')
      .limit(1)
      .snapshots()
      .map((snap) {
    if (snap.docs.isEmpty) return 0.0;
    final data = snap.docs.first.data();
    final value = data['value'];
    if (value is int) return value.toDouble();
    if (value is double) return value;
    return 0.0;
  });
});

/// Set of request IDs that have at least one accepted offer.
final acceptedRequestIdsProvider = StreamProvider<Set<String>>((ref) {
  return FirebaseFirestore.instance
      .collection('offers')
      .where('status', isEqualTo: 'accepted')
      .snapshots()
      .map((snap) => snap.docs
          .map((d) => d.data()['requestId'] as String? ?? '')
          .where((id) => id.isNotEmpty)
          .toSet());
});

final allRequestsProvider = StreamProvider<List<RequestModel>>((ref) {
  final authState = ref.watch(authNotifierProvider);
  if (authState.status != AuthStatus.authenticated) return const Stream.empty();
  final user = authState.user;
  final specs = user?.specializations ?? [];
  final acceptedIds = ref.watch(acceptedRequestIdsProvider).valueOrNull ?? {};
  return ref.watch(requestsRepositoryProvider).getAllRequests().map((requests) {
    // Filter out requests that are completed or have an accepted offer
    final active = requests.where((r) =>
        r.status != 'completed' && !acceptedIds.contains(r.id)).toList();
    if (specs.isEmpty) return active;
    return active.where((r) {
      if (r.carType.isEmpty) return true; // show requests without carType to all
      final normalized =
          r.carType[0].toUpperCase() + r.carType.substring(1).toLowerCase();
      return specs.contains(normalized);
    }).toList();
  });
});

final workerOffersProvider = StreamProvider<List<OfferModel>>((ref) {
  final user = ref.watch(authNotifierProvider).user;
  if (user == null) return const Stream.empty();
  return ref.watch(requestsRepositoryProvider).getWorkerOffers(user.uid);
});

class OfferSubmitState {
  final bool isLoading;
  final String? error;
  final bool success;

  const OfferSubmitState({
    this.isLoading = false,
    this.error,
    this.success = false,
  });

  OfferSubmitState copyWith({bool? isLoading, String? error, bool? success}) {
    return OfferSubmitState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      success: success ?? this.success,
    );
  }
}

final offerSubmitProvider =
    StateNotifierProvider.autoDispose<OfferSubmitNotifier, OfferSubmitState>(
        (ref) {
  return OfferSubmitNotifier(
    ref.read(requestsRepositoryProvider),
    ref.read(authNotifierProvider).user,
  );
});

/// Fetches a single request by ID (cached per request).
final requestByIdProvider =
    FutureProvider.autoDispose.family<RequestModel?, String>((ref, requestId) async {
  final repo = ref.watch(requestsRepositoryProvider);
  return repo.getRequestById(requestId);
});

final pendingOffersCountProvider = Provider<int>((ref) {
  final offers = ref.watch(workerOffersProvider).valueOrNull ?? [];
  return offers.where((o) => o.status == 'pending').length;
});

final acceptedOffersCountProvider = Provider<int>((ref) {
  final offers = ref.watch(workerOffersProvider).valueOrNull ?? [];
  return offers.where((o) => o.status == 'accepted').length;
});

class OfferSubmitNotifier extends StateNotifier<OfferSubmitState> {
  final RequestsRepository _repo;
  final dynamic _user;

  OfferSubmitNotifier(this._repo, this._user)
      : super(const OfferSubmitState());

  Future<bool> submit({
    required String requestId,
    required String customerId,
    required double price,
    required String condition,
    required String warrantyPeriod,
  }) async {
    if (_user == null) return false;
    state = state.copyWith(isLoading: true, error: null, success: false);
    try {
      await _repo.submitOffer(
        requestId: requestId,
        customerId: customerId,
        workerId: _user.uid,
        workerName: _user.shopName,
        shopName: _user.shopName,
        price: price,
        condition: condition,
        warrantyPeriod: warrantyPeriod,
        storeLat: _user.shopLat,
        storeLng: _user.shopLng,
      );
      state = state.copyWith(isLoading: false, success: true);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }
}

/// Stream all sale_parts filtered by shop specializations
final allSalePartsProvider = StreamProvider<List<SalePartModel>>((ref) {
  final authState = ref.watch(authNotifierProvider);
  if (authState.status != AuthStatus.authenticated) return const Stream.empty();
  final specs = authState.user?.specializations ?? [];

  return FirebaseFirestore.instance
      .collection('sale_parts')
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((snap) {
    final all = snap.docs
        .map((d) => SalePartModel.fromMap(d.data(), d.id))
        .toList();
    if (specs.isEmpty) return all;
    return all.where((p) {
      if (p.carType.isEmpty) return true;
      final normalized =
          p.carType[0].toUpperCase() + p.carType.substring(1).toLowerCase();
      return specs.contains(normalized);
    }).toList();
  });
});
