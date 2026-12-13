<?php

namespace App\Services;

use App\Models\Pengguna;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\File;
use Illuminate\Support\Str;

/**
 * Status sesi "Mirror ke TV": satu layar TV menampilkan hingga 6 layar HP.
 *
 * Dua mode siaran per slot:
 * - "gambar" (utama): HP mengirim gambar layar JPEG tiap 1-3 detik lewat HTTPS biasa, jadi jalan
 *   dengan paket data tanpa TURN. Server hanya menyimpan SATU gambar terakhir per slot (ditimpa),
 *   dan menghapusnya saat slot dikosongkan atau sesi berakhir.
 * - "video": WebRTC; server hanya menukar SDP. Dipakai HP bila TURN Cloudflare aktif.
 *
 * Alur satu slot:
 *   kosong (QR berisi token) --HP gabung (gambar)--> tersambung
 *   kosong --HP gabung + offer (video)--> menyambung --layar kirim answer--> tersambung
 *   menyambung/tersambung --HP berhenti / layar reset--> kosong (token baru, QR baru, gambar dihapus)
 */
class MirrorService
{
    public const JUMLAH_SLOT = 6;
    private const UMUR_DETIK = 12 * 3600;

    public function buat(): array
    {
        $this->bersihkanSesiLama();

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
                'mode' => $s['mode'] ?? null,
                'offer' => $s['status'] === 'menyambung' && $s['answer'] === null ? $s['offer'] : null,
                'gambar' => ($s['mode'] ?? null) === 'gambar' ? $this->infoGambar($sesi['id'], (int) $n) : null,
                'sejak' => $s['sejak'],
            ];
        }

        return ['id' => $sesi['id'], 'slot' => $slot];
    }

    /**
     * HP memindai QR. Dengan offer = mode video (menunggu answer layar), tanpa offer = mode gambar
     * (langsung tersambung). Mengembalikan [hasil, pesan galat].
     *
     * @return array{0: ?array, 1: ?string}
     */
    public function gabung(string $id, int $nomor, string $token, ?string $offer, Pengguna $pengguna): array
    {
        return $this->ubah($id, function (array &$sesi) use ($nomor, $token, $offer, $pengguna) {
            $s = &$sesi['slot'][$nomor];
            if ($s['status'] !== 'kosong' || !hash_equals((string) $s['token'], $token)) {
                return [null, 'QR ini sudah dipakai atau kedaluwarsa. Pindai QR yang sedang tampil di layar TV.'];
            }

            $pengguna->loadMissing('peran');
            $video = $offer !== null && $offer !== '';
            $this->hapusGambar($sesi['id'], $nomor);
            $s = [
                'status' => $video ? 'menyambung' : 'tersambung',
                'mode' => $video ? 'video' : 'gambar',
                'versi' => $s['versi'] + 1,
                'token' => null,
                'kode_siaran' => Str::random(32),
                'offer' => $video ? self::sdp($offer) : null,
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

            return [['kode_siaran' => $s['kode_siaran'], 'versi' => $s['versi'], 'mode' => $s['mode']], null];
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
            $this->hapusGambar($sesi['id'], $nomor);

            return [['versi' => $s['versi']], null];
        });
    }

    // ===================== Mode gambar =====================

    /**
     * Simpan gambar layar terbaru dari HP (menimpa yang lama). Tanpa gambar = detak "layar tidak berubah",
     * agar layar TV tahu HP masih tersambung. Tidak memakai kunci sesi supaya 6 HP tidak saling antre.
     *
     * @return array{0: ?array, 1: ?string}
     */
    public function simpanGambar(string $id, int $nomor, string $kodeSiaran, ?string $jpeg, int $tingkat, ?int $ms): array
    {
        $sesi = $this->ambil($id);
        $s = $sesi['slot'][$nomor] ?? null;
        if (!$s || ($s['mode'] ?? null) !== 'gambar' || !hash_equals((string) $s['kode_siaran'], $kodeSiaran)) {
            return [null, 'Siaran sudah dihentikan dari layar TV.'];
        }

        $info = $this->infoGambar($id, $nomor) ?? ['urut' => 0];
        if ($jpeg !== null) {
            $tujuan = $this->pathGambar($id, $nomor);
            File::ensureDirectoryExists(dirname($tujuan));
            // Tulis ke file sementara lalu rename: layar TV tidak pernah membaca gambar setengah jadi.
            $sementara = $tujuan.'.'.Str::random(6).'.tmp';
            File::put($sementara, $jpeg);
            File::move($sementara, $tujuan);
            $info['urut']++;
        }
        $info['detak'] = microtime(true);
        $info['tingkat'] = $tingkat;
        $info['ms'] = $ms;
        Cache::put($this->kunciGambar($id, $nomor), $info, self::UMUR_DETIK);

        return [['urut' => $info['urut']], null];
    }

    /** Info gambar terakhir untuk layar TV: urutan (ganti = ada gambar baru), umur detak, tingkat kualitas. */
    public function infoGambar(string $id, int $nomor): ?array
    {
        $info = Cache::get($this->kunciGambar($id, $nomor));
        if (!$info) {
            return null;
        }
        $info['umur'] = round(microtime(true) - ($info['detak'] ?? 0), 1);
        unset($info['detak']);

        return $info;
    }

    public function pathGambar(string $id, int $nomor): string
    {
        return storage_path('app/mirror/'.$id.'/'.$nomor.'.jpg');
    }

    private function hapusGambar(string $id, int $nomor): void
    {
        File::delete($this->pathGambar($id, $nomor));
        Cache::forget($this->kunciGambar($id, $nomor));
    }

    /** Hapus folder gambar milik sesi yang sudah kedaluwarsa (lebih dari 12 jam). */
    private function bersihkanSesiLama(): void
    {
        $akar = storage_path('app/mirror');
        if (!File::isDirectory($akar)) {
            return;
        }
        foreach (File::directories($akar) as $folder) {
            if (File::lastModified($folder) < time() - self::UMUR_DETIK) {
                File::deleteDirectory($folder);
            }
        }
    }

    private function kunciGambar(string $id, int $nomor): string
    {
        return 'mirror.gambar.'.$id.'.'.$nomor;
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
            'mode' => null,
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
