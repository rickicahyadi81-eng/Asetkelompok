<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Symfony\Component\HttpFoundation\Response;

/**
 * Halaman Kelola Aset web hanya untuk Admin dan Manajer (sama dengan aturan PUT /api/v1/aset).
 */
class PengelolaAsetWeb
{
    public const PERAN = ['admin', 'manajer'];

    public function handle(Request $request, Closure $next): Response
    {
        $pengguna = $request->user();

        if (!$pengguna) {
            return redirect()->guest(route('login'));
        }

        if (!$pengguna->status_aktif || !in_array(optional($pengguna->peran)->kode_peran, self::PERAN, true)) {
            Auth::logout();
            $request->session()->invalidate();
            $request->session()->regenerateToken();

            return redirect()->route('login')->withErrors([
                'identitas' => 'Akun Anda tidak memiliki akses Kelola Aset (khusus Admin dan Manajer).',
            ]);
        }

        return $next($request);
    }
}
