<!DOCTYPE html>
<html lang="id">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="robots" content="noindex, nofollow">
<meta name="csrf-token" content="{{ csrf_token() }}">
<title>@yield('judul', 'Kelola Aset') · SI-ASET</title>
<style>
  :root {
    --bg: #070e1c; --panel: #0e1a32; --panel-2: #12223f; --garis: rgba(120,160,230,.16);
    --teks: #e6eefc; --redup: #8ea3c7; --samar: #5b6f93;
    --hijau: #22d38a; --kuning: #ffb020; --merah: #ff4d5e; --biru: #3fb5ff; --oranye: #ff7a1a;
  }
  * { box-sizing: border-box; margin: 0; padding: 0; }
  body { font-family: "Segoe UI", Inter, system-ui, -apple-system, Roboto, sans-serif; background:
    radial-gradient(900px 500px at 0% -10%, rgba(63,181,255,.10), transparent 60%),
    radial-gradient(800px 500px at 100% 0%, rgba(255,122,26,.07), transparent 60%), var(--bg);
    color: var(--teks); min-height: 100vh; -webkit-font-smoothing: antialiased; }
  a { color: inherit; text-decoration: none; }
  .wadah { max-width: 1280px; margin: 0 auto; padding: 0 28px; }

  .topbar { position: sticky; top: 0; z-index: 5; background: rgba(7,14,28,.85); backdrop-filter: blur(10px); border-bottom: 1px solid var(--garis); }
  .topbar .wadah { display: flex; align-items: center; justify-content: space-between; height: 68px; gap: 16px; }
  .merek { display: flex; align-items: center; gap: 12px; font-weight: 800; font-size: 18px; }
  .logo { width: 38px; height: 38px; border-radius: 11px; display: grid; place-items: center; font-weight: 900; font-size: 14px; color: #1a0d00;
    background: conic-gradient(from 200deg, var(--oranye), #ffb35c, var(--oranye)); box-shadow: 0 0 20px rgba(255,122,26,.4); }
  .merek span { color: var(--oranye); }
  .nav { display: flex; align-items: center; gap: 8px; }
  .nav a, .nav button { font: inherit; font-size: 14px; font-weight: 600; color: var(--redup); padding: 8px 14px; border-radius: 10px; border: 0; background: none; cursor: pointer; }
  .nav a:hover, .nav button:hover, .nav a.aktif { color: var(--teks); background: rgba(255,255,255,.06); }
  .pengguna { font-size: 13px; color: var(--samar); padding-left: 12px; border-left: 1px solid var(--garis); margin-left: 4px; }
  .pengguna b { color: var(--teks); display: block; font-size: 14px; }

  main { padding: 28px 0 60px; }
  .kepala { display: flex; align-items: flex-end; justify-content: space-between; gap: 16px; margin-bottom: 22px; flex-wrap: wrap; }
  .kepala h1 { font-size: 28px; font-weight: 800; letter-spacing: -.01em; }
  .kepala p { color: var(--redup); margin-top: 4px; font-size: 14.5px; }

  .tombol { display: inline-flex; align-items: center; gap: 8px; font: inherit; font-weight: 700; font-size: 14.5px; padding: 11px 18px; border-radius: 12px;
    border: 1px solid transparent; cursor: pointer; transition: transform .12s, box-shadow .2s, background .2s; white-space: nowrap; }
  .tombol:active { transform: translateY(1px); }
  .tombol-utama { background: linear-gradient(135deg, #ff8a2b, var(--oranye)); color: #1a0d00; box-shadow: 0 8px 24px rgba(255,122,26,.3); }
  .tombol-utama:hover { box-shadow: 0 10px 30px rgba(255,122,26,.45); }
  .tombol-garis { background: rgba(255,255,255,.04); color: var(--teks); border-color: var(--garis); }
  .tombol-garis:hover { background: rgba(255,255,255,.08); }
  .tombol-kecil { padding: 7px 12px; font-size: 13px; border-radius: 10px; }

  .panel { background: linear-gradient(160deg, var(--panel), var(--panel-2)); border: 1px solid var(--garis); border-radius: 18px; padding: 22px; box-shadow: 0 10px 40px rgba(0,0,0,.3); }

  .notif { padding: 13px 16px; border-radius: 12px; margin-bottom: 18px; font-size: 14.5px; font-weight: 600; border-left: 4px solid; }
  .notif.sukses { background: rgba(34,211,138,.1); border-color: var(--hijau); color: #b9f5d9; }
  .notif.galat { background: rgba(255,77,94,.1); border-color: var(--merah); color: #ffc7cd; }
  .notif.info { background: rgba(63,181,255,.1); border-color: var(--biru); color: #c6e8ff; }
  .notif ul { margin: 6px 0 0 18px; font-weight: 500; }

  label { display: block; font-size: 13px; font-weight: 700; color: var(--redup); margin-bottom: 7px; letter-spacing: .02em; }
  label .wajib { color: var(--oranye); }
  input[type=text], input[type=number], input[type=date], input[type=password], input[type=search], select, textarea {
    width: 100%; font: inherit; font-size: 15px; color: var(--teks); background: rgba(5,11,24,.6); border: 1px solid var(--garis);
    border-radius: 11px; padding: 11px 13px; outline: none; transition: border-color .15s, box-shadow .15s; }
  input:focus, select:focus, textarea:focus { border-color: var(--biru); box-shadow: 0 0 0 3px rgba(63,181,255,.18); }
  input:disabled, select:disabled { opacity: .55; cursor: not-allowed; }
  select option { background: #0e1a32; }
  textarea { resize: vertical; min-height: 96px; }
  .bantuan { font-size: 12.5px; color: var(--samar); margin-top: 6px; }
  .galat-kolom { font-size: 12.5px; color: var(--merah); margin-top: 6px; font-weight: 600; }
  .ada-galat { border-color: var(--merah) !important; }

  .chip { display: inline-block; padding: 3px 10px; border-radius: 999px; font-size: 11.5px; font-weight: 800; letter-spacing: .04em; text-transform: uppercase; }
  .k-sangat_baik { background: rgba(34,211,138,.14); color: var(--hijau); }
  .k-baik { background: rgba(63,181,255,.14); color: var(--biru); }
  .k-rusak_ringan { background: rgba(255,176,32,.14); color: var(--kuning); }
  .k-rusak_berat { background: rgba(255,122,26,.16); color: var(--oranye); }
  .k-tidak_ekonomis { background: rgba(255,77,94,.15); color: var(--merah); }
  .chip-sewa { background: #0b2a5b; color: #9cc8ff; }
</style>
@stack('gaya')
</head>
<body>
<header class="topbar">
  <div class="wadah">
    <a href="{{ route('kelola-aset.index') }}" class="merek"><div class="logo">SA</div><div>SI-ASET <span>Kelola Aset</span></div></a>
    @auth
    <nav class="nav">
      <a href="{{ route('kelola-aset.index') }}" class="{{ request()->routeIs('kelola-aset.index') ? 'aktif' : '' }}">Daftar Aset</a>
      <a href="{{ route('kelola-aset.create') }}" class="{{ request()->routeIs('kelola-aset.create') ? 'aktif' : '' }}">+ Tambah Aset</a>
      <a href="{{ route('beranda') }}">War Room ↗</a>
      <form method="POST" action="{{ route('keluar') }}">@csrf<button type="submit">Keluar</button></form>
      <div class="pengguna"><b>{{ auth()->user()->nama }}</b>{{ optional(auth()->user()->peran)->nama_peran }}</div>
    </nav>
    @endauth
  </div>
</header>
<main>
  <div class="wadah">
    @if (session('sukses'))<div class="notif sukses">✓ {{ session('sukses') }}</div>@endif
    @if (session('info'))<div class="notif info">{{ session('info') }}</div>@endif
    @yield('isi')
  </div>
</main>
@stack('skrip')
</body>
</html>
