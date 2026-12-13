@extends('kelola.layout')
@php
  $ubah = $aset->exists;
  $nilai = fn ($kolom, $bawaan = null) => old($kolom, $aset->{$kolom} ?? $bawaan);
  $tanggal = old('tanggal_perolehan', optional($aset->tanggal_perolehan)->format('Y-m-d'));
  $kepemilikan = old('jenis_kepemilikan', $aset->jenis_kepemilikan);
  $kelasGalat = fn ($kolom) => $errors->has($kolom) ? 'ada-galat' : '';
@endphp
@section('judul', $ubah ? 'Ubah Aset' : 'Tambah Aset')

@push('gaya')
<style>
  .tata { display: grid; grid-template-columns: 340px 1fr; gap: 22px; align-items: start; }
  .samping { position: sticky; top: 92px; display: grid; gap: 16px; }
  .unggah { position: relative; aspect-ratio: 4 / 3; border-radius: 16px; overflow: hidden; border: 2px dashed var(--garis); background: rgba(5,11,24,.5);
    display: grid; place-items: center; cursor: pointer; transition: border-color .15s; }
  .unggah:hover, .unggah.seret { border-color: var(--oranye); }
  .unggah img { position: absolute; inset: 0; width: 100%; height: 100%; object-fit: cover; }
  .unggah .ajak { text-align: center; color: var(--redup); font-size: 14px; padding: 16px; }
  .unggah .ajak b { display: block; color: var(--teks); font-size: 15px; margin: 8px 0 4px; }
  .unggah input { display: none; }
  .aksi-foto { display: flex; gap: 8px; margin-top: 10px; }
  .info-baris { display: flex; justify-content: space-between; gap: 10px; font-size: 13.5px; padding: 9px 0; border-bottom: 1px solid var(--garis); color: var(--redup); }
  .info-baris:last-child { border-bottom: 0; }
  .info-baris b { color: var(--teks); text-align: right; }
  .bagian { margin-bottom: 22px; }
  .bagian h2 { font-size: 13px; font-weight: 800; letter-spacing: .14em; text-transform: uppercase; color: var(--oranye); margin-bottom: 14px; }
  .baris { display: grid; grid-template-columns: 1fr 1fr; gap: 16px; margin-bottom: 16px; }
  .baris.satu { grid-template-columns: 1fr; }
  .baris.tiga { grid-template-columns: 1fr 1fr 1fr; }
  .pilih-segmen { display: grid; grid-template-columns: 1fr 1fr; gap: 10px; }
  .pilih-segmen label { margin: 0; display: flex; gap: 10px; align-items: center; padding: 13px 14px; border-radius: 12px; border: 1px solid var(--garis);
    background: rgba(5,11,24,.5); cursor: pointer; color: var(--teks); font-size: 14.5px; letter-spacing: 0; }
  .pilih-segmen input { accent-color: var(--oranye); width: 17px; height: 17px; }
  .pilih-segmen label:has(input:checked) { border-color: var(--oranye); background: rgba(255,122,26,.1); }
  .pilih-segmen label small { display: block; color: var(--samar); font-weight: 500; font-size: 12px; }
  .kaki { display: flex; justify-content: flex-end; gap: 12px; padding-top: 18px; border-top: 1px solid var(--garis); }
  .kunci { font-size: 12.5px; color: var(--kuning); margin-top: 6px; }
  [hidden] { display: none !important; }
  @media (max-width: 960px) { .tata { grid-template-columns: 1fr; } .samping { position: static; } .baris, .baris.tiga { grid-template-columns: 1fr; } }
</style>
@endpush

@section('isi')
<div class="kepala">
  <div>
    <h1>{{ $ubah ? 'Ubah Data Aset' : 'Tambah Aset Baru' }}</h1>
    <p>{{ $ubah ? $aset->nomor_index.' · '.$aset->nama_aset : 'Nomor index aset dibuat otomatis oleh sistem saat disimpan.' }}</p>
  </div>
  <a href="{{ route('kelola-aset.index', request()->only('page')) }}" class="tombol tombol-garis">← Kembali</a>
</div>

@if ($errors->any())
  <div class="notif galat">Periksa kembali isian berikut:
    <ul>@foreach ($errors->all() as $e)<li>{{ $e }}</li>@endforeach</ul>
  </div>
@endif

