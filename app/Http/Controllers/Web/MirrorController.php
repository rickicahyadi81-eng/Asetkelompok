<?php

namespace App\Http\Controllers\Web;

use App\Http\Controllers\Controller;
use App\Services\MirrorService;
use App\Services\TurnService;
use chillerlan\QRCode\Common\EccLevel;
use chillerlan\QRCode\Output\QROutputInterface;
use chillerlan\QRCode\QRCode;
use chillerlan\QRCode\QROptions;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Response;
use Illuminate\View\View;

/**
 * Halaman /mirror: layar TV yang menampilkan hingga 6 layar HP anggota kelompok secara langsung.
 * Akses mengikuti War Room: terbuka bila MONITORING_KUNCI kosong, atau pakai ?kunci= / login.
 */
class MirrorController extends Controller
{
    public function __construct(private MirrorService $mirror)
    {
    }

    public function index(Request $request): View|RedirectResponse
    {
        if (!$this->bolehMelihat($request)) {
            return redirect()->guest(route('login'))
                ->with('info', 'Layar mirror dikunci. Masuk sebagai Admin/Manajer atau gunakan tautan yang berisi kunci.');
        }

        // Setiap kali halaman dibuka, sesi baru dibuat: QR lama otomatis tidak berlaku.
        $sesi = $this->mirror->buat();

        return view('mirror.layar', [
            'sesi' => $sesi['id'],
            'kunciLayar' => $sesi['kunci_layar'],
            'jumlahSlot' => MirrorService::JUMLAH_SLOT,
            'turnAktif' => TurnService::aktif(),
            'qrTersedia' => class_exists(QRCode::class),
            'apk' => UnduhApkController::info(),
        ]);
    }

    /** QR untuk satu slot, berisi tautan gabung dengan token slot saat ini. */
    public function qr(Request $request, string $sesi, int $nomor): Response
    {
        $data = $this->mirror->ambil($sesi);
        abort_unless($data && $this->mirror->kunciLayarCocok($data, $request->query('k')), 403);
        $slot = $data['slot'][$nomor] ?? null;
        abort_unless($slot && $slot['status'] === 'kosong' && class_exists(QRCode::class), 404);

        $url = route('mirror.gabung', ['s' => $sesi, 'n' => $nomor, 't' => $slot['token']]);

        $svg = (new QRCode(new QROptions([
            'outputType' => QROutputInterface::MARKUP_SVG,
            'outputBase64' => false,
            'eccLevel' => EccLevel::M,
            'addQuietzone' => true,
            'quietzoneSize' => 2,
            'svgUseFillAttributes' => true,
            'drawLightModules' => false,
        ])))->render($url);

        return response($svg, 200, ['Content-Type' => 'image/svg+xml', 'Cache-Control' => 'no-store']);
    }

    /** Bila QR dipindai kamera biasa (bukan dari aplikasi), beri petunjuk singkat. */
    public function gabung(): View
    {
        return view('mirror.gabung', ['apk' => UnduhApkController::info()]);
    }

    private function bolehMelihat(Request $request): bool
    {
        $kunci = (string) config('services.monitoring.kunci', '');

        return $kunci === ''
            || hash_equals($kunci, (string) $request->query('kunci', ''))
            || $request->user() !== null;
    }
}
