<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\HakAkses;
use App\Models\Notifikasi;
use App\Models\Pengguna;
use App\Models\Peran;
use App\Services\AuditLogService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Validator;

class PenggunaController extends Controller
{
    /**
     * Tampilkan daftar seluruh pengguna/karyawan.
     */
    public function index(Request $request): JsonResponse
    {
        $query = Pengguna::with(['peran', 'kantor', 'divisi']);

        if ($request->filled('kantor_id')) {
            $query->where('kantor_id', $request->kantor_id);
        }
        if ($request->filled('peran_id')) {
            $query->where('peran_id', $request->peran_id);
        }
        if ($request->filled('peran')) {
            $peranKode = $request->peran;
            $query->whereHas('peran', function ($q) use ($peranKode) {
                $q->where('kode_peran', $peranKode);
            });
        }
        if ($request->filled('q')) {
            $q = $request->q;
            $query->where(function ($sub) use ($q) {
                $sub->where('nama', 'like', "%{$q}%")
                    ->orWhere('nip', 'like', "%{$q}%")
                    ->orWhere('email', 'like', "%{$q}%");
            });
        }

        if ($request->boolean('semua') || $request->input('per_page') == -1) {
            $daftar = $query->latest('id')->get();
        } else {
            $perPage = (int) $request->input('per_page', 15);
            $daftar = $query->latest('id')->paginate($perPage);
        }

        return response()->json([
            'status' => 'success',
            'pesan' => 'Daftar pengguna berhasil dimuat.',
            'data' => $daftar,
        ]);
    }

