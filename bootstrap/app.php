<?php

use Illuminate\Foundation\Application;
use Illuminate\Foundation\Configuration\Exceptions;
use Illuminate\Foundation\Configuration\Middleware;

// Kompatibilitas PHP 8.6 (Laravel 12 belum resmi mendukungnya).
// Di PHP 8.2–8.5 blok ini tidak dijalankan sama sekali.
if (PHP_VERSION_ID >= 80600) {
    // 1) spl_object_hash() deprecated di 8.6 dan masih dipakai Laravel 12. Pesan "Deprecated"
    //    tercetak saat bootstrap dan merusak respons JSON API. Laravel sendiri mematikan
    //    display_errors sesudah bootstrap (HandleExceptions); di sini dimatikan lebih awal.
    ini_set('display_errors', 'Off');

    // 2) PHP 8.6 memberi E_WARNING "... is missing the create_sid() method which will be
    //    required in PHP 9.0" saat class session handler Laravel dimuat, lalu Laravel
    //    mengubahnya menjadi exception (HTTP 500 di semua request). Class-class itu dimuat
    //    di sini lebih dulu, dan hanya warning tersebut yang diabaikan.
    set_error_handler(
        static fn (int $level, string $message): bool => str_contains($message, 'will be required in PHP 9.0'),
        E_WARNING
    );
    foreach (['Array', 'CacheBased', 'Cookie', 'Database', 'File', 'Null'] as $driver) {
        class_exists("Illuminate\\Session\\{$driver}SessionHandler");
    }
    restore_error_handler();
}

return Application::configure(basePath: dirname(__DIR__))
    ->withRouting(
        web: __DIR__.'/../routes/web.php',
        api: __DIR__.'/../routes/api.php',
        commands: __DIR__.'/../routes/console.php',
        health: '/up',
    )
    ->withMiddleware(function (Middleware $middleware): void {
        $middleware->alias([
            'peran' => \App\Http\Middleware\CekPeran::class,
        ]);

        // Hosting di belakang Cloudflare / reverse proxy: baca X-Forwarded-Proto
        // agar Laravel tahu permintaan aslinya https (kalau tidak, URL yang
        // dibuat menjadi http:// dan diblokir browser sebagai mixed content).
        $middleware->trustProxies(at: env('TRUSTED_PROXIES', '*'));
    })
    ->withExceptions(function (Exceptions $exceptions): void {
        //
    })->create();
