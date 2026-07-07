import 'package:car_shop/features/auth/presentation/notifiers/auth_notifier.dart';
import 'package:car_shop/features/auth/presentation/providers/auth_providers.dart';
import 'package:car_shop/features/auth/presentation/screens/login_screen.dart';
import 'package:car_shop/features/auth/presentation/screens/register_screen.dart';
import 'package:car_shop/features/chat/presentation/screens/chat_screen.dart';
import 'package:car_shop/features/home/presentation/screens/home_screen.dart';
import 'package:car_shop/features/incentive/presentation/screens/incentive_screen.dart';
import 'package:car_shop/features/wallet/presentation/screens/wallet_screen.dart';
import 'package:car_shop/features/requests/data/models/request_model.dart';
import 'package:car_shop/features/notifications/presentation/screens/notifications_screen.dart';
import 'package:car_shop/features/requests/presentation/screens/submit_offer_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/login',
    refreshListenable: GoRouterRefreshStream(
      ref.watch(authNotifierProvider.notifier).stream,
    ),
    redirect: (context, state) {
      final authState = ref.read(authNotifierProvider);
      final isLoading = authState.status == AuthStatus.initial ||
          authState.status == AuthStatus.loading;
      final isAuthenticated = authState.status == AuthStatus.authenticated;
      final isAuthRoute =
          state.matchedLocation == '/login' ||
          state.matchedLocation == '/register';

      if (isLoading) return null;

      if (!isAuthenticated && !isAuthRoute) return '/login';
      if (isAuthenticated && isAuthRoute) return '/home';

      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        name: 'login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        name: 'register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/home',
        name: 'home',
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: '/submit-offer',
        name: 'submit-offer',
        builder: (context, state) => SubmitOfferScreen(
          request: state.extra as RequestModel,
        ),
      ),
      GoRoute(
        path: '/notifications',
        name: 'notifications',
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/incentive',
        name: 'incentive',
        builder: (context, state) => const IncentiveScreen(),
      ),
      GoRoute(
        path: '/wallet',
        name: 'wallet',
        builder: (context, state) => const WalletScreen(),
      ),
      GoRoute(
        path: '/chat',
        name: 'chat',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>;
          return ChatScreen(
            chatRoomId: extra['chatRoomId'] as String,
            otherUserName: extra['otherUserName'] as String,
          );
        },
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: Text('Page not found: ${state.error}'),
      ),
    ),
  );
});

class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    notifyListeners();
    _subscription = stream.asBroadcastStream().listen((_) => notifyListeners());
  }

  late final dynamic _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
