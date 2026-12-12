<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Divisi;
use App\Models\Kantor;
use App\Models\Notifikasi;
use App\Models\Pengguna;
use App\Models\Peran;
use App\Models\PerangkatFcm;
use App\Services\AuditLogService;
use App\Services\FirebaseService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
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

        // Route login publik: set pengguna agar log_aktivitas.pengguna_id terisi.
        Auth::setUser($pengguna);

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
            'id_token' => 'required|string',
            'nama' => 'nullable|string|max:150',
            'nip' => 'nullable|string|max:30',
            'nomor_telepon' => 'nullable|string|max:30',
            'daftar' => 'nullable|boolean',
        ], [
            'id_token.required' => 'Firebase ID token wajib dikirim.',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'status' => 'error',
                'pesan' => 'Validasi sinkronisasi Firebase gagal.',
                'errors' => $validator->errors(),
            ], 422);
        }

        // Identitas diambil dari token yang ditandatangani Google, bukan dari input klien.
        try {
            $klaim = FirebaseService::verifikasiIdToken($request->id_token);
        } catch (\Throwable $e) {
            return response()->json([
                'status' => 'error',
                'pesan' => 'Token Firebase tidak valid atau sudah kedaluwarsa. Silakan login ulang.',
            ], 401);
        }

        $email = strtolower(trim($klaim['email'] ?? ''));
        $uid = $klaim['sub'] ?? null;
        $metode = $klaim['firebase']['sign_in_provider'] ?? 'firebase';

        if ($email === '' || !$uid) {
            return response()->json([
                'status' => 'error',
                'pesan' => 'Akun Firebase tidak memiliki alamat email.',
            ], 422);
        }

        $pengguna = Pengguna::where('email', $email)->first();

        if (!$pengguna) {
            // Login Google / email yang tidak terdaftar di SI-ASET ditolak.
            if (!$request->boolean('daftar')) {
                return response()->json([
                    'status' => 'error',
                    'pesan' => "Email {$email} belum terdaftar di SI-ASET. Gunakan menu Daftar Akun atau hubungi Administrator.",
                ], 403);
            }

            // Daftar Akun: dibuat nonaktif, menunggu aktivasi Administrator.
            $nipInput = $request->filled('nip') ? trim($request->nip) : null;
            $nip = ($nipInput && !Pengguna::withTrashed()->where('nip', $nipInput)->exists())
                ? $nipInput
                : 'FB' . now()->format('ymdHis') . random_int(10, 99);
            $nama = $request->filled('nama')
                ? trim($request->nama)
                : ($klaim['name'] ?? ucfirst(str_replace(['.', '_'], ' ', explode('@', $email)[0])));

            $pengguna = Pengguna::create([
                'nip' => $nip,
                'nama' => $nama,
                'email' => $email,
                'firebase_uid' => $uid,
                // Login tetap lewat Firebase; kata sandi MySQL acak dan tidak dipakai.
                'kata_sandi' => Hash::make(Str::random(32)),
                'nomor_telepon' => $request->input('nomor_telepon'),
                'peran_id' => Peran::where('kode_peran', 'staf')->value('id') ?? Peran::value('id'),
                'kantor_id' => Kantor::where('jenis_kantor', 'pusat')->value('id') ?? Kantor::value('id'),
                'divisi_id' => Divisi::value('id'),
                'status_aktif' => false,
            ]);

            $admins = Pengguna::where('status_aktif', true)
                ->whereHas('peran', fn ($q) => $q->where('kode_peran', 'admin'))
                ->pluck('id');
            foreach ($admins as $adminId) {
                Notifikasi::create([
                    'pengguna_id' => $adminId,
                    'judul' => 'Pendaftaran Akun Baru',
                    'pesan' => "{$pengguna->nama} ({$pengguna->email}) mendaftar lewat Firebase ({$metode}) dan menunggu aktivasi.",
                    'tipe_notifikasi' => 'pendaftaran_akun',
                    'referensi_tipe' => 'pengguna',
                    'referensi_id' => $pengguna->id,
                ]);
            }

            AuditLogService::catat('Autentikasi', 'register_firebase', "Pendaftaran akun {$pengguna->email} via Firebase ({$metode}), menunggu aktivasi.");

            return response()->json([
                'status' => 'success',
                'pesan' => 'Pendaftaran berhasil. Verifikasi email Anda, lalu tunggu aktivasi akun oleh Administrator.',
                'data' => ['akun_baru' => true, 'menunggu_aktivasi' => true],
            ], 202);
        }

        if (!$pengguna->status_aktif) {
            return response()->json([
                'status' => 'error',
                'pesan' => 'Akun Anda belum aktif atau telah dinonaktifkan. Silakan hubungi Administrator Sistem.',
            ], 403);
        }

        // Siapa pun bisa membuat akun Firebase dengan email orang lain; sesi hanya
        // diberikan setelah kepemilikan email terbukti.
        if (($klaim['email_verified'] ?? false) !== true) {
            return response()->json([
                'status' => 'error',
                'pesan' => 'Email belum diverifikasi. Buka tautan verifikasi di kotak masuk Anda, lalu login lagi.',
            ], 403);
        }

        if ($pengguna->firebase_uid && $pengguna->firebase_uid !== $uid) {
            return response()->json([
                'status' => 'error',
                'pesan' => 'Email ini sudah terhubung dengan akun Firebase lain.',
            ], 409);
        }

        $dataUpdate = ['terakhir_login' => now(), 'firebase_uid' => $uid];
        if ($request->filled('nomor_telepon') && empty($pengguna->nomor_telepon)) {
            $dataUpdate['nomor_telepon'] = trim($request->nomor_telepon);
        }
        $pengguna->update($dataUpdate);
        $akunBaru = false;
        Auth::setUser($pengguna);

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

    /**
     * Ganti kata sandi login NIP/email (MySQL) oleh pengguna sendiri.
     */
    public function gantiKataSandi(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'kata_sandi_lama' => 'required|string',
            'kata_sandi_baru' => 'required|string|min:6|different:kata_sandi_lama',
            'konfirmasi_kata_sandi' => 'required|same:kata_sandi_baru',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'status' => 'error',
                'pesan' => 'Validasi ganti kata sandi gagal.',
                'errors' => $validator->errors(),
            ], 422);
        }

        $pengguna = $request->user();
        if (!Hash::check($request->kata_sandi_lama, $pengguna->kata_sandi)) {
            return response()->json([
                'status' => 'error',
                'pesan' => 'Kata sandi lama tidak sesuai.',
            ], 422);
        }

        $pengguna->update(['kata_sandi' => Hash::make($request->kata_sandi_baru)]);
        // Keluarkan sesi di perangkat lain, pertahankan sesi saat ini.
        $pengguna->tokens()->where('id', '!=', $pengguna->currentAccessToken()->id)->delete();

        AuditLogService::catat('Autentikasi', 'change_password', "Pengguna {$pengguna->nama} mengganti kata sandi.");

        return response()->json([
            'status' => 'success',
            'pesan' => 'Kata sandi berhasil diganti.',
        ]);
    }

    /**
     * Daftarkan token FCM perangkat Android milik pengguna yang sedang login.
     */
    public function simpanPerangkatFcm(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'token' => 'required|string|max:512',
            'platform' => 'nullable|string|in:android,ios,web',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'status' => 'error',
                'pesan' => 'Token FCM tidak valid.',
                'errors' => $validator->errors(),
            ], 422);
        }

        $perangkat = PerangkatFcm::updateOrCreate(
            ['token' => $request->token],
            [
                'pengguna_id' => $request->user()->id,
                'platform' => $request->input('platform', 'android'),
                'terakhir_dipakai' => now(),
            ]
        );

        return response()->json([
            'status' => 'success',
            'pesan' => 'Perangkat terdaftar untuk notifikasi push.',
            'data' => [
                'id' => $perangkat->id,
                'push_server_aktif' => FirebaseService::pushAktif(),
            ],
        ]);
    }

    /**
     * Hapus token FCM saat logout agar perangkat berhenti menerima push.
     */
    public function hapusPerangkatFcm(Request $request): JsonResponse
    {
        $request->validate(['token' => 'required|string|max:512']);

        PerangkatFcm::where('token', $request->token)
            ->where('pengguna_id', $request->user()->id)
            ->delete();

        return response()->json([
            'status' => 'success',
            'pesan' => 'Perangkat dihapus dari daftar notifikasi push.',
        ]);
    }
}
