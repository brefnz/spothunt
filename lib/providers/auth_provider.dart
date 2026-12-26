import 'dart:async';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  final FirestoreService _firestoreService = FirestoreService();

  User? _user;
  bool _isLoading = false;
  String? _errorMessage;

  StreamSubscription<User?>? _authSubscription;

  AuthProvider() {
    _user = _authService.currentUser;

    _authSubscription = _authService.authStateChanges.listen((user) {
      _user = user;
      notifyListeners();
    });
  }

  User? get user => _user;
  bool get isLoading => _isLoading;
  bool get isLoggedIn => _user != null;
  String? get errorMessage => _errorMessage;

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  Future<void> register({
    required String email,
    required String password,
    required String displayName,
  }) async {
    _setLoading(true);
    _errorMessage = null;

    try {
      final credential = await _authService.register(
        email: email,
        password: password,
      );

      final newUser = credential.user;

      if (newUser == null) {
        throw Exception('Registrasi gagal.');
      }

      final name = displayName.trim();

      // Simpan nama ke Firebase Authentication.
      await newUser.updateDisplayName(name);
      await newUser.reload();

      final refreshedUser = _authService.currentUser;

      if (refreshedUser == null) {
        throw Exception('Data akun tidak berhasil diperbarui.');
      }

      // Simpan data pengguna ke Firestore.
      final userModel = UserModel(
        uid: refreshedUser.uid,
        email: refreshedUser.email ?? email.trim(),
        displayName: name,
        photoUrl: null,
        createdAt: DateTime.now(),
      );

      await _firestoreService.createUser(userModel);

      _user = refreshedUser;
      notifyListeners();
    } on FirebaseAuthException catch (e) {
      _errorMessage = e.message ?? 'Registrasi gagal.';
      rethrow;
    } catch (e) {
      _errorMessage = e.toString();
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> login({required String email, required String password}) async {
    _setLoading(true);
    _errorMessage = null;

    try {
      final credential = await _authService.login(
        email: email,
        password: password,
      );

      final loggedInUser = credential.user;

      if (loggedInUser == null) {
        throw Exception('Login gagal.');
      }

      // Ambil data pengguna dari Firestore.
      final userModel = await _firestoreService.getUser(loggedInUser.uid);

      // Sinkronkan nama Firestore ke Firebase Authentication.
      if (userModel != null &&
          userModel.displayName.trim().isNotEmpty &&
          loggedInUser.displayName != userModel.displayName.trim()) {
        await loggedInUser.updateDisplayName(userModel.displayName.trim());

        await loggedInUser.reload();
      }

      _user = _authService.currentUser ?? loggedInUser;
      notifyListeners();
    } on FirebaseAuthException catch (e) {
      _errorMessage = e.message ?? 'Login gagal.';
      rethrow;
    } catch (e) {
      _errorMessage = e.toString();
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> loginWithGoogle() async {
    _setLoading(true);
    _errorMessage = null;

    try {
      final credential = await _authService.loginWithGoogle();
      final googleUser = credential.user;

      if (googleUser == null) {
        throw Exception('Login Google gagal.');
      }

      // Buat data di Firestore hanya untuk pengguna baru.
      final existing = await _firestoreService.getUser(googleUser.uid);

      if (existing == null) {
        await _firestoreService.createUser(
          UserModel(
            uid: googleUser.uid,
            email: googleUser.email ?? '',
            displayName: googleUser.displayName ?? 'Pengguna',
            photoUrl: googleUser.photoURL,
            createdAt: DateTime.now(),
          ),
        );
      }

      _user = googleUser;
    } on FirebaseAuthException catch (e) {
      _errorMessage = e.message ?? 'Login Google gagal.';
      rethrow;
    } catch (e) {
      _errorMessage = e.toString();
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> logout() async {
    _setLoading(true);

    try {
      await _authService.logout();
      _user = null;
    } catch (e) {
      _errorMessage = e.toString();
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }
}
