<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Aset;
use App\Models\JadwalPemeliharaan;
use App\Models\Notifikasi;
use App\Models\PemeliharaanAset;
use App\Services\AuditLogService;
use App\Services\NomorIndexService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Validator;

class PemeliharaanController extends Controller
{
    /**
     * Tampilkan jadwal pemeliharaan berkala.
     */
    public function jadwal(Request $request): JsonResponse
    {
        $pengguna = $request->user();
        $query = JadwalPemeliharaan::with(['aset.kategori', 'kantor']);

        if (!$pengguna->memilikiPeran('admin') && $pengguna->kantor && $pengguna->kantor->jenis_kantor !== 'pusat') {
            $query->where('kantor_id', $pengguna->kantor_id);
        }

        if ($request->filled('status')) {
            $query->where('status', $request->status);
        }

        $daftar = $query->orderBy('tanggal_berikutnya', 'asc')->paginate(15);

        return response()->json([
            'status' => 'success',
            'pesan' => 'Jadwal pemeliharaan berhasil diambil.',
            'data' => $daftar,
        ]);
    }

    /**
     * Tampilkan riwayat tindakan pemeliharaan yang telah dicatat.
     */
    public function riwayat(Request $request): JsonResponse
    {
        $pengguna = $request->user();
        $query = PemeliharaanAset::with(['aset', 'teknisi', 'vendor', 'jadwal']);

        if ($request->filled('aset_id')) {
            $query->where('aset_id', $request->aset_id);
        }
        if ($request->filled('status')) {
            $query->where('status', $request->status);
        }

        $daftar = $query->latest('id')->paginate(15);

        return response()->json([
            'status' => 'success',
            'pesan' => 'Riwayat pemeliharaan berhasil diambil.',
            'data' => $daftar,
        ]);
    }

    /**
     * Catat pengerjaan pemeliharaan / servis baru.
     */
    public function store(Request $request): JsonResponse
    {
        $pengguna = $request->user();

        $validator = Validator::make($request->all(), [
            'aset_id' => 'required|exists:aset,id',
            'jadwal_pemeliharaan_id' => 'nullable|exists:jadwal_pemeliharaan,id',
            'vendor_id' => 'nullable|exists:vendor,id',
            'tanggal_mulai' => 'required|date',
            'deskripsi_kerusakan' => 'required|string',
            'tindakan_perbaikan' => 'nullable|string',
            'biaya_realisasi' => 'nullable|numeric|min:0',
            'status' => 'required|in:dalam_pengerjaan,menunggu_validasi,disetujui',
            'foto_sebelum' => 'nullable|image|mimes:jpeg,png,jpg|max:5120',
            'foto_sesudah' => 'nullable|image|mimes:jpeg,png,jpg|max:5120',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'status' => 'error',
                'pesan' => 'Validasi data pemeliharaan gagal.',
                'errors' => $validator->errors(),
            ], 422);
        }

        // Pemisahan tugas: hanya Manajer/Admin yang boleh langsung mencatat pemeliharaan sebagai disetujui.
        if ($request->status === 'disetujui' && !$pengguna->memilikiPeran('manajer') && !$pengguna->memilikiPeran('admin')) {
            return response()->json([
                'status' => 'error',
                'pesan' => 'Pemeliharaan harus divalidasi Manajer. Ajukan dengan status menunggu validasi.',
            ], 403);
        }

        $aset = Aset::findOrFail($request->aset_id);

        $fotoSebelumPath = null;
        if ($request->hasFile('foto_sebelum')) {
            $fotoSebelumPath = $request->file('foto_sebelum')->store('pemeliharaan', 'public');
        }

        $fotoSesudahPath = null;
        if ($request->hasFile('foto_sesudah')) {
            $fotoSesudahPath = $request->file('foto_sesudah')->store('pemeliharaan', 'public');
        }

