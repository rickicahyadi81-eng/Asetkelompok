<?php

namespace App\Services;

use App\Models\Aset;
use App\Models\BeritaAcaraSerahTerima;
use App\Models\JadwalPemeliharaan;
use App\Models\Kantor;
use App\Models\KontrakSewa;
use App\Models\LogAktivitas;
use App\Models\PemeliharaanAset;
use App\Models\PengajuanPengadaan;
use App\Models\PenugasanStaf;
use App\Models\RekomendasiPeremajaan;
use Illuminate\Support\Carbon;
use Illuminate\Support\Collection;

/**
 * Mengolah seluruh indikator untuk layar War Room (monitoring TV).
 * Semua angka dihitung langsung dari database; tidak ada data contoh.
 */
class MonitoringService
{
    private const KONDISI = ['sangat_baik', 'baik', 'rusak_ringan', 'rusak_berat', 'tidak_ekonomis'];

    private const TAHAP_TUGAS = ['diberikan', 'sedang_dikerjakan', 'menunggu_validasi', 'revisi', 'selesai'];

    public function data(): array
    {
        $hariIni = Carbon::today();
        $aset = Aset::query()->where('status_operasional', '!=', 'dihapuskan')
            ->get(['id', 'kantor_id', 'kondisi', 'status_operasional', 'status_inventaris', 'jenis_kepemilikan',
                'nilai_perolehan', 'nilai_buku_saat_ini', 'akumulasi_penyusutan', 'tanggal_perolehan']);
        $tugas = PenugasanStaf::with('stafPelaksana:id,nama')
            ->where('status_penugasan', '!=', 'dibatalkan')
            ->get(['id', 'staf_pelaksana_id', 'status_penugasan', 'prioritas', 'tenggat_waktu', 'tanggal_selesai_pelaksanaan', 'updated_at']);
        $jadwal = JadwalPemeliharaan::where('status', '!=', 'selesai')->get(['id', 'tanggal_berikutnya', 'status']);

        $ringkasan = $this->ringkasan($aset);
        $penugasan = $this->penugasan($tugas, $hariIni);
        $pemeliharaan = $this->pemeliharaan($jadwal, $hariIni);

        $skorKomponen = [
            'kondisi_aset' => $ringkasan['indeks_kesehatan'],
            'cakupan_opname' => $ringkasan['cakupan_opname'],
            'ketepatan_tugas' => $penugasan['tepat_waktu_persen'],
            'kepatuhan_jadwal' => $pemeliharaan['kepatuhan_persen'],
        ];

        $data = [
            'diperbarui' => now()->toIso8601String(),
            'skor' => [
                'nilai' => (int) round(array_sum($skorKomponen) / count($skorKomponen)),
                'komponen' => $skorKomponen,
            ],
            'ringkasan' => $ringkasan,
            'kondisi' => $this->kondisi($aset),
            'kepemilikan' => [
                'milik_sendiri' => $aset->where('jenis_kepemilikan', 'milik_sendiri')->count(),
                'sewa_vendor' => $aset->where('jenis_kepemilikan', 'sewa_vendor')->count(),
            ],
            'per_kantor' => $this->perKantor($aset),
            'tren_perolehan' => $this->trenPerolehan($aset, $hariIni),
            'penugasan' => $penugasan,
            'kinerja_staf' => $this->kinerjaStaf($tugas, $hariIni),
            'persetujuan' => $this->persetujuan(),
            'pemeliharaan' => $pemeliharaan,
            'kontrak' => $this->kontrak($hariIni),
            'peremajaan' => $this->peremajaan(),
            'aktivitas' => $this->aktivitas(),
        ];
        $data['peringatan'] = $this->peringatan($data);

        return $data;
    }

    private function persen(float|int $bagian, float|int $total): int
    {
        return $total > 0 ? (int) round($bagian / $total * 100) : 0;
    }

