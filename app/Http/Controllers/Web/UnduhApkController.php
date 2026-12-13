<?php

namespace App\Http\Controllers\Web;

use App\Http\Controllers\Controller;
use chillerlan\QRCode\Output\QROutputInterface;
use chillerlan\QRCode\QRCode;
use chillerlan\QRCode\QROptions;
use Illuminate\Http\Response;
use Illuminate\Support\Facades\Cache;
use Symfony\Component\HttpFoundation\BinaryFileResponse;

/**
 * Unduhan APK SI-ASET dari folder apk_release/ (diisi oleh build-apk.ps1).
 * Folder itu tidak bisa dibuka langsung dari browser; file hanya keluar lewat route ini.
 */
class UnduhApkController extends Controller
{
    public static function qrTersedia(): bool
    {
        return class_exists(QRCode::class);
    }

    /** Informasi APK terbaru, atau null bila belum ada hasil build. */
    public static function info(): ?array
    {
        $file = collect(glob(base_path('apk_release/*.apk')) ?: [])
            ->sortByDesc(fn ($f) => filemtime($f))
            ->first();

        if (!$file) {
            return null;
        }

        $isi = (string) @file_get_contents(base_path('apk_release/info.json'));
        $meta = json_decode(preg_replace('/^\xEF\xBB\xBF/', '', $isi), true) ?: [];
        $versi = $meta['versi'] ?? (preg_match('/v([\d.]+)/', basename($file), $m) ? $m[1] : null);

        return [
            'path' => $file,
            'nama_file' => basename($file),
            'versi' => $versi,
            'build' => $meta['build'] ?? null,
            'ukuran_mb' => round(filesize($file) / 1048576, 1),
            'diperbarui' => date('d/m/Y', filemtime($file)),
        ];
    }

    public function unduh(): BinaryFileResponse|Response
    {
        $info = self::info();

        if (!$info) {
            return response()->view('unduh-apk-kosong', [], 404);
        }

        return response()->download($info['path'], $info['nama_file'], [
            'Content-Type' => 'application/vnd.android.package-archive',
            'Cache-Control' => 'no-cache',
        ]);
    }

    /** QR code (SVG) berisi alamat unduhan APK, untuk dipindai dari layar TV. */
    public function qr(): Response
    {
        // Pustaka QR belum terpasang di server (lupa `composer install`): jangan error 500.
        if (!class_exists(QRCode::class)) {
            return response('', 404);
        }

        $url = route('unduh-apk');

        $svg = Cache::remember('unduh-apk.qr.'.md5($url), now()->addDay(), function () use ($url) {
            $opsi = new QROptions([
                'outputType' => QROutputInterface::MARKUP_SVG,
                'outputBase64' => false,
                'eccLevel' => \chillerlan\QRCode\Common\EccLevel::M,
                'addQuietzone' => true,
                'quietzoneSize' => 2,
                'svgUseFillAttributes' => true,
                'drawLightModules' => false,
                'moduleValues' => [
                    // warna gelap untuk modul aktif; latar putih diberikan oleh CSS
                    \chillerlan\QRCode\Data\QRMatrix::M_DATA_DARK => '#0b1f3a',
                    \chillerlan\QRCode\Data\QRMatrix::M_FINDER_DARK => '#0b1f3a',
                    \chillerlan\QRCode\Data\QRMatrix::M_FINDER_DOT => '#ff7a1a',
                    \chillerlan\QRCode\Data\QRMatrix::M_ALIGNMENT_DARK => '#0b1f3a',
                    \chillerlan\QRCode\Data\QRMatrix::M_TIMING_DARK => '#0b1f3a',
                    \chillerlan\QRCode\Data\QRMatrix::M_FORMAT_DARK => '#0b1f3a',
                    \chillerlan\QRCode\Data\QRMatrix::M_VERSION_DARK => '#0b1f3a',
                ],
            ]);

            return (new QRCode($opsi))->render($url);
        });

        return response($svg, 200, [
            'Content-Type' => 'image/svg+xml',
            'Cache-Control' => 'public, max-age=3600',
        ]);
    }
}
