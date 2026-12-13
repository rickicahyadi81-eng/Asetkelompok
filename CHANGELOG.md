# Changelog: SI-ASET

Perubahan penting per pertemuan, terbaru di atas. Rincian tiap pertemuan ada di [`docs/`](docs/README.md).

## [Mirror ke TV · mode gambar] (APK v1.2.0 build 3)
### Ditambahkan
- **Mode gambar** (utama): HP mengirim gambar layar JPEG tiap 1-3 detik lewat HTTPS, jalan dengan paket data tanpa TURN. 4 tingkat kualitas (Jernih/Normal/Hemat/Darurat) yang turun-naik otomatis menurut lama respons server; layar diam tidak dikirim ulang.
- Server menyimpan satu gambar terakhir per slot (`storage/app/mirror/`), dihapus saat slot diputus; layar TV menampilkan tanda kualitas per slot dan "Sinyal terputus" bila HP diam > 10 detik.
- Tombol **📺 Mirror / LIVE** di pojok kanan atas beranda aplikasi, dan tombol **Mirror ke TV** di War Room samping Kelola Aset.
- Endpoint baru: `POST /api/v1/mirror/gambar` (login), `GET /api/v1/mirror/layar/{sesi}/slot/{n}/gambar` (kunci layar).

## [Mirror ke TV] (branch `feat/mirror-tv`, APK v1.1.0 build 2)
### Ditambahkan
- Halaman **`/mirror`**: satu layar TV menampilkan hingga 6 layar HP secara langsung (WebRTC), tiap slot punya QR sendiri, label nama + peran, status tersambung, tombol putus.
- API signaling `/api/v1/mirror/*` (sesi di cache, token QR sekali pakai, kunci layar per sesi) dan tiket **TURN Cloudflare** (`CLOUDFLARE_TURN_KEY_ID`, `CLOUDFLARE_TURN_API_TOKEN`) agar HP berpaket data bisa tersambung.
- Aplikasi Android: menu **Profil → Mirror ke TV** dan deteksi QR mirror di layar Scan; siaran layar memakai layanan foreground `mediaProjection` (Android 10–15), resolusi maks. ±1280 px, 15 fps, 1,2 Mbps.

## [Audit aplikasi] (branch `fix/audit-proses-bisnis-mobile`, belum dirilis)
### Ditambahkan
- Foto profil aset: daftar aset bergaya marketplace (grid + foto), foto besar di detail aset, tombol Tambah/Ganti Foto (Admin/Manajer).
- Layar **Tambah Aset Baru** dengan foto dari kamera/galeri.
- Kartu daftar penugasan menampilkan nama dan kode aset.
- Detail penugasan menampilkan foto bukti asli dari staf (bisa diperbesar).

- **Foto aset di Android (hosting nginx):** route foto otomatis membuat symlink `public/storage` bila belum ada, karena nginx meneruskan status 404 untuk `.jpg/.png` sehingga Flutter menolak gambarnya (browser tetap menampilkan).
- **Foto aset tampil di hosting tanpa symlink:** bila `public/storage` tidak ada (zip tidak membawa symlink / hosting tanpa SSH), Laravel menyajikan foto langsung dari `storage/app/public`. Route bawaan disk `local` (`serve`) dimatikan karena memakai alamat `/storage` yang sama dan selalu menjawab Forbidden.
- **War Room mendukung HP:** layar ≤ 900 px memakai tata letak susun ke bawah (bisa di-scroll); TV/laptop tetap kanvas 1920×1080 tanpa scroll.
- **Unduh APK dari War Room:** tombol + QR code "Unduh Aplikasi" di header (alamat `/unduh-apk`). Skrip `build-apk.ps1` membangun APK release ke folder `apk_release/`.
- **Aplikasi mobile memakai server hosting** `https://siaset.richard-ai.pro/api/v1` secara default. Server lokal tetap bisa dipakai lewat `--dart-define=API_BASE_URL=...` atau tombol cepat Hosting/Lokal di pengaturan server.
- **Label QR aset:** tombol **Cetak** (dialog cetak Android, label 80 x 50 mm) dan **Export PDF** (bagikan/simpan file PDF) di bawah QR pada detail aset.
- **Halaman utama `/` = War Room** (`/monitoring` tetap sebagai alias).
- **Kelola Aset web** (`/kelola-aset`, login Admin/Manajer):
  - daftar aset bergaya marketplace dengan foto, pencarian, dan filter;
  - tambah aset (nomor index otomatis, foto, milik sendiri/sewa);
  - ubah data dan ganti/hapus foto; nilai perolehan terkunci setelah aset disusutkan.
  - Tombol kecil di header War Room.
- **Siap hosting tanpa `/public`**: `.htaccess` + `index.php` di root; file rahasia (`.env`, `vendor/`, dll.) ditolak dari browser. Panduan di README.
- `AsetService`: aturan pendaftaran aset dipakai bersama API mobile dan web.
- **Layar War Room** (`/monitoring`) untuk TV monitoring manajer: satu layar 16:9 tanpa scroll, auto-refresh tiap 30 detik. Isinya:
  - skor kesehatan operasional, KPI nilai aset/depresiasi/utilisasi;
  - kondisi aset, sebaran per kantor, pertumbuhan portofolio;
  - pipeline dan kinerja staf, antrean persetujuan;
  - jadwal pemeliharaan, kontrak sewa, peremajaan;
  - peringatan berwarna dan ticker aktivitas.
  Akses dengan `?kunci=` dari `MONITORING_KUNCI` di `.env`.

### Diperbaiki
- Pelaksanaan tugas: foto kamera tidak hilang bila Android menutup aplikasi saat kamera terbuka (`retrieveLostData`), error/izin kamera ditampilkan, staf memilih kondisi tiap aset, data dummy dihapus, gagal Firestore tidak lagi membatalkan laporan yang sudah tersimpan.
- Tombol "Kirim Hasil & Bukti Pekerjaan" yang mengirim tanpa foto (selalu gagal) dihapus; alur tunggal lewat checklist.
- Unduh PDF BAST dan Laporan Aset error 500 karena nomor dokumen (berisi `/`) dipakai sebagai nama file.
- Opname aset selalu gagal 422 karena nilai `status_inventaris` tidak cocok dengan backend.
- 8 layar menampilkan data palsu saat server error; kini tampil pesan error + Coba Lagi.
- Daftar aset/penugasan/pengadaan/BAST hanya memuat 15 data pertama; kini hingga 100.
- Aturan proses bisnis di backend:
  - Penugasan: urutan status ditegakkan (kerjakan → kirim validasi → validasi), semua aset wajib diperiksa sebelum diajukan.
  - Pengadaan: tidak bisa diputus dua kali; pengaju tidak boleh memutus pengajuannya sendiri.
  - BAST: penyerah/penerima harus pihak yang tercantum; manajer menandatangani dan mengesahkan hanya setelah keduanya menandatangani.
  - Pemeliharaan: staf tidak bisa langsung mencatat status "disetujui".
  - `PUT /aset/{id}` hanya untuk Admin/Manajer.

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