        $pemeliharaan = DB::transaction(function () use ($request, $aset, $pengguna, $fotoSebelumPath, $fotoSesudahPath) {
            $nomorMnt = NomorIndexService::buatNomorDokumen('MNT', $aset->kantor->kode_kantor ?? '17000');

            $mnt = PemeliharaanAset::create([
                'nomor_pemeliharaan' => $nomorMnt,
                'jadwal_pemeliharaan_id' => $request->jadwal_pemeliharaan_id,
                'aset_id' => $aset->id,
                'pengguna_teknisi_id' => $pengguna->id,
                'vendor_id' => $request->vendor_id,
                'tanggal_mulai' => $request->tanggal_mulai,
                'tanggal_selesai' => $request->status === 'disetujui' ? now()->toDateString() : null,
                'biaya_realisasi' => $request->biaya_realisasi ?? 0,
                'deskripsi_kerusakan' => $request->deskripsi_kerusakan,
                'tindakan_perbaikan' => $request->tindakan_perbaikan,
                'status' => $request->status,
                'foto_sebelum' => $fotoSebelumPath,
                'foto_sesudah' => $fotoSesudahPath,
            ]);

            // Ubah status operasional aset
            if ($request->status === 'dalam_pengerjaan') {
                $aset->update(['status_operasional' => 'dalam_pemeliharaan']);
            } elseif ($request->status === 'disetujui') {
                $aset->update(['status_operasional' => 'aktif', 'kondisi' => 'baik']);
            }

            AuditLogService::catatMutasiAset(
                $aset->id,
                'pemeliharaan',
                "Tindakan pemeliharaan [{$mnt->nomor_pemeliharaan}]: {$mnt->deskripsi_kerusakan}",
                $aset->kantor_id,
                $aset->kantor_id
            );

            return $mnt;
        });

