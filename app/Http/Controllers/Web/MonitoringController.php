<?php

namespace App\Http\Controllers\Web;

use App\Http\Controllers\Controller;
use App\Services\MonitoringService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Cache;
use Illuminate\View\View;

/**
 * Layar War Room untuk TV monitoring, tampil di halaman utama (/).
 * - MONITORING_KUNCI kosong  : layar terbuka untuk siapa pun yang membuka domain.
 * - MONITORING_KUNCI diisi   : buka dengan /?kunci=<nilai> (untuk TV) atau login Admin/Manajer.
 */
class MonitoringController extends Controller
{
    public function index(Request $request): View|RedirectResponse
    {
        if (!$this->bolehMelihat($request)) {
            return redirect()->guest(route('login'))
                ->with('info', 'Layar monitoring dikunci. Masuk sebagai Admin/Manajer atau gunakan tautan TV yang berisi kunci.');
        }

        return view('monitoring.warroom', [
            'kunci' => (string) $request->query('kunci', ''),
            'namaAplikasi' => 'SI-ASET',
            'intervalDetik' => (int) config('services.monitoring.interval', 30),
            'pengguna' => $request->user(),
            'apk' => UnduhApkController::info(),
        ]);
    }

    public function data(Request $request, MonitoringService $service): JsonResponse
    {
        abort_unless($this->bolehMelihat($request), 403, 'Kunci monitoring tidak valid.');

        // Cache singkat agar beberapa TV yang membuka layar bersamaan tidak membebani database.
        $data = Cache::remember('monitoring.warroom', 10, fn () => $service->data());

        return response()->json($data)->header('Cache-Control', 'no-store');
    }

    private function bolehMelihat(Request $request): bool
    {
        $kunci = (string) config('services.monitoring.kunci', '');

        return $kunci === ''
            || hash_equals($kunci, (string) $request->query('kunci', ''))
            || $request->user() !== null;
    }
}