<form method="POST" enctype="multipart/form-data" action="{{ $ubah ? route('kelola-aset.update', $aset->id) : route('kelola-aset.store') }}" id="form-aset">
  @csrf
  @if ($ubah) @method('PUT') <input type="hidden" name="page" value="{{ request('page') }}"> @endif

  <div class="tata">
    <aside class="samping">
      <div class="panel">
        <label>Foto Aset</label>
        <label class="unggah" id="unggah" for="foto">
          <img id="pratinjau" src="{{ $aset->foto_aset ? asset('storage/'.$aset->foto_aset) : '' }}" alt="" @if (!$aset->foto_aset) hidden @endif>
          <div class="ajak" id="ajak" @if ($aset->foto_aset) hidden @endif>
            <svg width="40" height="40" viewBox="0 0 24 24" fill="none" stroke="#ff7a1a" stroke-width="1.6"><path d="M4 7h3l2-2h6l2 2h3v12H4z"/><circle cx="12" cy="13" r="3.5"/></svg>
            <b>Klik atau seret foto ke sini</b>JPG / PNG / WEBP, maks. 3 MB
          </div>
          <input type="file" id="foto" name="foto" accept="image/jpeg,image/png,image/webp">
        </label>
        <div class="aksi-foto">
          <button type="button" class="tombol tombol-garis tombol-kecil" onclick="document.getElementById('foto').click()">Pilih foto</button>
          @if ($ubah && $aset->foto_aset)
            <label style="margin:0;display:flex;align-items:center;gap:6px;font-size:13px;font-weight:600;color:var(--redup);letter-spacing:0">
              <input type="checkbox" name="hapus_foto" value="1" id="hapus_foto"> Hapus foto
            </label>
          @endif
        </div>
        @error('foto')<div class="galat-kolom">{{ $message }}</div>@enderror
      </div>

      @if ($ubah)
        <div class="panel">
          <div class="info-baris"><span>Nomor index</span><b>{{ $aset->nomor_index }}</b></div>
          <div class="info-baris"><span>Kepemilikan</span><b>{{ $aset->jenis_kepemilikan === 'sewa_vendor' ? 'Sewa vendor' : 'Milik sendiri' }}</b></div>
          @if ($aset->jenis_kepemilikan === 'milik_sendiri')
            <div class="info-baris"><span>Nilai buku</span><b>Rp {{ number_format((float) $aset->nilai_buku_saat_ini, 0, ',', '.') }}</b></div>
            <div class="info-baris"><span>Akumulasi penyusutan</span><b>Rp {{ number_format((float) $aset->akumulasi_penyusutan, 0, ',', '.') }}</b></div>
          @endif
          <div class="info-baris"><span>Status opname</span><b>{{ str_replace('_', ' ', $aset->status_inventaris) }}</b></div>
        </div>
      @endif
    </aside>

    <div class="panel">
      <section class="bagian">
        <h2>Identitas Aset</h2>
        <div class="baris satu">
          <div>
            <label for="nama_aset">Nama aset <span class="wajib">*</span></label>
            <input type="text" id="nama_aset" name="nama_aset" maxlength="200" value="{{ $nilai('nama_aset') }}" class="{{ $kelasGalat('nama_aset') }}" placeholder="mis. Laptop Lenovo ThinkPad T14 Gen 4" required>
            @error('nama_aset')<div class="galat-kolom">{{ $message }}</div>@enderror
          </div>
        </div>
        <div class="baris">
          <div>
            <label for="kategori_aset_id">Kategori <span class="wajib">*</span></label>
            <select id="kategori_aset_id" name="kategori_aset_id" class="{{ $kelasGalat('kategori_aset_id') }}" required>
              <option value="">— Pilih kategori —</option>
              @foreach ($kategori as $k)
                <option value="{{ $k->id }}" @selected((string) $nilai('kategori_aset_id') === (string) $k->id)>{{ $k->nama_kategori }}</option>
              @endforeach
            </select>
            @error('kategori_aset_id')<div class="galat-kolom">{{ $message }}</div>@enderror
          </div>
          <div>
            <label for="kondisi">Kondisi <span class="wajib">*</span></label>
            <select id="kondisi" name="kondisi" required>
              @foreach ($kondisi as $v => $l)<option value="{{ $v }}" @selected($nilai('kondisi') === $v)>{{ $l }}</option>@endforeach
            </select>
          </div>
        </div>
        <div class="baris tiga">
          <div><label for="merk">Merk</label><input type="text" id="merk" name="merk" maxlength="100" value="{{ $nilai('merk') }}"></div>
          <div><label for="tipe_model">Tipe / model</label><input type="text" id="tipe_model" name="tipe_model" maxlength="100" value="{{ $nilai('tipe_model') }}"></div>
          <div>
            <label for="nomor_seri">Nomor seri</label>
            <input type="text" id="nomor_seri" name="nomor_seri" maxlength="100" value="{{ $nilai('nomor_seri') }}" class="{{ $kelasGalat('nomor_seri') }}">
            @error('nomor_seri')<div class="galat-kolom">{{ $message }}</div>@enderror
          </div>
        </div>
        @if ($ubah)
          <div class="baris">
            <div>
              <label for="status_operasional">Status operasional <span class="wajib">*</span></label>
              <select id="status_operasional" name="status_operasional">
                @foreach ($status as $v => $l)<option value="{{ $v }}" @selected($nilai('status_operasional') === $v)>{{ $l }}</option>@endforeach
              </select>
            </div>
            <div><label for="barcode_vendor">Barcode vendor</label><input type="text" id="barcode_vendor" name="barcode_vendor" maxlength="100" value="{{ $nilai('barcode_vendor') }}"></div>
          </div>
        @endif
      </section>

      <section class="bagian">
        <h2>Lokasi &amp; Penanggung Jawab</h2>
        <div class="baris tiga">
          <div>
            <label for="kantor_id">Kantor <span class="wajib">*</span></label>
            <select id="kantor_id" name="kantor_id" required>
              @foreach ($kantor as $k)<option value="{{ $k->id }}" @selected((string) $nilai('kantor_id') === (string) $k->id)>{{ $k->nama_kantor }}</option>@endforeach
            </select>
          </div>
          <div>
            <label for="divisi_id">Divisi</label>
            <select id="divisi_id" name="divisi_id" class="{{ $kelasGalat('divisi_id') }}">
              <option value="">— Tanpa divisi —</option>
              @foreach ($divisi as $d)<option value="{{ $d->id }}" data-kantor="{{ $d->kantor_id }}" @selected((string) $nilai('divisi_id') === (string) $d->id)>{{ $d->nama_divisi }}</option>@endforeach
            </select>
            @error('divisi_id')<div class="galat-kolom">{{ $message }}</div>@enderror
          </div>
          <div>
            <label for="penanggung_jawab_id">Penanggung jawab</label>
            <select id="penanggung_jawab_id" name="penanggung_jawab_id">
              <option value="">— Belum ditentukan —</option>
              @foreach ($pengguna as $p)<option value="{{ $p->id }}" @selected((string) $nilai('penanggung_jawab_id') === (string) $p->id)>{{ $p->nama }}</option>@endforeach
            </select>
          </div>
        </div>
      </section>

      <section class="bagian">
        <h2>Perolehan</h2>
        @unless ($ubah)
          <div class="baris satu">
            <div class="pilih-segmen">
              <label><input type="radio" name="jenis_kepemilikan" value="milik_sendiri" @checked($kepemilikan !== 'sewa_vendor')><span>Milik sendiri<small>Dibeli perusahaan, disusutkan</small></span></label>
              <label><input type="radio" name="jenis_kepemilikan" value="sewa_vendor" @checked($kepemilikan === 'sewa_vendor')><span>Sewa vendor<small>Terikat kontrak sewa, tanpa penyusutan</small></span></label>
            </div>
          </div>
          <div class="baris satu" id="baris-kontrak" @if ($kepemilikan !== 'sewa_vendor') hidden @endif>
            <div>
              <label for="kontrak_sewa_id">Kontrak sewa <span class="wajib">*</span></label>
              <select id="kontrak_sewa_id" name="kontrak_sewa_id" class="{{ $kelasGalat('kontrak_sewa_id') }}">
                <option value="">— Pilih kontrak aktif —</option>
                @foreach ($kontrak as $k)<option value="{{ $k->id }}" @selected((string) old('kontrak_sewa_id') === (string) $k->id)>{{ $k->nomor_kontrak }} · {{ optional($k->vendor)->nama_vendor ?? $k->judul_kontrak }}</option>@endforeach
              </select>
              @error('kontrak_sewa_id')<div class="galat-kolom">{{ $message }}</div>@enderror
            </div>
          </div>
        @endunless
        <div class="baris tiga">
          <div id="kolom-nilai" @if ($kepemilikan === 'sewa_vendor') hidden @endif>
            <label for="nilai_perolehan">Nilai perolehan (Rp) @unless ($ubah)<span class="wajib">*</span>@endunless</label>
            <input type="number" id="nilai_perolehan" name="nilai_perolehan" min="0" step="1" inputmode="numeric"
              value="{{ old('nilai_perolehan', $aset->exists ? (int) $aset->nilai_perolehan : '') }}" class="{{ $kelasGalat('nilai_perolehan') }}" @disabled(!$nilaiBolehDikoreksi)>
            @error('nilai_perolehan')<div class="galat-kolom">{{ $message }}</div>@enderror
          </div>
          <div>
            <label for="tanggal_perolehan">Tanggal perolehan @unless ($ubah)<span class="wajib">*</span>@endunless</label>
            <input type="date" id="tanggal_perolehan" name="tanggal_perolehan" max="{{ now()->toDateString() }}" value="{{ $tanggal }}" class="{{ $kelasGalat('tanggal_perolehan') }}" @disabled(!$nilaiBolehDikoreksi)>
            @error('tanggal_perolehan')<div class="galat-kolom">{{ $message }}</div>@enderror
          </div>
          <div><label for="sumber_pengadaan">Sumber pengadaan</label><input type="text" id="sumber_pengadaan" name="sumber_pengadaan" maxlength="150" value="{{ $nilai('sumber_pengadaan') }}" placeholder="mis. Pengadaan 2026 / hibah"></div>
        </div>
        @if ($ubah && !$nilaiBolehDikoreksi)
          <div class="kunci">🔒 Nilai &amp; tanggal perolehan terkunci karena aset ini {{ $aset->jenis_kepemilikan === 'sewa_vendor' ? 'merupakan aset sewa' : 'sudah pernah disusutkan' }}, agar riwayat penyusutan tetap konsisten.</div>
        @endif
      </section>

      <section class="bagian">
        <h2>Spesifikasi</h2>
        <textarea name="spesifikasi_teknis" maxlength="5000" placeholder="Prosesor, RAM, kapasitas, ukuran, dsb.">{{ $nilai('spesifikasi_teknis') }}</textarea>
      </section>

      <div class="kaki">
        <a href="{{ route('kelola-aset.index', request()->only('page')) }}" class="tombol tombol-garis">Batal</a>
        <button type="submit" class="tombol tombol-utama" id="simpan">{{ $ubah ? 'Simpan Perubahan' : 'Daftarkan Aset' }}</button>
      </div>
    </div>
  </div>
