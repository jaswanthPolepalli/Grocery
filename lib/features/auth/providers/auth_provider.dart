import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/service_providers.dart';
import '../../../services/firestore_service.dart';
import '../../../models/models.dart';

// ─── Auth providers ────────────────────────────────────────

final firebaseAuthProvider = Provider<FirebaseAuth>((ref) {
  return FirebaseAuth.instance;
});

final authStateProvider = StreamProvider<User?>((ref) {
  return ref.read(firebaseAuthProvider).authStateChanges();
});

// ─── Auth state for phone OTP flow ─────────────────────────

enum AuthStatus { initial, codeSent, verifying, verified, error }

class AuthState {
  final AuthStatus status;
  final String? verificationId;
  final String? errorMessage;
  final int? resendToken;

  const AuthState({
    this.status = AuthStatus.initial,
    this.verificationId,
    this.errorMessage,
    this.resendToken,
  });

  AuthState copyWith({
    AuthStatus? status,
    String? verificationId,
    String? errorMessage,
    int? resendToken,
  }) {
    return AuthState(
      status: status ?? this.status,
      verificationId: verificationId ?? this.verificationId,
      errorMessage: errorMessage ?? this.errorMessage,
      resendToken: resendToken ?? this.resendToken,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  final FirebaseAuth _auth;
  final FirestoreService _firestoreService;

  AuthNotifier(this._auth, this._firestoreService)
      : super(const AuthState());

  /// Send OTP to the given phone number.
  Future<void> sendOtp(String phoneNumber) async {
    state = state.copyWith(status: AuthStatus.verifying);

    await _auth.verifyPhoneNumber(
      phoneNumber: '+91$phoneNumber',
      timeout: const Duration(seconds: 60),
      verificationCompleted: (PhoneAuthCredential credential) async {
        // Auto-sign-in on Android
        await _signInWithCredential(credential);
      },
      verificationFailed: (FirebaseAuthException e) {
        state = AuthState(
          status: AuthStatus.error,
          errorMessage: e.message ?? 'Verification failed',
        );
      },
      codeSent: (String verificationId, int? resendToken) {
        state = AuthState(
          status: AuthStatus.codeSent,
          verificationId: verificationId,
          resendToken: resendToken,
        );
      },
      codeAutoRetrievalTimeout: (String verificationId) {
        if (state.status == AuthStatus.codeSent) {
          state = state.copyWith(verificationId: verificationId);
        }
      },
      forceResendingToken: state.resendToken,
    );
  }

  /// Verify the OTP code entered by the user.
  Future<void> verifyOtp(String otp) async {
    if (state.verificationId == null) {
      state = state.copyWith(
        status: AuthStatus.error,
        errorMessage: 'No verification ID. Please resend OTP.',
      );
      return;
    }

    state = state.copyWith(status: AuthStatus.verifying);

    final credential = PhoneAuthProvider.credential(
      verificationId: state.verificationId!,
      smsCode: otp,
    );

    await _signInWithCredential(credential);
  }

  Future<void> _signInWithCredential(PhoneAuthCredential credential) async {
    try {
      final userCredential = await _auth.signInWithCredential(credential);
      final user = userCredential.user;

      if (user != null) {
        // Check if user exists in Firestore; if not, create
        final existing = await _firestoreService.getUser(user.uid);
        if (existing == null) {
          await _firestoreService.saveUser(AppUser(
            uid: user.uid,
            phone: user.phoneNumber ?? '',
            createdAt: DateTime.now(),
          ));
        }
      }

      state = state.copyWith(status: AuthStatus.verified);
    } on FirebaseAuthException catch (e) {
      state = AuthState(
        status: AuthStatus.error,
        errorMessage: e.message ?? 'Invalid OTP',
      );
    }
  }

  /// Sign out.
  Future<void> signOut() async {
    await _auth.signOut();
    state = const AuthState();
  }

  /// Reset state.
  void reset() {
    state = const AuthState();
  }
}

final authNotifierProvider =
    StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(
    ref.read(firebaseAuthProvider),
    ref.read(firestoreServiceProvider),
  );
});

// ─── Current user profile provider ─────────────────────────

final currentUserProvider = FutureProvider<AppUser?>((ref) async {
  final authState = ref.watch(authStateProvider);
  final firebaseUser = authState.value;
  if (firebaseUser == null) return null;
  return ref.read(firestoreServiceProvider).getUser(firebaseUser.uid);
});
