# SI-ASET — Sistem Informasi Manajemen Aset Perusahaan (Mobile Flutter & RESTful API Laravel 12)

Repositori resmi pengembangan aplikasi **SI-ASET (Sistem Informasi Manajemen Aset Perusahaan)** berbasis **Android Flutter** dan **RESTful API Laravel 12** untuk Mata Kuliah **CIE511 Pemrograman Mobile** — Program Studi Teknik Informatika, Fakultas Ilmu Komputer, **Universitas Esa Unggul**.

---

## 👥 Tim Pengembang (Kelompok 1)

- **Dosen Pengampu:** Ir. Sawali Wahyu, S.Kom., M.Kom.

| NIM | Nama Mahasiswa | Peran dalam Kelompok |
| :---: | :--- | :--- |
| **20240801334** | Abuzar Ghiffari | Ketua Kelompok |
| **20240801310** | Aisyah Nabila Miftakhul Jannah | Anggota |
| **20240801313** | Ricki Cahyadi | Anggota |
| **20240801328** | Wilbert Christopher | Anggota |
| **20240801321** | Steveen | Anggota |
| **20240801343** | Ignatius Stefan Bryan B | Anggota |

---

## 📌 Deskripsi Singkat Proyek

**SI-ASET** dirancang untuk mendigitalisasi seluruh siklus hidup pengelolaan aset fisik perusahaan lintas kantor cabang dan divisi, mulai dari pengajuan pengadaan, pencatatan inventarisasi & pelabelan QR Code/Barcode, penerbitan Surat Perintah Kerja (SPK) pemeliharaan dan stock opname lapangan, penandatanganan elektronik Berita Acara Serah Terima (BAST) ber-hash SHA-256, hingga perhitungan penyusutan nilai buku (depresiasi) otomatis.

Sistem mendukung **4 peran pengguna (Role-Based Access Control)**:
1. **Admin:** Mengelola master data pengguna, hak akses peran, kantor cabang, divisi, kategori, dan vendor.
2. **Kepala Kantor:** Memeriksa dan memutuskan persetujuan usulan pengadaan barang dengan anggaran kantor setempat.
3. **Manajer Operasional:** Menerbitkan SPK penugasan kepada staf teknisi, memvalidasi hasil pekerjaan & foto bukti lapangan, serta mengesahkan dokumen BAST.
4. **Staf Teknisi:** Memindai QR Code/Barcode fisik aset di lapangan, mengisi checklist pemeriksaan kondisi, dan mengunggah foto bukti sebelum/sesudah pekerjaan.

---

## 🏗️ Arsitektur & Teknologi yang Digunakan

### 1. Mobile Frontend (`android/`)
- **Framework & SDK:** Flutter (Dart SDK `^3.13.5`) — Material Design 3
- **Pola Arsitektur:** Layered Clean Architecture & Model-View-ViewModel (MVVM) dengan `provider`
- **Sistem Desain (Design Tokens):**
  - **Tipografi:** `Plus Jakarta Sans` (`google_fonts`)
  - **Palet Warna:** Corporate Navy Blue (`#0B2545`, `#13315C`) & Vibrant Orange (`#FF7A00`) dengan dukungan **Light Mode & Dark Mode**
- **Pustaka Utama:**
  - `provider` — State management reaktif (`AuthProvider`, `ThemeProvider`)
  - `http` & `http_parser` — Klien RESTful API Singleton dengan Bearer Token & multipart upload
  - `mobile_scanner` — Pemindaian kamera QR Code & Barcode dengan kontrol lampu senter (torch)
  - `qr_flutter` — Generator label QR Code resmi aset
  - `pdf` & `printing` — Pratinjau dan pencetakan dokumen PDF BAST & laporan eksekutif
  - `shared_preferences` — Persistensi token sesi lokal dan preferensi tema

### 2. Backend RESTful API (`app/`, `routes/api.php`, `database/`)
- **Framework:** Laravel 12 (PHP `^8.2`)
- **Autentikasi & Keamanan:** Laravel Sanctum (Bearer Token) & RBAC Middleware (`peran:admin,manajer,kepala_kantor,staf`)
- **Basis Data:** MySQL / MariaDB (35 tabel relasional dalam bentuk normal ketiga / 3NF)
- **Dokumen & Audit:** Pembuatan PDF dengan `barryvdh/laravel-dompdf`, penomoran dokumen atomik anti-duplikasi (`lockForUpdate`), dan pencatatan jejak audit (`AuditLogService`).

---

## 📱 Daftar 18 Layar Frontend Mobile Flutter (`android/lib/screens/`)

Seluruh 18 layar hasil perancangan UI/UX Figma telah diimplementasikan 100% ke dalam widget Flutter:

