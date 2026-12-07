import 'dart:async';
import 'dart:convert';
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

  PenggunaModel? get pengguna => _pengguna;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _pengguna != null;
  String? get errorMessage => _errorMessage;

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
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> loginWithGoogle() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final fbUser = await _firebaseService.signInWithGoogle();
      await _syncFirebaseUserToSession(
        uid: fbUser.uid,
        email: fbUser.email ?? '',
        nama: fbUser.displayName ?? (fbUser.email?.split('@').first ?? 'Pengguna Google'),
        metode: 'google',
        nomorTelepon: fbUser.phoneNumber,
      );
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
    notifyListeners();

    try {
      final fbUser = await _firebaseService.registerWithEmailPassword(
        nama: nama,
        email: email,
        password: kataSandi,
        nip: nip,
        nomorTelepon: nomorTelepon,
      );

      await _syncFirebaseUserToSession(
        uid: fbUser.uid,
        email: email.trim(),
        nama: nama.trim(),
        metode: 'firebase_register',
        nip: nip,
        nomorTelepon: nomorTelepon,
        kataSandi: kataSandi,
      );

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
    await _firebaseService.sendPasswordResetEmail(email);
  }

  Future<void> _syncFirebaseUserToSession({
    required String uid,
    required String email,
    required String nama,
    required String metode,
    String? nip,
    String? nomorTelepon,
    String? kataSandi,
  }) async {
    try {
      final payload = <String, dynamic>{
        'email': email,
        'nama': nama,
        'firebase_uid': uid,
        'metode': metode,
      };
      if (nip != null && nip.trim().isNotEmpty) payload['nip'] = nip.trim();
      if (nomorTelepon != null && nomorTelepon.trim().isNotEmpty) {
        payload['nomor_telepon'] = nomorTelepon.trim();
      }
      if (kataSandi != null && kataSandi.isNotEmpty) {
        payload['kata_sandi'] = kataSandi;
      }

      final res = await _apiService.post(ApiEndpoints.firebaseSync, payload);
      if (res['status'] == 'success' && res['data'] != null) {
        final token = res['data']['token']?.toString();
        final userData = res['data']['pengguna'] as Map<String, dynamic>;
        await _apiService.setToken(token);
        _pengguna = PenggunaModel.fromJson(userData);
      } else {
        throw res['pesan'] ?? 'Gagal sinkronisasi ke backend MySQL.';
      }
    } catch (_) {
      // Fallback sesi lokal dari kredensial Firebase jika server lokal sedang tidak aktif
      _pengguna = PenggunaModel(
        id: DateTime.now().millisecondsSinceEpoch % 100000,
        nip: (nip != null && nip.trim().isNotEmpty)
            ? nip.trim()
            : 'FB-${uid.substring(0, uid.length >= 8 ? 8 : uid.length).toUpperCase()}',
        nama: nama,
        email: email,
        nomorTelepon: nomorTelepon,
        peran: PeranModel(id: 4, kode: 'staf', nama: 'Staf Operasional & Teknisi'),
        kantor: KantorModel(id: 1, kode: '17000', nama: 'Kantor Pusat Jakarta', jenis: 'pusat'),
        divisi: DivisiModel(id: 2, kode: '17002', nama: 'Divisi Teknologi Informasi & Jaringan'),
        hakAkses: const ['lihat_aset', 'laksanakan_tugas', 'buat_bast'],
      );
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('user_data', jsonEncode(_pengguna!.toJson()));
    } catch (_) {}
  }

  Future<void> logout() async {
    _isLoading = true;
    notifyListeners();

    try {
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