    private function ringkasan(Collection $aset): array
    {
        $total = $aset->count();
        $nilaiPerolehan = (float) $aset->sum('nilai_perolehan');
        $nilaiBuku = (float) $aset->sum('nilai_buku_saat_ini');
        $akumulasi = (float) $aset->sum('akumulasi_penyusutan');
        $aktif = $aset->where('status_operasional', 'aktif')->count();
        $sehat = $aset->whereIn('kondisi', ['sangat_baik', 'baik'])->count();
        $diperiksa = $aset->where('status_inventaris', '!=', 'belum_diperiksa')->count();

        return [
            'total_aset' => $total,
            'nilai_perolehan' => $nilaiPerolehan,
            'nilai_buku' => $nilaiBuku,
            'akumulasi_penyusutan' => $akumulasi,
            'depresiasi_persen' => $this->persen($akumulasi, $nilaiPerolehan),
            'aset_aktif' => $aktif,
            'utilisasi_persen' => $this->persen($aktif, $total),
            'dalam_pemeliharaan' => $aset->where('status_operasional', 'dalam_pemeliharaan')->count(),
            'indeks_kesehatan' => $this->persen($sehat, $total),
            'cakupan_opname' => $this->persen($diperiksa, $total),
            'aset_hilang' => $aset->where('status_inventaris', 'hilang')->count(),
            'aset_rusak_berat' => $aset->whereIn('kondisi', ['rusak_berat', 'tidak_ekonomis'])->count(),
        ];
    }

    private function kondisi(Collection $aset): array
    {
        return collect(self::KONDISI)->mapWithKeys(fn ($k) => [$k => $aset->where('kondisi', $k)->count()])->all();
    }

    private function perKantor(Collection $aset): array
    {
        $nama = Kantor::pluck('nama_kantor', 'id');

        return $aset->groupBy('kantor_id')->map(function (Collection $grup, $kantorId) use ($nama) {
            $jumlah = $grup->count();

            return [
                'nama' => preg_replace('/^Kantor (Cabang )?/i', '', $nama[$kantorId] ?? "Kantor #{$kantorId}"),
                'jumlah' => $jumlah,
                'nilai' => (float) $grup->sum('nilai_perolehan'),
                'kesehatan' => $this->persen($grup->whereIn('kondisi', ['sangat_baik', 'baik'])->count(), $jumlah),
            ];
        })->sortByDesc('nilai')->values()->take(7)->all();
    }

    /** Pertumbuhan portofolio: nilai & jumlah aset per tahun perolehan, plus kumulatifnya (maks. 6 tahun). */
    private function trenPerolehan(Collection $aset, Carbon $hariIni): array
    {
        $tahunAset = $aset->filter(fn ($a) => $a->tanggal_perolehan)
            ->map(fn ($a) => Carbon::parse($a->tanggal_perolehan)->year);
        $mulai = max((int) ($tahunAset->min() ?? $hariIni->year), $hariIni->year - 5);

        $kumulatif = (float) $aset->filter(fn ($a) => $a->tanggal_perolehan && Carbon::parse($a->tanggal_perolehan)->year < $mulai)
            ->sum('nilai_perolehan');

        return collect(range($mulai, $hariIni->year))->map(function (int $tahun) use ($aset, &$kumulatif) {
            $grup = $aset->filter(fn ($a) => $a->tanggal_perolehan && Carbon::parse($a->tanggal_perolehan)->year === $tahun);
            $kumulatif += (float) $grup->sum('nilai_perolehan');

            return [
                'label' => (string) $tahun,
                'jumlah' => $grup->count(),
                'nilai' => (float) $grup->sum('nilai_perolehan'),
                'kumulatif' => $kumulatif,
            ];
        })->values()->all();
    }

    private function terlambat($t, Carbon $hariIni): bool
    {
        $tenggat = Carbon::parse($t->tenggat_waktu)->endOfDay();
        if ($t->status_penugasan === 'selesai') {
            $selesai = $t->tanggal_selesai_pelaksanaan ? Carbon::parse($t->tanggal_selesai_pelaksanaan) : Carbon::parse($t->updated_at);

            return $selesai->greaterThan($tenggat);
        }

        return $hariIni->greaterThan($tenggat);
    }

