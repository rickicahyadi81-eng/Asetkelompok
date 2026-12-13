<?php

namespace App\Http\Controllers\Web;

use App\Http\Controllers\Controller;
use App\Http\Middleware\PengelolaAsetWeb;
use App\Models\Pengguna;
use App\Services\AuditLogService;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;
use Illuminate\View\View;

class AuthWebController extends Controller
{
    public function formMasuk(): View|RedirectResponse
    {
        return Auth::check() ? redirect()->route('kelola-aset.index') : view('kelola.masuk');
    }

    public function masuk(Request $request): RedirectResponse
    {
        $data = $request->validate([
            'identitas' => 'required|string|max:150',
            'kata_sandi' => 'required|string|max:200',
        ], [
            'identitas.required' => 'NIP atau email wajib diisi.',
            'kata_sandi.required' => 'Kata sandi wajib diisi.',
        ]);

        // Batasi percobaan login: 5 kali per menit per identitas + IP.
        $kunciLimit = 'masuk-web|'.Str::lower($data['identitas']).'|'.$request->ip();
        if (RateLimiter::tooManyAttempts($kunciLimit, 5)) {
            throw ValidationException::withMessages([
                'identitas' => 'Terlalu banyak percobaan. Coba lagi dalam '.RateLimiter::availableIn($kunciLimit).' detik.',
            ]);
        }

        $identitas = trim($data['identitas']);
        $pengguna = Pengguna::with('peran')
            ->where(fn ($q) => $q->where('email', $identitas)->orWhere('nip', $identitas))
            ->first();

        if (!$pengguna || !Hash::check($data['kata_sandi'], $pengguna->kata_sandi)) {
            RateLimiter::hit($kunciLimit, 60);
            throw ValidationException::withMessages(['identitas' => 'Kombinasi NIP/email dan kata sandi tidak sesuai.']);
        }

        if (!$pengguna->status_aktif || !in_array(optional($pengguna->peran)->kode_peran, PengelolaAsetWeb::PERAN, true)) {
            throw ValidationException::withMessages([
                'identitas' => 'Kelola Aset web khusus untuk Admin dan Manajer.',
            ]);
        }

        RateLimiter::clear($kunciLimit);
        Auth::login($pengguna);
        $request->session()->regenerate();
        $pengguna->forceFill(['terakhir_login' => now()])->save();
        AuditLogService::catat('Autentikasi', 'login', "Pengguna {$pengguna->nama} (NIP: {$pengguna->nip}) login ke Kelola Aset web.");

        return redirect()->intended(route('kelola-aset.index'));
    }

    public function keluar(Request $request): RedirectResponse
    {
        Auth::logout();
        $request->session()->invalidate();
        $request->session()->regenerateToken();

        return redirect()->route('beranda');
    }
}
