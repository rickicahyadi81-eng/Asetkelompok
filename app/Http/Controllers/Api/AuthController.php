<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Divisi;
use App\Models\Kantor;
use App\Models\Notifikasi;
use App\Models\Pengguna;
use App\Models\Peran;
use App\Services\AuditLogService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Validator;
use Illuminate\Support\Str;

class AuthController extends Controller
{
    /**
     * Otentikasi pengguna menggunakan Email atau NIP dan Kata Sandi.
     */
    public function login(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'identitas' => 'required|string',
            'kata_sandi' => 'required|string',
        ], [
            'identitas.required' => 'Email atau NIP wajib diisi.',
            'kata_sandi.required' => 'Kata sandi wajib diisi.',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'status' => 'error',
                'pesan' => 'Validasi gagal.',
                'errors' => $validator->errors(),
            ], 422);
        }

        $identitas = trim($request->identitas);
        $pengguna = Pengguna::with(['peran.hakAkses', 'kantor', 'divisi'])
            ->where(function ($q) use ($identitas) {
                $q->where('email', $identitas)
                  ->orWhere('nip', $identitas);
            })
            ->first();

        if (!$pengguna || !Hash::check($request->kata_sandi, $pengguna->kata_sandi)) {
            return response()->json([
                'status' => 'error',
                'pesan' => 'Kombinasi Email/NIP dan Kata Sandi tidak sesuai.',
            ], 401);
        }

        if (!$pengguna->status_aktif) {
            return response()->json([
                'status' => 'error',
                'pesan' => 'Akun Anda telah dinonaktifkan. Silakan hubungi Administrator Sistem.',
            ], 403);
        }

        // Hapus token lama jika perlu, buat token baru
        $token = $pengguna->createToken('android_auth_token')->plainTextToken;

        // Perbarui waktu login
        $pengguna->update([
            'terakhir_login' => now(),
        ]);

        AuditLogService::catat(
            'Autentikasi',
            'login',
            "Pengguna {$pengguna->nama} (NIP: {$pengguna->nip}) berhasil login via Android."
        );

        return response()->json([
            'status' => 'success',
            'pesan' => 'Login berhasil. Selamat datang di SI-ASET.',
            'data' => [
                'token' => $token,
                'pengguna' => [
                    'id' => $pengguna->id,
                    'nip' => $pengguna->nip,
                    'nama' => $pengguna->nama,
                    'email' => $pengguna->email,
                    'nomor_telepon' => $pengguna->nomor_telepon,
                    'foto_profil' => $pengguna->foto_profil ? asset('storage/' . $pengguna->foto_profil) : null,
                    'peran' => $pengguna->peran ? [
                        'id' => $pengguna->peran->id,
                        'kode' => $pengguna->peran->kode_peran,
                        'nama' => $pengguna->peran->nama_peran,
                    ] : null,
                    'kantor' => $pengguna->kantor ? [
                        'id' => $pengguna->kantor->id,
                        'kode' => $pengguna->kantor->kode_kantor,
                        'nama' => $pengguna->kantor->nama_kantor,
                        'jenis' => $pengguna->kantor->jenis_kantor,
                    ] : null,
                    'divisi' => $pengguna->divisi ? [
                        'id' => $pengguna->divisi->id,
                        'kode' => $pengguna->divisi->kode_divisi,
                        'nama' => $pengguna->divisi->nama_divisi,
                    ] : null,
                    'hak_akses' => $pengguna->peran ? $pengguna->peran->hakAkses->pluck('kode_hak_akses') : [],
                ],
            ],
        ]);
    }

    /**
     * Ambil informasi profil pengguna yang sedang login.
     */
    public function profil(Request $request): JsonResponse
    {
        $pengguna = $request->user()->load(['peran.hakAkses', 'kantor', 'divisi']);

        return response()->json([
            'status' => 'success',
            'pesan' => 'Data profil berhasil diambil.',
            'data' => [
                'id' => $pengguna->id,
                'nip' => $pengguna->nip,
                'nama' => $pengguna->nama,
                'email' => $pengguna->email,
                'nomor_telepon' => $pengguna->nomor_telepon,
                'foto_profil' => $pengguna->foto_profil ? asset('storage/' . $pengguna->foto_profil) : null,
                'peran' => $pengguna->peran ? [
                    'id' => $pengguna->peran->id,
                    'kode' => $pengguna->peran->kode_peran,
                    'nama' => $pengguna->peran->nama_peran,
                ] : null,
                'kantor' => $pengguna->kantor ? [
                    'id' => $pengguna->kantor->id,
                    'kode' => $pengguna->kantor->kode_kantor,
                    'nama' => $pengguna->kantor->nama_kantor,
                    'jenis' => $pengguna->kantor->jenis_kantor,
                ] : null,
                'divisi' => $pengguna->divisi ? [
                    'id' => $pengguna->divisi->id,
                    'kode' => $pengguna->divisi->kode_divisi,
                    'nama' => $pengguna->divisi->nama_divisi,
                ] : null,
                'hak_akses' => $pengguna->peran ? $pengguna->peran->hakAkses->pluck('kode_hak_akses') : [],
            ],
        ]);
    }

    /**
     * Perbarui profil pengguna sendiri.
     */
    public function updateProfil(Request $request): JsonResponse
    {
        $pengguna = $request->user();

        $validator = Validator::make($request->all(), [
            'nomor_telepon' => 'nullable|string|max:30',
            'kata_sandi_lama' => 'nullable|string|required_with:kata_sandi_baru',
            'kata_sandi_baru' => 'nullable|string|min:6',
            'foto' => 'nullable|image|mimes:jpeg,png,jpg|max:2048',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'status' => 'error',
                'pesan' => 'Validasi gagal.',
                'errors' => $validator->errors(),
            ], 422);
        }

        if ($request->filled('kata_sandi_baru')) {
            if (!Hash::check($request->kata_sandi_lama, $pengguna->kata_sandi)) {
                return response()->json([
                    'status' => 'error',
                    'pesan' => 'Kata sandi lama tidak sesuai.',
                ], 422);
            }
            $pengguna->kata_sandi = Hash::make($request->kata_sandi_baru);
        }

        if ($request->hasFile('foto')) {
            $path = $request->file('foto')->store('profil', 'public');
            $pengguna->foto_profil = $path;
        }

        if ($request->has('nomor_telepon')) {
            $pengguna->nomor_telepon = $request->nomor_telepon;
        }

        $pengguna->save();

        AuditLogService::catat('Pengguna', 'update', "Pengguna {$pengguna->nama} memperbarui profil mandiri.");

        return response()->json([
            'status' => 'success',
            'pesan' => 'Profil berhasil diperbarui.',
            'data' => [
                'nomor_telepon' => $pengguna->nomor_telepon,
                'foto_profil' => $pengguna->foto_profil ? asset('storage/' . $pengguna->foto_profil) : null,
            ],
        ]);
    }

    /**
     * Logout dan cabut token saat ini.
     */
    public function logout(Request $request): JsonResponse
    {
        $pengguna = $request->user();
        if ($pengguna) {
            AuditLogService::catat('Autentikasi', 'logout', "Pengguna {$pengguna->nama} logout.");
            $request->user()->currentAccessToken()->delete();
        }

        return response()->json([
            'status' => 'success',
            'pesan' => 'Logout berhasil. Sesi token telah ditutup.',
        ]);
    }

    /**
     * Sinkronisasi akun Firebase Authentication (Google Sign-In / Daftar Akun)
     * dengan database relasional MySQL dan penerbitan token Sanctum.
     */
    public function firebaseSync(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'email' => 'required|email|max:150',
            'nama' => 'nullable|string|max:150',
            'firebase_uid' => 'nullable|string|max:128',
            'metode' => 'nullable|string|max:50',
            'nip' => 'nullable|string|max:30',
            'nomor_telepon' => 'nullable|string|max:30',
            'kata_sandi' => 'nullable|string|min:6',
        ], [
            'email.required' => 'Alamat email Firebase wajib diisi.',
            'email.email' => 'Format alamat email tidak valid.',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'status' => 'error',
                'pesan' => 'Validasi sinkronisasi Firebase gagal.',
                'errors' => $validator->errors(),
            ], 422);
        }

        $email = strtolower(trim($request->email));
        $metode = $request->input('metode', 'firebase');
        $akunBaru = false;

        $pengguna = Pengguna::where('email', $email)->first();

        if (!$pengguna) {
            $peranDefaultId = Peran::where('kode_peran', 'staf')->value('id') ?? Peran::value('id');
            $kantorDefaultId = Kantor::where('jenis_kantor', 'pusat')->value('id') ?? Kantor::value('id');
            $divisiDefaultId = Divisi::value('id');

            $nipInput = $request->filled('nip') ? trim($request->nip) : null;
            if ($nipInput && !Pengguna::withTrashed()->where('nip', $nipInput)->exists()) {
                $nip = $nipInput;
            } else {
                $nip = 'FB' . now()->format('ymdHis') . random_int(10, 99);
            }

            $namaDefault = explode('@', $email)[0];
            $nama = $request->filled('nama') ? trim($request->nama) : ucfirst(str_replace(['.', '_'], ' ', $namaDefault));
            $sandiPlain = $request->filled('kata_sandi') ? $request->kata_sandi : Str::random(16);

            $pengguna = Pengguna::create([
                'nip' => $nip,
                'nama' => $nama,
                'email' => $email,
                'kata_sandi' => Hash::make($sandiPlain),
                'nomor_telepon' => $request->input('nomor_telepon'),
                'peran_id' => $peranDefaultId,
                'kantor_id' => $kantorDefaultId,
                'divisi_id' => $divisiDefaultId,
                'status_aktif' => true,
                'terakhir_login' => now(),
            ]);

            Notifikasi::create([
                'pengguna_id' => $pengguna->id,
                'judul' => 'Selamat Datang di SI-ASET Mobile',
                'pesan' => "Akun {$pengguna->email} berhasil terdaftar melalui Firebase Authentication ({$metode}) dan tersinkronisasi dengan database MySQL SI-ASET.",
                'tipe_notifikasi' => 'sistem_firebase',
                'referensi_tipe' => 'pengguna',
                'referensi_id' => $pengguna->id,
            ]);

            $akunBaru = true;
        } else {
            if (!$pengguna->status_aktif) {
                return response()->json([
                    'status' => 'error',
                    'pesan' => 'Akun Anda telah dinonaktifkan. Silakan hubungi Administrator Sistem.',
                ], 403);
            }

            $dataUpdate = ['terakhir_login' => now()];
            if ($request->filled('nomor_telepon') && empty($pengguna->nomor_telepon)) {
                $dataUpdate['nomor_telepon'] = trim($request->nomor_telepon);
            }
            $pengguna->update($dataUpdate);
        }

        $pengguna->load(['peran.hakAkses', 'kantor', 'divisi']);
        $token = $pengguna->createToken('android_firebase_token')->plainTextToken;

        AuditLogService::catat(
            'Autentikasi',
            $akunBaru ? 'register_firebase' : 'login_firebase',
            "Pengguna {$pengguna->nama} ({$pengguna->email}) terautentikasi melalui Firebase ({$metode})."
        );

        return response()->json([
            'status' => 'success',
            'pesan' => $akunBaru
                ? 'Pendaftaran dan sinkronisasi akun Firebase berhasil.'
                : 'Autentikasi Firebase berhasil. Selamat datang kembali di SI-ASET.',
            'data' => [
                'akun_baru' => $akunBaru,
                'token' => $token,
                'pengguna' => [
                    'id' => $pengguna->id,
                    'nip' => $pengguna->nip,
                    'nama' => $pengguna->nama,
                    'email' => $pengguna->email,
                    'nomor_telepon' => $pengguna->nomor_telepon,
                    'foto_profil' => $pengguna->foto_profil ? asset('storage/' . $pengguna->foto_profil) : null,
                    'peran' => $pengguna->peran ? [
                        'id' => $pengguna->peran->id,
                        'kode' => $pengguna->peran->kode_peran,
                        'nama' => $pengguna->peran->nama_peran,
                    ] : null,
                    'kantor' => $pengguna->kantor ? [
                        'id' => $pengguna->kantor->id,
                        'kode' => $pengguna->kantor->kode_kantor,
                        'nama' => $pengguna->kantor->nama_kantor,
                        'jenis' => $pengguna->kantor->jenis_kantor,
                    ] : null,
                    'divisi' => $pengguna->divisi ? [
                        'id' => $pengguna->divisi->id,
                        'kode' => $pengguna->divisi->kode_divisi,
                        'nama' => $pengguna->divisi->nama_divisi,
                    ] : null,
                    'hak_akses' => $pengguna->peran ? $pengguna->peran->hakAkses->pluck('kode_hak_akses') : [],
                ],
            ],
        ], $akunBaru ? 201 : 200);
    }
}
