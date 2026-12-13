@extends('kelola.layout')
@section('judul', 'Masuk')

@push('gaya')
<style>
  .masuk-wrap { min-height: calc(100vh - 160px); display: grid; place-items: center; }
  .kartu-masuk { width: 100%; max-width: 420px; padding: 34px; }
  .kartu-masuk h1 { font-size: 26px; font-weight: 800; }
  .kartu-masuk > p { color: var(--redup); font-size: 14.5px; margin: 6px 0 24px; line-height: 1.5; }
  .kolom { margin-bottom: 16px; }
  .kartu-masuk .tombol { width: 100%; justify-content: center; padding: 13px; margin-top: 6px; }
  .kembali { display: block; text-align: center; margin-top: 18px; font-size: 13.5px; color: var(--redup); }
  .kembali:hover { color: var(--teks); }
</style>
@endpush

@section('isi')
<div class="masuk-wrap">
  <div class="panel kartu-masuk">
    <h1>Masuk Kelola Aset</h1>
    <p>Khusus <b>Admin</b> dan <b>Manajer</b>. Gunakan NIP/email dan kata sandi yang sama dengan aplikasi mobile SI-ASET.</p>

    @if ($errors->any())
      <div class="notif galat">{{ $errors->first() }}</div>
    @endif

    <form method="POST" action="{{ route('masuk') }}">
      @csrf
      <div class="kolom">
        <label for="identitas">NIP atau Email</label>
        <input type="text" id="identitas" name="identitas" value="{{ old('identitas') }}" autocomplete="username" autofocus required>
      </div>
      <div class="kolom">
        <label for="kata_sandi">Kata Sandi</label>
        <input type="password" id="kata_sandi" name="kata_sandi" autocomplete="current-password" required>
      </div>
      <button type="submit" class="tombol tombol-utama">Masuk</button>
    </form>
    <a href="{{ route('beranda') }}" class="kembali">← Kembali ke War Room</a>
  </div>
</div>
@endsection