| No | Nama Layar | Berkas Implementasi (`android/lib/screens/`) | Kelas Widget |
| :-: | :--- | :--- | :--- |
| 01 | Login Screen | `auth/login_screen.dart` | `LoginScreen` |
| 02 | Main Dashboard (Beranda) | `dashboard/dashboard_screen.dart` | `DashboardScreen` |
| 03 | Daftar Aset Terdaftar | `aset/aset_list_screen.dart` | `AsetListScreen` |
| 04 | Detail Aset & Cetak QR | `aset/aset_detail_screen.dart` | `AsetDetailScreen` |
| 05 | Persetujuan Pengadaan | `pengadaan/pengadaan_list_screen.dart` | `PengadaanListScreen` |
| 06 | Daftar Penugasan & Perawatan | `penugasan/penugasan_list_screen.dart` | `PenugasanListScreen` |
| 07 | Detail & Validasi Tugas Manajer | `penugasan/penugasan_detail_screen.dart` | `PenugasanDetailScreen` |
| 08 | Form Buat Penugasan Baru (SPK) | `penugasan/penugasan_form_screen.dart` | `PenugasanFormScreen` |
| 09 | Daftar Berita Acara (BAST) | `bast/bast_list_screen.dart` | `BastListScreen` |
| 10 | Detail BAST & Kanvas Tanda Tangan | `bast/bast_detail_screen.dart` | `BastDetailScreen` |
| 11 | Operasional Hub (Grid 2x2) | `operasional/operasional_hub_screen.dart` | `OperasionalHubScreen` |
| 12 | Laporan, Analitik & Penyusutan | `laporan/laporan_screen.dart` | `LaporanScreen` |
| 13 | Pusat Pemberitahuan (Notifikasi) | `notifikasi/notifikasi_screen.dart` | `NotifikasiScreen` |
| 14 | Scan QR Code & Toggle Senter | `scan/scan_screen.dart` | `ScanScreen` |
| 15 | Profil Pengguna & Mode Gelap | `profil/profil_screen.dart` | `ProfilScreen` |
| 16 | Pelaksanaan Tugas & Checklist Staf | `penugasan/penugasan_pelaksanaan_screen.dart` | `PenugasanPelaksanaanScreen` |
| 17 | Kelola Pengguna (Admin) | `pengguna/pengguna_list_screen.dart` | `PenggunaListScreen` |
| 18 | Form Tambah Pengguna Baru | `pengguna/pengguna_form_screen.dart` | `PenggunaFormScreen` |

---

## 📂 Struktur Direktori Utama

```text
asetkelompok/
├── app/
│   ├── Http/Controllers/Api/       # 13 Controller RESTful API v1 Laravel
│   ├── Models/                     # Model Eloquent 35 tabel basis data
│   └── Services/                   # Layanan penomoran dokumen, depresiasi, & audit log
├── database/
│   ├── migrations/                 # Skema migrasi 35 tabel 3NF
│   └── seeders/                    # Data awal peran, pengguna demo, kantor, & aset
├── routes/
│   └── api.php                     # Definisi endpoint RESTful API (/api/v1/...)
└── android/                        # Proyek Aplikasi Mobile Flutter
    ├── figma_export/
    │   └── ui_bundle.html          # Bundel HTML 18 Frame Desain UI Figma (390x844)
    └── lib/
        ├── main.dart               # Entry point utama aplikasi mobile SI-ASET
        ├── figma_ui_exporter.dart  # Galeri showcase interaktif 18 layar UI
        ├── core/                   # Constants (AppColors, ApiEndpoints), Theme, Providers, Widgets
        ├── models/                 # Kelas serialisasi model Dart
        └── screens/                # Implementasi 18 layar frontend Flutter
```

---

## 🚀 Panduan Instalasi & Menjalankan Proyek

**Yang perlu terpasang:** Git, PHP 8.2+ dengan Composer, MySQL, Flutter SDK, dan Android Studio (untuk emulator).

> **Versi PHP:** proyek ini berjalan di **PHP 8.2 sampai 8.6**. Agar tetap aman untuk semua anggota:
> - Aktifkan ekstensi **sodium** (dibutuhkan paket JWT Firebase): buka `C:\xampp\php\php.ini`, ubah `;extension=sodium` menjadi `extension=sodium`, lalu restart Apache.
> - Setelah `git pull`, jalankan **`composer install`**, bukan `composer update`. `composer.json` sudah mengunci target ke PHP 8.2 (`config.platform.php`), jadi `composer.lock` selalu bisa dipasang di PHP 8.2 maupun 8.6.
> - Jika memang perlu menambah atau memperbarui paket, `composer require`/`composer update` tetap aman karena hasilnya otomatis kompatibel dengan PHP 8.2. Commit `composer.json` dan `composer.lock` bersamaan.
> - Penyesuaian khusus PHP 8.6 ada di `bootstrap/app.php` dan hanya aktif di PHP 8.6 ke atas.

