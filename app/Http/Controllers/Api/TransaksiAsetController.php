<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Aset;
use App\Models\DetailPenerimaanAset;
use App\Models\DetailPengeluaranAset;
use App\Models\Kantor;
use App\Models\PenempatanAset;
use App\Models\PenerimaanAset;
use App\Models\PengeluaranAset;
use App\Services\AuditLogService;
use App\Services\NomorIndexService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Validator;

/**
 * Transaksi fisik aset: penerimaan (barang masuk), pengeluaran (barang keluar),
 * dan penempatan (mutasi lokasi / penanggung jawab).
 */
class TransaksiAsetController extends Controller
{
    private function gagalValidasi($validator, string $pesan): JsonResponse
    {
        return response()->json([
            'status' => 'error',
            'pesan' => $pesan,
            'errors' => $validator->errors(),
        ], 422);
    }

    private function batasiKantor($query, Request $request, string $kolom = 'kantor_id')
    {
        $pengguna = $request->user();
        if (!$pengguna->memilikiPeran('admin') && $pengguna->kantor && $pengguna->kantor->jenis_kantor !== 'pusat') {
            $query->where($kolom, $pengguna->kantor_id);
        }

        return $query;
    }

    // ===================== PENERIMAAN =====================

    public function penerimaanIndex(Request $request): JsonResponse
    {
        $query = PenerimaanAset::with(['kantor', 'vendor', 'penggunaPenerima', 'detail.aset']);
        $this->batasiKantor($query, $request);

        if ($request->filled('status')) {
            $query->where('status_penerimaan', $request->status);
        }

        return response()->json([
            'status' => 'success',
            'pesan' => 'Daftar penerimaan aset berhasil dimuat.',
            'data' => $query->latest('id')->paginate(15),
        ]);
    }

    public function penerimaanShow($id): JsonResponse
    {
        $penerimaan = PenerimaanAset::with(['kantor', 'vendor', 'penggunaPenerima', 'detail.aset'])->findOrFail($id);

        return response()->json([
            'status' => 'success',
            'pesan' => 'Detail penerimaan aset berhasil dimuat.',
            'data' => $penerimaan,
        ]);
    }

