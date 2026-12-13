<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Services\MirrorService;
use App\Services\TurnService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

/**
 * API fitur "Mirror ke TV".
 * - Endpoint HP (auth:sanctum): ambil ICE server, gabung ke slot lewat QR, kirim gambar layar
 *   (mode gambar) atau tunggu answer (mode video), berhenti.
 * - Endpoint layar TV (tanpa login, memakai kunci layar dari halaman /mirror): baca status slot,
 *   ambil gambar terbaru, kirim answer, kosongkan slot.
 */
class MirrorController extends Controller
{
    private const SDP_MAKS = 30000;
    /** Batas ukuran satu gambar layar (KB). HP mengompres ke ±15-80 KB; ini hanya pengaman. */
    private const GAMBAR_MAKS_KB = 400;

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
            'offer' => 'nullable|string|max:'.self::SDP_MAKS,
        ]);

        [$hasil, $galat] = $this->mirror->gabung($data['s'], (int) $data['n'], $data['t'], $data['offer'] ?? null, $request->user());

        $pesan = ($hasil['mode'] ?? null) === 'video'
            ? 'Terhubung ke layar TV, menunggu layar menerima siaran.'
            : 'Terhubung ke layar TV.';

        return $galat ? $this->galat($galat, 409) : $this->ok($hasil, $pesan);
    }

    /** Mode gambar: HP mengirim gambar layar terbaru (atau detak tanpa gambar bila layar tidak berubah). */
    public function gambar(Request $request): JsonResponse
    {
        $data = $request->validate([
            's' => 'required|string|size:24',
            'n' => 'required|integer|between:1,'.MirrorService::JUMLAH_SLOT,
            'kode' => 'required|string|max:64',
            'tingkat' => 'required|integer|between:1,4',
            'ms' => 'nullable|integer|min:0|max:120000',
            'gambar' => 'nullable|file|mimes:jpg,jpeg|max:'.self::GAMBAR_MAKS_KB,
        ]);

        $jpeg = $request->hasFile('gambar') ? $request->file('gambar')->get() : null;
        [$hasil, $galat] = $this->mirror->simpanGambar(
            $data['s'], (int) $data['n'], $data['kode'], $jpeg, (int) $data['tingkat'], isset($data['ms']) ? (int) $data['ms'] : null,
        );

        return $galat ? $this->galat($galat, 410) : $this->ok($hasil);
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

    /** Gambar layar terbaru satu slot. Kunci layar lewat ?k= karena tag <img> tidak bisa mengirim header. */
    public function layarGambar(Request $request, string $sesi, int $nomor): Response|JsonResponse
    {
        $data = $this->sesiLayar($request, $sesi);
        if ($data instanceof JsonResponse) {
            return $data;
        }
        abort_unless($nomor >= 1 && $nomor <= MirrorService::JUMLAH_SLOT, 404);

        $path = $this->mirror->pathGambar($sesi, $nomor);
        abort_unless(is_file($path), 404);

        return response()->file($path, ['Content-Type' => 'image/jpeg', 'Cache-Control' => 'no-store, private']);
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
        if (!$this->mirror->kunciLayarCocok($sesi, $request->header('X-Kunci-Layar') ?? $request->query('k'))) {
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
