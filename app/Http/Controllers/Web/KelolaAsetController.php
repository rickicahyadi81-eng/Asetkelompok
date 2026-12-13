<?php

namespace App\Http\Controllers\Web;

use App\Http\Controllers\Controller;
use App\Models\Aset;
use App\Models\Divisi;
use App\Models\Kantor;
use App\Models\KategoriAset;
use App\Models\KontrakSewa;
use App\Models\Pengguna;
use App\Services\AsetService;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;
use Illuminate\View\View;

/**
 * Halaman web sederhana untuk input & koreksi data aset (khusus Admin/Manajer).
 * Proses bisnis lain (penugasan, BAST, pengadaan, dst.) tetap lewat aplikasi mobile.
 */
class KelolaAsetController extends Controller
{
    public const KONDISI = [
        'sangat_baik' => 'Sangat Baik', 'baik' => 'Baik', 'rusak_ringan' => 'Rusak Ringan',
        'rusak_berat' => 'Rusak Berat', 'tidak_ekonomis' => 'Tidak Ekonomis',
    ];

    public const STATUS = [
        'draft' => 'Draft', 'diterima' => 'Diterima', 'terdaftar' => 'Terdaftar', 'aktif' => 'Aktif',
        'dalam_pemeliharaan' => 'Dalam Pemeliharaan', 'menunggu_persetujuan' => 'Menunggu Persetujuan',
        'diganti' => 'Diganti', 'dipindahkan' => 'Dipindahkan', 'dikembalikan' => 'Dikembalikan', 'dihapuskan' => 'Dihapuskan',
    ];

    public function index(Request $request): View
    {
        $cari = trim((string) $request->query('cari', ''));
        $kantorId = $request->query('kantor');
        $kondisi = $request->query('kondisi');

        $aset = Aset::with(['kategori:id,nama_kategori', 'kantor:id,nama_kantor'])
            ->when($cari !== '', fn ($q) => $q->where(fn ($w) => $w
                ->where('nama_aset', 'like', "%{$cari}%")
                ->orWhere('nomor_index', 'like', "%{$cari}%")
                ->orWhere('merk', 'like', "%{$cari}%")
                ->orWhere('nomor_seri', 'like', "%{$cari}%")))
            ->when($kantorId, fn ($q) => $q->where('kantor_id', $kantorId))
            ->when($kondisi && isset(self::KONDISI[$kondisi]), fn ($q) => $q->where('kondisi', $kondisi))
            ->latest('id')
            ->paginate(12)
            ->withQueryString();

        return view('kelola.index', [
            'aset' => $aset,
            'kantor' => Kantor::orderBy('nama_kantor')->get(['id', 'nama_kantor']),
            'kondisi' => self::KONDISI,
            'status' => self::STATUS,
            'tanpaFoto' => Aset::whereNull('foto_aset')->count(),
            'filter' => compact('cari', 'kantorId', 'kondisi'),
        ]);
    }

    public function create(Request $request): View
    {
        return view('kelola.form', $this->dataForm(new Aset([
            'kondisi' => 'baik',
            'jenis_kepemilikan' => 'milik_sendiri',
            'kantor_id' => $request->user()->kantor_id,
            'tanggal_perolehan' => now()->toDateString(),
        ])));
    }

    public function store(Request $request): RedirectResponse
    {
        $data = $request->validate($this->aturan(), $this->pesan(), $this->namaKolom());
        $aset = AsetService::daftarkan($data, $request->file('foto'));

        return redirect()->route('kelola-aset.index')
            ->with('sukses', "Aset {$aset->nama_aset} terdaftar dengan nomor {$aset->nomor_index}.");
    }

    public function edit(Aset $aset): View
    {
        return view('kelola.form', $this->dataForm($aset));
    }

    public function update(Request $request, Aset $aset): RedirectResponse
    {
        $data = $request->validate($this->aturan($aset), $this->pesan(), $this->namaKolom());
        AsetService::perbarui($aset, $data, $request->file('foto'), $request->boolean('hapus_foto'));

        return redirect()->route('kelola-aset.index', $request->only('page'))
            ->with('sukses', "Perubahan aset {$aset->nama_aset} ({$aset->nomor_index}) tersimpan.");
    }

