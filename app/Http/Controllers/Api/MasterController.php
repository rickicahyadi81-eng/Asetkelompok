<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\KategoriAset;
use App\Models\KontrakSewa;
use App\Models\Vendor;
use App\Services\AuditLogService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Validator;

class MasterController extends Controller
{
    // === KATEGORI ASET ===
    public function kategori(Request $request): JsonResponse
    {
        $kategori = KategoriAset::withCount('aset')->get();
        return response()->json(['status' => 'success', 'data' => $kategori]);
    }

    public function storeKategori(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'kode_kategori' => 'required|string|max:30|unique:kategori_aset,kode_kategori',
            'nama_kategori' => 'required|string|max:100',
            'tipe_aset' => 'required|in:perusahaan,sewa',
            'masa_manfaat_bulan' => 'required|integer|min:1',
            'persentase_residu' => 'nullable|numeric|min:0|max:100',
            'metode_penyusutan_default' => 'required|in:garis_lurus,saldo_menurun,tanpa_penyusutan',
            'deskripsi' => 'nullable|string',
        ]);

        if ($validator->fails()) {
            return response()->json(['status' => 'error', 'pesan' => 'Validasi gagal.', 'errors' => $validator->errors()], 422);
        }

        $kategori = KategoriAset::create($this->residuKosongJadiNol($validator->validated()));
        AuditLogService::catat('Master', 'create', "Tambah kategori aset [{$kategori->kode_kategori}] {$kategori->nama_kategori}");

        return response()->json(['status' => 'success', 'pesan' => 'Kategori aset berhasil ditambahkan.', 'data' => $kategori], 201);
    }

    public function updateKategori(Request $request, $id): JsonResponse
    {
        $kategori = KategoriAset::findOrFail($id);
        $validator = Validator::make($request->all(), [
            'kode_kategori' => 'sometimes|required|string|max:30|unique:kategori_aset,kode_kategori,' . $kategori->id,
            'nama_kategori' => 'sometimes|required|string|max:100',
            'tipe_aset' => 'sometimes|required|in:perusahaan,sewa',
            'masa_manfaat_bulan' => 'sometimes|required|integer|min:1',
            'persentase_residu' => 'nullable|numeric|min:0|max:100',
            'metode_penyusutan_default' => 'sometimes|required|in:garis_lurus,saldo_menurun,tanpa_penyusutan',
            'deskripsi' => 'nullable|string',
        ]);

        if ($validator->fails()) {
            return response()->json(['status' => 'error', 'pesan' => 'Validasi gagal.', 'errors' => $validator->errors()], 422);
        }

        $kategori->update($this->residuKosongJadiNol($validator->validated()));
        AuditLogService::catat('Master', 'update', "Ubah kategori aset [{$kategori->kode_kategori}] {$kategori->nama_kategori}");

        return response()->json(['status' => 'success', 'pesan' => 'Kategori aset berhasil diperbarui.', 'data' => $kategori]);
    }

    /** Kolom persentase_residu NOT NULL di MySQL: isian kosong berarti tanpa residu (0%). */
    private function residuKosongJadiNol(array $data): array
    {
        if (array_key_exists('persentase_residu', $data) && $data['persentase_residu'] === null) {
            $data['persentase_residu'] = 0;
        }

        return $data;
    }

    public function destroyKategori($id): JsonResponse
    {
        $kategori = KategoriAset::withCount('aset')->findOrFail($id);
        if ($kategori->aset_count > 0) {
            return response()->json([
                'status' => 'error',
                'pesan' => "Kategori masih dipakai oleh {$kategori->aset_count} aset dan tidak dapat dihapus.",
            ], 409);
        }

        $kategori->delete();
        AuditLogService::catat('Master', 'delete', "Hapus kategori aset [{$kategori->kode_kategori}] {$kategori->nama_kategori}");

        return response()->json(['status' => 'success', 'pesan' => 'Kategori aset berhasil dihapus.']);
    }

    // === VENDOR ===
    public function vendor(Request $request): JsonResponse
    {
        $vendor = Vendor::withCount(['kontrakSewa', 'aset'])->get();
        return response()->json(['status' => 'success', 'data' => $vendor]);
    }

    public function storeVendor(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), [
            'kode_vendor' => 'required|string|max:30|unique:vendor,kode_vendor',
            'nama_vendor' => 'required|string|max:150',
            'kontak_person' => 'nullable|string|max:100',
            'nomor_telepon' => 'nullable|string|max:30',
            'email' => 'nullable|email|max:100',
            'alamat' => 'nullable|string',
        ]);

        if ($validator->fails()) {
            return response()->json(['status' => 'error', 'pesan' => 'Validasi gagal.', 'errors' => $validator->errors()], 422);
        }

        $vendor = Vendor::create($request->all());
        AuditLogService::catat('Master', 'create', "Tambah vendor [{$vendor->kode_vendor}] {$vendor->nama_vendor}");

        return response()->json(['status' => 'success', 'pesan' => 'Vendor berhasil ditambahkan.', 'data' => $vendor], 201);
    }

    public function updateVendor(Request $request, $id): JsonResponse
    {
        $vendor = Vendor::findOrFail($id);
        $validator = Validator::make($request->all(), [
            'kode_vendor' => 'sometimes|required|string|max:30|unique:vendor,kode_vendor,' . $vendor->id,
            'nama_vendor' => 'sometimes|required|string|max:150',
            'kontak_person' => 'nullable|string|max:100',
            'nomor_telepon' => 'nullable|string|max:30',
            'email' => 'nullable|email|max:100',
            'alamat' => 'nullable|string',
            'status_aktif' => 'sometimes|boolean',
        ]);

        if ($validator->fails()) {
            return response()->json(['status' => 'error', 'pesan' => 'Validasi gagal.', 'errors' => $validator->errors()], 422);
        }

        $vendor->update($validator->validated());
        AuditLogService::catat('Master', 'update', "Ubah vendor [{$vendor->kode_vendor}] {$vendor->nama_vendor}");

        return response()->json(['status' => 'success', 'pesan' => 'Vendor berhasil diperbarui.', 'data' => $vendor]);
    }

    /**
     * Vendor tidak dihapus permanen (terikat kontrak & aset); cukup dinonaktifkan.
     */
    public function destroyVendor($id): JsonResponse
    {
        $vendor = Vendor::findOrFail($id);
        $vendor->update(['status_aktif' => false]);
        AuditLogService::catat('Master', 'deactivate', "Nonaktifkan vendor [{$vendor->kode_vendor}] {$vendor->nama_vendor}");

        return response()->json(['status' => 'success', 'pesan' => 'Vendor berhasil dinonaktifkan.', 'data' => $vendor]);
    }

    // === KONTRAK SEWA ===
    public function kontrakSewa(Request $request): JsonResponse
    {
        $kontrak = KontrakSewa::with(['vendor', 'aset'])->latest('tanggal_mulai')->get();
        return response()->json(['status' => 'success', 'data' => $kontrak]);
    }

    private function aturanKontrak(?int $id = null): array
    {
        $wajib = $id ? 'sometimes|required' : 'required';

        return [
            'nomor_kontrak' => "{$wajib}|string|max:50|unique:kontrak_sewa,nomor_kontrak" . ($id ? ",{$id}" : ''),
            'vendor_id' => "{$wajib}|exists:vendor,id",
            'judul_kontrak' => "{$wajib}|string|max:200",
            'tanggal_mulai' => "{$wajib}|date",
            'tanggal_selesai' => "{$wajib}|date|after_or_equal:tanggal_mulai",
            'biaya_sewa' => 'nullable|numeric|min:0',
            'periode_pembayaran' => 'nullable|in:bulanan,kuartal,semester,tahunan',
            'status_kontrak' => 'nullable|in:aktif,berakhir,diperpanjang,dibatalkan',
            'ketentuan_pemeliharaan' => 'nullable|string',
            'penanggung_jawab_pemeliharaan' => 'nullable|in:vendor,internal',
        ];
    }

    public function storeKontrakSewa(Request $request): JsonResponse
    {
        $validator = Validator::make($request->all(), $this->aturanKontrak());
        if ($validator->fails()) {
            return response()->json(['status' => 'error', 'pesan' => 'Validasi gagal.', 'errors' => $validator->errors()], 422);
        }

        $kontrak = KontrakSewa::create($validator->validated());
        AuditLogService::catat('Master', 'create', "Tambah kontrak sewa [{$kontrak->nomor_kontrak}] {$kontrak->judul_kontrak}");

        return response()->json(['status' => 'success', 'pesan' => 'Kontrak sewa berhasil ditambahkan.', 'data' => $kontrak->load('vendor')], 201);
    }

    public function updateKontrakSewa(Request $request, $id): JsonResponse
    {
        $kontrak = KontrakSewa::findOrFail($id);
        $validator = Validator::make($request->all(), $this->aturanKontrak($kontrak->id));
        if ($validator->fails()) {
            return response()->json(['status' => 'error', 'pesan' => 'Validasi gagal.', 'errors' => $validator->errors()], 422);
        }

        $kontrak->update($validator->validated());
        AuditLogService::catat('Master', 'update', "Ubah kontrak sewa [{$kontrak->nomor_kontrak}] {$kontrak->judul_kontrak}");

        return response()->json(['status' => 'success', 'pesan' => 'Kontrak sewa berhasil diperbarui.', 'data' => $kontrak->load('vendor')]);
    }
}
