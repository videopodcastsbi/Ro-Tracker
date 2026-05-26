import 'package:firebase_auth/firebase_auth.dart';

/// Service class untuk mengelola semua operasi Firebase Authentication.
/// Memisahkan logika autentikasi dari UI agar kode lebih bersih dan mudah dikelola.
class AuthService {
  // Singleton instance dari FirebaseAuth
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Getter untuk mendapatkan user yang sedang login
  User? get currentUser => _auth.currentUser;

  // Stream untuk memantau perubahan status autentikasi
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Register (Daftar) akun baru menggunakan email dan password.
  /// Mengembalikan [User] jika berhasil, atau melempar exception jika gagal.
  Future<User?> registerWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      final UserCredential credential =
          await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      return credential.user;
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    }
  }

  /// Login menggunakan email dan password.
  /// Mengembalikan [User] jika berhasil, atau melempar exception jika gagal.
  Future<User?> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      final UserCredential credential =
          await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return credential.user;
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    }
  }

  /// Logout dari akun yang sedang aktif.
  Future<void> signOut() async {
    await _auth.signOut();
  }

  /// Menangani exception dari Firebase Auth dan mengembalikan pesan error yang user-friendly.
  String _handleAuthException(FirebaseAuthException e) {
    switch (e.code) {
      case 'weak-password':
        return 'Password terlalu lemah. Gunakan minimal 6 karakter.';
      case 'email-already-in-use':
        return 'Email sudah terdaftar. Silakan gunakan email lain.';
      case 'invalid-email':
        return 'Format email tidak valid.';
      case 'user-not-found':
        return 'Akun tidak ditemukan. Silakan daftar terlebih dahulu.';
      case 'wrong-password':
        return 'Password salah. Silakan coba lagi.';
      case 'user-disabled':
        return 'Akun ini telah dinonaktifkan.';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan. Silakan coba lagi nanti.';
      case 'invalid-credential':
        return 'Email atau password salah.';
      default:
        return 'Terjadi kesalahan: ${e.message}';
    }
  }
}
