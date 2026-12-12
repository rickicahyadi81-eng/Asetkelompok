# Changelog: SI-ASET

Perubahan penting per pertemuan, terbaru di atas. Rincian tiap pertemuan ada di [`docs/`](docs/README.md).

## [Pertemuan 10] (branch `feat/firebase-backend-100`, belum dirilis)
### Ditambahkan
- Firebase Authentication di Flutter: login Google, daftar akun + email verifikasi, lupa kata sandi lewat email reset (`e73f069`).
- Cloud Firestore: koleksi `pengguna_firebase`, `notifikasi_firebase`, `aktivitas_pengguna_firebase`, ditampilkan di layar Notifikasi dan Profil (`e73f069`).
- Token FCM perangkat disimpan di tabel baru `perangkat_fcm` (`POST`/`DELETE /api/v1/perangkat-fcm`) (`f2286bf`, `1eb0e03`).
- Notifikasi email (`NotifikasiSiAsetMail`) dan push FCM dari server setiap kali ada notifikasi baru (`f2286bf`).
- 32 endpoint baru, sehingga total rute `/api/v1` menjadi 82 (`f2286bf`):
  - penerimaan, pengeluaran, penempatan aset
  - CRUD dan aktivasi pengguna, ganti kata sandi
  - master data dan organisasi
  - hapus aset
  - detail/revisi pengadaan
  - jadwal/validasi pemeliharaan
  - hapus notifikasi
- Dokumentasi per pertemuan (`docs/`) dan changelog ini.

### Diubah
- `POST /api/v1/auth/firebase-sync` memverifikasi Firebase ID token. Email yang belum terdaftar ditolak, dan akun dari Daftar Akun menunggu aktivasi admin (`f2286bf`).

### Diperbaiki
- Kompatibilitas PHP 8.2 & 8.6: `composer.lock` diresolusi ulang untuk PHP 8.2 (`config.platform.php = 8.2.0`); sebelumnya `lcobucci/jwt`, `kreait/firebase-tokens`, dan `beste/in-memory-cache` butuh PHP ≥ 8.3/8.4 sehingga `composer install` gagal di PHP 8.2. Sekalian Laravel naik ke 12.77 dan semua paket bebas security advisory. `laravel/pint` (tidak dipakai) dihapus.
- PHP 8.6: respons JSON API tidak lagi tercampur pesan `Deprecated: spl_object_hash()`, dan semua request tidak lagi gagal 500 karena warning `create_sid()` dari session handler Laravel (`bootstrap/app.php`).
- Notifikasi "Akun Google Terhubung" baru dikirim setelah server menerima akun; sebelumnya muncul juga saat login ditolak.
- Beranda menampilkan satu header (sebelumnya ganda) dengan inisial dan jumlah notifikasi dari data.
- Tanggal tampil dalam format Indonesia, teks Profil tidak terpotong, ikon status bar terlihat.
- `firebase_uid` kini benar-benar tersimpan, dan email verifikasi bisa dikirim ulang saat login.
- Celah keamanan: versi awal `firebase-sync` menerbitkan token untuk email apa pun tanpa verifikasi.
- Celah keamanan: `firebase-sync` kini menolak email Firebase yang belum diverifikasi, sehingga akun yang sudah ada tidak bisa diambil alih lewat pendaftaran Firebase.
- Akun hasil Daftar Akun kini bisa login dengan email dan kata sandi (jalur Firebase bila login MySQL gagal).
- Flutter tidak lagi membuat sesi palsu saat login Firebase ditolak backend (`1eb0e03`).
- `log_aktivitas.pengguna_id` terisi saat login (`f2286bf`).

## [Pertemuan 9] (tag `pertemuan-9`, `5d4e293`)
### Ditambahkan
- Endpoint `GET /api/v1/bast/{id}` dan `GET /api/v1/penugasan/{id}`.
- Unggah foto bukti pelaksanaan tugas (kamera/galeri) dengan kondisi per aset.

### Diperbaiki
- Tanda tangan BAST disimpan sebagai file PNG; sebelumnya error "Data too long".
- Kontrak status dan field Flutter–Laravel untuk penugasan, pengadaan, BAST, dan laporan disamakan.
- Laporan memakai data agregat MySQL (distribusi kategori, kondisi, penyusutan).
- Header Beranda tidak overflow lagi untuk nama yang panjang.

## [Pertemuan 8] (tag `pertemuan-8`, `0e171cb`)
### Ditambahkan
- 18 layar frontend Flutter sesuai desain Figma, plus galeri pratinjau UI (`02e3f13`).
- README proyek lengkap (`0e171cb`).

## [Awal kode] (`1d45a34`, 26 Okt 2026)
- Commit awal backend Laravel 12 (13 controller API, migrasi, seeder) dan aplikasi Flutter (16 layar).
