@extends('kelola.layout')
@section('judul', 'Daftar Aset')

@push('gaya')
<style>
  .filter { display: grid; grid-template-columns: 1fr 220px 200px auto; gap: 12px; margin-bottom: 20px; }
  .ringkas { display: flex; gap: 10px; flex-wrap: wrap; margin-bottom: 18px; font-size: 13.5px; color: var(--redup); }
  .ringkas span { padding: 6px 12px; border-radius: 999px; background: rgba(255,255,255,.04); border: 1px solid var(--garis); }
  .ringkas b { color: var(--teks); }
  .ringkas .awas { border-color: rgba(255,176,32,.4); color: var(--kuning); }
  .grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(240px, 1fr)); gap: 18px; }
  .kartu { display: flex; flex-direction: column; border-radius: 18px; overflow: hidden; background: linear-gradient(160deg, var(--panel), var(--panel-2));
    border: 1px solid var(--garis); transition: transform .18s, box-shadow .18s, border-color .18s; }
  .kartu:hover { transform: translateY(-3px); box-shadow: 0 16px 40px rgba(0,0,0,.4); border-color: rgba(255,122,26,.45); }
  .foto { position: relative; aspect-ratio: 4 / 3; background: linear-gradient(135deg, #16284a, #1d2f52); display: grid; place-items: center; overflow: hidden; }
  .foto img { width: 100%; height: 100%; object-fit: cover; }
  .foto svg { width: 54px; height: 54px; opacity: .35; }
  .foto .lencana { position: absolute; top: 10px; display: flex; gap: 6px; }
  .foto .kiri { left: 10px; } .foto .kanan { right: 10px; }
  .foto .tanpa { position: absolute; bottom: 10px; left: 10px; font-size: 11.5px; font-weight: 700; color: var(--kuning); background: rgba(5,11,24,.75); padding: 4px 9px; border-radius: 8px; }
  .isi { padding: 14px 16px 16px; display: flex; flex-direction: column; gap: 4px; flex: 1; }
  .isi .kat { font-size: 11.5px; font-weight: 800; color: var(--samar); text-transform: uppercase; letter-spacing: .06em; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
  .isi .nama { font-weight: 700; font-size: 15.5px; line-height: 1.35; display: -webkit-box; -webkit-line-clamp: 2; -webkit-box-orient: vertical; overflow: hidden; min-height: 42px; }
  .isi .nilai { color: var(--oranye); font-weight: 800; font-size: 15px; margin-top: 2px; }
  .isi .meta { font-size: 12.5px; color: var(--samar); font-family: Consolas, monospace; }
  .isi .kantor { font-size: 12.5px; color: var(--redup); }
  .aksi { display: flex; justify-content: space-between; align-items: center; margin-top: 10px; padding-top: 10px; border-top: 1px solid var(--garis); font-size: 12.5px; color: var(--samar); }
  .aksi .ubah { color: var(--biru); font-weight: 700; font-size: 13.5px; }
  .kosong { text-align: center; padding: 60px 20px; color: var(--redup); }
  .halaman { display: flex; justify-content: center; gap: 6px; margin-top: 28px; flex-wrap: wrap; }
  .halaman a, .halaman span { min-width: 40px; text-align: center; padding: 9px 12px; border-radius: 10px; font-size: 14px; font-weight: 700; border: 1px solid var(--garis); background: rgba(255,255,255,.03); color: var(--redup); }
  .halaman a:hover { color: var(--teks); background: rgba(255,255,255,.08); }
  .halaman .aktif { background: var(--oranye); color: #1a0d00; border-color: var(--oranye); }
  .halaman .mati { opacity: .35; }
  @media (max-width: 860px) { .filter { grid-template-columns: 1fr 1fr; } }
</style>
@endpush

@section('isi')
<div class="kepala">
  <div>
    <h1>Daftar Aset</h1>
    <p>Tambah aset baru, lengkapi foto, dan koreksi data awal. Transaksi lain (penugasan, BAST, pengadaan) tetap lewat aplikasi mobile.</p>
  </div>
  <a href="{{ route('kelola-aset.create') }}" class="tombol tombol-utama">+ Tambah Aset</a>
</div>

<form method="GET" class="filter">
  <input type="search" name="cari" value="{{ $filter['cari'] }}" placeholder="Cari nama, nomor index, merk, nomor seri…">
  <select name="kantor" onchange="this.form.submit()">
    <option value="">Semua kantor</option>
    @foreach ($kantor as $k)
      <option value="{{ $k->id }}" @selected((string) $filter['kantorId'] === (string) $k->id)>{{ $k->nama_kantor }}</option>
    @endforeach
  </select>
  <select name="kondisi" onchange="this.form.submit()">
    <option value="">Semua kondisi</option>
    @foreach ($kondisi as $nilai => $label)
      <option value="{{ $nilai }}" @selected($filter['kondisi'] === $nilai)>{{ $label }}</option>
    @endforeach
  </select>
  <button class="tombol tombol-garis" type="submit">Cari</button>
</form>

<div class="ringkas">
  <span>Ditemukan <b>{{ $aset->total() }}</b> aset</span>
  @if ($tanpaFoto > 0)<span class="awas">{{ $tanpaFoto }} aset belum punya foto</span>@endif
  @if ($filter['cari'] || $filter['kantorId'] || $filter['kondisi'])<a href="{{ route('kelola-aset.index') }}"><span>✕ Hapus filter</span></a>@endif
</div>

@if ($aset->isEmpty())
  <div class="panel kosong">Belum ada aset yang cocok. <a href="{{ route('kelola-aset.create') }}" style="color:var(--oranye);font-weight:700">Tambah aset pertama →</a></div>
@else
  <div class="grid">
    @foreach ($aset as $a)
      <a class="kartu" href="{{ route('kelola-aset.edit', ['aset' => $a->id, 'page' => $aset->currentPage()]) }}">
        <div class="foto">
          @if ($a->foto_aset)
            <img src="{{ asset('storage/'.$a->foto_aset) }}" alt="{{ $a->nama_aset }}" loading="lazy">
          @else
            <svg viewBox="0 0 24 24" fill="none" stroke="#8ea3c7" stroke-width="1.5"><path d="M21 8l-9-5-9 5 9 5 9-5z"/><path d="M3 8v8l9 5 9-5V8"/><path d="M12 13v8"/></svg>
            <span class="tanpa">Belum ada foto</span>
          @endif
          <div class="lencana kiri">@if ($a->jenis_kepemilikan === 'sewa_vendor')<span class="chip chip-sewa">Sewa</span>@endif</div>
          <div class="lencana kanan"><span class="chip k-{{ $a->kondisi }}">{{ $kondisi[$a->kondisi] ?? $a->kondisi }}</span></div>
        </div>
        <div class="isi">
          <div class="kat">{{ optional($a->kategori)->nama_kategori ?? '-' }}</div>
          <div class="nama">{{ $a->nama_aset }}</div>
          <div class="nilai">
            {{ $a->jenis_kepemilikan === 'sewa_vendor' ? 'Aset sewa vendor' : 'Rp '.number_format((float) $a->nilai_perolehan, 0, ',', '.') }}
          </div>
          <div class="meta">{{ $a->nomor_index }}</div>
          <div class="kantor">{{ optional($a->kantor)->nama_kantor }}</div>
          <div class="aksi"><span>{{ $status[$a->status_operasional] ?? $a->status_operasional }}</span><span class="ubah">Ubah ✎</span></div>
        </div>
      </a>
    @endforeach
  </div>

  @if ($aset->hasPages())
    <nav class="halaman">
      @if ($aset->onFirstPage())<span class="mati">‹</span>@else<a href="{{ $aset->previousPageUrl() }}">‹</a>@endif
      @foreach ($aset->getUrlRange(max(1, $aset->currentPage() - 2), min($aset->lastPage(), $aset->currentPage() + 2)) as $nomor => $url)
        @if ($nomor === $aset->currentPage())<span class="aktif">{{ $nomor }}</span>@else<a href="{{ $url }}">{{ $nomor }}</a>@endif
      @endforeach
      @if ($aset->hasMorePages())<a href="{{ $aset->nextPageUrl() }}">›</a>@else<span class="mati">›</span>@endif
    </nav>
  @endif
@endif
@endsection