    private function penugasan(Collection $tugas, Carbon $hariIni): array
    {
        $selesai = $tugas->where('status_penugasan', 'selesai');
        $aktif = $tugas->where('status_penugasan', '!=', 'selesai');
        $selesaiTepat = $selesai->reject(fn ($t) => $this->terlambat($t, $hariIni))->count();

        return [
            'tahap' => collect(self::TAHAP_TUGAS)->mapWithKeys(fn ($s) => [$s => $tugas->where('status_penugasan', $s)->count()])->all(),
            'total' => $tugas->count(),
            'aktif' => $aktif->count(),
            'terlambat' => $aktif->filter(fn ($t) => $this->terlambat($t, $hariIni))->count(),
            'darurat_aktif' => $aktif->whereIn('prioritas', ['tinggi', 'darurat'])->count(),
            'tepat_waktu_persen' => $selesai->count() ? $this->persen($selesaiTepat, $selesai->count()) : 100,
            'penyelesaian_persen' => $this->persen($selesai->count(), $tugas->count()),
        ];
    }

    private function kinerjaStaf(Collection $tugas, Carbon $hariIni): array
    {
        return $tugas->groupBy('staf_pelaksana_id')->map(function (Collection $grup) use ($hariIni) {
            $selesai = $grup->where('status_penugasan', 'selesai');
            $aktif = $grup->where('status_penugasan', '!=', 'selesai');
            $nama = optional($grup->first()->stafPelaksana)->nama ?? 'Staf';

            return [
                'nama' => trim(preg_replace('/\s*\(.*\)$/', '', preg_replace('/^\d{6,}\s+/', '', $nama))),
                'selesai' => $selesai->count(),
                'aktif' => $aktif->count(),
                'terlambat' => $aktif->filter(fn ($t) => $this->terlambat($t, $hariIni))->count(),
                'tepat_waktu' => $selesai->count()
                    ? $this->persen($selesai->reject(fn ($t) => $this->terlambat($t, $hariIni))->count(), $selesai->count())
                    : null,
            ];
        })->sortBy([['selesai', 'desc'], ['terlambat', 'asc']])->values()->take(5)->all();
    }

    private function persetujuan(): array
    {
        $pengadaan = PengajuanPengadaan::where('status_pengadaan', 'menunggu_persetujuan_kepala_kantor');

        return [
            'pengadaan' => (clone $pengadaan)->count(),
            'pengadaan_nilai' => (float) (clone $pengadaan)->sum('estimasi_total_biaya'),
            'bast_tanda_tangan' => BeritaAcaraSerahTerima::whereIn('status_bast', ['draft', 'menunggu_tanda_tangan'])->count(),
            'bast_manajer' => BeritaAcaraSerahTerima::where('status_bast', 'menunggu_persetujuan_manajer')->count(),
            'pemeliharaan' => PemeliharaanAset::whereIn('status', ['dalam_pengerjaan', 'menunggu_validasi'])->count(),
            'validasi_tugas' => PenugasanStaf::where('status_penugasan', 'menunggu_validasi')->count(),
        ];
    }

    private function pemeliharaan(Collection $jadwal, Carbon $hariIni): array
    {
        $terlambat = $jadwal->filter(fn ($j) => Carbon::parse($j->tanggal_berikutnya)->lt($hariIni))->count();
        $minggu = $jadwal->filter(fn ($j) => Carbon::parse($j->tanggal_berikutnya)->between($hariIni, $hariIni->copy()->addDays(7)))->count();
        $bulan = $jadwal->filter(fn ($j) => Carbon::parse($j->tanggal_berikutnya)->between($hariIni->copy()->addDays(8), $hariIni->copy()->addDays(30)))->count();

        return [
            'terlambat' => $terlambat,
            'tujuh_hari' => $minggu,
            'tiga_puluh_hari' => $bulan,
            'total_jadwal' => $jadwal->count(),
            'kepatuhan_persen' => $jadwal->count() ? 100 - $this->persen($terlambat, $jadwal->count()) : 100,
            'biaya_tahun_ini' => (float) PemeliharaanAset::where('status', 'disetujui')
                ->whereYear('tanggal_mulai', $hariIni->year)->sum('biaya_realisasi'),
        ];
    }

