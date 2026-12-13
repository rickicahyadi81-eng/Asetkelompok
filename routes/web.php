<?php

use Illuminate\Support\Facades\Route;

use App\Http\Controllers\Web\AuthWebController;
use App\Http\Controllers\Web\KelolaAsetController;
use App\Http\Controllers\Web\MirrorController;
use App\Http\Controllers\Web\MonitoringController;
use App\Http\Controllers\Web\UnduhApkController;
use App\Http\Middleware\PengelolaAsetWeb;

// Halaman utama = layar War Room (monitoring TV). /monitoring tetap ada sebagai alias.
Route::get('/', [MonitoringController::class, 'index'])->name('beranda');
Route::get('/monitoring', [MonitoringController::class, 'index'])->name('monitoring');
Route::get('/monitoring/data', [MonitoringController::class, 'data'])->name('monitoring.data');

// Cadangan foto/berkas publik bila symlink public/storage tidak ada di hosting
// (zip tidak membawa symlink, dan banyak hosting tanpa SSH untuk `php artisan storage:link`).
// Bila symlink ada, Apache menyajikan file langsung dan route ini tidak terpanggil.
Route::get('/storage/{path}', function (string $path) {
    $disk = \Illuminate\Support\Facades\Storage::disk('public');
    abort_if(str_contains($path, '..') || str_starts_with(basename($path), '.') || !$disk->exists($path), 404);

    // Perbaiki sendiri: buat symlink public/storage (setara `php artisan storage:link`) agar
    // permintaan berikutnya disajikan langsung oleh web server dengan status 200. Penting untuk
    // nginx yang meneruskan status 404 ke aplikasi Android walau Laravel sudah mengirim gambar.
    $tautan = public_path('storage');
    if (!file_exists($tautan) && !is_link($tautan) && function_exists('symlink')) {
        @symlink(storage_path('app/public'), $tautan);
    }

    return response()->file($disk->path($path), ['Cache-Control' => 'public, max-age=604800']);
})->where('path', '.+')->name('storage.cadangan');

// Mirror ke TV: satu layar menampilkan hingga 6 layar HP (WebRTC). Signaling ada di routes/api.php.
Route::get('/mirror', [MirrorController::class, 'index'])->name('mirror');
Route::get('/mirror/gabung', [MirrorController::class, 'gabung'])->name('mirror.gabung');
Route::get('/mirror/qr/{sesi}/{nomor}.svg', [MirrorController::class, 'qr'])->whereNumber('nomor')->name('mirror.qr');

// Unduh APK aplikasi mobile (file dari folder apk_release/, hasil build-apk.ps1)
Route::get('/unduh-apk', [UnduhApkController::class, 'unduh'])->name('unduh-apk');
Route::get('/unduh-apk/qr.svg', [UnduhApkController::class, 'qr'])->name('unduh-apk.qr');

// Login web untuk Admin/Manajer (akun sama dengan aplikasi mobile)
Route::middleware('guest')->group(function () {
    Route::get('/masuk', [AuthWebController::class, 'formMasuk'])->name('login');
    Route::post('/masuk', [AuthWebController::class, 'masuk'])->name('masuk');
});
Route::post('/keluar', [AuthWebController::class, 'keluar'])->middleware('auth')->name('keluar');

// Kelola Aset: tambah & ubah data aset langsung dari web
Route::middleware(['auth', PengelolaAsetWeb::class])->prefix('kelola-aset')->name('kelola-aset.')->group(function () {
    Route::get('/', [KelolaAsetController::class, 'index'])->name('index');
    Route::get('/tambah', [KelolaAsetController::class, 'create'])->name('create');
    Route::post('/', [KelolaAsetController::class, 'store'])->name('store');
    Route::get('/{aset}/ubah', [KelolaAsetController::class, 'edit'])->whereNumber('aset')->name('edit')
        ->missing(fn () => redirect()->route('kelola-aset.index')->with('info', 'Aset tersebut sudah tidak ada (mungkin sudah dihapus). Silakan pilih aset dari daftar.'));
    Route::put('/{aset}', [KelolaAsetController::class, 'update'])->whereNumber('aset')->name('update')
        ->missing(fn () => redirect()->route('kelola-aset.index')->with('info', 'Aset tersebut sudah tidak ada (mungkin sudah dihapus). Silakan pilih aset dari daftar.'));
});