        return response()->json([
            'status' => 'success',
            'pesan' => 'Pencatatan pemeliharaan berhasil disimpan.',
            'data' => $pemeliharaan->load(['aset', 'teknisi']),
        ], 201);
    }

    /**
     * Buat jadwal pemeliharaan berkala untuk satu aset.
     */
    public function storeJadwal(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'aset_id' => 'required|exists:aset,id',
            'jenis_pemeliharaan' => 'required|in:rutin,preventif,korektif,darurat',
            'interval_hari' => 'required|integer|min:1|max:3650',
            'tanggal_terakhir' => 'nullable|date',
            'tanggal_berikutnya' => 'nullable|date',
            'biaya_estimasi' => 'nullable|numeric|min:0',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'status' => 'error',
                'pesan' => 'Validasi jadwal pemeliharaan gagal.',
                'errors' => $validator->errors(),
            ], 422);
        }

        $aset = Aset::findOrFail($request->aset_id);
        $terakhir = $request->tanggal_terakhir ? \Carbon\Carbon::parse($request->tanggal_terakhir) : now();
        $berikutnya = $request->tanggal_berikutnya ?: $terakhir->copy()->addDays((int) $request->interval_hari)->toDateString();

        $jadwal = JadwalPemeliharaan::create([
            'aset_id' => $aset->id,
            'kantor_id' => $aset->kantor_id,
            'jenis_pemeliharaan' => $request->jenis_pemeliharaan,
            'interval_hari' => $request->interval_hari,
            'tanggal_terakhir' => $request->tanggal_terakhir,
            'tanggal_berikutnya' => $berikutnya,
            'biaya_estimasi' => $request->biaya_estimasi ?? 0,
            'status' => 'terjadwal',
        ]);

        AuditLogService::catat('Pemeliharaan', 'create', "Jadwal {$jadwal->jenis_pemeliharaan} untuk aset [{$aset->nomor_index}] setiap {$jadwal->interval_hari} hari");

        return response()->json([
            'status' => 'success',
            'pesan' => 'Jadwal pemeliharaan berhasil dibuat.',
            'data' => $jadwal->load(['aset', 'kantor']),
        ], 201);
    }

    /**
     * Ubah jadwal (interval, tanggal, status ditunda, dll).
     */
    public function updateJadwal(Request $request, $id): JsonResponse
    {
        $jadwal = JadwalPemeliharaan::findOrFail($id);

        $validator = Validator::make($request->all(), [
            'jenis_pemeliharaan' => 'sometimes|required|in:rutin,preventif,korektif,darurat',
            'interval_hari' => 'sometimes|required|integer|min:1|max:3650',
            'tanggal_berikutnya' => 'sometimes|required|date',
            'biaya_estimasi' => 'nullable|numeric|min:0',
            'status' => 'sometimes|required|in:terjadwal,mendekati_tenggat,terlambat,selesai,ditunda',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'status' => 'error',
                'pesan' => 'Validasi jadwal pemeliharaan gagal.',
                'errors' => $validator->errors(),
            ], 422);
        }

        $jadwal->update($validator->validated());
        AuditLogService::catat('Pemeliharaan', 'update', "Perubahan jadwal pemeliharaan #{$jadwal->id}");

        return response()->json([
            'status' => 'success',
            'pesan' => 'Jadwal pemeliharaan berhasil diperbarui.',
            'data' => $jadwal->load(['aset', 'kantor']),
        ]);
    }

    /**
     * Validasi hasil pemeliharaan oleh Manajer: disetujui (aset kembali aktif, jadwal maju) atau ditolak.
     */
    public function validasi(Request $request, $id): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'keputusan' => 'required|in:disetujui,ditolak',
            'tindakan_perbaikan' => 'nullable|string',
            'biaya_realisasi' => 'nullable|numeric|min:0',
            'kondisi_sesudah' => 'nullable|in:sangat_baik,baik,rusak_ringan,rusak_berat,tidak_ekonomis',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'status' => 'error',
                'pesan' => 'Validasi keputusan pemeliharaan gagal.',
                'errors' => $validator->errors(),
            ], 422);
        }

        $pengguna = $request->user();
        $mnt = PemeliharaanAset::with(['aset', 'jadwal'])->findOrFail($id);

        if (!in_array($mnt->status, ['dalam_pengerjaan', 'menunggu_validasi'], true)) {
            return response()->json([
                'status' => 'error',
                'pesan' => 'Pemeliharaan ini sudah divalidasi sebelumnya.',
            ], 409);
        }

        DB::transaction(function () use ($request, $mnt, $pengguna) {
            $disetujui = $request->keputusan === 'disetujui';

            $mnt->update(array_filter([
                'status' => $request->keputusan,
                'tanggal_selesai' => $disetujui ? now()->toDateString() : null,
                'tindakan_perbaikan' => $request->tindakan_perbaikan,
                'biaya_realisasi' => $request->biaya_realisasi,
            ], fn ($v) => $v !== null));

            if ($disetujui && $mnt->aset) {
                $kondisiLama = $mnt->aset->kondisi;
                $mnt->aset->update([
                    'status_operasional' => 'aktif',
                    'kondisi' => $request->input('kondisi_sesudah', 'baik'),
                ]);

                if ($mnt->jadwal) {
                    $mnt->jadwal->update([
                        'tanggal_terakhir' => now()->toDateString(),
                        'tanggal_berikutnya' => now()->addDays($mnt->jadwal->interval_hari)->toDateString(),
                        'status' => 'terjadwal',
                    ]);
                }

                AuditLogService::catatMutasiAset(
                    $mnt->aset_id,
                    'pemeliharaan_selesai',
                    "Pemeliharaan [{$mnt->nomor_pemeliharaan}] disetujui {$pengguna->nama}",
                    null,
                    null,
                    null,
                    null,
                    $kondisiLama,
                    $mnt->aset->kondisi
                );
            }

            Notifikasi::create([
                'pengguna_id' => $mnt->pengguna_teknisi_id,
                'judul' => "Pemeliharaan {$mnt->nomor_pemeliharaan}: " . ($disetujui ? 'Disetujui' : 'Ditolak'),
                'pesan' => "Hasil pemeliharaan aset {$mnt->aset?->nama_aset} telah " . ($disetujui ? 'disetujui' : 'ditolak') . " oleh {$pengguna->nama}.",
                'tipe_notifikasi' => 'pemeliharaan',
                'referensi_tipe' => 'pemeliharaan',
                'referensi_id' => $mnt->id,
            ]);

            AuditLogService::catat('Pemeliharaan', $request->keputusan, "Validasi pemeliharaan {$mnt->nomor_pemeliharaan}: {$request->keputusan}");
        });

        return response()->json([
            'status' => 'success',
            'pesan' => 'Keputusan pemeliharaan berhasil disimpan.',
            'data' => $mnt->fresh(['aset', 'teknisi', 'jadwal']),
        ]);
    }
}
