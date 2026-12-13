<?php

namespace App\Services;

use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;

/**
 * Daftar ICE server (STUN/TURN) untuk fitur Mirror ke TV.
 *
 * HP yang memakai paket data berada di balik CGNAT operator, sehingga koneksi WebRTC langsung
 * hampir selalu gagal. Siaran lalu dilewatkan TURN milik Cloudflare (Realtime TURN). Kunci TURN
 * hanya disimpan di server; HP dan browser hanya menerima kredensial sementara.
 *
 * .env:
 *   CLOUDFLARE_TURN_KEY_ID=...
 *   CLOUDFLARE_TURN_API_TOKEN=...
 * Bila kosong, hanya STUN yang dipakai (cukup untuk satu jaringan WiFi/hotspot yang sama).
 */
class TurnService
{
    private const STUN_CADANGAN = [
        ['urls' => ['stun:stun.cloudflare.com:3478', 'stun:stun.l.google.com:19302']],
    ];

    public static function aktif(): bool
    {
        return config('services.cloudflare_turn.key_id') && config('services.cloudflare_turn.api_token');
    }

    /** @return array<int, array{urls: array<int,string>, username?: string, credential?: string}> */
    public function iceServers(): array
    {
        if (!self::aktif()) {
            return self::STUN_CADANGAN;
        }

        $ttl = (int) config('services.cloudflare_turn.ttl', 21600);

        // Kredensial yang sama dibagikan ke semua perangkat selama masih jauh dari kedaluwarsa,
        // agar 6 HP + layar TV tidak memanggil API Cloudflare berulang kali.
        $hasil = Cache::get('mirror.ice-servers');
        if ($hasil) {
            return $hasil;
        }

        try {
            $respons = Http::withToken((string) config('services.cloudflare_turn.api_token'))
                ->timeout(8)
                ->post(sprintf(
                    'https://rtc.live.cloudflare.com/v1/turn/keys/%s/credentials/generate-ice-servers',
                    config('services.cloudflare_turn.key_id')
                ), ['ttl' => $ttl]);

            if (!$respons->successful()) {
                Log::warning('Cloudflare TURN gagal membuat kredensial', ['status' => $respons->status(), 'isi' => $respons->body()]);

                return self::STUN_CADANGAN;
            }

            $servers = $this->rapikan($respons->json('iceServers'));
            if (!$servers) {
                return self::STUN_CADANGAN;
            }

            Cache::put('mirror.ice-servers', $servers, max(60, intdiv($ttl, 2)));

            return $servers;
        } catch (\Throwable $e) {
            Log::warning('Cloudflare TURN tidak dapat dihubungi: '.$e->getMessage());

            return self::STUN_CADANGAN;
        }
    }

    /** API bisa mengembalikan satu objek atau daftar objek; samakan menjadi daftar. */
    private function rapikan(mixed $ice): array
    {
        if (!is_array($ice) || $ice === []) {
            return [];
        }
        if (isset($ice['urls'])) {
            $ice = [$ice];
        }

        $hasil = [];
        foreach ($ice as $server) {
            if (!is_array($server) || empty($server['urls'])) {
                continue;
            }
            // Port 53 diblokir browser (Chrome/Firefox) dan sering diblokir operator; buang saja.
            $urls = array_values(array_filter((array) $server['urls'], fn ($u) => !preg_match('/:53(\?|$)/', (string) $u)));
            if (!$urls) {
                continue;
            }
            $hasil[] = array_filter([
                'urls' => $urls,
                'username' => $server['username'] ?? null,
                'credential' => $server['credential'] ?? null,
            ], fn ($v) => $v !== null);
        }

        return $hasil;
    }
}