    private function kontrak(Carbon $hariIni): array
    {
        $aktif = KontrakSewa::with('vendor:id,nama_vendor')->whereIn('status_kontrak', ['aktif', 'diperpanjang'])->get();
        $segera = $aktif->filter(fn ($k) => Carbon::parse($k->tanggal_selesai)->lte($hariIni->copy()->addDays(60)))
            ->sortBy('tanggal_selesai')->values();

        return [
            'aktif' => $aktif->count(),
            'segera_berakhir' => $segera->count(),
            'daftar' => $segera->take(3)->map(fn ($k) => [
                'nomor' => $k->nomor_kontrak,
                'vendor' => optional($k->vendor)->nama_vendor ?? $k->judul_kontrak,
                'sisa_hari' => (int) $hariIni->diffInDays(Carbon::parse($k->tanggal_selesai), false),
            ])->all(),
        ];
    }

    private function peremajaan(): array
    {
        $menunggu = RekomendasiPeremajaan::where('status_evaluasi', 'menunggu')->get(['prioritas_rekomendasi', 'estimasi_biaya_penggantian']);

        return [
            'prioritas' => collect(['segera', 'tinggi', 'sedang', 'rendah'])
                ->mapWithKeys(fn ($p) => [$p => $menunggu->where('prioritas_rekomendasi', $p)->count()])->all(),
            'total' => $menunggu->count(),
            'estimasi_biaya' => (float) $menunggu->sum('estimasi_biaya_penggantian'),
        ];
    }

    private function aktivitas(): array
    {
        return LogAktivitas::where('modul', '!=', 'Autentikasi')->latest('id')->limit(14)->get(['modul', 'aksi', 'deskripsi', 'created_at'])
            ->map(fn ($l) => [
                'waktu' => $l->created_at?->toIso8601String(),
                'modul' => $l->modul,
                'deskripsi' => $l->deskripsi,
            ])->all();
    }

    private function peringatan(array $d): array
    {
        $daftar = [];
        $tambah = function (bool $syarat, string $level, string $teks) use (&$daftar) {
            if ($syarat) {
                $daftar[] = ['level' => $level, 'teks' => $teks];
            }
        };

        $tambah($d['ringkasan']['aset_hilang'] > 0, 'kritis', "{$d['ringkasan']['aset_hilang']} aset tercatat HILANG saat opname");
        $tambah($d['penugasan']['terlambat'] > 0, 'kritis', "{$d['penugasan']['terlambat']} penugasan melewati tenggat");
        $tambah($d['pemeliharaan']['terlambat'] > 0, 'kritis', "{$d['pemeliharaan']['terlambat']} jadwal pemeliharaan terlambat");
        $tambah($d['ringkasan']['aset_rusak_berat'] > 0, 'waspada', "{$d['ringkasan']['aset_rusak_berat']} aset rusak berat / tidak ekonomis");
        $tambah($d['peremajaan']['prioritas']['segera'] > 0, 'waspada', "{$d['peremajaan']['prioritas']['segera']} aset perlu segera diremajakan");
        $tambah($d['kontrak']['segera_berakhir'] > 0, 'waspada', "{$d['kontrak']['segera_berakhir']} kontrak sewa habis atau berakhir ≤ 60 hari");
        $tambah($d['persetujuan']['pengadaan'] > 0, 'info', "{$d['persetujuan']['pengadaan']} pengadaan menunggu keputusan Kepala Kantor");
        $tambah($d['persetujuan']['validasi_tugas'] > 0, 'info', "{$d['persetujuan']['validasi_tugas']} laporan tugas menunggu validasi Manajer");
        $tambah($d['ringkasan']['cakupan_opname'] < 80, 'info', "Cakupan opname baru {$d['ringkasan']['cakupan_opname']}% dari seluruh aset");

        return array_slice($daftar, 0, 6);
    }
}
