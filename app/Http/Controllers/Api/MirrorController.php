<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Services\MirrorService;
use App\Services\TurnService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/**
 * Signaling WebRTC untuk fitur "Mirror ke TV".
 * - Endpoint HP (auth:sanctum): ambil ICE server, gabung ke slot lewat QR, tunggu answer, berhenti.
 * - Endpoint layar TV (tanpa login, memakai kunci layar dari halaman /mirror): baca status slot,
 *   kirim answer, kosongkan slot.
 */
class MirrorController extends Controller
{
    private const SDP_MAKS = 30000;

    public function __construct(private MirrorService $mirror, private TurnService $turn)
    {
    }

    // ===================== HP =====================

    public function ice(): JsonResponse
    {
        return $this->ok(['ice_servers' => $this->turn->iceServers(), 'turn_aktif' => TurnService::aktif()]);
    }

    public function gabung(Request $request): JsonResponse
    {
        $data = $request->validate([
            's' => 'required|string|size:24',
            'n' => 'required|integer|between:1,'.MirrorService::JUMLAH_SLOT,
            't' => 'required|string|max:64',
            'offer' => 'required|string|max:'.self::SDP_MAKS,
        ]);

        [$hasil, $galat] = $this->mirror->gabung($data['s'], (int) $data['n'], $data['t'], $data['offer'], $request->user());

        return $galat ? $this->galat($galat, 409) : $this->ok($hasil, 'Terhubung ke layar TV, menunggu layar menerima siaran.');
    }

    public function jawaban(Request $request): JsonResponse
    {
        $data = $request->validate([
            's' => 'required|string|size:24',
            'n' => 'required|integer|between:1,'.MirrorService::JUMLAH_SLOT,
            'kode' => 'required|string|max:64',
        ]);

        [$hasil, $galat] = $this->mirror->answerUntukHp($data['s'], (int) $data['n'], $data['kode']);

        return $galat ? $this->galat($galat, 410) : $this->ok($hasil);
    }

    public function berhenti(Request $request): JsonResponse
    {
        $data = $request->validate([
            's' => 'required|string|size:24',
            'n' => 'required|integer|between:1,'.MirrorService::JUMLAH_SLOT,
            'kode' => 'required|string|max:64',
        ]);

        [$hasil, $galat] = $this->mirror->kosongkan($data['s'], (int) $data['n'], $data['kode']);

        return $galat ? $this->galat($galat, 410) : $this->ok($hasil, 'Siaran dihentikan.');
    }

    // ===================== Layar TV =====================

    public function layarStatus(Request $request, string $sesi): JsonResponse
    {
        $data = $this->sesiLayar($request, $sesi);

        return $data instanceof JsonResponse ? $data : $this->ok($this->mirror->untukLayar($data));
    }

    public function layarIce(Request $request, string $sesi): JsonResponse
    {
        $data = $this->sesiLayar($request, $sesi);

        return $data instanceof JsonResponse ? $data : $this->ice();
    }

    public function layarJawab(Request $request, string $sesi, int $nomor): JsonResponse
    {
        $data = $this->sesiLayar($request, $sesi);
        if ($data instanceof JsonResponse) {
            return $data;
        }
        $input = $request->validate([
            'versi' => 'required|integer|min:0',
            'answer' => 'required|string|max:'.self::SDP_MAKS,
        ]);
        abort_unless($nomor >= 1 && $nomor <= MirrorService::JUMLAH_SLOT, 404);

        [$hasil, $galat] = $this->mirror->jawab($sesi, $nomor, (int) $input['versi'], $input['answer']);

        return $galat ? $this->galat($galat, 409) : $this->ok($hasil);
    }

    public function layarKosongkan(Request $request, string $sesi, int $nomor): JsonResponse
    {
        $data = $this->sesiLayar($request, $sesi);
        if ($data instanceof JsonResponse) {
            return $data;
        }
        abort_unless($nomor >= 1 && $nomor <= MirrorService::JUMLAH_SLOT, 404);

        [$hasil, $galat] = $this->mirror->kosongkan($sesi, $nomor);

        return $galat ? $this->galat($galat, 409) : $this->ok($hasil);
    }

    private function sesiLayar(Request $request, string $id): array|JsonResponse
    {
        $sesi = $this->mirror->ambil($id);
        if (!$sesi) {
            return $this->galat('Sesi layar sudah berakhir. Muat ulang halaman.', 410);
        }
        if (!$this->mirror->kunciLayarCocok($sesi, $request->header('X-Kunci-Layar'))) {
            return $this->galat('Kunci layar tidak valid.', 403);
        }

        return $sesi;
    }

    private function ok(array $data, ?string $pesan = null): JsonResponse
    {
        return response()->json(array_filter(['status' => 'success', 'pesan' => $pesan, 'data' => $data], fn ($v) => $v !== null))
            ->header('Cache-Control', 'no-store');
    }

    private function galat(string $pesan, int $kode): JsonResponse
    {
        return response()->json(['status' => 'error', 'pesan' => $pesan], $kode);
    }
}
