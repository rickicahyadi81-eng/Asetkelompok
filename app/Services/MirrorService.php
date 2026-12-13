<?php

namespace App\Services;

use App\Models\Pengguna;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Str;

/**
 * Status sesi "Mirror ke TV": satu layar TV menampilkan hingga 6 layar HP lewat WebRTC.
 *
 * Server hanya menjadi perantara pertukaran SDP (signaling). Video tidak pernah melewati server
 * ini: HP dan layar TV tersambung langsung atau lewat TURN Cloudflare. Data sesi disimpan di cache
 * dan hilang sendiri setelah beberapa jam.
 *
 * Alur satu slot:
 *   kosong (QR berisi token) --HP gabung + offer--> menyambung --layar kirim answer--> tersambung
 *   menyambung/tersambung --HP berhenti / layar reset--> kosong (token baru, QR baru)
 */
class MirrorService
{
    public const JUMLAH_SLOT = 6;
    private const UMUR_DETIK = 12 * 3600;

    public function buat(): array
    {
        $sesi = [
            'id' => Str::random(24),
            'kunci_layar' => Str::random(40),
            'dibuat' => now()->toIso8601String(),
            'slot' => [],
        ];
        for ($n = 1; $n <= self::JUMLAH_SLOT; $n++) {
            $sesi['slot'][$n] = $this->slotKosong(0);
        }
        Cache::put($this->kunci($sesi['id']), $sesi, self::UMUR_DETIK);

        return $sesi;
    }

    public function ambil(string $id): ?array
    {
        if (!preg_match('/^[A-Za-z0-9]{24}$/', $id)) {
            return null;
        }

        return Cache::get($this->kunci($id));
    }

    public function kunciLayarCocok(array $sesi, ?string $kunci): bool
    {
        return is_string($kunci) && hash_equals($sesi['kunci_layar'], $kunci);
    }

    /** Ringkasan untuk layar TV. Token hanya untuk slot kosong (QR), offer hanya bila menunggu answer. */
    public function untukLayar(array $sesi): array
    {
        $slot = [];
        foreach ($sesi['slot'] as $n => $s) {
            $slot[] = [
                'nomor' => (int) $n,
                'status' => $s['status'],
                'versi' => $s['versi'],
                'token' => $s['status'] === 'kosong' ? $s['token'] : null,
                'pengguna' => $s['pengguna'],
                'offer' => $s['status'] === 'menyambung' && $s['answer'] === null ? $s['offer'] : null,
                'sejak' => $s['sejak'],
            ];
        }

        return ['id' => $sesi['id'], 'slot' => $slot];
    }

    /**
     * HP memindai QR lalu mengirim offer. Mengembalikan [hasil, pesan galat].
     *
     * @return array{0: ?array, 1: ?string}
     */
    public function gabung(string $id, int $nomor, string $token, string $offer, Pengguna $pengguna): array
    {
        return $this->ubah($id, function (array &$sesi) use ($nomor, $token, $offer, $pengguna) {
            $s = &$sesi['slot'][$nomor];
            if ($s['status'] !== 'kosong' || !hash_equals((string) $s['token'], $token)) {
                return [null, 'QR ini sudah dipakai atau kedaluwarsa. Pindai QR yang sedang tampil di layar TV.'];
            }

            $pengguna->loadMissing('peran');
            $s = [
                'status' => 'menyambung',
                'versi' => $s['versi'] + 1,
                'token' => null,
                'kode_siaran' => Str::random(32),
                'offer' => self::sdp($offer),
                'answer' => null,
                'pengguna' => [
                    'id' => $pengguna->id,
                    'nama' => $pengguna->nama,
                    'nip' => $pengguna->nip,
                    'peran' => $pengguna->peran?->nama_peran ?? 'Pengguna',
                    'peran_kode' => $pengguna->peran?->kode_peran,
                ],
                'sejak' => now()->toIso8601String(),
            ];

            return [['kode_siaran' => $s['kode_siaran'], 'versi' => $s['versi']], null];
        });
    }

    /** Layar TV mengirim answer untuk offer pada versi slot tertentu. */
    public function jawab(string $id, int $nomor, int $versi, string $answer): array
    {
        return $this->ubah($id, function (array &$sesi) use ($nomor, $versi, $answer) {
            $s = &$sesi['slot'][$nomor];
            if ($s['status'] !== 'menyambung' || $s['versi'] !== $versi) {
                return [null, 'Slot sudah berubah.'];
            }
            $s['answer'] = self::sdp($answer);
            $s['status'] = 'tersambung';

            return [['versi' => $s['versi']], null];
        });
    }

    /** HP menunggu answer dari layar TV. */
    public function answerUntukHp(string $id, int $nomor, string $kodeSiaran): array
    {
        $sesi = $this->ambil($id);
        $s = $sesi['slot'][$nomor] ?? null;
        if (!$s || !isset($s['kode_siaran']) || !hash_equals((string) $s['kode_siaran'], $kodeSiaran)) {
            return [null, 'Siaran tidak ditemukan atau sudah dihentikan dari layar TV.'];
        }

        return [['answer' => $s['answer'], 'status' => $s['status']], null];
    }

    /** Kosongkan slot: dari HP (pakai kode siaran) atau dari layar TV (kode null). */
    public function kosongkan(string $id, int $nomor, ?string $kodeSiaran = null): array
    {
        return $this->ubah($id, function (array &$sesi) use ($nomor, $kodeSiaran) {
            $s = &$sesi['slot'][$nomor];
            if ($kodeSiaran !== null && (!isset($s['kode_siaran']) || !hash_equals((string) $s['kode_siaran'], $kodeSiaran))) {
                return [null, 'Siaran tidak ditemukan.'];
            }
            $s = $this->slotKosong($s['versi'] + 1);

            return [['versi' => $s['versi']], null];
        });
    }

    /** @return array{0: ?array, 1: ?string} */
    private function ubah(string $id, callable $fn): array
    {
        if (!$this->ambil($id)) {
            return [null, 'Sesi layar TV tidak ditemukan. Muat ulang halaman mirror di TV lalu pindai QR yang baru.'];
        }

        // Kunci agar 6 HP dan layar TV yang menulis bersamaan tidak saling menimpa.
        return Cache::lock('mirror-lock:'.$id, 5)->block(5, function () use ($id, $fn) {
            $sesi = $this->ambil($id);
            if (!$sesi) {
                return [null, 'Sesi layar TV sudah berakhir.'];
            }
            $hasil = $fn($sesi);
            if ($hasil[0] !== null) {
                Cache::put($this->kunci($id), $sesi, self::UMUR_DETIK);
            }

            return $hasil;
        });
    }

    /**
     * SDP wajib diakhiri CRLF. Middleware TrimStrings Laravel membuang baris baru di akhir input,
     * sehingga baris terakhir SDP ditolak browser ("Invalid SDP line"). Kembalikan akhirannya.
     */
    private static function sdp(string $sdp): string
    {
        return preg_replace('/\r?\n/', "\r\n", rtrim($sdp))."\r\n";
    }

    private function slotKosong(int $versi): array
    {
        return [
            'status' => 'kosong',
            'versi' => $versi,
            'token' => Str::random(16),
            'kode_siaran' => null,
            'offer' => null,
            'answer' => null,
            'pengguna' => null,
            'sejak' => null,
        ];
    }

    private function kunci(string $id): string
    {
        return 'mirror.sesi.'.$id;
    }
}
