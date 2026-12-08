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

### A. Menjalankan Backend RESTful API (Laravel 12)
```bash
# 1. Masuk ke direktori root proyek
cd asetkelompok

# 2. Instal dependensi PHP
composer install

# 3. Salin konfigurasi environment & buat app key
cp .env.example .env
php artisan key:generate

# 4. Jalankan migrasi dan seeder data awal
php artisan migrate --seed

# 5. Jalankan server lokal Laravel pada port 8000
php artisan serve --host=0.0.0.0 --port=8000
```

### B. Menjalankan Aplikasi Mobile (Flutter)
```bash
# 1. Masuk ke direktori aplikasi Flutter
cd android

# 2. Unduh seluruh paket dependensi
flutter pub get

# 3. Jalankan aplikasi utama
flutter run

# Atau jalankan galeri pratinjau seluruh 18 layar UI secara langsung:
flutter run -t lib/figma_ui_exporter.dart
```

---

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
