import 'dart:async';
import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/api_endpoints.dart';
import '../services/api_service.dart';
import '../services/firebase_service.dart';
import '../../models/pengguna_model.dart';

class AuthProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  final FirebaseService _firebaseService = FirebaseService();

  PenggunaModel? _pengguna;
  bool _isLoading = true;
  String? _errorMessage;
  String? _infoMessage;

  PenggunaModel? get pengguna => _pengguna;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _pengguna != null;
  String? get errorMessage => _errorMessage;
  /// Pesan non-error terakhir (mis. pendaftaran menunggu aktivasi admin).
  String? get infoMessage => _infoMessage;

  AuthProvider() {
    loadStoredSession();
  }

  Future<void> loadStoredSession() async {
    _isLoading = true;
    notifyListeners();

    try {
      final token = await _apiService.loadToken();
      if (token != null && token.isNotEmpty) {
        try {
          final prefs = await SharedPreferences.getInstance();
          final userDataString = prefs.getString('user_data');
          if (userDataString != null) {
            _pengguna = PenggunaModel.fromJson(jsonDecode(userDataString));
          }
        } catch (_) {}

        // Ambil profil terbaru dari API
        try {
          final res = await _apiService.get(ApiEndpoints.profil);
          if (res['data'] != null) {
            _pengguna = PenggunaModel.fromJson(res['data']);
            try {
              final prefs = await SharedPreferences.getInstance();
              await prefs.setString('user_data', jsonEncode(_pengguna!.toJson()));
            } catch (_) {}
          }
        } catch (_) {
          // Tetap gunakan sesi offline/in-memory jika ada
        }
      }
    } catch (_) {
      await _apiService.setToken(null);
      _pengguna = null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> login(String identitas, String kataSandi) async {
    _isLoading = true;
    _errorMessage = null;
    _infoMessage = null;
    notifyListeners();

    try {
      final res = await _apiService.post(ApiEndpoints.login, {
        'identitas': identitas.trim(),
        'kata_sandi': kataSandi,
      });

      if (res['status'] == 'success' && res['data'] != null) {
        final token = res['data']['token'];
        final userData = res['data']['pengguna'];

        await _apiService.setToken(token);
        _pengguna = PenggunaModel.fromJson(userData);

        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('user_data', jsonEncode(_pengguna!.toJson()));
        } catch (_) {
          // Fallback in-memory jika native plugin belum terkompilasi
        }

        unawaited(_daftarkanPerangkatFcm());
        unawaited(_firebaseService.signInFirebaseEmailSilent(identitas.trim(), kataSandi));
        unawaited(
          _firebaseService.catatAktivitasFirebase(
            email: _pengguna!.email,
            nama: _pengguna!.nama,
            aksi: 'Login Aplikasi SI-ASET',
            detail: 'Login berhasil sebagai ${_pengguna!.peran?.nama ?? 'Pengguna'} (NIP: ${_pengguna!.nip}).',
            metode: 'mysql_sanctum',
          ),
        );

        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        _errorMessage = res['message'] ?? 'Login gagal. Periksa data Anda.';
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      // Akun hasil Daftar Akun menyimpan kata sandinya di Firebase, bukan di MySQL.
      return _loginEmailFirebase(identitas.trim(), kataSandi, e.toString());
    }
  }

  Future<bool> _loginEmailFirebase(String email, String kataSandi, String errorMysql) async {
    var berhasil = false;
    try {
      final fbUser = await _firebaseService.signInFirebaseEmailSilent(email, kataSandi);
      if (fbUser == null) {
        _errorMessage = errorMysql;
      } else if (!fbUser.emailVerified) {
        // Server menolak email yang belum diverifikasi, jadi kirim ulang tautannya dari sini.
        await fbUser.sendEmailVerification();
        await _firebaseService.signOut();
        _errorMessage = 'Email belum diverifikasi. Tautan verifikasi baru sudah dikirim ke $email, '
            'periksa juga folder Spam.';
      } else {
        await _syncFirebaseUserToSession(fbUser);
        berhasil = true;
      }
    } on FirebaseAuthException catch (e) {
      await _firebaseService.signOut();
      _errorMessage = e.code == 'too-many-requests'
          ? 'Terlalu sering meminta tautan verifikasi. Coba lagi beberapa menit lagi.'
          : (e.message ?? 'Gagal mengirim tautan verifikasi.');
    } catch (e) {
      _errorMessage = e.toString();
    }
    _isLoading = false;
    notifyListeners();
    return berhasil;
  }


  Future<bool> loginWithGoogle() async {
    _isLoading = true;
    _errorMessage = null;
    _infoMessage = null;
    notifyListeners();

    try {
      final fbUser = await _firebaseService.signInWithGoogle();
      await _syncFirebaseUserToSession(
        fbUser,
        nama: fbUser.displayName,
        nomorTelepon: fbUser.phoneNumber,
      );
      // Baru sampai sini bila backend menerima akun; kegagalan sudah melempar error.
      unawaited(_firebaseService.notifikasiAkunGoogleBaru(fbUser));
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> registerWithFirebase({
    required String nama,
    required String email,
    required String kataSandi,
    String? nip,
    String? nomorTelepon,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _infoMessage = null;
    notifyListeners();

    try {
      final fbUser = await _firebaseService.registerWithEmailPassword(
        nama: nama,
        email: email,
        password: kataSandi,
        nip: nip,
        nomorTelepon: nomorTelepon,
      );

      final menungguAktivasi = await _syncFirebaseUserToSession(
        fbUser,
        nama: nama.trim(),
        nip: nip,
        nomorTelepon: nomorTelepon,
        daftar: true,
      );
      if (menungguAktivasi) {
        // Akun belum aktif: jangan tinggalkan sesi Firebase yang setengah jalan.
        await _firebaseService.signOut();
      }

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> lupaPassword(String email) async {
    _errorMessage = null;
    _infoMessage = null;
    await _firebaseService.sendPasswordResetEmail(email);
  }

  /// Tukar Firebase ID token dengan token Sanctum dari backend.
  /// Mengembalikan true bila akun baru terdaftar tetapi menunggu aktivasi admin.
  /// Bila backend menolak (email tidak terdaftar, akun nonaktif, token invalid),
  /// sesi Firebase ditutup dan error diteruskan ke layar.
  Future<bool> _syncFirebaseUserToSession(
    User fbUser, {
    String? nama,
    String? nip,
    String? nomorTelepon,
    bool daftar = false,
  }) async {
    final idToken = await fbUser.getIdToken(true);
    if (idToken == null || idToken.isEmpty) {
      throw 'Gagal mengambil token Firebase. Silakan coba lagi.';
    }

    final payload = <String, dynamic>{'id_token': idToken, 'daftar': daftar};
    if (nama != null && nama.trim().isNotEmpty) payload['nama'] = nama.trim();
    if (nip != null && nip.trim().isNotEmpty) payload['nip'] = nip.trim();
    if (nomorTelepon != null && nomorTelepon.trim().isNotEmpty) {
      payload['nomor_telepon'] = nomorTelepon.trim();
    }

    final Map<String, dynamic> res;
    try {
      res = await _apiService.post(ApiEndpoints.firebaseSync, payload);
    } catch (e) {
      await _firebaseService.signOut();
      rethrow;
    }

    final data = res['data'];
    if (res['status'] != 'success' || data is! Map) {
      await _firebaseService.signOut();
      throw res['pesan'] ?? 'Gagal sinkronisasi akun Firebase dengan server.';
    }

    if (data['menunggu_aktivasi'] == true) {
      _infoMessage = res['pesan']?.toString();
      return true;
    }

    await _apiService.setToken(data['token']?.toString());
    _pengguna = PenggunaModel.fromJson(Map<String, dynamic>.from(data['pengguna'] as Map));

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('user_data', jsonEncode(_pengguna!.toJson()));
    } catch (_) {}

    unawaited(_daftarkanPerangkatFcm());
    return false;
  }

  /// Kirim token FCM perangkat ke backend agar Laravel bisa mengirim push.
  Future<void> _daftarkanPerangkatFcm() async {
    final token = _firebaseService.fcmToken;
    if (token == null || token.isEmpty) return;
    try {
      await _apiService.post(ApiEndpoints.perangkatFcm, {'token': token, 'platform': 'android'});
    } catch (_) {
      // Push opsional; login tetap berhasil walau pendaftaran perangkat gagal.
    }
  }

  Future<void> logout() async {
    _isLoading = true;
    notifyListeners();

    try {
      final fcmToken = _firebaseService.fcmToken;
      if (fcmToken != null && fcmToken.isNotEmpty) {
        await _apiService.delete(ApiEndpoints.perangkatFcm, {'token': fcmToken});
      }
      await _apiService.post(ApiEndpoints.logout, {});
    } catch (_) {
      // Abaikan jika network error saat logout
    } finally {
      await _firebaseService.signOut();
      await _apiService.setToken(null);
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove('user_data');
      } catch (_) {}
      _pengguna = null;
      _isLoading = false;
      notifyListeners();
    }
  }

  void setPenggunaForTesting(PenggunaModel pengguna) {
    _pengguna = pengguna;
    _isLoading = false;
    notifyListeners();
  }
}

