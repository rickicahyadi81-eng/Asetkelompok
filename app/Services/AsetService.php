<?php

namespace App\Services;

use App\Models\Aset;
use App\Models\Kantor;
use App\Models\KategoriAset;
use App\Models\KontrakSewa;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;

/**
 * Aturan pendaftaran & perubahan data aset yang dipakai bersama oleh
 * API mobile (AsetController) dan halaman Kelola Aset di web.
 */
class AsetService
{
    /** Kolom yang boleh diubah lewat halaman Kelola Aset web. */
    public const KOLOM_UBAH = [
        'nama_aset', 'kategori_aset_id', 'merk', 'tipe_model', 'nomor_seri', 'barcode_vendor',
        'kondisi', 'status_operasional', 'kantor_id', 'divisi_id', 'penanggung_jawab_id',
        'sumber_pengadaan', 'spesifikasi_teknis',
    ];

    public static function daftarkan(array $data, ?UploadedFile $foto = null): Aset
    {
        $kantor = Kantor::findOrFail($data['kantor_id']);
        $kategori = KategoriAset::findOrFail($data['kategori_aset_id']);
        $milikSendiri = $data['jenis_kepemilikan'] === 'milik_sendiri';

        $vendorId = $data['vendor_id'] ?? null;
        if (!$vendorId && !empty($data['kontrak_sewa_id'])) {
            $vendorId = KontrakSewa::whereKey($data['kontrak_sewa_id'])->value('vendor_id');
        }

        $fotoPath = $foto?->store('aset', 'public');

        try {
            return DB::transaction(function () use ($data, $kantor, $kategori, $milikSendiri, $vendorId, $fotoPath) {
                $nilaiPerolehan = $milikSendiri ? (float) ($data['nilai_perolehan'] ?? 0) : 0;
                $nilaiResidu = $milikSendiri ? (float) ($data['nilai_residu'] ?? 0) : 0;

                $aset = Aset::create([
                    'nomor_index' => NomorIndexService::buatNomorIndexAset($kantor->kode_kantor),
                    'nomor_seri' => $data['nomor_seri'] ?? null,
                    'barcode_vendor' => $data['barcode_vendor'] ?? null,
                    'nama_aset' => $data['nama_aset'],
                    'kategori_aset_id' => $kategori->id,
                    'jenis_kepemilikan' => $data['jenis_kepemilikan'],
                    'kontrak_sewa_id' => $milikSendiri ? null : ($data['kontrak_sewa_id'] ?? null),
                    'vendor_id' => $vendorId,
                    'merk' => $data['merk'] ?? null,
                    'tipe_model' => $data['tipe_model'] ?? null,
                    'kondisi' => $data['kondisi'],
                    'status_operasional' => 'terdaftar',
                    'kantor_id' => $kantor->id,
                    'divisi_id' => $data['divisi_id'] ?? null,
                    'penanggung_jawab_id' => $data['penanggung_jawab_id'] ?? null,
                    'tanggal_perolehan' => $data['tanggal_perolehan'],
                    'sumber_pengadaan' => $data['sumber_pengadaan'] ?? null,
                    'nilai_perolehan' => $nilaiPerolehan,
                    'nilai_residu' => $nilaiResidu,
                    'masa_manfaat_bulan' => (int) ($data['masa_manfaat_bulan'] ?? $kategori->masa_manfaat_bulan),
                    'metode_penyusutan' => $milikSendiri ? $kategori->metode_penyusutan_default : 'tanpa_penyusutan',
                    'tanggal_mulai_penyusutan' => $milikSendiri ? $data['tanggal_perolehan'] : null,
                    'nilai_buku_saat_ini' => $nilaiPerolehan,
                    'akumulasi_penyusutan' => 0,
                    'foto_aset' => $fotoPath,
                    'spesifikasi_teknis' => $data['spesifikasi_teknis'] ?? null,
                    'status_inventaris' => 'belum_diperiksa',
                ]);

                AuditLogService::catatMutasiAset(
                    $aset->id, 'registrasi', "Pendaftaran aset baru [{$aset->nomor_index}] {$aset->nama_aset}",
                    null, $kantor->id, null, $aset->divisi_id, null, $aset->kondisi, null, $aset->status_operasional
                );

                return $aset;
            });
        } catch (\Throwable $e) {
            if ($fotoPath) {
                Storage::disk('public')->delete($fotoPath);
            }
            throw $e;
        }
    }

    /**
     * Nilai perolehan & tanggal perolehan hanya boleh dikoreksi selama aset
     * belum pernah disusutkan, agar riwayat depresiasi tetap konsisten.
     */
    public static function nilaiBolehDikoreksi(Aset $aset): bool
    {
        return $aset->jenis_kepemilikan === 'milik_sendiri' && (float) $aset->akumulasi_penyusutan == 0.0;
    }

    public static function perbarui(Aset $aset, array $data, ?UploadedFile $foto = null, bool $hapusFoto = false): Aset
    {
        $dataLama = $aset->only(['kondisi', 'status_operasional', 'kantor_id', 'divisi_id', 'penanggung_jawab_id']);
        $fotoLama = $aset->foto_aset;

        $aset->fill(array_intersect_key($data, array_flip(self::KOLOM_UBAH)));

        if (self::nilaiBolehDikoreksi($aset)) {
            if (array_key_exists('nilai_perolehan', $data) && $data['nilai_perolehan'] !== null) {
                $aset->nilai_perolehan = (float) $data['nilai_perolehan'];
                $aset->nilai_buku_saat_ini = (float) $data['nilai_perolehan'];
            }
            if (!empty($data['tanggal_perolehan'])) {
                $aset->tanggal_perolehan = $data['tanggal_perolehan'];
                $aset->tanggal_mulai_penyusutan = $data['tanggal_perolehan'];
            }
        }

        if ($foto) {
            $aset->foto_aset = $foto->store('aset', 'public');
        } elseif ($hapusFoto) {
            $aset->foto_aset = null;
        }

        $aset->save();

        if ($fotoLama && $fotoLama !== $aset->foto_aset) {
            Storage::disk('public')->delete($fotoLama);
        }

        AuditLogService::catatMutasiAset(
            $aset->id, 'perubahan_data', "Pembaruan data aset {$aset->nomor_index} via web",
            $dataLama['kantor_id'], $aset->kantor_id, $dataLama['divisi_id'], $aset->divisi_id,
            $dataLama['kondisi'], $aset->kondisi, $dataLama['status_operasional'], $aset->status_operasional,
            $dataLama, $aset->only(['kondisi', 'status_operasional', 'kantor_id', 'divisi_id', 'penanggung_jawab_id'])
        );

        return $aset;
    }
}
