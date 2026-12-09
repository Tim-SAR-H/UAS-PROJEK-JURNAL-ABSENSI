import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;

class AuthProvider extends ChangeNotifier {
  /// FirebaseAuth bisa disuntikkan dari luar. Jika kosong, FirebaseAuth.instance
  /// baru diambil saat login/daftar, sehingga widget test Login tidak butuh Firebase.
  AuthProvider({FirebaseAuth? auth}) : _authOverride = auth;

  final FirebaseAuth? _authOverride;
  FirebaseAuth get _auth => _authOverride ?? FirebaseAuth.instance;
  StreamSubscription<User?>? _authSub;

  User? _user;
  bool _isReady = false;
  bool _isLoading = false;
  String? _errorMessage;

  User? get user => _user;
  bool get isAuthenticated => _user != null;

  /// true setelah authStateChanges mengirim status pertama (login atau belum).
  /// Splash screen menunggu nilai ini agar layar Login tidak berkedip.
  bool get isReady => _isReady;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// Mulai mendengarkan perubahan status login dari Firebase Auth (P01 & P04)
  void startListening() {
    _authSub?.cancel();
    _authSub = _auth.authStateChanges().listen(setUser);
  }

  /// Dipanggil oleh authStateChanges listener (P04)
  void setUser(User? user) {
    _user = user;
    _isReady = true;
    notifyListeners();
  }

  /// Pendaftaran akun baru via Firebase Auth
  Future<bool> register(String email, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      _user = cred.user;
      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = pesanError(e.code);
      return false;
    } catch (e) {
      _errorMessage = 'Terjadi kesalahan: $e';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Masuk dengan email & password
  Future<bool> login(String email, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      _user = cred.user;
      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = pesanError(e.code);
      return false;
    } catch (e) {
      _errorMessage = 'Terjadi kesalahan: $e';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Keluar dari sesi login
  Future<void> logout() async {
    await _auth.signOut();
    _user = null;
    notifyListeners();
  }

  /// Pemetaan kode error Firebase ke pesan bahasa Indonesia (Sesuai Materi P04).
  /// Dibuat static agar bisa diuji tanpa Firebase.
  static String pesanError(String code) {
    if (code == 'user-not-found' ||
        code == 'invalid-credential' ||
        code == 'wrong-password') {
      return 'Email atau password yang Anda masukkan salah.';
    } else if (code == 'email-already-in-use') {
      return 'Email ini sudah terdaftar. Silakan login.';
    } else if (code == 'weak-password') {
      return 'Password terlalu lemah. Minimal 6 karakter.';
    } else if (code == 'invalid-email') {
      return 'Format penulisan email tidak valid.';
    } else if (code == 'configuration-not-found') {
      return 'Firebase Auth belum aktif: Aktifkan Email/Password di Firebase Console.';
    } else if (code == 'network-request-failed') {
      return 'Koneksi internet bermasalah. Periksa jaringan Anda.';
    } else if (code == 'too-many-requests') {
      return 'Terlalu banyak percobaan gagal. Silakan tunggu beberapa saat.';
    } else {
      return 'Gagal melakukan autentikasi ($code).';
    }
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }
}