    private function aturan(?Aset $aset = null): array
    {
        $umum = [
            'nama_aset' => 'required|string|max:200',
            'kategori_aset_id' => 'required|exists:kategori_aset,id',
            'kantor_id' => 'required|exists:kantor,id',
            'divisi_id' => ['nullable', Rule::exists('divisi', 'id')->where('kantor_id', request('kantor_id'))],
            'penanggung_jawab_id' => 'nullable|exists:pengguna,id',
            'merk' => 'nullable|string|max:100',
            'tipe_model' => 'nullable|string|max:100',
            'nomor_seri' => ['nullable', 'string', 'max:100', Rule::unique('aset', 'nomor_seri')->ignore($aset?->id)],
            'barcode_vendor' => 'nullable|string|max:100',
            'kondisi' => ['required', Rule::in(array_keys(self::KONDISI))],
            'sumber_pengadaan' => 'nullable|string|max:150',
            'spesifikasi_teknis' => 'nullable|string|max:5000',
            'foto' => 'nullable|image|mimes:jpeg,png,jpg,webp|max:3072',
        ];

        if ($aset) {
            return $umum + [
                'status_operasional' => ['required', Rule::in(array_keys(self::STATUS))],
                'nilai_perolehan' => 'nullable|numeric|min:0',
                'tanggal_perolehan' => 'nullable|date|before_or_equal:today',
            ];
        }

        return $umum + [
            'jenis_kepemilikan' => 'required|in:milik_sendiri,sewa_vendor',
            'kontrak_sewa_id' => 'nullable|required_if:jenis_kepemilikan,sewa_vendor|exists:kontrak_sewa,id',
            'nilai_perolehan' => 'nullable|required_if:jenis_kepemilikan,milik_sendiri|numeric|min:0',
            'tanggal_perolehan' => 'required|date|before_or_equal:today',
        ];
    }

    private function pesan(): array
    {
        return [
            'required' => 'Kolom :attribute wajib diisi.',
            'required_if' => 'Kolom :attribute wajib diisi untuk aset sewa vendor.',
            'nilai_perolehan.required_if' => 'Nilai perolehan wajib diisi untuk aset milik sendiri.',
            'exists' => 'Pilihan :attribute tidak valid.',
            'in' => 'Pilihan :attribute tidak valid.',
            'unique' => ':attribute sudah dipakai aset lain.',
            'numeric' => ':attribute harus berupa angka.',
            'min' => ':attribute tidak boleh kurang dari :min.',
            'max' => ':attribute terlalu panjang (maksimal :max).',
            'foto.max' => 'Ukuran foto maksimal 3 MB.',
            'image' => 'File foto harus berupa gambar.',
            'mimes' => 'Foto harus berformat JPG, PNG, atau WEBP.',
            'date' => ':attribute bukan tanggal yang valid.',
            'before_or_equal' => ':attribute tidak boleh melebihi hari ini.',
        ];
    }

    private function namaKolom(): array
    {
        return [
            'nama_aset' => 'nama aset', 'kategori_aset_id' => 'kategori', 'kantor_id' => 'kantor', 'divisi_id' => 'divisi',
            'penanggung_jawab_id' => 'penanggung jawab', 'nomor_seri' => 'nomor seri', 'kontrak_sewa_id' => 'kontrak sewa',
            'nilai_perolehan' => 'nilai perolehan', 'tanggal_perolehan' => 'tanggal perolehan', 'status_operasional' => 'status',
            'merk' => 'merk', 'tipe_model' => 'tipe/model', 'barcode_vendor' => 'barcode vendor', 'sumber_pengadaan' => 'sumber pengadaan',
            'spesifikasi_teknis' => 'spesifikasi', 'foto' => 'foto', 'kondisi' => 'kondisi', 'jenis_kepemilikan' => 'jenis kepemilikan',
        ];
    }

    private function dataForm(Aset $aset): array
    {
        return [
            'aset' => $aset,
            'kategori' => KategoriAset::orderBy('nama_kategori')->get(['id', 'nama_kategori', 'tipe_aset']),
            'kantor' => Kantor::orderBy('nama_kantor')->get(['id', 'nama_kantor']),
            'divisi' => Divisi::orderBy('nama_divisi')->get(['id', 'nama_divisi', 'kantor_id']),
            'pengguna' => Pengguna::where('status_aktif', true)->orderBy('nama')->get(['id', 'nama', 'kantor_id']),
            'kontrak' => KontrakSewa::with('vendor:id,nama_vendor')->whereIn('status_kontrak', ['aktif', 'diperpanjang'])
                ->orderBy('nomor_kontrak')->get(['id', 'nomor_kontrak', 'judul_kontrak', 'vendor_id']),
            'kondisi' => self::KONDISI,
            'status' => self::STATUS,
            'nilaiBolehDikoreksi' => !$aset->exists || AsetService::nilaiBolehDikoreksi($aset),
        ];
    }
}
