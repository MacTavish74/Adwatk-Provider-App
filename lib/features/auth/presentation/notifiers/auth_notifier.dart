import 'package:car_shop/core/services/notification_service.dart';
import 'package:car_shop/features/auth/data/models/user_model.dart';
import 'package:car_shop/features/auth/data/repositories/auth_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum AuthStatus { initial, authenticated, unauthenticated, loading, error }

class AuthState {
  final AuthStatus status;
  final UserModel? user;
  final String? errorMessage;

  const AuthState({
    required this.status,
    this.user,
    this.errorMessage,
  });

  const AuthState.initial()
      : status = AuthStatus.initial,
        user = null,
        errorMessage = null;

  AuthState copyWith({
    AuthStatus? status,
    UserModel? user,
    String? errorMessage,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: user ?? this.user,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  final AuthRepository _repository;

  AuthNotifier(this._repository) : super(const AuthState.initial()) {
    _init();
  }

  Future<void> _init() async {
    state = state.copyWith(status: AuthStatus.loading);
    final user = await _repository.getCurrentUser();
    if (user != null) {
      state = AuthState(status: AuthStatus.authenticated, user: user);
      await NotificationService.saveTokenToFirestore();
      NotificationService.listenForNewRequests(user.uid, specializations: user.specializations);
      NotificationService.listenForOfferResponses(user.uid);
    } else {
      state = const AuthState(status: AuthStatus.unauthenticated);
    }
  }

  Future<bool> login({
    required String emailOrPhone,
    required String password,
  }) async {
    state = state.copyWith(status: AuthStatus.loading, errorMessage: null);
    final (user, failure) = await _repository.login(
      emailOrPhone: emailOrPhone,
      password: password,
    );
    if (failure != null) {
      state = AuthState(status: AuthStatus.error, errorMessage: failure.message);
      return false;
    }
    state = AuthState(status: AuthStatus.authenticated, user: user);
    await NotificationService.saveTokenToFirestore();
    NotificationService.listenForNewRequests(user!.uid, specializations: user.specializations);
    NotificationService.listenForOfferResponses(user.uid);
    return true;
  }

  Future<bool> register({
    required String address,
    required String shopName,
    required String phoneNumber,
    required String email,
    required String password,
    required List<String> specializations,
    double? shopLat,
    double? shopLng,
  }) async {
    state = state.copyWith(status: AuthStatus.loading, errorMessage: null);
    final (user, failure) = await _repository.register(
      address: address,
      shopName: shopName,
      phoneNumber: phoneNumber,
      email: email,
      password: password,
      specializations: specializations,
      shopLat: shopLat,
      shopLng: shopLng,
    );
    if (failure != null) {
      state = AuthState(status: AuthStatus.error, errorMessage: failure.message);
      return false;
    }
    state = AuthState(status: AuthStatus.authenticated, user: user);
    await NotificationService.saveTokenToFirestore();
    NotificationService.listenForNewRequests(user!.uid, specializations: user.specializations);
    NotificationService.listenForOfferResponses(user.uid);
    return true;
  }

  Future<void> logout() async {
    NotificationService.stopListening();
    await NotificationService.removeToken();
    await _repository.logout();
    state = const AuthState(status: AuthStatus.unauthenticated);
  }

  void clearError() {
    if (state.status == AuthStatus.error) {
      state = AuthState(status: AuthStatus.unauthenticated, user: state.user);
    }
  }
}
