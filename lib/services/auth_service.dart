
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

import '../firebase_options.dart';
import '../models/user_model.dart';
import '../utils/firebase_emulator_config.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static const List<String> _allowedRoles = [
    'owner',
    'staf gudang',
    'staf dapur',
    'kasir',
  ];

  // Role yang bisa dipilih saat mendaftar.
  static List<String> get registrableRoles => _allowedRoles;

  // Mendaftarkan akun baru.
  // Memakai instance Firebase kedua supaya sesi utama tidak berubah
  // (AuthWrapper tidak ikut terpicu sebelum profil Firestore selesai dibuat).
  Future<void> register({
    required String name,
    required String email,
    required String password,
    required String role,
  }) async {
    if (!_allowedRoles.contains(role)) {
      throw Exception('Role tidak valid.');
    }

    const appName = 'registerApp';
    FirebaseApp registerApp;
    try {
      registerApp = Firebase.app(appName);
    } catch (_) {
      registerApp = await Firebase.initializeApp(
        name: appName,
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }

    await FirebaseEmulatorConfig.configureSecondaryApp(registerApp);

    final registerAuth = FirebaseAuth.instanceFor(app: registerApp);
    final registerStore = FirebaseFirestore.instanceFor(app: registerApp);

    try {
      final credential = await registerAuth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final newUser = credential.user;
      if (newUser == null) {
        throw Exception('Pendaftaran gagal. Coba lagi.');
      }

      await registerStore.collection('users').doc(newUser.uid).set({
        'uid': newUser.uid,
        'name': name.trim(),
        'email': email.trim(),
        'role': role,
        'isActive': true,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'email-already-in-use':
          throw Exception('Email sudah terdaftar.');
        case 'invalid-email':
          throw Exception('Format email tidak valid.');
        case 'weak-password':
          throw Exception('Kata sandi terlalu lemah.');
        default:
          throw Exception(e.message ?? 'Pendaftaran gagal.');
      }
    } finally {
      await registerAuth.signOut();
    }
  }

  // Mengambil dan memvalidasi profil pengguna.
  Future<UserModel?> _getValidProfile(User firebaseUser) async {
    final document = await _firestore
        .collection('users')
        .doc(firebaseUser.uid)
        .get();

    if (!document.exists || document.data() == null) {
      return null;
    }

    final userData = document.data()!;

    if (userData['uid'] != firebaseUser.uid ||
        userData['isActive'] != true ||
        !_allowedRoles.contains(userData['role'])) {
      return null;
    }

    return UserModel.fromMap(userData);
  }

  // Login menggunakan email dan password.
  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final firebaseUser = credential.user;

    if (firebaseUser == null) {
      throw Exception('Login gagal. Pengguna tidak ditemukan.');
    }

    final userProfile = await _getValidProfile(firebaseUser);

    if (userProfile == null) {
      await _auth.signOut();
      throw Exception(
        'Profil pengguna tidak valid, tidak aktif, atau role tidak dikenali.',
      );
    }

    return userProfile;
  }

  // Mengambil profil pengguna yang sedang login.
  Future<UserModel?> getCurrentUserProfile() async {
    final firebaseUser = _auth.currentUser;

    if (firebaseUser == null) {
      return null;
    }

    final userProfile = await _getValidProfile(firebaseUser);

    if (userProfile == null) {
      await _auth.signOut();
      return null;
    }

    return userProfile;
  }

  // Memantau status autentikasi.
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Logout.
  Future<void> logout() async {
    await _auth.signOut();
  }
}
