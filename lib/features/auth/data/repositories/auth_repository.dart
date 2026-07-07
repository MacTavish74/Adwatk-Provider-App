import 'package:car_shop/core/constants/app_constants.dart';
import 'package:car_shop/core/errors/failures.dart';
import 'package:car_shop/features/auth/data/models/user_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AuthRepository {
  final FirebaseAuth _firebaseAuth;
  final FirebaseFirestore _firestore;

  AuthRepository({
    required FirebaseAuth firebaseAuth,
    required FirebaseFirestore firestore,
  })  : _firebaseAuth = firebaseAuth,
        _firestore = firestore;

  Future<(UserModel?, Failure?)> login({
    required String emailOrPhone,
    required String password,
  }) async {
    try {
      String email = emailOrPhone.trim();
      if (!email.contains('@')) {
        final doc = await _firestore
            .collection(AppConstants.phoneLookupCollection)
            .doc(email)
            .get();
        if (!doc.exists) {
          return (null, const AuthFailure('No account found with this phone number'));
        }
        email = doc.get('email') as String;
      }

      final credential = await _firebaseAuth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      // Force token refresh so Firestore listeners get the new auth immediately
      await credential.user?.getIdToken(true);

      final uid = credential.user?.uid;
      if (uid == null) {
        return (null, const AuthFailure('Authentication failed'));
      }

      final doc = await _firestore
          .collection(AppConstants.usersCollection)
          .doc(uid)
          .get();

      if (!doc.exists || doc.data() == null) {
        await _firebaseAuth.signOut();
        return (null, const AuthFailure('User data not found'));
      }

      final userModel = UserModel.fromFirestore(doc.data()!, uid);

      if (userModel.role != AppConstants.workerRole) {
        await _firebaseAuth.signOut();
        return (null, const UnauthorizedRoleFailure());
      }

      return (userModel, null);
    } on FirebaseAuthException catch (e) {
      return (null, AuthFailure(_mapFirebaseAuthError(e.code)));
    } catch (e) {
      return (null, ServerFailure(e.toString()));
    }
  }

  Future<(UserModel?, Failure?)> register({
    required String address,
    required String shopName,
    required String phoneNumber,
    required String email,
    required String password,
    required List<String> specializations,
    double? shopLat,
    double? shopLng,
  }) async {
    try {
      final credential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final uid = credential.user?.uid;
      if (uid == null) {
        return (null, const AuthFailure('Registration failed'));
      }

      final userModel = UserModel(
        uid: uid,
        email: email.trim(),
        address: address.trim(),
        shopName: shopName.trim(),
        phoneNumber: phoneNumber.trim(),
        specializations: specializations,
        role: AppConstants.workerRole,
        createdAt: DateTime.now(),
        shopLat: shopLat,
        shopLng: shopLng,
      );

      await _firestore
          .collection(AppConstants.usersCollection)
          .doc(uid)
          .set(userModel.toFirestore());

      if (phoneNumber.trim().isNotEmpty) {
        await _firestore
            .collection(AppConstants.phoneLookupCollection)
            .doc(phoneNumber.trim())
            .set({'email': email.trim()});
      }

      return (userModel, null);
    } on FirebaseAuthException catch (e) {
      return (null, AuthFailure(_mapFirebaseAuthError(e.code)));
    } catch (e) {
      return (null, ServerFailure(e.toString()));
    }
  }

  Future<void> logout() async {
    await _firebaseAuth.signOut();
  }

  Future<UserModel?> getCurrentUser() async {
    final firebaseUser = _firebaseAuth.currentUser;
    if (firebaseUser == null) return null;

    try {
      final doc = await _firestore
          .collection(AppConstants.usersCollection)
          .doc(firebaseUser.uid)
          .get();

      if (!doc.exists || doc.data() == null) return null;

      final userModel = UserModel.fromFirestore(doc.data()!, firebaseUser.uid);

      if (userModel.role != AppConstants.workerRole) return null;

      return userModel;
    } catch (_) {
      return null;
    }
  }

  Stream<UserModel?> get authStateChanges {
    return _firebaseAuth.authStateChanges().asyncMap((firebaseUser) async {
      if (firebaseUser == null) return null;
      return getCurrentUser();
    });
  }

  String _mapFirebaseAuthError(String code) {
    switch (code) {
      case 'user-not-found':
        return 'No account found with this email';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password';
      case 'email-already-in-use':
        return 'An account already exists with this email';
      case 'weak-password':
        return 'Password is too weak';
      case 'invalid-email':
        return 'Invalid email address';
      case 'user-disabled':
        return 'This account has been disabled';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later';
      default:
        return 'An error occurred. Please try again';
    }
  }
}
