import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:google_sign_in/google_sign_in.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
  } catch (_) {}
}

class FirebaseService {
  static final FirebaseService _instance = FirebaseService._internal();
  factory FirebaseService() => _instance;
  FirebaseService._internal();

  static const String _webClientId =
      '48472209853-lvvka4ii56d6qr15sk8icuv9rl4ruqp6.apps.googleusercontent.com';

  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  bool _isInitialized = false;
  bool _googleInitialized = false;
  String? _fcmToken;

  bool get isInitialized => _isInitialized;
  String? get fcmToken => _fcmToken;

  User? get currentFirebaseUser {
    if (!_isInitialized) return null;
    try {
      return FirebaseAuth.instance.currentUser;
    } catch (_) {
      return null;
    }
  }

  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      await Firebase.initializeApp();
      _isInitialized = true;
    } catch (e) {
      debugPrint('Firebase init skipped/failed on this platform: $e');
      _isInitialized = false;
      return;
    }

    await _initLocalNotifications();
    await _initCloudMessaging();
  }

  Future<void> _initLocalNotifications() async {
    try {
      const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
      const initSettings = InitializationSettings(android: androidSettings);
      await _localNotifications.initialize(settings: initSettings);
    } catch (e) {
      debugPrint('Local notifications init warning: $e');
    }
  }

  Future<void> _initCloudMessaging() async {
    if (!_isInitialized) return;
    try {
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
      final messaging = FirebaseMessaging.instance;

      await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      _fcmToken = await messaging.getToken();
      await messaging.subscribeToTopic('siaset_broadcast');

      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        final judul = message.notification?.title ?? 'Notifikasi SI-ASET';
        final pesan = message.notification?.body ?? 'Pesan baru diterima dari Firebase Cloud Messaging.';
        showLocalNotification(judul: judul, pesan: pesan);
        unawaited(
          kirimNotifikasiFirebase(
            judul: judul,
            pesan: pesan,
            tipe: 'fcm_push',
            tampilkanPushLokal: false,
          ),
        );
      });
    } catch (e) {
      debugPrint('FCM setup warning: $e');
    }
  }

  Future<void> showLocalNotification({
    required String judul,
    required String pesan,
  }) async {
    try {
      const androidDetails = AndroidNotificationDetails(
        'siaset_firebase_channel',
        'Notifikasi SI-ASET Firebase',
        channelDescription: 'Saluran notifikasi real-time SI-ASET Mobile',
        importance: Importance.max,
        priority: Priority.high,
      );
      const details = NotificationDetails(android: androidDetails);
      await _localNotifications.show(
        id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
        title: judul,
        body: pesan,
        notificationDetails: details,
      );
    } catch (_) {}
  }

  bool _akunGoogleBaru = false;

  /// Panggil hanya setelah backend menerima akun, agar akun yang ditolak
  /// tidak mendapat pesan "akun Anda aktif".
  Future<void> notifikasiAkunGoogleBaru(User user) async {
    if (!_akunGoogleBaru) return;
    _akunGoogleBaru = false;
    try {
      await kirimNotifikasiFirebase(
        judul: 'Akun Google Terhubung',
        pesan: 'Selamat datang ${user.displayName ?? user.email}, akun Google Anda aktif di SI-ASET Mobile.',
        tipe: 'autentikasi',
        targetEmail: user.email ?? 'semua',
        pengirim: 'Firebase Auth',
      );
    } catch (_) {
      // Notifikasi opsional; login sudah berhasil.
    }
  }

  Future<User> signInWithGoogle() async {
    await initialize();
    if (!_isInitialized) {
      throw 'Layanan Firebase belum aktif pada perangkat ini.';
    }

    try {
      if (!_googleInitialized) {
        await GoogleSignIn.instance.initialize(serverClientId: _webClientId);
        _googleInitialized = true;
      }

      final GoogleSignInAccount googleUser = await GoogleSignIn.instance.authenticate();
      final String? idToken = googleUser.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw 'Token autentikasi Google tidak ditemukan.';
      }

      final OAuthCredential credential = GoogleAuthProvider.credential(idToken: idToken);
      final UserCredential userCredential =
          await FirebaseAuth.instance.signInWithCredential(credential);

      final User? user = userCredential.user;
      if (user == null) {
        throw 'Gagal memperoleh data akun Google dari Firebase.';
      }

      await _simpanProfilPenggunaFirestore(user, metode: 'google');
      await catatAktivitasFirebase(
        email: user.email ?? '-',
        nama: user.displayName ?? 'Pengguna Google',
        aksi: 'Login With Google',
        detail: 'Autentikasi berhasil menggunakan akun Google (${user.email}).',
        metode: 'google',
      );

      _akunGoogleBaru = userCredential.additionalUserInfo?.isNewUser == true;

      return user;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw 'Login dengan Google dibatalkan oleh pengguna.';
      }
      throw 'Gagal masuk dengan Google: ${e.description ?? e.code.name}';
    } on FirebaseAuthException catch (e) {
      throw _terjemahkanFirebaseAuthError(e);
    }
  }

  Future<User> registerWithEmailPassword({
    required String nama,
    required String email,
    required String password,
    String? nip,
    String? nomorTelepon,
  }) async {
    await initialize();
    if (!_isInitialized) {
      throw 'Layanan Firebase belum aktif pada perangkat ini.';
    }

    try {
      final UserCredential credential =
          await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final User? user = credential.user;
      if (user == null) {
        throw 'Gagal membuat akun baru di Firebase Authentication.';
      }

      await user.updateDisplayName(nama.trim());

      // Kirim Notification Email Verifikasi ke inbox pengguna
      await user.sendEmailVerification();

      await _simpanProfilPenggunaFirestore(
        user,
        metode: 'email_register',
        namaOverride: nama.trim(),
        nip: nip,
        nomorTelepon: nomorTelepon,
      );

      await catatAktivitasFirebase(
        email: email.trim().toLowerCase(),
        nama: nama.trim(),
        aksi: 'Daftar Akun & Email Verifikasi',
        detail: 'Akun baru didaftarkan dan email verifikasi telah dikirim ke ${email.trim()}.',
        metode: 'firebase_register',
      );

      await kirimNotifikasiFirebase(
        judul: 'Pendaftaran Berhasil & Email Dikirim',
        pesan: 'Halo ${nama.trim()}, tautan verifikasi akun telah dikirim ke email ${email.trim()}.',
        tipe: 'email_verifikasi',
        targetEmail: email.trim().toLowerCase(),
        pengirim: 'Firebase Auth',
      );

      return user;
    } on FirebaseAuthException catch (e) {
      throw _terjemahkanFirebaseAuthError(e);
    }
  }

  Future<User?> signInFirebaseEmailSilent(String email, String password) async {
    if (!email.contains('@')) return null;
    await initialize();
    if (!_isInitialized) return null;
    try {
      final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return cred.user;
    } catch (_) {
      return null;
    }
  }

  Future<void> sendPasswordResetEmail(String email) async {
    await initialize();
    if (!_isInitialized) {
      throw 'Layanan Firebase belum aktif pada perangkat ini.';
    }

    final cleanEmail = email.trim();
    if (cleanEmail.isEmpty || !cleanEmail.contains('@')) {
      throw 'Masukkan alamat email yang valid untuk menerima tautan reset kata sandi.';
    }

    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: cleanEmail);

      await catatAktivitasFirebase(
        email: cleanEmail.toLowerCase(),
        nama: cleanEmail.split('@').first,
        aksi: 'Permintaan Lupa Password (Email)',
        detail: 'Email reset kata sandi dikirim oleh Firebase ke $cleanEmail.',
        metode: 'reset_password_email',
      );

      await kirimNotifikasiFirebase(
        judul: 'Email Reset Kata Sandi Dikirim',
        pesan: 'Instruksi pemulihan kata sandi telah dikirimkan ke alamat email $cleanEmail.',
        tipe: 'email_reset',
        targetEmail: cleanEmail.toLowerCase(),
        pengirim: 'Firebase Auth',
      );
    } on FirebaseAuthException catch (e) {
      throw _terjemahkanFirebaseAuthError(e);
    }
  }

  Future<void> sendVerificationEmailAgain() async {
    await initialize();
    final user = currentFirebaseUser;
    if (user == null) {
      throw 'Silakan masuk menggunakan Google atau Akun Terdaftar Firebase terlebih dahulu.';
    }

    await user.reload();
    final refreshed = FirebaseAuth.instance.currentUser;
    if (refreshed != null && refreshed.emailVerified) {
      throw 'Alamat email ${refreshed.email} sudah terverifikasi.';
    }

    try {
      await user.sendEmailVerification();
      await catatAktivitasFirebase(
        email: user.email ?? '-',
        nama: user.displayName ?? 'Pengguna',
        aksi: 'Kirim Ulang Email Verifikasi',
        detail: 'Notifikasi email verifikasi dikirim ulang ke ${user.email}.',
        metode: 'verification_email',
      );
      await showLocalNotification(
        judul: 'Email Verifikasi Terkirim',
        pesan: 'Silakan periksa kotak masuk atau folder spam pada ${user.email}.',
      );
    } on FirebaseAuthException catch (e) {
      throw _terjemahkanFirebaseAuthError(e);
    }
  }

  Future<User?> reloadCurrentUser() async {
    if (!_isInitialized) return null;
    try {
      await FirebaseAuth.instance.currentUser?.reload();
      return FirebaseAuth.instance.currentUser;
    } catch (_) {
      return currentFirebaseUser;
    }
  }

  Future<void> _simpanProfilPenggunaFirestore(
    User user, {
    required String metode,
    String? namaOverride,
    String? nip,
    String? nomorTelepon,
  }) async {
    if (!_isInitialized) return;
    try {
      final now = DateTime.now();
      await FirebaseFirestore.instance.collection('pengguna_firebase').doc(user.uid).set({
        'uid': user.uid,
        'email': (user.email ?? '').toLowerCase(),
        'nama': namaOverride ?? user.displayName ?? (user.email?.split('@').first ?? 'Pengguna'),
        'nip': nip ?? '-',
        'nomor_telepon': nomorTelepon ?? user.phoneNumber ?? '-',
        'foto_url': user.photoURL,
        'email_terverifikasi': user.emailVerified,
        'metode_autentikasi': metode,
        'fcm_token': _fcmToken,
        'terakhir_sinkron_iso': now.toIso8601String(),
        'terakhir_sinkron_ms': now.millisecondsSinceEpoch,
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Gagal menyimpan profil ke Firestore: $e');
    }
  }

  Future<void> catatAktivitasFirebase({
    required String email,
    required String nama,
    required String aksi,
    required String detail,
    String metode = 'hybrid',
  }) async {
    await initialize();
    if (!_isInitialized) return;
    try {
      final now = DateTime.now();
      await FirebaseFirestore.instance.collection('aktivitas_pengguna_firebase').add({
        'email': email.toLowerCase(),
        'nama': nama,
        'aksi': aksi,
        'detail': detail,
        'metode': metode,
        'waktu_iso': now.toIso8601String(),
        'waktu_ms': now.millisecondsSinceEpoch,
      });
    } catch (e) {
      debugPrint('Gagal mencatat aktivitas Firestore: $e');
    }
  }

  Future<void> kirimNotifikasiFirebase({
    required String judul,
    required String pesan,
    String tipe = 'pengumuman',
    String targetEmail = 'semua',
    String? pengirim,
    bool tampilkanPushLokal = true,
  }) async {
    await initialize();
    if (!_isInitialized) {
      throw 'Layanan Cloud Firestore belum terhubung.';
    }

    final now = DateTime.now();
    await FirebaseFirestore.instance.collection('notifikasi_firebase').add({
      'judul': judul,
      'pesan': pesan,
      'tipe': tipe,
      'target_email': targetEmail.toLowerCase(),
      'pengirim': pengirim ?? 'Sistem SI-ASET',
      'sudah_dibaca': false,
      'created_at_iso': now.toIso8601String(),
      'created_at_ms': now.millisecondsSinceEpoch,
    });

    if (tampilkanPushLokal) {
      await showLocalNotification(judul: judul, pesan: pesan);
    }
  }

  Future<void> tandaiNotifikasiFirestoreDibaca(String docId) async {
    if (!_isInitialized) return;
    try {
      await FirebaseFirestore.instance
          .collection('notifikasi_firebase')
          .doc(docId)
          .update({'sudah_dibaca': true});
    } catch (_) {}
  }

  Stream<List<Map<String, dynamic>>> streamNotifikasiFirebase({String? userEmail}) {
    if (!_isInitialized) {
      return Stream.value(const []);
    }
    final cleanEmail = userEmail?.trim().toLowerCase();
    return FirebaseFirestore.instance
        .collection('notifikasi_firebase')
        .orderBy('created_at_ms', descending: true)
        .limit(30)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) {
            final data = doc.data();
            return <String, dynamic>{
              'doc_id': doc.id,
              ...data,
            };
          })
          .where((item) {
            final target = (item['target_email'] ?? 'semua').toString().toLowerCase();
            if (target == 'semua' || cleanEmail == null || cleanEmail.isEmpty) {
              return true;
            }
            return target == cleanEmail;
          })
          .toList();
    });
  }

  Stream<List<Map<String, dynamic>>> streamAktivitasFirebase({String? userEmail}) {
    if (!_isInitialized) {
      return Stream.value(const []);
    }
    final cleanEmail = userEmail?.trim().toLowerCase();
    return FirebaseFirestore.instance
        .collection('aktivitas_pengguna_firebase')
        .orderBy('waktu_ms', descending: true)
        .limit(20)
        .snapshots()
        .map((snapshot) {
      final all = snapshot.docs.map((doc) {
        final data = doc.data();
        return <String, dynamic>{
          'doc_id': doc.id,
          ...data,
        };
      }).toList();

      if (cleanEmail == null || cleanEmail.isEmpty) {
        return all.take(8).toList();
      }
      final milikUser = all.where((e) => (e['email'] ?? '') == cleanEmail).toList();
      return (milikUser.isNotEmpty ? milikUser : all).take(8).toList();
    });
  }

  Future<void> signOut() async {
    if (!_isInitialized) return;
    try {
      await FirebaseAuth.instance.signOut();
    } catch (_) {}
    try {
      if (_googleInitialized) {
        await GoogleSignIn.instance.signOut();
      }
    } catch (_) {}
  }

  String _terjemahkanFirebaseAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use':
        return 'Alamat email ini sudah terdaftar di Firebase. Silakan langsung login atau gunakan Lupa Kata Sandi.';
      case 'invalid-email':
        return 'Format alamat email tidak valid.';
      case 'weak-password':
        return 'Kata sandi terlalu lemah (minimal 6 karakter).';
      case 'user-not-found':
        return 'Akun dengan alamat email tersebut belum terdaftar.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Kredensial akun tidak sesuai.';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan dalam waktu singkat. Silakan tunggu beberapa saat lalu coba kembali.';
      case 'network-request-failed':
        return 'Koneksi internet bermasalah saat menghubungi server Firebase.';
      default:
        return e.message ?? 'Terjadi kendala autentikasi Firebase (${e.code}).';
    }
  }
}
