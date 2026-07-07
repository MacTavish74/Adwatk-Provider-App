import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:car_shop/features/auth/presentation/notifiers/auth_notifier.dart';
import 'package:car_shop/features/auth/presentation/providers/auth_providers.dart';
import 'package:car_shop/features/wallet/data/repositories/wallet_repository.dart';

final walletRepositoryProvider = Provider<WalletRepository>((ref) {
  return WalletRepository();
});

/// Streams wallet data in real-time for the current worker.
/// Automatically updates when any relevant Firestore data changes.
final walletDataProvider = StreamProvider<WalletData>((ref) {
  final authState = ref.watch(authNotifierProvider);
  if (authState.status != AuthStatus.authenticated || authState.user == null) {
    return Stream.value(const WalletData(
      completedEarnings: 0,
      pendingEarnings: 0,
      incentiveBalance: 0,
      completedCount: 0,
      pendingCount: 0,
      totalWithdrawn: 0,
      pendingWithdraw: 0,
    ));
  }
  final repo = ref.read(walletRepositoryProvider);
  return repo.streamWalletData(authState.user!.uid);
});