    /**
     * Tambah akun pengguna baru.
     */
    public function store(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'nip' => 'required|string|max:30|unique:pengguna,nip',
            'nama' => 'required|string|max:150',
            'email' => 'required|email|max:150|unique:pengguna,email',
            'kata_sandi' => 'required|string|min:6',
            'nomor_telepon' => 'nullable|string|max:30',
            'peran_id' => 'required|exists:peran,id',
            'kantor_id' => 'required|exists:kantor,id',
            'divisi_id' => 'nullable|exists:divisi,id',
        ]);

        if ($validator->fails()) {
            return response()->json(['status' => 'error', 'pesan' => 'Validasi gagal.', 'errors' => $validator->errors()], 422);
        }

        $pengguna = Pengguna::create([
            'nip' => $request->nip,
            'nama' => $request->nama,
            'email' => $request->email,
            'kata_sandi' => Hash::make($request->kata_sandi),
            'nomor_telepon' => $request->nomor_telepon,
            'peran_id' => $request->peran_id,
            'kantor_id' => $request->kantor_id,
            'divisi_id' => $request->divisi_id,
            'status_aktif' => true,
        ]);

        AuditLogService::catat('Pengguna', 'create', "Pembuatan akun pengguna [{$pengguna->nip}] {$pengguna->nama}");

        return response()->json([
            'status' => 'success',
            'pesan' => 'Pengguna berhasil ditambahkan.',
            'data' => $pengguna->load(['peran', 'kantor', 'divisi']),
        ], 201);
    }

    /**
     * Detail satu pengguna.
     */
    public function show($id): JsonResponse
    {
        $pengguna = Pengguna::with(['peran.hakAkses', 'kantor', 'divisi'])->findOrFail($id);

        return response()->json([
            'status' => 'success',
            'pesan' => 'Detail pengguna berhasil dimuat.',
            'data' => $pengguna,
        ]);
    }

    /**
     * Ubah data pengguna oleh Administrator (termasuk peran & kantor).
     */
    public function update(Request $request, $id): JsonResponse
    {
        $pengguna = Pengguna::findOrFail($id);

        $validator = Validator::make($request->all(), [
            'nip' => 'sometimes|required|string|max:30|unique:pengguna,nip,' . $pengguna->id,
            'nama' => 'sometimes|required|string|max:150',
            'email' => 'sometimes|required|email|max:150|unique:pengguna,email,' . $pengguna->id,
            'kata_sandi' => 'nullable|string|min:6',
            'nomor_telepon' => 'nullable|string|max:30',
            'peran_id' => 'sometimes|required|exists:peran,id',
            'kantor_id' => 'sometimes|required|exists:kantor,id',
            'divisi_id' => 'nullable|exists:divisi,id',
            'status_aktif' => 'sometimes|boolean',
        ]);

        if ($validator->fails()) {
            return response()->json(['status' => 'error', 'pesan' => 'Validasi gagal.', 'errors' => $validator->errors()], 422);
        }

        $data = $request->only(['nip', 'nama', 'email', 'nomor_telepon', 'peran_id', 'kantor_id', 'divisi_id', 'status_aktif']);
        if ($request->filled('kata_sandi')) {
            $data['kata_sandi'] = Hash::make($request->kata_sandi);
        }

        $sebelum = $pengguna->only(array_keys($data));
        $pengguna->update($data);

        AuditLogService::catat('Pengguna', 'update', "Perubahan data pengguna [{$pengguna->nip}] {$pengguna->nama}", $sebelum, $pengguna->only(array_keys($data)));

        return response()->json([
            'status' => 'success',
            'pesan' => 'Data pengguna berhasil diperbarui.',
            'data' => $pengguna->fresh(['peran', 'kantor', 'divisi']),
        ]);
    }

    /**
     * Aktifkan atau nonaktifkan akun (dipakai juga untuk aktivasi akun hasil Daftar Akun Firebase).
     */
    public function ubahStatus(Request $request, $id): JsonResponse
    {
        $request->validate(['status_aktif' => 'required|boolean']);
        $pengguna = Pengguna::findOrFail($id);

        if ($pengguna->id === $request->user()->id && !$request->boolean('status_aktif')) {
            return response()->json(['status' => 'error', 'pesan' => 'Anda tidak dapat menonaktifkan akun sendiri.'], 422);
        }

        $pengguna->update(['status_aktif' => $request->boolean('status_aktif')]);

        if (!$pengguna->status_aktif) {
            // Cabut semua sesi aktif.
            $pengguna->tokens()->delete();
        } else {
            Notifikasi::create([
                'pengguna_id' => $pengguna->id,
                'judul' => 'Akun SI-ASET Anda Telah Aktif',
                'pesan' => "Halo {$pengguna->nama}, akun Anda sudah diaktifkan Administrator. Silakan login ke aplikasi SI-ASET.",
                'tipe_notifikasi' => 'akun_aktif',
                'referensi_tipe' => 'pengguna',
                'referensi_id' => $pengguna->id,
            ]);
        }

        $aksi = $pengguna->status_aktif ? 'activate' : 'deactivate';
        AuditLogService::catat('Pengguna', $aksi, "Status akun [{$pengguna->nip}] {$pengguna->nama} menjadi " . ($pengguna->status_aktif ? 'aktif' : 'nonaktif'));

        return response()->json([
            'status' => 'success',
            'pesan' => $pengguna->status_aktif ? 'Akun berhasil diaktifkan.' : 'Akun berhasil dinonaktifkan.',
            'data' => $pengguna->fresh(['peran', 'kantor', 'divisi']),
        ]);
    }

    /**
     * Hapus pengguna (soft delete) dan cabut seluruh tokennya.
     */
    public function destroy(Request $request, $id): JsonResponse
    {
        $pengguna = Pengguna::findOrFail($id);

        if ($pengguna->id === $request->user()->id) {
            return response()->json(['status' => 'error', 'pesan' => 'Anda tidak dapat menghapus akun sendiri.'], 422);
        }

        $pengguna->tokens()->delete();
        $pengguna->delete();

        AuditLogService::catat('Pengguna', 'delete', "Penghapusan akun [{$pengguna->nip}] {$pengguna->nama}");

        return response()->json(['status' => 'success', 'pesan' => 'Pengguna berhasil dihapus.']);
    }

    /**
     * Tampilkan seluruh peran (role).
     */
    public function peran(): JsonResponse
    {
        $peran = Peran::with('hakAkses')->get();
        return response()->json(['status' => 'success', 'data' => $peran]);
    }

    /**
     * Tampilkan seluruh hak akses.
     */
    public function hakAkses(): JsonResponse
    {
        $hakAkses = HakAkses::all();
        return response()->json(['status' => 'success', 'data' => $hakAkses]);
    }
}
