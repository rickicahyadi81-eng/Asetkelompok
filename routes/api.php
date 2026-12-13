<?php

use App\Http\Controllers\Api\AsetController;
use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\BastController;
use App\Http\Controllers\Api\DashboardController;
use App\Http\Controllers\Api\DepresiasiController;
use App\Http\Controllers\Api\LaporanController;
use App\Http\Controllers\Api\MasterController;
use App\Http\Controllers\Api\MirrorController;
use App\Http\Controllers\Api\NotifikasiController;
use App\Http\Controllers\Api\OrganisasiController;
use App\Http\Controllers\Api\PemeliharaanController;
use App\Http\Controllers\Api\PengadaanController;
use App\Http\Controllers\Api\PenggunaController;
use App\Http\Controllers\Api\PenugasanController;
use App\Http\Controllers\Api\TransaksiAsetController;
use Illuminate\Support\Facades\Route;

/*
|--------------------------------------------------------------------------
| SI-ASET API Routes (v1)
|--------------------------------------------------------------------------
*/

Route::get('/ping', function () {
    return response()->json([
        'status' => 'success',
        'aplikasi' => 'SI-ASET (Sistem Informasi Manajemen Aset Perusahaan)',
        'versi' => '1.0.0',
        'waktu' => now()->toIso8601String(),
    ]);
});

