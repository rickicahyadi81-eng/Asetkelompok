<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class PerangkatFcm extends Model
{
    protected $table = 'perangkat_fcm';

    protected $fillable = ['pengguna_id', 'token', 'platform', 'terakhir_dipakai'];

    protected function casts(): array
    {
        return ['terakhir_dipakai' => 'datetime'];
    }

    public function pengguna(): BelongsTo
    {
        return $this->belongsTo(Pengguna::class, 'pengguna_id');
    }
}
