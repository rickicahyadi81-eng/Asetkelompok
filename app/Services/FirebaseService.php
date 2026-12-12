<?php

namespace App\Services;

use App\Models\PerangkatFcm;
use Kreait\Firebase\Factory;
use Kreait\Firebase\JWT\IdTokenVerifier;
use Kreait\Firebase\Messaging\CloudMessage;
use Kreait\Firebase\Messaging\Notification;
use Illuminate\Support\Facades\Log;
use Throwable;

class FirebaseService
{
    /**
     * Verifikasi Firebase ID token (JWT) ke kunci publik Google.
     * Cukup project ID; tidak butuh service account.
     *
     * @return array<string, mixed> klaim token (sub, email, email_verified, firebase.sign_in_provider, ...)
     */
    public static function verifikasiIdToken(string $idToken): array
    {
        $verifier = IdTokenVerifier::createWithProjectId(config('services.firebase.project_id'));
        $token = $verifier->verifyIdToken($idToken);

        return $token->payload();
    }

    public static function pushAktif(): bool
    {
        $path = config('services.firebase.credentials');

        return $path && is_file($path);
    }

    /**
     * Kirim push FCM ke semua perangkat milik satu pengguna.
     * Diam (hanya log) bila service account belum dipasang.
     */
    public static function kirimKePengguna(int $penggunaId, string $judul, string $pesan, array $data = []): int
    {
        if (!self::pushAktif()) {
            return 0;
        }

        $tokens = PerangkatFcm::where('pengguna_id', $penggunaId)->pluck('token')->all();
        if (empty($tokens)) {
            return 0;
        }

        try {
            $messaging = (new Factory())
                ->withServiceAccount(config('services.firebase.credentials'))
                ->createMessaging();

            $message = CloudMessage::new()
                ->withNotification(Notification::create($judul, $pesan))
                ->withData(array_map('strval', $data));

            $laporan = $messaging->sendMulticast($message, $tokens);

            // Bersihkan token yang sudah tidak valid (aplikasi di-uninstall, dsb.)
            $tidakValid = array_merge($laporan->invalidTokens(), $laporan->unknownTokens());
            if ($tidakValid) {
                PerangkatFcm::whereIn('token', $tidakValid)->delete();
            }

            return $laporan->successes()->count();
        } catch (Throwable $e) {
            Log::warning('Gagal mengirim push FCM: ' . $e->getMessage());

            return 0;
        }
    }
}
