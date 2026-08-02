import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'auth_event.dart';
import 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;

  // Use the correct database URL for your Firebase project
  final DatabaseReference _database = FirebaseDatabase.instanceFor(
    app: Firebase.app(),
    databaseURL: "https://pindpanda-default-rtdb.asia-southeast1.firebasedatabase.app",
  ).ref();

  AuthBloc() : super(AuthInitial()) {
    on<CheckAuthStatusEvent>(_onCheckAuthStatus);
    on<LoginEvent>(_onLogin);
    on<RegisterEvent>(_onRegister);
    on<LogoutEvent>(_onLogout);
    on<SendPasswordResetEvent>(_onSendPasswordReset);
    on<SkipLoginEvent>(_onSkipLogin);
    on<ShowLoginEvent>(_onShowLogin);
    on<UpdateProfileEvent>(_onUpdateProfile);
  }

  Future<void> _onCheckAuthStatus(
      CheckAuthStatusEvent event,
      Emitter<AuthState> emit,
      ) async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user != null) {
        final prefs = await SharedPreferences.getInstance();

        // Check for pending profile update
        final pendingName = prefs.getString('pending_profile_name_update');
        if (pendingName != null && pendingName.isNotEmpty) {
          try {
            await _database.child('users/${user.uid}').update({
              'name': pendingName,
            });
            await prefs.remove('pending_profile_name_update');
          } catch (_) {}
        }

        // Get user data from Firebase
        Map? userData;
        try {
          final snapshot = await _database.child('users/${user.uid}').get();
          userData = snapshot.value as Map?;
        } catch (_) {}

        final String name = userData?['name'] ??
            user.displayName ??
            prefs.getString('cached_profile_name') ??
            'User';
        final String email = user.email ??
            prefs.getString('cached_profile_email') ??
            '';

        // Cache profile data
        if (userData?['name'] != null) {
          await prefs.setString('cached_profile_name', userData!['name']);
        } else if (user.displayName != null) {
          await prefs.setString('cached_profile_name', user.displayName!);
        }
        if (user.email != null) {
          await prefs.setString('cached_profile_email', user.email!);
        }

        emit(Authenticated(
          name: name,
          email: email,
          userId: user.uid,
        ));
      } else {
        final prefs = await SharedPreferences.getInstance();
        final isSkipped = prefs.getBool('is_skipped') ?? false;
        if (isSkipped) {
          emit(const AuthBypassed());
        } else {
          emit(Unauthenticated());
        }
      }
    } catch (e) {
      emit(AuthFailure(error: 'Auth check failed: ${e.toString()}'));
    }
  }

  Future<void> _onLogin(LoginEvent event, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    try {
      final userCredential = await _firebaseAuth.signInWithEmailAndPassword(
        email: event.email,
        password: event.password,
      );

      final user = userCredential.user;
      if (user == null) {
        emit(const AuthFailure(error: 'Login failed: User not found'));
        return;
      }

      // Check if user profile exists
      final snapshot = await _database.child('users/${user.uid}').get();

      if (!snapshot.exists) {
        await _firebaseAuth.signOut();
        emit(const AuthFailure(error: 'No user profile found. Please sign up first!'));
        return;
      }

      final userData = snapshot.value as Map?;
      final String name = userData?['name'] ?? 'User';
      final String email = user.email ?? '';

      // Cache profile data
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('cached_profile_name', name);
      await prefs.setString('cached_profile_email', email);

      // Remove skip flag if it exists
      await prefs.remove('is_skipped');

      emit(Authenticated(
        name: name,
        email: email,
        userId: user.uid,
      ));
    } on FirebaseAuthException catch (e) {
      String message = 'Login failed';
      if (e.code == 'user-not-found') {
        message = 'No user found with this email. Please sign up first!';
      } else if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        message = 'Incorrect email or password.';
      } else if (e.code == 'invalid-email') {
        message = 'Invalid email address.';
      } else if (e.code == 'too-many-requests') {
        message = 'Too many failed login attempts. Please try again later.';
      } else {
        message = e.message ?? 'Authentication failed.';
      }
      emit(AuthFailure(error: message));
    } catch (e) {
      emit(AuthFailure(error: 'Login failed: ${e.toString()}'));
    }
  }

  Future<void> _onRegister(RegisterEvent event, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    try {
      final userCredential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: event.email,
        password: event.password,
      );

      final user = userCredential.user;
      if (user == null) {
        emit(const AuthFailure(error: 'Registration failed: User creation failed'));
        return;
      }

      // Store user data in Firebase Database
      await _database.child('users/${user.uid}').set({
        'name': event.name,
        'email': event.email,
        'createdAt': DateTime.now().toIso8601String(),
      });

      // Update display name
      await user.updateDisplayName(event.name);

      // Cache profile locally
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('cached_profile_name', event.name);
      await prefs.setString('cached_profile_email', event.email);

      // Remove skip flag if it exists
      await prefs.remove('is_skipped');

      emit(Authenticated(
        name: event.name,
        email: event.email,
        userId: user.uid,
      ));
    } on FirebaseAuthException catch (e) {
      String message = 'Registration failed';
      switch (e.code) {
        case 'email-already-in-use':
          message = 'Email already in use. Please use a different email.';
          break;
        case 'invalid-email':
          message = 'Invalid email address.';
          break;
        case 'weak-password':
          message = 'Password is too weak. Please use at least 6 characters.';
          break;
        default:
          message = e.message ?? 'Registration failed';
      }
      emit(AuthFailure(error: message));
    } catch (e) {
      emit(AuthFailure(error: 'Registration failed: ${e.toString()}'));
    }
  }

  Future<void> _onLogout(LogoutEvent event, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    try {
      await _firebaseAuth.signOut();
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('is_skipped');
      await prefs.remove('cached_profile_name');
      await prefs.remove('cached_profile_email');
      emit(Unauthenticated());
    } catch (e) {
      emit(AuthFailure(error: 'Logout failed: ${e.toString()}'));
    }
  }

  Future<void> _onSendPasswordReset(
      SendPasswordResetEvent event,
      Emitter<AuthState> emit,
      ) async {
    emit(AuthLoading());
    try {
      await _firebaseAuth.sendPasswordResetEmail(email: event.email);
      emit(const AuthFailure(error: 'Password reset email sent! Please check your inbox.'));
    } catch (e) {
      emit(AuthFailure(error: 'Password reset failed: ${e.toString()}'));
    }
  }

  Future<void> _onSkipLogin(SkipLoginEvent event, Emitter<AuthState> emit) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('is_skipped', true);
      emit(const AuthBypassed());
    } catch (e) {
      emit(AuthFailure(error: 'Failed to skip login: ${e.toString()}'));
    }
  }

  Future<void> _onShowLogin(ShowLoginEvent event, Emitter<AuthState> emit) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('is_skipped');
      emit(Unauthenticated());
    } catch (e) {
      emit(AuthFailure(error: 'Failed to show login screen: ${e.toString()}'));
    }
  }

  Future<void> _onUpdateProfile(UpdateProfileEvent event, Emitter<AuthState> emit) async {
    final user = _firebaseAuth.currentUser;
    if (user != null) {
      try {
        await _database.child('users/${user.uid}').update({
          'name': event.name,
        });

        final prefs = await SharedPreferences.getInstance();
        await prefs.remove('pending_profile_name_update');
        await prefs.setString('cached_profile_name', event.name);
      } catch (_) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('pending_profile_name_update', event.name);
      }

      try {
        await user.updateDisplayName(event.name);
      } catch (_) {}

      add(CheckAuthStatusEvent());
    }
  }
}