### 0. Ambil kode
```bash
git clone https://github.com/rickicahyadi81-eng/Asetkelompok.git
cd Asetkelompok

# Kode Tugas Pertemuan 10. Lewati baris ini kalau Pull Request-nya sudah di-merge ke main.
git checkout feat/firebase-backend-100
```

### A. Menjalankan Backend RESTful API (Laravel 12)

Nyalakan MySQL, lalu buat database kosong:
```bash
mysql -u root -p -e "CREATE DATABASE asetkelompok;"
```

Instal dependensi dan siapkan konfigurasi:
```bash
composer install
cp .env.example .env
php artisan key:generate
```

> **Penting:** `.env.example` masih memakai SQLite. Buka `.env`, ganti `DB_CONNECTION` menjadi `mysql`, hapus tanda `#` pada baris `DB_*`, lalu sesuaikan:
> ```ini
> DB_CONNECTION=mysql
> DB_HOST=127.0.0.1
> DB_PORT=3306
> DB_DATABASE=asetkelompok
> DB_USERNAME=root
> DB_PASSWORD=
> ```

Buat tabel, isi data awal, lalu jalankan server:
```bash
php artisan migrate --seed
php artisan storage:link
php artisan serve --host=0.0.0.0 --port=8000
```

### B. Konfigurasi Firebase

File `google-services.json` tidak disimpan di repositori. Minta ke ketua kelompok atau unduh dari Firebase Console (project `si-aset-kelompok1`, Project settings → aplikasi Android), lalu taruh di:
```
android/android/app/google-services.json
```
Jangan di-commit.

Login dengan Google hanya jalan kalau SHA-1 laptop yang dipakai sudah didaftarkan di Firebase. Lihat SHA-1 laptop dengan:
```bash
keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android
```
Tanpa itu, gunakan tombol akun demo atau login email.

Opsional di `.env`: `FIREBASE_CREDENTIALS` (path file service account) agar server bisa mengirim push. Email notifikasi memakai `MAIL_MAILER=log`, jadi isinya tercatat di `storage/logs/laravel.log`.

### C. Menjalankan Aplikasi Mobile (Flutter)

Buka terminal baru (server Laravel tetap menyala), nyalakan emulator Android, lalu:
```bash
cd android
flutter pub get
flutter run
```

Secara default aplikasi memakai **server hosting** `https://siaset.richard-ai.pro/api/v1`, jadi `flutter run` langsung terhubung ke data online.

Untuk menguji dengan **server Laravel di laptop sendiri**:
```bash
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1
```
Bisa juga dengan mengetuk tulisan `Server: …` di layar Login (atau menu Profil → Host Server API), lalu pilih **Hosting** atau **Lokal (emulator)**. Untuk HP fisik di jaringan yang sama, isi `http://<IP-laptop>:8000/api/v1`.

```bash
# Galeri pratinjau layar UI tanpa backend
flutter run -t lib/figma_ui_exporter.dart
```

---

## 🖥️ Halaman Web: War Room & Kelola Aset

| Alamat | Isi | Akses |
|---|---|---|
| `/` (halaman utama) | **War Room**: dashboard monitoring satu layar untuk TV, auto-refresh 30 detik | Terbuka, atau pakai kunci (lihat di bawah) |
| `/kelola-aset` | **Kelola Aset**: tambah aset, unggah foto, koreksi data awal | Login Admin/Manajer (akun sama dengan aplikasi mobile) |
| `/masuk` | Login web | — |

Tombol kecil **Kelola Aset** ada di pojok kanan atas War Room.

Pengaturan di `.env`:

```env
MONITORING_KUNCI=          # kosong = War Room terbuka; diisi = buka dengan /?kunci=<nilai> atau login
MONITORING_INTERVAL_DETIK=30
```

## 📺 Mirror ke TV (presentasi 6 HP sekaligus)

Halaman **`/mirror`** (tombol **Mirror ke TV** di War Room, samping Kelola Aset) menampilkan hingga **6 layar HP** anggota kelompok sekaligus, misalnya Admin, Kepala Kantor, Manajer, dan Staf, sehingga setiap aksi terlihat sesuai peran.

1. Laptop yang tersambung ke TV membuka `https://domain-anda/mirror`: muncul 6 slot berisi QR.
2. Di HP: login, ketuk ikon **📺 Mirror** di pojok kanan atas beranda (atau Profil → Mirror ke TV), pindai QR salah satu slot, izinkan rekam layar.
3. Layar HP muncul di slot itu beserta nama dan peran. Selama siaran, ikon berubah menjadi **LIVE** merah. Tombol ✕ di slot (arahkan mouse) memutus HP itu.

