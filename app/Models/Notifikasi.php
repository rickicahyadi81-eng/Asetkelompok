<?php

namespace App\Models;

use App\Mail\NotifikasiSiAsetMail;
use App\Services\FirebaseService;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Mail;
use Throwable;

class Notifikasi extends Model
{
    protected $table = 'notifikasi';

    protected $fillable = [
        'pengguna_id',
        'judul',
        'pesan',
        'tipe_notifikasi',
        'referensi_tipe',
        'referensi_id',
        'sudah_dibaca',
        'waktu_dibaca',
    ];

    protected function casts(): array
    {
        return [
            'sudah_dibaca' => 'boolean',
            'waktu_dibaca' => 'datetime',
        ];
    }

    /**
     * Setiap notifikasi baru di MySQL juga dikirim sebagai push FCM
     * dan email ke penerimanya, setelah respons HTTP selesai dikirim.
     */
    protected static function booted(): void
    {
        static::created(function (Notifikasi $notifikasi) {
            dispatch(function () use ($notifikasi) {
                FirebaseService::kirimKePengguna($notifikasi->pengguna_id, $notifikasi->judul, $notifikasi->pesan, [
                    'notifikasi_id' => $notifikasi->id,
                    'tipe' => $notifikasi->tipe_notifikasi,
                    'referensi_tipe' => $notifikasi->referensi_tipe ?? '',
                    'referensi_id' => $notifikasi->referensi_id ?? '',
                ]);

                $email = $notifikasi->pengguna?->email;
                if ($email) {
                    try {
                        Mail::to($email)->send(new NotifikasiSiAsetMail($notifikasi));
                    } catch (Throwable $e) {
                        Log::warning('Gagal mengirim email notifikasi: ' . $e->getMessage());
                    }
                }
            })->afterResponse();
        });
    }

    public function pengguna(): BelongsTo
    {
        return $this->belongsTo(Pengguna::class, 'pengguna_id');
    }
}