Route::prefix('v1')->group(function () {

    // === AUTENTIKASI PUBLIK ===
    Route::post('/auth/login', [AuthController::class, 'login']);
    Route::post('/auth/firebase-sync', [AuthController::class, 'firebaseSync'])->middleware('throttle:10,1');

    // === MIRROR KE TV: endpoint layar TV (tanpa login, memakai kunci layar dari halaman /mirror) ===
    Route::prefix('mirror/layar/{sesi}')->middleware('throttle:240,1')->group(function () {
        Route::get('/', [MirrorController::class, 'layarStatus']);
        Route::get('/ice', [MirrorController::class, 'layarIce']);
        Route::post('/slot/{nomor}/jawaban', [MirrorController::class, 'layarJawab'])->whereNumber('nomor');
        Route::post('/slot/{nomor}/kosongkan', [MirrorController::class, 'layarKosongkan'])->whereNumber('nomor');
    });
    // Gambar layar diambil TV hingga 6 slot x 1/detik, jadi batasnya terpisah dan lebih longgar.
    Route::get('mirror/layar/{sesi}/slot/{nomor}/gambar', [MirrorController::class, 'layarGambar'])
        ->whereNumber('nomor')->middleware('throttle:900,1');

    // === ROUTE TERPROTEKSI TOKEN SANCTUM ===
    Route::middleware('auth:sanctum')->group(function () {

        // Profil & Sesi
        Route::get('/auth/profil', [AuthController::class, 'profil']);
        Route::post('/auth/profil', [AuthController::class, 'updateProfil']);
        Route::post('/auth/logout', [AuthController::class, 'logout']);
        Route::post('/auth/kata-sandi', [AuthController::class, 'gantiKataSandi']);
        Route::post('/perangkat-fcm', [AuthController::class, 'simpanPerangkatFcm']);
        Route::delete('/perangkat-fcm', [AuthController::class, 'hapusPerangkatFcm']);

        // Mirror ke TV: HP menyiarkan layarnya ke halaman /mirror
        Route::get('/mirror/ice', [MirrorController::class, 'ice']);
        Route::post('/mirror/gabung', [MirrorController::class, 'gabung'])->middleware('throttle:30,1');
        Route::get('/mirror/jawaban', [MirrorController::class, 'jawaban']);
        Route::post('/mirror/berhenti', [MirrorController::class, 'berhenti']);
        Route::post('/mirror/gambar', [MirrorController::class, 'gambar'])->middleware('throttle:150,1');

        // Dashboard Adaptif Berdasarkan Peran
        Route::get('/dashboard', [DashboardController::class, 'index']);

        // Organisasi & Hierarki
        Route::get('/organisasi/kantor', [OrganisasiController::class, 'kantor']);
        Route::post('/organisasi/kantor', [OrganisasiController::class, 'storeKantor'])->middleware('peran:admin');
        Route::put('/organisasi/kantor/{id}', [OrganisasiController::class, 'updateKantor'])->middleware('peran:admin');
        Route::get('/organisasi/divisi', [OrganisasiController::class, 'divisi']);
        Route::post('/organisasi/divisi', [OrganisasiController::class, 'storeDivisi'])->middleware('peran:admin');
        Route::put('/organisasi/divisi/{id}', [OrganisasiController::class, 'updateDivisi'])->middleware('peran:admin');

        // Pengguna, Peran, & Hak Akses
        Route::get('/pengguna', [PenggunaController::class, 'index']);
        Route::post('/pengguna', [PenggunaController::class, 'store'])->middleware('peran:admin');
        Route::get('/pengguna/{id}', [PenggunaController::class, 'show'])->whereNumber('id');
        Route::put('/pengguna/{id}', [PenggunaController::class, 'update'])->middleware('peran:admin');
        Route::put('/pengguna/{id}/status', [PenggunaController::class, 'ubahStatus'])->middleware('peran:admin');
        Route::delete('/pengguna/{id}', [PenggunaController::class, 'destroy'])->middleware('peran:admin');
        Route::get('/peran', [PenggunaController::class, 'peran']);
        Route::get('/hak-akses', [PenggunaController::class, 'hakAkses']);

        // Master Data (Kategori, Vendor, Kontrak Sewa)
        Route::get('/master/kategori', [MasterController::class, 'kategori']);
        Route::post('/master/kategori', [MasterController::class, 'storeKategori'])->middleware('peran:admin,manajer');
        Route::put('/master/kategori/{id}', [MasterController::class, 'updateKategori'])->middleware('peran:admin,manajer');
        Route::delete('/master/kategori/{id}', [MasterController::class, 'destroyKategori'])->middleware('peran:admin');
        Route::get('/master/vendor', [MasterController::class, 'vendor']);
        Route::post('/master/vendor', [MasterController::class, 'storeVendor'])->middleware('peran:admin,manajer');
        Route::put('/master/vendor/{id}', [MasterController::class, 'updateVendor'])->middleware('peran:admin,manajer');
        Route::delete('/master/vendor/{id}', [MasterController::class, 'destroyVendor'])->middleware('peran:admin');
        Route::get('/master/kontrak-sewa', [MasterController::class, 'kontrakSewa']);
        Route::post('/master/kontrak-sewa', [MasterController::class, 'storeKontrakSewa'])->middleware('peran:admin,manajer');
        Route::put('/master/kontrak-sewa/{id}', [MasterController::class, 'updateKontrakSewa'])->middleware('peran:admin,manajer');

        // Aset & Pemindaian Barcode/QR
        Route::get('/aset', [AsetController::class, 'index']);
        Route::get('/aset/scan/{kode}', [AsetController::class, 'scan'])->where('kode', '.*');
        Route::get('/aset/{id}', [AsetController::class, 'show']);
        Route::get('/aset/{id}/barcode', [AsetController::class, 'barcode']);
        Route::post('/aset', [AsetController::class, 'store'])->middleware('peran:admin,manajer');
        Route::put('/aset/{id}', [AsetController::class, 'update'])->middleware('peran:admin,manajer');
        Route::post('/aset/{id}/inventarisasi', [AsetController::class, 'inventarisasi']);
        Route::delete('/aset/{id}', [AsetController::class, 'destroy'])->middleware('peran:admin,manajer');

        // Transaksi Fisik Aset: Penerimaan, Pengeluaran, Penempatan
        Route::get('/penerimaan-aset', [TransaksiAsetController::class, 'penerimaanIndex']);
        Route::post('/penerimaan-aset', [TransaksiAsetController::class, 'penerimaanStore'])->middleware('peran:admin,manajer');
        Route::get('/penerimaan-aset/{id}', [TransaksiAsetController::class, 'penerimaanShow'])->whereNumber('id');
        Route::get('/pengeluaran-aset', [TransaksiAsetController::class, 'pengeluaranIndex']);
        Route::post('/pengeluaran-aset', [TransaksiAsetController::class, 'pengeluaranStore'])->middleware('peran:admin,manajer');
        Route::get('/pengeluaran-aset/{id}', [TransaksiAsetController::class, 'pengeluaranShow'])->whereNumber('id');
        Route::get('/penempatan-aset', [TransaksiAsetController::class, 'penempatanIndex']);
        Route::post('/penempatan-aset', [TransaksiAsetController::class, 'penempatanStore'])->middleware('peran:admin,manajer');

        // Penugasan Staf & Validasi Manajer
        Route::get('/penugasan', [PenugasanController::class, 'index']);
        Route::post('/penugasan', [PenugasanController::class, 'store'])->middleware('peran:admin,manajer');
        Route::get('/penugasan/{id}', [PenugasanController::class, 'show'])->whereNumber('id');
        Route::post('/penugasan/{id}/kerjakan', [PenugasanController::class, 'kerjakan']);
        Route::post('/penugasan/{id}/kirim-validasi', [PenugasanController::class, 'kirimValidasi']);
        Route::post('/penugasan/{id}/validasi', [PenugasanController::class, 'validasi'])->middleware('peran:admin,manajer');

        // Pengadaan & Persetujuan Kepala Kantor
        Route::get('/pengadaan', [PengadaanController::class, 'index']);
        Route::post('/pengadaan', [PengadaanController::class, 'store'])->middleware('peran:admin,manajer');
        Route::post('/pengadaan/{id}/putusan', [PengadaanController::class, 'putusan'])->middleware('peran:admin,kepala_kantor');
        Route::get('/pengadaan/{id}', [PengadaanController::class, 'show'])->whereNumber('id');
        Route::put('/pengadaan/{id}', [PengadaanController::class, 'update'])->middleware('peran:admin,manajer');

        // Pemeliharaan & Jadwal Servis
        Route::get('/pemeliharaan/jadwal', [PemeliharaanController::class, 'jadwal']);
        Route::get('/pemeliharaan/riwayat', [PemeliharaanController::class, 'riwayat']);
        Route::post('/pemeliharaan', [PemeliharaanController::class, 'store']);
        Route::post('/pemeliharaan/jadwal', [PemeliharaanController::class, 'storeJadwal'])->middleware('peran:admin,manajer');
        Route::put('/pemeliharaan/jadwal/{id}', [PemeliharaanController::class, 'updateJadwal'])->middleware('peran:admin,manajer');
        Route::post('/pemeliharaan/{id}/validasi', [PemeliharaanController::class, 'validasi'])->middleware('peran:admin,manajer');

        // Berita Acara Serah Terima (BAST) & Tanda Tangan Elektronik
        Route::get('/bast', [BastController::class, 'index']);
        Route::post('/bast', [BastController::class, 'store']);
        Route::get('/bast/{id}', [BastController::class, 'show'])->whereNumber('id');
        Route::post('/bast/{id}/tanda-tangan', [BastController::class, 'tandaTangan']);
        Route::post('/bast/{id}/sahkan', [BastController::class, 'sahkan'])->middleware('peran:admin,manajer');
        Route::get('/bast/{id}/cetak-pdf', [BastController::class, 'cetakPdf']);

        // Depresiasi & Rekomendasi Peremajaan
        Route::get('/depresiasi', [DepresiasiController::class, 'index']);
        Route::post('/depresiasi/hitung-batch', [DepresiasiController::class, 'hitungBatch'])->middleware('peran:admin,manajer');
        Route::get('/depresiasi/rekomendasi', [DepresiasiController::class, 'rekomendasi']);

        // Notifikasi Pengguna
        Route::get('/notifikasi', [NotifikasiController::class, 'index']);
        Route::put('/notifikasi/{id}/baca', [NotifikasiController::class, 'baca']);
        Route::put('/notifikasi/baca-semua', [NotifikasiController::class, 'bacaSemua']);
        Route::delete('/notifikasi/{id}', [NotifikasiController::class, 'destroy']);

        // Laporan Korporasi & Ekspor PDF
        Route::get('/laporan/ringkasan', [LaporanController::class, 'ringkasan']);
        Route::get('/laporan/aset-pdf', [LaporanController::class, 'asetPdf']);
    });
});