**Mode gambar (utama, cukup paket data masing-masing).** HP mengirim gambar layar JPEG tiap 1-3 detik lewat HTTPS biasa, jadi lolos Cloudflare Tunnel, CGNAT operator, dan WiFi kampus. Ukuran gambar diseragamkan dan **kualitas turun otomatis bila server lambat merespons**:

| Tingkat | Lebar | JPEG | ± Ukuran | Jeda |
|---|---|---|---|---|
| Jernih | 720 px | 70 | 80 KB | 1 dtk |
| Normal (awal) | 540 px | 60 | 50 KB | 1,5 dtk |
| Hemat | 420 px | 50 | 30 KB | 2 dtk |
| Darurat | 320 px | 40 | 15 KB | 3 dtk |

Turun satu tingkat bila respons > 1,5 detik dua kali (atau sekali gagal), naik bila < 0,5 detik lima kali berturut-turut. Layar yang tidak berubah tidak dikirim ulang (hanya detak tiap 4 detik). Server hanya menyimpan **satu gambar terakhir per slot** di `storage/app/mirror/` (ditimpa terus), dihapus saat slot diputus; folder sesi lebih dari 12 jam dibersihkan otomatis.

**Mode video (opsional).** Bila `.env` server berisi TURN Cloudflare, HP memakai video WebRTC yang lebih mulus:

```env
CLOUDFLARE_TURN_KEY_ID=...      # Cloudflare dashboard > Realtime > TURN Server > buat TURN key
CLOUDFLARE_TURN_API_TOKEN=...
```
Akses halaman `/mirror` mengikuti `MONITORING_KUNCI` seperti War Room.

## 📦 Build & Bagikan APK

```powershell
powershell -ExecutionPolicy Bypass -File .\build-apk.ps1
```
APK release tersimpan di `apk_release/` dan langsung bisa diunduh dari War Room (tombol/QR **Unduh Aplikasi**, alamat `/unduh-apk`).
APK terbaru ikut tersimpan di GitHub, sehingga hosting yang mengambil kode lewat `git pull` otomatis mendapat APK terbaru. Setelah build ulang, commit & push folder `apk_release/`.

## 🌐 Upload ke Hosting (tanpa `/public` di URL)

**Cara terbaik:** di panel hosting, arahkan *document root* domain ke folder `public/` proyek.

**Bila document root tidak bisa diubah** (shared hosting / cPanel / folder `public_html`):
upload **seluruh isi proyek** ke document root. File `.htaccess` dan `index.php` di folder utama
proyek otomatis meneruskan permintaan ke Laravel, sehingga `https://domain-anda/` langsung tampil.
File rahasia (`.env`, `vendor/`, `storage/`, `app/`, dll.) tetap tidak bisa dibuka dari browser.

Langkah setelah upload:

1. Salin `.env.example` → `.env`, lalu isi:
   ```env
   APP_ENV=production
   APP_DEBUG=false
   APP_URL=https://domain-anda
   DB_DATABASE=... DB_USERNAME=... DB_PASSWORD=...
   MONITORING_KUNCI=isi-bebas-rahasia
   ```
2. Jalankan (lewat Terminal/SSH di cPanel):
   ```bash
   composer install --no-dev --optimize-autoloader
   php artisan key:generate
   php artisan migrate --force
   php artisan storage:link
   php artisan config:cache && php artisan route:cache && php artisan view:cache
   ```
3. Pastikan folder `storage/` dan `bootstrap/cache/` dapat ditulis server (chmod 775).
4. Aplikasi mobile: alamat hosting diatur di `serverHosting` pada `android/lib/core/constants/api_endpoints.dart` (saat ini `https://siaset.richard-ai.pro/api/v1`). Kalau domain berganti, ubah di sana lalu build ulang APK.
5. TV monitoring: buka `https://domain-anda/?kunci=isi-bebas-rahasia`, lalu klik dua kali untuk layar penuh.

## 🔄 Sinkronisasi Repositori (Git Workflow Tim)

Kerjakan perubahan di branch sendiri, lalu ajukan Pull Request ke `main`. Aturan lengkap (penamaan branch, format commit, tag per pertemuan, cadangan `git bundle`) ada di [`docs/git-workflow.md`](docs/git-workflow.md).

```bash
git checkout main && git pull origin main
git checkout -b feat/nama-fitur
# ... ubah kode ...
git add <file yang diubah>
git commit -m "Feat: ringkasan perubahan"
git push -u origin feat/nama-fitur   # lalu buka Pull Request di GitHub
```

## 📚 Dokumentasi Per Pertemuan

Ringkasan tiap tugas (Pertemuan 5–10), tag git yang mewakili kodenya, dan lokasi laporan ada di [`docs/README.md`](docs/README.md). Riwayat perubahan ada di [`CHANGELOG.md`](CHANGELOG.md).
