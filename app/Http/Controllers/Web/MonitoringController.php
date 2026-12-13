<?php

namespace App\Http\Controllers\Web;

use App\Http\Controllers\Controller;
use App\Services\MonitoringService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Cache;
use Illuminate\View\View;

/**
 * Layar War Room untuk TV monitoring (tanpa login).
 * Dilindungi kunci akses: /monitoring?kunci=<MONITORING_KUNCI>.
 * Bila MONITORING_KUNCI kosong, layar hanya terbuka di APP_ENV=local.
 */
class MonitoringController extends Controller
{
    public function index(Request $request): View
    {
        $this->periksaKunci($request);

        return view('monitoring.warroom', [
            'kunci' => (string) $request->query('kunci', ''),
            'namaAplikasi' => 'SI-ASET',
            'intervalDetik' => (int) config('services.monitoring.interval', 30),
        ]);
    }

    public function data(Request $request, MonitoringService $service): JsonResponse
    {
        $this->periksaKunci($request);

        // Cache singkat agar beberapa TV yang membuka layar bersamaan tidak membebani database.
        $data = Cache::remember('monitoring.warroom', 10, fn () => $service->data());

        return response()->json($data)->header('Cache-Control', 'no-store');
    }

    private function periksaKunci(Request $request): void
    {
        $kunci = (string) config('services.monitoring.kunci', '');

        if ($kunci === '') {
            abort_unless(app()->environment('local'), 403, 'Atur MONITORING_KUNCI di .env untuk membuka layar monitoring.');

            return;
        }

        abort_unless(hash_equals($kunci, (string) $request->query('kunci', '')), 403, 'Kunci monitoring tidak valid.');
    }
}
