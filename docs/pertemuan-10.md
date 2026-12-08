# Pertemuan 10: Backend 100%, Firebase Authentication, Notifikasi Email & Push, Output Firestore

**Laporan:** `Laporan_Tugas_Pertemuan_10_Mobile_Apps_SI-ASET` (draf dari Ricki, sedang direvisi)
**Kode:** branch `feat/firebase-backend-100`. Branch ini menggabungkan `e73f069` (Ricki, 7 Des 2026) dan perbaikan Abuzar (8 Des 2026). Tag `pertemuan-10` dibuat setelah laporan final.

## Instruksi dosen
1. Selesaikan keseluruhan backend aplikasi mobile (semua function dan database terkoneksi, 100%).
2. Firebase: Authentication (Login with Google, Daftar Akun, Lupa Password), notifikasi email, dan data Firebase yang tampil di aplikasi.

## Yang dikerjakan
### Firebase di Flutter (commit `e73f069`, Ricki)
- Paket `firebase_core`, `firebase_auth`, `google_sign_in`, `cloud_firestore`, `firebase_messaging`. Plugin Google Services di Gradle, minSdk 23.
- `FirebaseService`: login Google, daftar email/password + email verifikasi, email reset kata sandi, token FCM, notifikasi lokal.
- Koleksi Firestore `pengguna_firebase`, `notifikasi_firebase`, `aktivitas_pengguna_firebase`. Ditampilkan langsung di layar Notifikasi dan Profil.
- Layar baru `RegisterScreen`.

### Keamanan dan sinkronisasi akun (commit `f2286bf`, `1eb0e03`)
- `POST /auth/firebase-sync` sekarang memverifikasi **Firebase ID token** (kreait/firebase-php) sebelum menerbitkan token Sanctum. Versi awal hanya menerima email tanpa verifikasi.
- Email yang belum terdaftar ditolak (403).
- Daftar Akun membuat akun **nonaktif** yang menunggu aktivasi admin.
- Kolom baru `pengguna.firebase_uid`. Endpoint dibatasi 10 permintaan per menit.
- Flutter tidak lagi membuat sesi palsu saat backend menolak atau tidak bisa dihubungi.

### Backend 100% (commit `f2286bf`)
- 32 endpoint baru (total rute `/api/v1`: 50 → 82):
  - penerimaan, pengeluaran, penempatan aset
  - CRUD dan aktivasi pengguna, ganti kata sandi
  - ubah/hapus kategori dan vendor, kontrak sewa
  - ubah kantor/divisi, hapus aset
  - detail dan revisi pengadaan
  - jadwal dan validasi pemeliharaan
  - hapus notifikasi
  - simpan/hapus token FCM
- `log_aktivitas` kini mencatat `pengguna_id` saat login.

### Notifikasi email dan push dari server
- Setiap baris baru di tabel `notifikasi` memicu dua hal setelah respons dikirim:
  - email HTML (`App\Mail\NotifikasiSiAsetMail`)
  - push FCM ke semua token di tabel `perangkat_fcm`
- Push aktif setelah `FIREBASE_CREDENTIALS` (service account JSON) diisi di `.env`. Email memakai pengaturan `MAIL_*` (default `log`).

## Pengujian (8 Des 2026)
- curl: semua endpoint baru 200/201. Payload `{"email":"admin@siaset.com"}` → 422, token palsu → 401. Email aktivasi tercatat di log.
- Emulator:
  - login admin: token FCM tersimpan di `perangkat_fcm`
  - Profil: menampilkan data Firestore "Login Aplikasi SI-ASET"
  - logout: token FCM terhapus

## Belum selesai
- Login Google dari laptop selain milik Ricki butuh SHA-1 laptop tersebut didaftarkan di Firebase.
- Service account untuk push dari server dan SMTP untuk email sungguhan.
- Security Rules Firestore.
- Layar Flutter untuk endpoint baru.
- Membuang data contoh (fallback) di 9 layar.