    public function penerimaanStore(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'tanggal_penerimaan' => 'required|date',
            'kantor_id' => 'required|exists:kantor,id',
            'vendor_id' => 'nullable|exists:vendor,id',
            'nomor_po_pengadaan' => 'nullable|string|max:50',
            'kondisi_penerimaan' => 'nullable|in:sangat_baik,baik,rusak_ringan,rusak_berat',
            'catatan' => 'nullable|string',
            'items' => 'required|array|min:1',
            'items.*.aset_id' => 'required|exists:aset,id',
            'items.*.kondisi' => 'nullable|in:sangat_baik,baik,rusak_ringan,rusak_berat,tidak_ekonomis',
            'items.*.catatan' => 'nullable|string',
        ]);

        if ($validator->fails()) {
            return $this->gagalValidasi($validator, 'Validasi penerimaan aset gagal.');
        }

        $pengguna = $request->user();
        $kantor = Kantor::findOrFail($request->kantor_id);

        $penerimaan = DB::transaction(function () use ($request, $pengguna, $kantor) {
            $model = PenerimaanAset::create([
                'nomor_penerimaan' => NomorIndexService::buatNomorDokumen('GRN', $kantor->kode_kantor),
                'tanggal_penerimaan' => $request->tanggal_penerimaan,
                'kantor_id' => $kantor->id,
                'vendor_id' => $request->vendor_id,
                'nomor_po_pengadaan' => $request->nomor_po_pengadaan,
                'pengguna_penerima_id' => $pengguna->id,
                'kondisi_penerimaan' => $request->input('kondisi_penerimaan', 'baik'),
                'status_penerimaan' => 'terverifikasi',
                'catatan' => $request->catatan,
            ]);

            foreach ($request->items as $item) {
                $kondisi = $item['kondisi'] ?? 'baik';
                DetailPenerimaanAset::create([
                    'penerimaan_aset_id' => $model->id,
                    'aset_id' => $item['aset_id'],
                    'kondisi' => $kondisi,
                    'catatan' => $item['catatan'] ?? null,
                ]);

                $aset = Aset::find($item['aset_id']);
                $statusLama = $aset->status_operasional;
                $aset->update([
                    'kondisi' => $kondisi,
                    'kantor_id' => $kantor->id,
                    'status_operasional' => in_array($statusLama, ['draft', 'menunggu_persetujuan'], true) ? 'diterima' : $statusLama,
                ]);

                AuditLogService::catatMutasiAset(
                    $aset->id,
                    'penerimaan',
                    "Diterima melalui {$model->nomor_penerimaan}",
                    null,
                    $kantor->id,
                    null,
                    null,
                    null,
                    $kondisi,
                    $statusLama,
                    $aset->status_operasional
                );
            }

            AuditLogService::catat('Penerimaan Aset', 'create', "Penerimaan {$model->nomor_penerimaan} ({$model->detail()->count()} aset) oleh {$pengguna->nama}");

            return $model;
        });

        return response()->json([
            'status' => 'success',
            'pesan' => 'Penerimaan aset berhasil dicatat.',
            'data' => $penerimaan->load(['kantor', 'vendor', 'penggunaPenerima', 'detail.aset']),
        ], 201);
    }

    // ===================== PENGELUARAN =====================

    public function pengeluaranIndex(Request $request): JsonResponse
    {
        $query = PengeluaranAset::with(['detail.aset']);
        $this->batasiKantor($query, $request, 'kantor_asal_id');

        if ($request->filled('status')) {
            $query->where('status_pengeluaran', $request->status);
        }

        return response()->json([
            'status' => 'success',
            'pesan' => 'Daftar pengeluaran aset berhasil dimuat.',
            'data' => $query->latest('id')->paginate(15),
        ]);
    }

    public function pengeluaranShow($id): JsonResponse
    {
        $pengeluaran = PengeluaranAset::with(['detail.aset'])->findOrFail($id);

        return response()->json([
            'status' => 'success',
            'pesan' => 'Detail pengeluaran aset berhasil dimuat.',
            'data' => $pengeluaran,
        ]);
    }

    public function pengeluaranStore(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'tanggal_pengeluaran' => 'required|date',
            'kantor_asal_id' => 'required|exists:kantor,id',
            'kantor_tujuan_id' => 'nullable|exists:kantor,id',
            'divisi_tujuan_id' => 'nullable|exists:divisi,id',
            'pengguna_penerima_id' => 'nullable|exists:pengguna,id',
            'alasan_pengeluaran' => 'required|string|max:100',
            'items' => 'required|array|min:1',
            'items.*.aset_id' => 'required|exists:aset,id',
            'items.*.kondisi' => 'nullable|in:sangat_baik,baik,rusak_ringan,rusak_berat,tidak_ekonomis',
            'items.*.catatan' => 'nullable|string',
        ]);

        if ($validator->fails()) {
            return $this->gagalValidasi($validator, 'Validasi pengeluaran aset gagal.');
        }

        $pengguna = $request->user();
        $kantorAsal = Kantor::findOrFail($request->kantor_asal_id);

        $pengeluaran = DB::transaction(function () use ($request, $pengguna, $kantorAsal) {
            $model = PengeluaranAset::create([
                'nomor_pengeluaran' => NomorIndexService::buatNomorDokumen('GIN', $kantorAsal->kode_kantor),
                'tanggal_pengeluaran' => $request->tanggal_pengeluaran,
                'kantor_asal_id' => $kantorAsal->id,
                'kantor_tujuan_id' => $request->kantor_tujuan_id,
                'divisi_tujuan_id' => $request->divisi_tujuan_id,
                'pengguna_pengeluar_id' => $pengguna->id,
                'pengguna_penerima_id' => $request->pengguna_penerima_id,
                'alasan_pengeluaran' => $request->alasan_pengeluaran,
                'status_pengeluaran' => 'selesai',
            ]);

            foreach ($request->items as $item) {
                $aset = Aset::find($item['aset_id']);
                DetailPengeluaranAset::create([
                    'pengeluaran_aset_id' => $model->id,
                    'aset_id' => $aset->id,
                    'kondisi' => $item['kondisi'] ?? $aset->kondisi,
                    'catatan' => $item['catatan'] ?? null,
                ]);

                $statusLama = $aset->status_operasional;
                $dataBaru = ['status_operasional' => $request->kantor_tujuan_id ? 'dipindahkan' : 'dikembalikan'];
                if ($request->kantor_tujuan_id) {
                    $dataBaru['kantor_id'] = $request->kantor_tujuan_id;
                    $dataBaru['divisi_id'] = $request->divisi_tujuan_id;
                }
                if ($request->pengguna_penerima_id) {
                    $dataBaru['penanggung_jawab_id'] = $request->pengguna_penerima_id;
                }
                $aset->update($dataBaru);

                AuditLogService::catatMutasiAset(
                    $aset->id,
                    'pengeluaran',
                    "Dikeluarkan melalui {$model->nomor_pengeluaran}: {$model->alasan_pengeluaran}",
                    $kantorAsal->id,
                    $request->kantor_tujuan_id,
                    null,
                    $request->divisi_tujuan_id,
                    null,
                    null,
                    $statusLama,
                    $aset->status_operasional
                );
            }

            AuditLogService::catat('Pengeluaran Aset', 'create', "Pengeluaran {$model->nomor_pengeluaran} oleh {$pengguna->nama}");

            return $model;
        });

        return response()->json([
            'status' => 'success',
            'pesan' => 'Pengeluaran aset berhasil dicatat.',
            'data' => $pengeluaran->load('detail.aset'),
        ], 201);
    }

    // ===================== PENEMPATAN =====================

    public function penempatanIndex(Request $request): JsonResponse
    {
        $query = PenempatanAset::with(['aset', 'kantor', 'divisi']);
        $this->batasiKantor($query, $request);

        if ($request->filled('aset_id')) {
            $query->where('aset_id', $request->aset_id);
        }
        if ($request->filled('status')) {
            $query->where('status_penempatan', $request->status);
        }

        return response()->json([
            'status' => 'success',
            'pesan' => 'Riwayat penempatan aset berhasil dimuat.',
            'data' => $query->latest('id')->paginate(15),
        ]);
    }

    public function penempatanStore(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'aset_id' => 'required|exists:aset,id',
            'kantor_id' => 'required|exists:kantor,id',
            'divisi_id' => 'nullable|exists:divisi,id',
            'penanggung_jawab_id' => 'nullable|exists:pengguna,id',
            'tanggal_penempatan' => 'required|date',
            'catatan' => 'nullable|string',
        ]);

        if ($validator->fails()) {
            return $this->gagalValidasi($validator, 'Validasi penempatan aset gagal.');
        }

        $penempatan = DB::transaction(function () use ($request) {
            $aset = Aset::lockForUpdate()->findOrFail($request->aset_id);
            $kantorLama = $aset->kantor_id;
            $divisiLama = $aset->divisi_id;

            // Penempatan aktif sebelumnya otomatis ditutup.
            PenempatanAset::where('aset_id', $aset->id)->where('status_penempatan', 'aktif')
                ->update(['status_penempatan' => 'selesai']);

            $model = PenempatanAset::create([
                'aset_id' => $aset->id,
                'kantor_id' => $request->kantor_id,
                'divisi_id' => $request->divisi_id,
                'penanggung_jawab_id' => $request->penanggung_jawab_id,
                'tanggal_penempatan' => $request->tanggal_penempatan,
                'status_penempatan' => 'aktif',
                'catatan' => $request->catatan,
            ]);

            $aset->update([
                'kantor_id' => $request->kantor_id,
                'divisi_id' => $request->divisi_id,
                'penanggung_jawab_id' => $request->penanggung_jawab_id ?? $aset->penanggung_jawab_id,
            ]);

            AuditLogService::catatMutasiAset(
                $aset->id,
                'penempatan',
                'Penempatan aset baru' . ($request->catatan ? ": {$request->catatan}" : ''),
                $kantorLama,
                $request->kantor_id,
                $divisiLama,
                $request->divisi_id
            );

            return $model;
        });

        return response()->json([
            'status' => 'success',
            'pesan' => 'Penempatan aset berhasil dicatat.',
            'data' => $penempatan->load(['aset', 'kantor', 'divisi']),
        ], 201);
    }
}