</form>
@endsection

@push('skrip')
<script>
(() => {
  const foto = document.getElementById('foto'), pratinjau = document.getElementById('pratinjau'), ajak = document.getElementById('ajak'), kotak = document.getElementById('unggah');
  const hapus = document.getElementById('hapus_foto'), fotoAwal = pratinjau.getAttribute('src');
  function tampil(src) { pratinjau.src = src || ''; pratinjau.hidden = !src; ajak.hidden = !!src; }
  foto.addEventListener('change', () => {
    const f = foto.files[0];
    if (!f) return;
    if (f.size > 3 * 1024 * 1024) { alert('Ukuran foto maksimal 3 MB.'); foto.value = ''; return; }
    tampil(URL.createObjectURL(f));
    if (hapus) hapus.checked = false;
  });
  hapus?.addEventListener('change', () => { if (hapus.checked) { foto.value = ''; tampil(''); } else tampil(fotoAwal); });
  ['dragenter', 'dragover'].forEach((e) => kotak.addEventListener(e, (ev) => { ev.preventDefault(); kotak.classList.add('seret'); }));
  ['dragleave', 'drop'].forEach((e) => kotak.addEventListener(e, (ev) => { ev.preventDefault(); kotak.classList.remove('seret'); }));
  kotak.addEventListener('drop', (ev) => { if (ev.dataTransfer.files.length) { foto.files = ev.dataTransfer.files; foto.dispatchEvent(new Event('change')); } });

  // Divisi hanya yang berada di kantor terpilih
  const kantor = document.getElementById('kantor_id'), divisi = document.getElementById('divisi_id');
  function saringDivisi() {
    [...divisi.options].forEach((o) => { if (o.dataset.kantor) o.hidden = o.dataset.kantor !== kantor.value; });
    if (divisi.selectedOptions[0]?.hidden) divisi.value = '';
  }
  kantor.addEventListener('change', saringDivisi); saringDivisi();

  // Sewa vendor: wajib kontrak, tanpa nilai perolehan
  const radios = document.querySelectorAll('input[name=jenis_kepemilikan]');
  radios.forEach((r) => r.addEventListener('change', () => {
    const sewa = document.querySelector('input[name=jenis_kepemilikan]:checked').value === 'sewa_vendor';
    document.getElementById('baris-kontrak').hidden = !sewa;
    document.getElementById('kolom-nilai').hidden = sewa;
  }));

  document.getElementById('form-aset').addEventListener('submit', () => {
    const t = document.getElementById('simpan'); t.disabled = true; t.textContent = 'Menyimpan…';
  });
})();
</script>
@endpush
