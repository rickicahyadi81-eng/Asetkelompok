<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Support\Facades\Storage;

class TandaTanganElektronik extends Model
{
    protected $table = 'tanda_tangan_elektronik';

    protected $fillable = [
        'entitas_tipe',
        'entitas_id',
        'penanda_tangan_id',
        'peran_penanda_tangan',
        'file_tanda_tangan',
        'hash_integritas_dokumen',
        'waktu_tanda_tangan',
        'ip_address',
    ];

    // Gambar base64 bisa ratusan KB; tidak perlu ikut di setiap respons JSON.
    protected $hidden = ['file_tanda_tangan'];

    protected function casts(): array
    {
        return [
            'waktu_tanda_tangan' => 'datetime',
        ];
    }

    /**
     * Gambar TTD sebagai data URI (dipakai template PDF DomPDF).
     */
    public function getGambarDataUriAttribute(): ?string
    {
        $path = $this->file_tanda_tangan;
        if (!$path) {
            return null;
        }
        if (str_starts_with($path, 'data:image')) {
            return $path;
        }
        if (!Storage::disk('public')->exists($path)) {
            return null;
        }
        return 'data:image/png;base64,' . base64_encode(Storage::disk('public')->get($path));
    }

    public function penandaTangan(): BelongsTo
    {
        return $this->belongsTo(Pengguna::class, 'penanda_tangan_id');
    }
}
