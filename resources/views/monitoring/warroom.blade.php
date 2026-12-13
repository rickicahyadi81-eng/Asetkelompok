<!DOCTYPE html>
<html lang="id">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="robots" content="noindex, nofollow">
<title>War Room · {{ $namaAplikasi }}</title>
<style>
  :root {
    --bg: #050b18;
    --panel: rgba(14, 27, 52, .78);
    --panel-2: rgba(20, 38, 72, .65);
    --garis: rgba(120, 160, 230, .14);
    --teks: #e6eefc;
    --redup: #8ea3c7;
    --samar: #5b6f93;
    --hijau: #22d38a;
    --kuning: #ffb020;
    --merah: #ff4d5e;
    --biru: #3fb5ff;
    --ungu: #8b7bff;
    --oranye: #ff7a1a;
  }
  * { box-sizing: border-box; margin: 0; padding: 0; }
  html, body { width: 100%; height: 100%; overflow: hidden; background: var(--bg); }
  body {
    font-family: "Segoe UI", "Inter", system-ui, -apple-system, Roboto, sans-serif;
    color: var(--teks);
    -webkit-font-smoothing: antialiased;
    cursor: default;
  }
  body.tanpa-kursor { cursor: none; }
  .angka { font-variant-numeric: tabular-nums; font-feature-settings: "tnum"; }

  /* Kanvas tetap 1920x1080, diskalakan agar pas di layar TV mana pun (tanpa scroll). */
  #kanvas {
    position: absolute; left: 50%; top: 50%;
    width: 1920px; height: 1080px;
    transform-origin: center center;
    padding: 22px 24px 0;
    display: grid;
    grid-template-rows: 72px 128px 1fr 240px 46px;
    gap: 16px;
    background:
      radial-gradient(1200px 600px at 12% -10%, rgba(63, 181, 255, .12), transparent 60%),
      radial-gradient(900px 500px at 100% 0%, rgba(139, 123, 255, .10), transparent 60%),
      radial-gradient(1000px 600px at 50% 120%, rgba(255, 122, 26, .07), transparent 60%),
      var(--bg);
  }
  #kanvas::before {
    content: ""; position: absolute; inset: 0; pointer-events: none;
    background-image:
      linear-gradient(var(--garis) 1px, transparent 1px),
      linear-gradient(90deg, var(--garis) 1px, transparent 1px);
    background-size: 48px 48px;
    mask-image: radial-gradient(ellipse at center, rgba(0,0,0,.35), transparent 75%);
    opacity: .5;
  }
  #kanvas > * { position: relative; }

  .panel {
    background: linear-gradient(160deg, var(--panel), var(--panel-2));
    border: 1px solid var(--garis);
    border-radius: 18px;
    padding: 16px 18px;
    box-shadow: 0 10px 40px rgba(0, 0, 0, .35), inset 0 1px 0 rgba(255,255,255,.04);
    backdrop-filter: blur(6px);
    overflow: hidden;
    min-height: 0;
  }
  .judul-panel {
    display: flex; align-items: center; justify-content: space-between;
    font-size: 13px; letter-spacing: .14em; text-transform: uppercase;
    color: var(--redup); font-weight: 700; margin-bottom: 10px;
  }
  .judul-panel .ikon { width: 8px; height: 8px; border-radius: 2px; background: var(--biru); margin-right: 10px; display: inline-block; box-shadow: 0 0 12px var(--biru); }
  .judul-panel small { font-size: 12px; letter-spacing: .04em; text-transform: none; color: var(--samar); font-weight: 600; }

  /* ===== Header ===== */
  header { display: grid; grid-template-columns: 1fr auto 1fr; align-items: center; }
  .merek { display: flex; align-items: center; gap: 16px; }
  .logo {
    width: 54px; height: 54px; border-radius: 15px;
    background: conic-gradient(from 200deg, var(--oranye), #ffb35c, var(--oranye));
    display: grid; place-items: center; font-weight: 900; font-size: 20px; color: #1a0d00;
    box-shadow: 0 0 30px rgba(255, 122, 26, .45);
  }
  .merek h1 { font-size: 26px; font-weight: 800; letter-spacing: .02em; }
  .merek h1 span { color: var(--oranye); }
  .merek p { font-size: 14px; color: var(--redup); margin-top: 2px; letter-spacing: .04em; }
  .status-global {
    display: flex; align-items: center; gap: 14px;
    padding: 12px 26px; border-radius: 999px;
    border: 1px solid currentColor; font-weight: 800; letter-spacing: .16em; font-size: 18px;
    background: color-mix(in srgb, currentColor 12%, transparent);
    transition: color .6s;
  }
  .status-global .titik { width: 14px; height: 14px; border-radius: 50%; background: currentColor; box-shadow: 0 0 18px currentColor; animation: denyut 1.6s infinite; }
  .jam-wrap { justify-self: end; display: flex; align-items: center; gap: 22px; }
  .jam { text-align: right; }
  .jam .waktu { font-size: 40px; font-weight: 800; letter-spacing: .04em; line-height: 1; }
  .jam .tanggal { font-size: 14px; color: var(--redup); margin-top: 4px; }
  .unduh-apk { display: flex; align-items: center; gap: 10px; padding: 5px 14px 5px 5px; border-radius: 14px; text-decoration: none; color: var(--teks);
    border: 1px solid rgba(34,211,138,.35); background: rgba(34,211,138,.07); transition: border-color .2s, background .2s; }
  .unduh-apk:hover { border-color: var(--hijau); background: rgba(34,211,138,.14); }
  .unduh-apk img { width: 58px; height: 58px; border-radius: 9px; background: #fff; padding: 3px; display: block; }
  .unduh-apk .ikon-apk { width: 58px; height: 58px; border-radius: 9px; display: grid; place-items: center; font-style: normal; font-size: 28px; font-weight: 900; color: #07101f; background: var(--hijau); }
  .unduh-apk span { display: flex; flex-direction: column; font-size: 11.5px; color: var(--redup); line-height: 1.35; letter-spacing: .02em; }
  .unduh-apk b { font-size: 14px; color: var(--hijau); letter-spacing: .03em; }
  .unduh-apk small { font-size: 11px; color: var(--samar); }
  .tombol-kelola { display: flex; align-items: center; gap: 8px; padding: 9px 14px; border-radius: 12px; font-size: 13px; font-weight: 700; letter-spacing: .04em;
    color: var(--redup); text-decoration: none; border: 1px solid var(--garis); background: rgba(255,255,255,.03); opacity: .55; transition: opacity .2s, color .2s, border-color .2s; }
  .tombol-kelola:hover { opacity: 1; color: var(--teks); border-color: var(--oranye); }
  .tombol-kelola svg { width: 16px; height: 16px; }
  body.tanpa-kursor .tombol-kelola { opacity: .25; }
  .live { display: flex; flex-direction: column; align-items: center; gap: 4px; font-size: 11px; color: var(--redup); letter-spacing: .1em; }
  .live svg { width: 46px; height: 46px; }
  .live .lbl { display: flex; align-items: center; gap: 6px; font-weight: 700; }
  .live .lbl i { width: 8px; height: 8px; border-radius: 50%; background: var(--hijau); box-shadow: 0 0 10px var(--hijau); animation: denyut 1.2s infinite; }
  .live.offline .lbl i { background: var(--merah); box-shadow: 0 0 10px var(--merah); }
  @keyframes denyut { 0%, 100% { opacity: 1; transform: scale(1); } 50% { opacity: .35; transform: scale(.75); } }

  /* ===== KPI ===== */
  .kpi-baris { display: grid; grid-template-columns: repeat(6, 1fr); gap: 16px; }
  .kpi { position: relative; padding: 16px 20px; display: flex; flex-direction: column; justify-content: space-between; }
  .kpi::after { content: ""; position: absolute; left: 0; top: 16px; bottom: 16px; width: 4px; border-radius: 0 4px 4px 0; background: var(--aksen, var(--biru)); box-shadow: 0 0 14px var(--aksen, var(--biru)); }
  .kpi .lbl { font-size: 13px; color: var(--redup); letter-spacing: .12em; text-transform: uppercase; font-weight: 700; }
  .kpi .nilai { font-size: 40px; font-weight: 800; line-height: 1; letter-spacing: -.01em; }
  .kpi .nilai small { font-size: 18px; font-weight: 700; color: var(--redup); margin-left: 4px; }
  .kpi .sub { font-size: 13.5px; color: var(--redup); display: flex; align-items: center; gap: 8px; }
  .chip { padding: 2px 9px; border-radius: 999px; font-size: 12px; font-weight: 800; letter-spacing: .04em; background: color-mix(in srgb, currentColor 16%, transparent); }
  .bar-mini { height: 6px; border-radius: 6px; background: rgba(255,255,255,.07); overflow: hidden; flex: 1; }
  .bar-mini > i { display: block; height: 100%; border-radius: 6px; background: var(--aksen, var(--biru)); transition: width 1.2s cubic-bezier(.2,.8,.2,1); }

  /* ===== Area utama ===== */
  .utama { display: grid; grid-template-columns: 440px 1fr 520px; gap: 16px; min-height: 0; }
  .tengah { display: grid; grid-template-rows: 1fr 1fr; gap: 16px; min-height: 0; }
  .tengah-atas { display: grid; grid-template-columns: 400px 1fr; gap: 16px; min-height: 0; }
  .kanan { display: grid; grid-template-rows: 200px 1fr; gap: 16px; min-height: 0; }

  .skor { display: flex; flex-direction: column; }
  .gauge-wrap { position: relative; height: 236px; display: grid; place-items: center; }
  .gauge-wrap svg { width: 300px; height: 236px; overflow: visible; }
  .gauge-teks { position: absolute; top: 74px; left: 0; right: 0; text-align: center; }
  .gauge-teks .n { font-size: 78px; font-weight: 900; line-height: 1; }
  .gauge-teks .k { font-size: 14px; letter-spacing: .18em; color: var(--redup); font-weight: 700; margin-top: 6px; }
  .komponen { display: grid; gap: 13px; margin-top: 4px; }
  .komponen .baris { display: grid; grid-template-columns: 150px 1fr 52px; align-items: center; gap: 12px; font-size: 14px; color: var(--redup); }
  .komponen .baris b { text-align: right; color: var(--teks); font-size: 16px; }
  .bar { height: 10px; border-radius: 10px; background: rgba(255,255,255,.07); overflow: hidden; }
  .bar > i { display: block; height: 100%; border-radius: 10px; transition: width 1.2s cubic-bezier(.2,.8,.2,1); }

  .donut-wrap { display: grid; grid-template-columns: 170px 1fr; align-items: center; gap: 14px; height: calc(100% - 30px); }
  .donut-wrap svg { width: 170px; height: 170px; }
  .legenda { display: grid; gap: 9px; font-size: 13.5px; }
  .legenda div { display: grid; grid-template-columns: 12px 1fr auto; align-items: center; gap: 9px; color: var(--redup); }
  .legenda i { width: 12px; height: 12px; border-radius: 4px; }
  .legenda b { color: var(--teks); font-size: 15px; }

  .kantor-list { display: grid; gap: 10px; }
  .kantor-list .baris { display: grid; grid-template-columns: 170px 1fr 120px; gap: 12px; align-items: center; font-size: 14px; }
  .kantor-list .nama { white-space: nowrap; overflow: hidden; text-overflow: ellipsis; color: var(--teks); font-weight: 600; }
  .kantor-list .nama small { display: block; color: var(--samar); font-weight: 600; font-size: 12px; }
  .kantor-list .nilai { text-align: right; font-weight: 800; }
  .kantor-list .nilai small { display: block; font-size: 11.5px; font-weight: 700; }
  .bar-kantor { height: 16px; border-radius: 6px; background: rgba(255,255,255,.05); overflow: hidden; }
  .bar-kantor > i { display: block; height: 100%; border-radius: 6px; background: linear-gradient(90deg, #2563eb, var(--biru)); box-shadow: 0 0 16px rgba(63,181,255,.4); transition: width 1.2s cubic-bezier(.2,.8,.2,1); }

  .tren svg { width: 100%; height: calc(100% - 36px); overflow: visible; }

  .pipa { display: grid; grid-template-columns: repeat(5, 1fr); gap: 8px; margin-top: 6px; }
  .tahap { text-align: center; padding: 8px 4px 7px; border-radius: 12px; background: rgba(255,255,255,.035); border: 1px solid var(--garis); position: relative; }
  .tahap .n { font-size: 30px; font-weight: 900; line-height: 1; color: var(--warna); }
  .tahap .l { font-size: 11.5px; color: var(--redup); margin-top: 4px; font-weight: 700; letter-spacing: .03em; }
  .tahap::after { content: "›"; position: absolute; right: -9px; top: 50%; transform: translateY(-55%); color: var(--samar); font-size: 20px; }
  .tahap:last-child::after { display: none; }
  .pipa-info { display: grid; grid-template-columns: repeat(3, 1fr); gap: 10px; margin-top: 10px; }
  .pipa-info div { padding: 7px 12px; border-radius: 12px; background: rgba(255,255,255,.035); font-size: 12px; color: var(--redup); font-weight: 700; letter-spacing: .04em; }
  .pipa-info b { display: block; font-size: 21px; color: var(--teks); margin-top: 2px; }

  table.staf { width: 100%; border-collapse: collapse; font-size: 14.5px; }
  table.staf th { text-align: left; font-size: 11.5px; color: var(--samar); letter-spacing: .1em; text-transform: uppercase; font-weight: 700; padding: 0 6px 8px; }
  table.staf th:not(:first-child), table.staf td:not(:first-child) { text-align: center; }
  table.staf td { padding: 5px 6px; border-top: 1px solid var(--garis); }
  .peringkat { display: inline-grid; place-items: center; width: 26px; height: 26px; border-radius: 8px; font-weight: 900; font-size: 13px; margin-right: 10px; background: rgba(255,255,255,.06); color: var(--redup); }
  tr:nth-child(1) .peringkat { background: linear-gradient(135deg, #ffd34d, #ff9d00); color: #2b1a00; }
  tr:nth-child(2) .peringkat { background: linear-gradient(135deg, #e6edf7, #9fb2cc); color: #1a2433; }
  tr:nth-child(3) .peringkat { background: linear-gradient(135deg, #ffb07a, #c8662b); color: #2b1300; }
  .nama-staf { font-weight: 700; }

  /* ===== Baris bawah ===== */
  .bawah { display: grid; grid-template-columns: 1fr 1fr 1fr 1.15fr; gap: 16px; min-height: 0; }
  .antrean { display: grid; grid-template-columns: 1fr 1fr; gap: 8px; }
  .antrean div { padding: 9px 14px; border-radius: 14px; background: rgba(255,255,255,.035); border: 1px solid var(--garis); }
  .antrean span { font-size: 12px; color: var(--redup); font-weight: 700; letter-spacing: .03em; display: block; }
  .antrean b { font-size: 32px; font-weight: 900; line-height: 1.1; }
  .antrean small { font-size: 12px; color: var(--samar); font-weight: 700; }

  .tiga { display: grid; grid-template-columns: repeat(3, 1fr); gap: 10px; }
  .tiga div { padding: 12px 10px; border-radius: 14px; text-align: center; background: color-mix(in srgb, var(--warna) 10%, transparent); border: 1px solid color-mix(in srgb, var(--warna) 35%, transparent); }
  .tiga b { display: block; font-size: 38px; font-weight: 900; color: var(--warna); line-height: 1.05; }
  .tiga span { font-size: 12px; color: var(--redup); font-weight: 700; }
  .baris-kecil { display: flex; justify-content: space-between; margin-top: 12px; font-size: 14px; color: var(--redup); }
  .baris-kecil b { color: var(--teks); }

  .kontrak-list { display: grid; gap: 7px; margin-top: 10px; }
  .kontrak-list div { display: flex; justify-content: space-between; align-items: center; font-size: 13px; gap: 10px; }
  .kontrak-list span { white-space: nowrap; overflow: hidden; text-overflow: ellipsis; color: var(--redup); }
  .peremajaan { display: flex; gap: 6px; margin-top: 10px; }
  .peremajaan div { flex: 1; text-align: center; padding: 7px 4px; border-radius: 10px; background: color-mix(in srgb, var(--warna) 12%, transparent); }
  .peremajaan b { display: block; font-size: 22px; color: var(--warna); }
  .peremajaan span { font-size: 11px; color: var(--redup); font-weight: 700; text-transform: uppercase; letter-spacing: .06em; }

  .alert span:last-child { overflow: hidden; text-overflow: ellipsis; }
  .alert-list { display: grid; gap: 6px; }
  .alert { display: grid; grid-template-columns: 26px 1fr; align-items: center; gap: 10px; padding: 6px 12px; border-radius: 10px; font-size: 14px; white-space: nowrap; font-weight: 600;
    background: color-mix(in srgb, var(--warna) 11%, transparent); border-left: 4px solid var(--warna); }
  .alert .ik { width: 24px; height: 24px; border-radius: 7px; font-size: 13px; display: grid; place-items: center; font-weight: 900; color: #07101f; background: var(--warna); }
  .alert.kritis .ik { animation: denyut 1.4s infinite; }
  .kosong { color: var(--samar); font-size: 14px; font-style: italic; padding: 8px 0; }

  /* ===== Ticker ===== */
  .ticker { display: grid; grid-template-columns: auto 1fr; align-items: center; border-top: 1px solid var(--garis); margin: 0 -24px; padding: 0 24px; background: rgba(5, 11, 24, .85); }
  .ticker .lbl { font-size: 13px; font-weight: 900; letter-spacing: .16em; color: #07101f; background: var(--oranye); padding: 6px 14px; border-radius: 8px; margin-right: 18px; }
  .ticker .jalur { overflow: hidden; white-space: nowrap; mask-image: linear-gradient(90deg, transparent, #000 4%, #000 96%, transparent); }
  .ticker .isi { display: inline-block; animation: jalan var(--durasi, 80s) linear infinite; font-size: 15px; color: var(--redup); }
  .ticker .isi span { margin-right: 46px; }
  .ticker .isi b { color: var(--biru); margin-right: 8px; font-weight: 800; }
  .ticker .isi em { font-style: normal; color: var(--samar); margin-right: 8px; }
  @keyframes jalan { from { transform: translateX(0); } to { transform: translateX(-50%); } }

  .hijau { color: var(--hijau); } .kuning { color: var(--kuning); } .merah { color: var(--merah); } .biru { color: var(--biru); }

  #layar-error { position: absolute; inset: 0; display: none; place-items: center; background: rgba(5,11,24,.92); z-index: 10; text-align: center; font-size: 22px; color: var(--redup); }
  #layar-error b { display: block; font-size: 34px; color: var(--merah); margin-bottom: 10px; }

  /* ===== Tampilan HP / tablet tegak ===== */
  @media (max-width: 900px) {
    html, body { height: auto; overflow-x: hidden; overflow-y: auto; }
    body.tanpa-kursor { cursor: auto; }
    #kanvas { position: relative; left: auto; top: auto; width: 100%; height: auto; transform: none !important;
      display: flex; flex-direction: column; gap: 12px; padding: 14px 12px 0; }
    #kanvas::before { position: fixed; }
    .panel { overflow: visible; padding: 14px; border-radius: 16px; }
    .judul-panel { font-size: 11.5px; letter-spacing: .1em; flex-wrap: wrap; gap: 4px; }
    .judul-panel small { font-size: 11px; }

    header { grid-template-columns: 1fr; gap: 12px; }
    .merek h1 { font-size: 20px; } .merek p { font-size: 12px; }
    .logo { width: 44px; height: 44px; font-size: 16px; border-radius: 12px; }
    .status-global { justify-self: start; font-size: 13px; padding: 8px 16px; gap: 10px; }
    .status-global .titik { width: 10px; height: 10px; }
    .jam-wrap { justify-self: stretch; display: grid; grid-template-columns: 1fr 1fr auto auto; align-items: center; gap: 10px; }
    .unduh-apk { grid-column: 1 / -1; }
    .tombol-kelola { opacity: 1; justify-content: center; }
    .jam { text-align: right; } .jam .waktu { font-size: 26px; } .jam .tanggal { font-size: 12px; }
    .live svg { width: 34px; height: 34px; }

    .kpi-baris { grid-template-columns: 1fr 1fr; gap: 10px; }
    .kpi { min-height: 120px; gap: 8px; padding: 14px 14px 14px 18px; }
    .kpi .lbl { font-size: 11px; } .kpi .nilai { font-size: 27px; } .kpi .nilai small { font-size: 13px; }
    .kpi .sub { font-size: 12px; flex-wrap: wrap; gap: 6px; }

    .utama, .tengah, .tengah-atas, .kanan, .bawah { display: flex; flex-direction: column; gap: 12px; }
    .gauge-wrap { height: 210px; } .gauge-wrap svg { width: 270px; height: 212px; }
    .gauge-teks { top: 62px; } .gauge-teks .n { font-size: 64px; }
    .komponen { gap: 10px; } .komponen .baris { grid-template-columns: 120px 1fr 46px; font-size: 13px; }

    .donut-wrap { grid-template-columns: 136px 1fr; height: auto; }
    .donut-wrap svg { width: 136px; height: 136px; }
    .kantor-list .baris { grid-template-columns: 1fr 90px; grid-template-areas: "nama nilai" "bar bar"; gap: 6px 10px; }
    .kantor-list .nama { grid-area: nama; } .kantor-list .nilai { grid-area: nilai; } .bar-kantor { grid-area: bar; height: 12px; }
    .tren svg { height: 190px; }

    .pipa { gap: 6px; } .tahap { padding: 8px 2px; } .tahap .n { font-size: 24px; } .tahap .l { font-size: 10.5px; }
    .tahap::after { display: none; }
    .pipa-info b { font-size: 18px; } .pipa-info div { font-size: 10.5px; padding: 7px 9px; }
    table.staf { font-size: 13px; } table.staf th { font-size: 10px; padding: 0 3px 6px; } table.staf td { padding: 7px 3px; }
    .peringkat { width: 22px; height: 22px; margin-right: 6px; font-size: 12px; }

    .antrean b { font-size: 28px; } .tiga b { font-size: 32px; }
    .alert { white-space: normal; font-size: 13.5px; }
    .alert span:last-child { overflow: visible; }

    .ticker { position: sticky; bottom: 0; z-index: 5; margin: 4px -12px 0; padding: 10px 12px; }
    .ticker .lbl { font-size: 11px; padding: 5px 10px; margin-right: 10px; }
    .ticker .isi { font-size: 13px; }
    #layar-error { position: fixed; padding: 20px; font-size: 16px; }
    #layar-error b { font-size: 22px; }
  }
</style>
</head>
<body>
<div id="kanvas">
  <header>
    <div class="merek">
      <div class="logo">SA</div>
      <div>
        <h1>{{ $namaAplikasi }} <span>WAR ROOM</span></h1>
        <p>Pusat Komando Monitoring Manajemen Aset Perusahaan</p>
      </div>
    </div>
    <div class="status-global hijau" id="status-global"><span class="titik"></span><span id="status-teks">MEMUAT DATA…</span></div>
    <div class="jam-wrap">
      @if ($apk)
      <a class="unduh-apk" href="{{ route('unduh-apk') }}" title="Unduh aplikasi Android SI-ASET{{ $apk['versi'] ? ' v'.$apk['versi'] : '' }} ({{ $apk['ukuran_mb'] }} MB)">
        @if (\App\Http\Controllers\Web\UnduhApkController::qrTersedia())
          <img src="{{ route('unduh-apk.qr') }}" alt="" width="58" height="58" onerror="this.replaceWith(Object.assign(document.createElement('i'), { className: 'ikon-apk', textContent: '⬇' }))">
        @else
          <i class="ikon-apk">⬇</i>
        @endif
        <span><b>Unduh Aplikasi</b>Scan / klik · Android{{ $apk['versi'] ? ' v'.$apk['versi'] : '' }}<small>{{ $apk['ukuran_mb'] }} MB</small></span>
      </a>
      @endif
      <a class="tombol-kelola" href="{{ route('kelola-aset.index') }}" title="Kelola data aset (Admin/Manajer)">
        <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 20h9"/><path d="M16.5 3.5a2.1 2.1 0 0 1 3 3L7 19l-4 1 1-4z"/></svg>
        <span>Kelola Aset</span>
      </a>
      <a class="tombol-kelola" href="{{ route('mirror', request()->filled('kunci') ? ['kunci' => request('kunci')] : []) }}" title="Tampilkan layar HP setiap peran di layar ini (Mirror ke TV)">
        <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="2" y="3" width="20" height="14" rx="2"/><path d="M8 21h8"/><path d="M12 17v4"/></svg>
        <span>Mirror ke TV</span>
      </a>
      <div class="live" id="live">
        <svg viewBox="0 0 46 46"><circle cx="23" cy="23" r="19" fill="none" stroke="rgba(255,255,255,.08)" stroke-width="4"/><circle id="hitung" cx="23" cy="23" r="19" fill="none" stroke="#3fb5ff" stroke-width="4" stroke-linecap="round" transform="rotate(-90 23 23)" stroke-dasharray="119.4" stroke-dashoffset="0"/></svg>
        <div class="lbl"><i></i><span id="live-teks">LIVE</span></div>
      </div>
      <div class="jam"><div class="waktu angka" id="jam">--:--:--</div><div class="tanggal" id="tanggal">&nbsp;</div></div>
    </div>
  </header>

  <section class="kpi-baris">
    <div class="panel kpi" style="--aksen: var(--biru)"><div class="lbl">Total Aset</div><div class="nilai angka" id="k-total">0</div><div class="sub" id="k-total-sub">&nbsp;</div></div>
    <div class="panel kpi" style="--aksen: var(--ungu)"><div class="lbl">Nilai Perolehan</div><div class="nilai angka" id="k-perolehan">Rp 0</div><div class="sub" id="k-perolehan-sub">&nbsp;</div></div>
    <div class="panel kpi" style="--aksen: var(--oranye)"><div class="lbl">Nilai Buku</div><div class="nilai angka" id="k-buku">Rp 0</div><div class="sub"><span id="k-dep-lbl">Depresiasi 0%</span><div class="bar-mini"><i id="k-dep-bar" style="width:0"></i></div></div></div>
    <div class="panel kpi" id="kpi-util"><div class="lbl">Utilisasi Aset</div><div class="nilai angka" id="k-util">0<small>%</small></div><div class="sub" id="k-util-sub">&nbsp;</div></div>
    <div class="panel kpi" id="kpi-mnt"><div class="lbl">Dalam Pemeliharaan</div><div class="nilai angka" id="k-mnt">0</div><div class="sub" id="k-mnt-sub">&nbsp;</div></div>
    <div class="panel kpi" id="kpi-telat"><div class="lbl">Tugas Terlambat</div><div class="nilai angka" id="k-telat">0</div><div class="sub" id="k-telat-sub">&nbsp;</div></div>
  </section>

  <section class="utama">
    <div class="panel skor">
      <div class="judul-panel"><span><i class="ikon"></i>Skor Kesehatan Operasional</span><small>0 – 100</small></div>
      <div class="gauge-wrap">
        <svg viewBox="0 0 300 236">
          <defs>
            <linearGradient id="g-gauge" x1="0" x2="1"><stop offset="0" stop-color="#ff4d5e"/><stop offset=".5" stop-color="#ffb020"/><stop offset="1" stop-color="#22d38a"/></linearGradient>
            <filter id="glow"><feGaussianBlur stdDeviation="4" result="b"/><feMerge><feMergeNode in="b"/><feMergeNode in="SourceGraphic"/></feMerge></filter>
          </defs>
          <path d="M 40 196 A 120 120 0 1 1 260 196" fill="none" stroke="rgba(255,255,255,.07)" stroke-width="22" stroke-linecap="round"/>
          <path id="gauge-arc" d="M 40 196 A 120 120 0 1 1 260 196" fill="none" stroke="url(#g-gauge)" stroke-width="22" stroke-linecap="round" filter="url(#glow)" style="transition: stroke-dashoffset 1.6s cubic-bezier(.2,.8,.2,1)"/>
          <g id="gauge-ticks"></g>
        </svg>
        <div class="gauge-teks"><div class="n angka" id="skor">0</div><div class="k" id="skor-label">—</div></div>
      </div>
      <div class="komponen" id="komponen"></div>
    </div>

    <div class="tengah">
      <div class="tengah-atas">
        <div class="panel">
          <div class="judul-panel"><span><i class="ikon" style="background:var(--hijau);box-shadow:0 0 12px var(--hijau)"></i>Kondisi Fisik Aset</span><small id="kepemilikan">&nbsp;</small></div>
          <div class="donut-wrap"><svg viewBox="0 0 170 170" id="donut"></svg><div class="legenda" id="legenda"></div></div>
        </div>
        <div class="panel">
          <div class="judul-panel"><span><i class="ikon" style="background:var(--ungu);box-shadow:0 0 12px var(--ungu)"></i>Sebaran Nilai Aset per Kantor</span><small>jumlah unit · indeks kesehatan</small></div>
          <div class="kantor-list" id="kantor"></div>
        </div>
      </div>
      <div class="panel tren">
        <div class="judul-panel"><span><i class="ikon" style="background:var(--oranye);box-shadow:0 0 12px var(--oranye)"></i>Pertumbuhan Portofolio Aset</span><small><span class="biru">■</span> perolehan per tahun &nbsp; <span style="color:var(--oranye)">━</span> nilai kumulatif</small></div>
        <svg id="tren" viewBox="0 0 820 190" preserveAspectRatio="none"></svg>
      </div>
    </div>

    <div class="kanan">
      <div class="panel">
        <div class="judul-panel"><span><i class="ikon" style="background:var(--kuning);box-shadow:0 0 12px var(--kuning)"></i>Pipeline Penugasan Staf</span><small id="pipa-total">&nbsp;</small></div>
        <div class="pipa" id="pipa"></div>
        <div class="pipa-info">
          <div>TEPAT WAKTU<b class="angka" id="p-tepat">0%</b></div>
          <div>PENYELESAIAN<b class="angka" id="p-selesai">0%</b></div>
          <div>PRIORITAS TINGGI<b class="angka" id="p-darurat">0</b></div>
        </div>
      </div>
      <div class="panel">
        <div class="judul-panel"><span><i class="ikon" style="background:var(--hijau);box-shadow:0 0 12px var(--hijau)"></i>Kinerja Staf Pelaksana</span><small>peringkat tugas selesai</small></div>
        <table class="staf"><thead><tr><th>Staf</th><th>Selesai</th><th>Aktif</th><th>Terlambat</th><th>Tepat Waktu</th></tr></thead><tbody id="staf"></tbody></table>
      </div>
    </div>
  </section>

  <section class="bawah">
    <div class="panel">
      <div class="judul-panel"><span><i class="ikon"></i>Antrean Persetujuan</span><small id="antrean-total">&nbsp;</small></div>
      <div class="antrean">
        <div><span>Pengadaan → Kepala Kantor</span><b class="angka" id="a-pengadaan">0</b><small id="a-pengadaan-nilai">&nbsp;</small></div>
        <div><span>Validasi Laporan Tugas</span><b class="angka" id="a-tugas">0</b><small>menunggu Manajer</small></div>
        <div><span>BAST Menunggu TTD</span><b class="angka" id="a-bast-ttd">0</b><small>penyerah / penerima</small></div>
        <div><span>BAST → Pengesahan</span><b class="angka" id="a-bast-mgr">0</b><small>menunggu Manajer</small></div>
      </div>
    </div>
    <div class="panel">
      <div class="judul-panel"><span><i class="ikon" style="background:var(--kuning);box-shadow:0 0 12px var(--kuning)"></i>Jadwal Pemeliharaan</span><small id="m-kepatuhan">&nbsp;</small></div>
      <div class="tiga">
        <div style="--warna: var(--merah)"><b class="angka" id="m-telat">0</b><span>Terlambat</span></div>
        <div style="--warna: var(--kuning)"><b class="angka" id="m-7">0</b><span>≤ 7 hari</span></div>
        <div style="--warna: var(--biru)"><b class="angka" id="m-30">0</b><span>8 – 30 hari</span></div>
      </div>
      <div class="baris-kecil"><span>Pemeliharaan berjalan / menunggu validasi</span><b class="angka" id="m-berjalan">0</b></div>
      <div class="baris-kecil"><span>Biaya pemeliharaan tahun ini</span><b class="angka" id="m-biaya">Rp 0</b></div>
    </div>
    <div class="panel">
      <div class="judul-panel"><span><i class="ikon" style="background:var(--ungu);box-shadow:0 0 12px var(--ungu)"></i>Kontrak Sewa &amp; Peremajaan</span><small id="kt-aktif">&nbsp;</small></div>
      <div class="kontrak-list" id="kontrak"></div>
      <div class="peremajaan" id="peremajaan"></div>
    </div>
    <div class="panel">
      <div class="judul-panel"><span><i class="ikon" style="background:var(--merah);box-shadow:0 0 12px var(--merah)"></i>Peringatan Prioritas</span><small id="alert-total">&nbsp;</small></div>
      <div class="alert-list" id="alerts"></div>
    </div>
  </section>

  <footer class="ticker">
    <div class="lbl">AKTIVITAS</div>
    <div class="jalur"><div class="isi" id="ticker"><span>Menunggu data aktivitas…</span></div></div>
  </footer>

  <div id="layar-error"><div><b>Layar monitoring tidak dapat memuat data</b><span id="layar-error-teks"></span></div></div>
</div>

<script>
(() => {
  // Selalu ambil data dari origin (skema + domain) yang sama dengan halaman ini,
  // supaya tidak terblokir mixed content di balik Cloudflare/proxy.
  const URL_DATA = (() => {
    const u = new URL(@json(route('monitoring.data', array_filter(['kunci' => $kunci]))), location.href);
    u.protocol = location.protocol; u.host = location.host;
    return u.toString();
  })();
  const INTERVAL = Math.max(10, @json($intervalDetik)) * 1000;
  const RELOAD_PENUH = 6 * 60 * 60 * 1000; // muat ulang halaman tiap 6 jam agar TV tetap stabil
  const HARI = ['Minggu', 'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu'];
  const BULAN = ['Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', 'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'];
  const WARNA = { hijau: '#22d38a', kuning: '#ffb020', merah: '#ff4d5e', biru: '#3fb5ff', ungu: '#8b7bff', oranye: '#ff7a1a' };
  const KONDISI = {
    sangat_baik: ['Sangat Baik', '#22d38a'], baik: ['Baik', '#3fb5ff'], rusak_ringan: ['Rusak Ringan', '#ffb020'],
    rusak_berat: ['Rusak Berat', '#ff7a1a'], tidak_ekonomis: ['Tidak Ekonomis', '#ff4d5e'],
  };
  const TAHAP = {
    diberikan: ['Diberikan', WARNA.biru], sedang_dikerjakan: ['Dikerjakan', WARNA.ungu], menunggu_validasi: ['Validasi', WARNA.kuning],
    revisi: ['Revisi', WARNA.oranye], selesai: ['Selesai', WARNA.hijau],
  };
  const $ = (id) => document.getElementById(id);
  const esc = (s) => String(s ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
  const nada = (v, baik = 85, waspada = 70) => (v >= baik ? 'hijau' : v >= waspada ? 'kuning' : 'merah');

  function rupiah(n, ringkas = true) {
    n = Number(n) || 0;
    if (!ringkas) return 'Rp ' + n.toLocaleString('id-ID', { maximumFractionDigits: 0 });
    const satuan = [[1e12, 'T'], [1e9, 'M'], [1e6, 'Jt'], [1e3, 'Rb']];
    for (const [b, s] of satuan) if (Math.abs(n) >= b) { const v = n / b, d = v >= 100 ? 0 : v >= 10 ? 1 : 2; return 'Rp ' + v.toLocaleString('id-ID', { minimumFractionDigits: d, maximumFractionDigits: d }) + ' ' + s; }
    return 'Rp ' + n.toLocaleString('id-ID');
  }

  // Animasi hitung naik untuk angka
  const nilaiLama = new Map();
  function hitung(el, target, format = (v) => Math.round(v).toLocaleString('id-ID')) {
    const awal = nilaiLama.get(el) ?? 0;
    nilaiLama.set(el, target);
    // Hormati pengaturan "kurangi animasi" di perangkat: angka langsung tampil final.
    if (matchMedia('(prefers-reduced-motion: reduce)').matches) { el.innerHTML = format(target); return; }
    const mulai = performance.now(), durasi = 1100;
    const langkah = (t) => {
      const p = Math.min(1, (t - mulai) / durasi), e = 1 - Math.pow(1 - p, 3);
      el.innerHTML = format(awal + (target - awal) * e);
      if (p < 1) requestAnimationFrame(langkah);
    };
    requestAnimationFrame(langkah);
  }

  // ===== Skala kanvas 1920x1080 ke ukuran layar =====
  // Layar lebar (TV/laptop): kanvas 1920x1080 diskalakan tanpa scroll.
  // Layar sempit (HP/tablet tegak): tata letak susun ke bawah dari CSS, tanpa skala.
  const modeHp = matchMedia('(max-width: 900px)');
  function skala() {
    if (modeHp.matches) { $('kanvas').style.transform = ''; return; }
    const s = Math.min(innerWidth / 1920, innerHeight / 1080);
    $('kanvas').style.transform = `translate(-50%, -50%) scale(${s})`;
  }
  modeHp.addEventListener?.('change', skala);
  addEventListener('resize', skala); skala();

  // ===== Jam =====
  function tickJam() {
    const d = new Date(), p = (n) => String(n).padStart(2, '0');
    $('jam').textContent = `${p(d.getHours())}:${p(d.getMinutes())}:${p(d.getSeconds())}`;
    $('tanggal').textContent = `${HARI[d.getDay()]}, ${d.getDate()} ${BULAN[d.getMonth()]} ${d.getFullYear()}`;
  }
  setInterval(tickJam, 1000); tickJam();

  // ===== Gauge =====
  const arc = $('gauge-arc');
  const panjangArc = arc.getTotalLength();
  arc.style.strokeDasharray = panjangArc;
  arc.style.strokeDashoffset = panjangArc;
  (function ticks() {
    let html = '';
    for (let i = 0; i <= 10; i++) {
      const sudut = (135 + i * 27) * Math.PI / 180, r1 = 140, r2 = i % 5 === 0 ? 152 : 147;
      const x1 = 150 + r1 * Math.cos(sudut), y1 = 136 + r1 * Math.sin(sudut), x2 = 150 + r2 * Math.cos(sudut), y2 = 136 + r2 * Math.sin(sudut);
      html += `<line x1="${x1}" y1="${y1}" x2="${x2}" y2="${y2}" stroke="rgba(255,255,255,${i % 5 === 0 ? .35 : .15})" stroke-width="2"/>`;
    }
    $('gauge-ticks').innerHTML = html;
  })();

  function renderSkor(s) {
    arc.style.strokeDashoffset = panjangArc * (1 - s.nilai / 100);
    hitung($('skor'), s.nilai);
    const label = s.nilai >= 85 ? 'OPTIMAL' : s.nilai >= 70 ? 'PERLU PERHATIAN' : 'KRITIS';
    $('skor-label').textContent = label;
    $('skor').className = 'n angka ' + nada(s.nilai);
    const nama = { kondisi_aset: 'Kondisi Aset', cakupan_opname: 'Cakupan Opname', ketepatan_tugas: 'Ketepatan Tugas', kepatuhan_jadwal: 'Kepatuhan Jadwal' };
    $('komponen').innerHTML = Object.entries(s.komponen).map(([k, v]) =>
      `<div class="baris"><span>${nama[k]}</span><div class="bar"><i style="width:${v}%;background:${WARNA[nada(v)]};box-shadow:0 0 12px ${WARNA[nada(v)]}"></i></div><b class="angka ${nada(v)}">${v}%</b></div>`).join('');
  }

  function renderKpi(d) {
    const r = d.ringkasan;
    hitung($('k-total'), r.total_aset);
    $('k-total-sub').innerHTML = `<span class="chip biru">${r.aset_aktif} aktif</span> milik ${d.kepemilikan.milik_sendiri} · sewa ${d.kepemilikan.sewa_vendor}`;
    hitung($('k-perolehan'), r.nilai_perolehan, (v) => rupiah(v));
    $('k-perolehan-sub').textContent = rupiah(r.nilai_perolehan, false);
    hitung($('k-buku'), r.nilai_buku, (v) => rupiah(v));
    $('k-dep-lbl').textContent = `Depresiasi ${r.depresiasi_persen}%`;
    $('k-dep-bar').style.width = Math.min(100, r.depresiasi_persen) + '%';

    const nu = nada(r.utilisasi_persen, 85, 70);
    $('kpi-util').style.setProperty('--aksen', WARNA[nu]);
    hitung($('k-util'), r.utilisasi_persen, (v) => `${Math.round(v)}<small>%</small>`);
    $('k-util').className = 'nilai angka ' + nu;
    $('k-util-sub').innerHTML = `<span class="chip ${nada(r.indeks_kesehatan)}">Kesehatan ${r.indeks_kesehatan}%</span> opname ${r.cakupan_opname}%`;

    const mnt = r.dalam_pemeliharaan, nm = mnt === 0 ? 'hijau' : mnt <= 2 ? 'kuning' : 'merah';
    $('kpi-mnt').style.setProperty('--aksen', WARNA[nm]);
    hitung($('k-mnt'), mnt, (v) => `${Math.round(v)}<small>unit</small>`);
    $('k-mnt-sub').innerHTML = `<span class="chip ${r.aset_rusak_berat ? 'merah' : 'hijau'}">${r.aset_rusak_berat} rusak berat</span> ${r.aset_hilang} hilang`;

    const telat = d.penugasan.terlambat, nt = telat === 0 ? 'hijau' : telat <= 2 ? 'kuning' : 'merah';
    $('kpi-telat').style.setProperty('--aksen', WARNA[nt]);
    hitung($('k-telat'), telat, (v) => `${Math.round(v)}<small>/ ${d.penugasan.aktif} aktif</small>`);
    $('k-telat').className = 'nilai angka ' + nt;
    $('k-telat-sub').innerHTML = `<span class="chip ${nada(d.penugasan.tepat_waktu_persen)}">Tepat waktu ${d.penugasan.tepat_waktu_persen}%</span>`;
  }

  function renderDonut(kondisi, kepemilikan) {
    const total = Object.values(kondisi).reduce((a, b) => a + b, 0);
    const R = 62, K = 2 * Math.PI * R;
    let offset = 0, html = `<circle cx="85" cy="85" r="${R}" fill="none" stroke="rgba(255,255,255,.06)" stroke-width="22"/>`;
    for (const [k, n] of Object.entries(kondisi)) {
      if (!n) continue;
      const panjang = K * n / total;
      html += `<circle cx="85" cy="85" r="${R}" fill="none" stroke="${KONDISI[k][1]}" stroke-width="22" stroke-dasharray="${Math.max(0, panjang - 3)} ${K}" stroke-dashoffset="${-offset}" transform="rotate(-90 85 85)" style="filter:drop-shadow(0 0 6px ${KONDISI[k][1]}66)"/>`;
      offset += panjang;
    }
    const sehat = total ? Math.round((kondisi.sangat_baik + kondisi.baik) / total * 100) : 0;
    html += `<text x="85" y="82" text-anchor="middle" font-size="34" font-weight="900" fill="${WARNA[nada(sehat)]}">${sehat}%</text><text x="85" y="104" text-anchor="middle" font-size="12" fill="#8ea3c7" font-weight="700" letter-spacing="1.5">LAYAK PAKAI</text>`;
    $('donut').innerHTML = html;
    $('legenda').innerHTML = Object.entries(kondisi).map(([k, n]) =>
      `<div><i style="background:${KONDISI[k][1]}"></i><span>${KONDISI[k][0]}</span><b class="angka">${n}</b></div>`).join('');
    $('kepemilikan').textContent = `${total} unit`;
  }

  function renderKantor(list) {
    if (!list.length) { $('kantor').innerHTML = '<div class="kosong">Belum ada aset terdaftar.</div>'; return; }
    const maks = Math.max(...list.map((k) => k.nilai), 1);
    $('kantor').innerHTML = list.map((k) => `
      <div class="baris">
        <div class="nama">${esc(k.nama)}<small>${k.jumlah} unit</small></div>
        <div class="bar-kantor"><i style="width:${Math.max(2, k.nilai / maks * 100)}%"></i></div>
        <div class="nilai angka">${rupiah(k.nilai)}<small class="${nada(k.kesehatan)}">sehat ${k.kesehatan}%</small></div>
      </div>`).join('');
  }

  function renderTren(list) {
    const W = 820, H = 190, kiri = 10, bawah = 26, atas = 18, n = list.length || 1;
    const maksBar = Math.max(...list.map((t) => t.nilai), 1), maksKum = Math.max(...list.map((t) => t.kumulatif), 1);
    const lebar = (W - kiri * 2) / n, bar = Math.min(84, lebar * .46);
    const y = (v, m) => H - bawah - (v / m) * (H - bawah - atas);
    let html = `<defs><linearGradient id="g-bar" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#3fb5ff"/><stop offset="1" stop-color="#2563eb" stop-opacity=".25"/></linearGradient>
      <linearGradient id="g-area" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ff7a1a" stop-opacity=".28"/><stop offset="1" stop-color="#ff7a1a" stop-opacity="0"/></linearGradient></defs>`;
    for (let i = 1; i <= 3; i++) { const gy = atas + (H - bawah - atas) * i / 4; html += `<line x1="0" x2="${W}" y1="${gy}" y2="${gy}" stroke="rgba(255,255,255,.05)"/>`; }
    const titik = list.map((t, i) => [kiri + lebar * i + lebar / 2, y(t.kumulatif, maksKum)]);
    list.forEach((t, i) => {
      const cx = kiri + lebar * i + lebar / 2, by = y(t.nilai, maksBar);
      html += `<rect x="${cx - bar / 2}" y="${by}" width="${bar}" height="${H - bawah - by}" rx="7" fill="url(#g-bar)"/>`;
      html += `<text x="${cx}" y="${H - 6}" text-anchor="middle" font-size="14" font-weight="700" fill="#8ea3c7">${esc(t.label)}</text>`;
      if (t.nilai > 0) html += `<text x="${cx}" y="${by - 7}" text-anchor="middle" font-size="12.5" font-weight="800" fill="#cfe2ff">${rupiah(t.nilai)}</text>`;
    });
    if (titik.length) {
      const garis = titik.map((p, i) => (i ? 'L' : 'M') + p[0] + ' ' + p[1]).join(' ');
      html += `<path d="${garis} L ${titik[titik.length - 1][0]} ${H - bawah} L ${titik[0][0]} ${H - bawah} Z" fill="url(#g-area)"/>`;
      html += `<path d="${garis}" fill="none" stroke="#ff7a1a" stroke-width="3.5" stroke-linejoin="round" style="filter:drop-shadow(0 0 6px #ff7a1a)"/>`;
      titik.forEach((p) => { html += `<circle cx="${p[0]}" cy="${p[1]}" r="5" fill="#050b18" stroke="#ff7a1a" stroke-width="3"/>`; });
      const akhir = titik[titik.length - 1];
      html += `<text x="${akhir[0] - 10}" y="${akhir[1] - 12}" text-anchor="end" font-size="13" font-weight="800" fill="#ffb37a">${rupiah(list[list.length - 1].kumulatif)}</text>`;
    }
    $('tren').innerHTML = html;
  }

  function renderPenugasan(p, staf) {
    $('pipa').innerHTML = Object.entries(TAHAP).map(([k, [l, w]]) =>
      `<div class="tahap" style="--warna:${w}"><div class="n angka">${p.tahap[k] ?? 0}</div><div class="l">${l}</div></div>`).join('');
    $('pipa-total').textContent = `${p.total} tugas · ${p.aktif} aktif`;
    $('p-tepat').textContent = p.tepat_waktu_persen + '%'; $('p-tepat').className = 'angka ' + nada(p.tepat_waktu_persen);
    $('p-selesai').textContent = p.penyelesaian_persen + '%';
    $('p-darurat').textContent = p.darurat_aktif; $('p-darurat').className = 'angka ' + (p.darurat_aktif ? 'kuning' : 'hijau');

    $('staf').innerHTML = staf.length ? staf.map((s, i) => `
      <tr><td><span class="peringkat">${i + 1}</span><span class="nama-staf">${esc(s.nama)}</span></td>
      <td class="angka hijau"><b>${s.selesai}</b></td><td class="angka">${s.aktif}</td>
      <td class="angka ${s.terlambat ? 'merah' : 'hijau'}"><b>${s.terlambat}</b></td>
      <td class="angka ${s.tepat_waktu === null ? '' : nada(s.tepat_waktu)}">${s.tepat_waktu === null ? '—' : s.tepat_waktu + '%'}</td></tr>`).join('')
      : '<tr><td colspan="5" class="kosong">Belum ada penugasan.</td></tr>';
  }

  function renderBawah(d) {
    const a = d.persetujuan;
    const totalAntrean = a.pengadaan + a.validasi_tugas + a.bast_tanda_tangan + a.bast_manajer;
    $('antrean-total').textContent = `${totalAntrean} dokumen`;
    const set = (id, v) => { hitung($(id), v); $(id).className = 'angka ' + (v === 0 ? 'hijau' : v <= 2 ? 'kuning' : 'merah'); };
    set('a-pengadaan', a.pengadaan); set('a-tugas', a.validasi_tugas); set('a-bast-ttd', a.bast_tanda_tangan); set('a-bast-mgr', a.bast_manajer);
    $('a-pengadaan-nilai').textContent = a.pengadaan_nilai ? rupiah(a.pengadaan_nilai) : 'tidak ada antrean';

    const m = d.pemeliharaan;
    hitung($('m-telat'), m.terlambat); hitung($('m-7'), m.tujuh_hari); hitung($('m-30'), m.tiga_puluh_hari);
    $('m-kepatuhan').innerHTML = `kepatuhan <b class="${nada(m.kepatuhan_persen)}">${m.kepatuhan_persen}%</b>`;
    $('m-berjalan').textContent = a.pemeliharaan;
    $('m-biaya').textContent = rupiah(m.biaya_tahun_ini, false);

    const k = d.kontrak;
    $('kt-aktif').textContent = `${k.aktif} kontrak aktif`;
    $('kontrak').innerHTML = k.daftar.length ? k.daftar.map((c) => {
      const w = c.sisa_hari < 0 ? 'merah' : c.sisa_hari <= 30 ? 'kuning' : 'biru';
      const teks = c.sisa_hari < 0 ? `lewat ${Math.abs(c.sisa_hari)} hari` : `${c.sisa_hari} hari lagi`;
      return `<div><span>${esc(c.vendor)}</span><b class="chip ${w}">${teks}</b></div>`;
    }).join('') : '<div class="kosong">Tidak ada kontrak yang segera berakhir.</div>';
    const pr = d.peremajaan.prioritas;
    $('peremajaan').innerHTML = [['segera', WARNA.merah], ['tinggi', WARNA.oranye], ['sedang', WARNA.kuning], ['rendah', WARNA.biru]]
      .map(([p, w]) => `<div style="--warna:${w}"><b class="angka">${pr[p] ?? 0}</b><span>${p}</span></div>`).join('');

    const ikon = { kritis: '!', waspada: '▲', info: 'i' }, warna = { kritis: WARNA.merah, waspada: WARNA.kuning, info: WARNA.biru };
    const kritisN = d.peringatan.filter((x) => x.level === 'kritis').length, lebih = d.peringatan.length - 4;
    $('alert-total').textContent = d.peringatan.length ? `${kritisN} kritis` + (lebih > 0 ? ` · +${lebih} lainnya` : '') : 'semua aman';
    $('alerts').innerHTML = d.peringatan.length ? d.peringatan.slice(0, 4).map((x) =>
      `<div class="alert ${x.level}" style="--warna:${warna[x.level]}"><span class="ik">${ikon[x.level]}</span><span>${esc(x.teks)}</span></div>`).join('')
      : '<div class="alert" style="--warna:var(--hijau)"><span class="ik">✓</span><span>Tidak ada peringatan. Operasional berjalan normal.</span></div>';
  }

  function renderTicker(list) {
    if (!list.length) return;
    const jam = (iso) => { const d = new Date(iso); return isNaN(d) ? '' : d.toLocaleString('id-ID', { day: '2-digit', month: 'short', hour: '2-digit', minute: '2-digit' }); };
    const isi = list.map((a) => `<span><em>${jam(a.waktu)}</em><b>${esc(a.modul)}</b>${esc(a.deskripsi)}</span>`).join('');
    const el = $('ticker');
    if (el.dataset.isi === isi) return;
    el.dataset.isi = isi;
    el.innerHTML = isi + isi; // digandakan agar berjalan mulus tanpa jeda
    el.style.setProperty('--durasi', Math.max(40, list.length * 9) + 's');
  }

  function renderStatus(d) {
    const kritis = d.peringatan.some((x) => x.level === 'kritis'), waspada = d.peringatan.some((x) => x.level === 'waspada');
    const [kelas, teks] = kritis || d.skor.nilai < 70 ? ['merah', 'PERLU TINDAKAN'] : waspada || d.skor.nilai < 85 ? ['kuning', 'WASPADA'] : ['hijau', 'OPERASIONAL NORMAL'];
    $('status-global').className = 'status-global ' + kelas;
    $('status-teks').textContent = teks;
  }

  // ===== Pengambilan data + auto refresh =====
  let terakhirSukses = 0, mulaiSiklus = performance.now();
  async function muat() {
    mulaiSiklus = performance.now();
    try {
      const res = await fetch(URL_DATA, { headers: { Accept: 'application/json' }, cache: 'no-store' });
      if (!res.ok) throw new Error(res.status === 403 ? 'Kunci monitoring tidak valid (403).' : `Server merespons ${res.status}.`);
      const d = await res.json();
      renderStatus(d); renderSkor(d.skor); renderKpi(d); renderDonut(d.kondisi, d.kepemilikan); renderKantor(d.per_kantor);
      renderTren(d.tren_perolehan); renderPenugasan(d.penugasan, d.kinerja_staf); renderBawah(d); renderTicker(d.aktivitas);
      terakhirSukses = Date.now();
      $('live').classList.remove('offline'); $('live-teks').textContent = 'LIVE';
      $('layar-error').style.display = 'none';
    } catch (e) {
      $('live').classList.add('offline'); $('live-teks').textContent = 'OFFLINE';
      if (!terakhirSukses) { $('layar-error').style.display = 'grid'; $('layar-error-teks').textContent = e.message + ' Mencoba lagi otomatis…'; }
    }
  }
  // Cincin hitung mundur menuju pembaruan berikutnya
  (function cincin() {
    const sisa = Math.max(0, 1 - (performance.now() - mulaiSiklus) / INTERVAL);
    $('hitung').setAttribute('stroke-dashoffset', 119.4 * (1 - sisa));
    requestAnimationFrame(cincin);
  })();
  muat();
  setInterval(muat, INTERVAL);
  setTimeout(() => location.reload(), RELOAD_PENUH);

  // Sembunyikan kursor saat diam; klik untuk layar penuh.
  let timerKursor;
  addEventListener('mousemove', () => { document.body.classList.remove('tanpa-kursor'); clearTimeout(timerKursor); timerKursor = setTimeout(() => document.body.classList.add('tanpa-kursor'), 3000); });
  addEventListener('dblclick', () => (document.fullscreenElement ? document.exitFullscreen() : document.documentElement.requestFullscreen?.()));
})();
</script>
</body>
</html>
