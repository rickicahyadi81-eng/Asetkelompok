<!DOCTYPE html>
<html lang="id">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="robots" content="noindex, nofollow">
<title>Mirror ke TV · SI-ASET</title>
<style>
  :root {
    --bg: #050b18; --panel: rgba(14, 27, 52, .78); --garis: rgba(120, 160, 230, .16);
    --teks: #e6eefc; --redup: #8ea3c7; --samar: #5b6f93;
    --hijau: #22d38a; --kuning: #ffb020; --merah: #ff4d5e; --biru: #3fb5ff; --ungu: #8b7bff; --oranye: #ff7a1a;
  }
  * { box-sizing: border-box; margin: 0; padding: 0; }
  html, body { width: 100%; height: 100%; overflow: hidden; background: var(--bg); }
  body { font-family: "Segoe UI", "Inter", system-ui, Roboto, sans-serif; color: var(--teks); -webkit-font-smoothing: antialiased; }
  body.tanpa-kursor { cursor: none; }

  /* Kanvas 1920x1080 diskalakan agar pas di layar TV/laptop mana pun. */
  #kanvas {
    position: absolute; left: 50%; top: 50%; width: 1920px; height: 1080px; transform-origin: center center;
    padding: 24px 28px 18px; display: grid; grid-template-rows: 78px 1fr 40px; gap: 18px;
    background:
      radial-gradient(1200px 600px at 10% -10%, rgba(63,181,255,.13), transparent 60%),
      radial-gradient(1000px 600px at 100% 0%, rgba(139,123,255,.10), transparent 60%),
      radial-gradient(1000px 600px at 50% 120%, rgba(255,122,26,.08), transparent 60%), var(--bg);
  }

  header { display: flex; align-items: center; gap: 18px; }
  .logo { width: 58px; height: 58px; border-radius: 16px; background: var(--oranye); display: grid; place-items: center;
          font-weight: 900; font-size: 24px; color: #fff; box-shadow: 0 8px 24px rgba(255,122,26,.35); }
  .judul h1 { font-size: 30px; font-weight: 800; letter-spacing: .01em; }
  .judul h1 span { color: var(--oranye); }
  .judul p { font-size: 15px; color: var(--redup); margin-top: 2px; }
  .kanan { margin-left: auto; display: flex; align-items: center; gap: 14px; }
  .chip { display: flex; align-items: center; gap: 8px; padding: 9px 16px; border-radius: 999px; font-size: 14px; font-weight: 700;
          border: 1px solid var(--garis); background: var(--panel); color: var(--redup); }
  .chip i { width: 10px; height: 10px; border-radius: 50%; background: var(--samar); display: block; }
  .chip.hijau i { background: var(--hijau); box-shadow: 0 0 10px var(--hijau); } .chip.hijau { color: var(--hijau); }
  .chip.kuning i { background: var(--kuning); } .chip.kuning { color: var(--kuning); }
  button.chip { cursor: pointer; color: var(--teks); font-family: inherit; }
  button.chip:hover { border-color: var(--oranye); }
  .jam { font-size: 34px; font-weight: 800; font-variant-numeric: tabular-nums; min-width: 150px; text-align: right; }

  main { display: grid; grid-template-columns: repeat({{ $jumlahSlot }}, 1fr); gap: 22px; min-height: 0; }
  .slot { display: flex; flex-direction: column; align-items: center; gap: 14px; min-width: 0; }
  .hp {
    position: relative; width: 100%; aspect-ratio: 9 / 19.5; max-height: 790px; border-radius: 34px; overflow: hidden;
    background: #0a1428; border: 7px solid #1c2a44; box-shadow: 0 18px 40px rgba(0,0,0,.45);
    transition: border-color .3s, box-shadow .3s;
  }
  .slot.tersambung .hp { border-color: #26406b; box-shadow: 0 18px 40px rgba(0,0,0,.5), 0 0 0 2px rgba(34,211,138,.35); }
  .hp video { position: absolute; inset: 0; width: 100%; height: 100%; object-fit: contain; background: #000; display: none; }
  .slot.tersambung:not(.mode-gambar) .hp video { display: block; }
  .hp img.layar { position: absolute; inset: 0; width: 100%; height: 100%; object-fit: contain; background: #000; display: none; }
  .slot.tersambung.mode-gambar .hp img.layar { display: block; }
  .terputus { position: absolute; left: 0; right: 0; bottom: 0; padding: 14px 10px; text-align: center; font-size: 15px; font-weight: 800;
              color: #fff; background: linear-gradient(transparent, rgba(220,38,38,.92)); display: none; z-index: 1; }
  .slot.tersambung.lemah .terputus { display: block; }
  .slot.tersambung.lemah img.layar { filter: grayscale(.7) brightness(.7); }
  .label .sinyal { margin-top: 6px; font-size: 13px; font-weight: 700; color: var(--samar); min-height: 18px; }
  .sinyal.t1, .sinyal.t2 { color: var(--hijau); } .sinyal.t3 { color: var(--kuning); } .sinyal.t4 { color: var(--merah); }
  .isi { position: absolute; inset: 0; display: flex; flex-direction: column; align-items: center; justify-content: center;
         gap: 18px; padding: 22px 18px; text-align: center; }
  .slot.tersambung .isi { display: none; }
  .nomor { font-size: 15px; font-weight: 800; letter-spacing: .18em; color: var(--oranye); }
  .qr { width: 100%; max-width: 230px; aspect-ratio: 1; background: #fff; border-radius: 18px; padding: 10px; display: grid; place-items: center; }
  .qr img { width: 100%; height: 100%; display: block; }
  .petunjuk { font-size: 14px; color: var(--redup); line-height: 1.5; }
  .petunjuk b { color: var(--teks); }
  .putar { width: 54px; height: 54px; border-radius: 50%; border: 5px solid rgba(255,255,255,.12); border-top-color: var(--oranye); animation: putar 1s linear infinite; }
  @keyframes putar { to { transform: rotate(360deg); } }
  .tutup { position: absolute; top: 10px; right: 10px; width: 34px; height: 34px; border-radius: 50%; border: none; cursor: pointer;
           background: rgba(0,0,0,.55); color: #fff; font-size: 18px; display: none; z-index: 2; }
  .slot:not(.kosong):hover .tutup { display: block; }

  .label { width: 100%; text-align: center; min-height: 66px; }
  .label .nama { font-size: 20px; font-weight: 800; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
  .label .peran { display: inline-flex; align-items: center; gap: 7px; margin-top: 6px; padding: 5px 14px; border-radius: 999px;
                  font-size: 14px; font-weight: 800; letter-spacing: .03em; background: rgba(255,255,255,.06); color: var(--redup); }
  .label .peran i { width: 9px; height: 9px; border-radius: 50%; background: var(--samar); display: block; }
  .slot.tersambung .label .peran i { background: var(--hijau); box-shadow: 0 0 8px var(--hijau); }
  .slot.menyambung .label .peran i { background: var(--kuning); }
  .peran.admin { color: #b9afff; background: rgba(139,123,255,.16); }
  .peran.kepala_kantor { color: #ffb37a; background: rgba(255,122,26,.16); }
  .peran.manajer { color: #8fd3ff; background: rgba(63,181,255,.16); }
  .peran.staf { color: #7debb9; background: rgba(34,211,138,.16); }

  footer { display: flex; align-items: center; gap: 26px; font-size: 14px; color: var(--samar); }
  footer b { color: var(--redup); }
  footer .galat { color: var(--merah); margin-left: auto; font-weight: 700; }
</style>
</head>
<body>
<div id="kanvas">
  <header>
    <div class="logo">SA</div>
    <div class="judul">
      <h1>SI-ASET <span>Mirror ke TV</span></h1>
      <p>Layar HP setiap peran tampil langsung di sini. Di aplikasi ketuk ikon <b>📺 Mirror</b> di pojok kanan atas, lalu pindai QR slot</p>
    </div>
    <div class="kanan">
      <div class="chip hijau" title="{{ $turnAktif ? 'HP mengirim video langsung lewat TURN Cloudflare' : 'HP mengirim gambar layar tiap 1-3 detik lewat internet biasa: bisa memakai paket data masing-masing' }}">
        <i></i>{{ $turnAktif ? 'Siap paket data · video' : 'Siap paket data · gambar' }}
      </div>
      <div class="chip" id="ringkas"><i></i>0 / {{ $jumlahSlot }} tersambung</div>
      <button class="chip" id="tombolPenuh" type="button">⛶ Layar penuh</button>
      <div class="jam" id="jam">--:--</div>
    </div>
  </header>

  <main id="slots">
    @for ($n = 1; $n <= $jumlahSlot; $n++)
    <div class="slot kosong" data-nomor="{{ $n }}">
      <div class="hp">
        <video autoplay muted playsinline></video>
        <img class="layar" alt="">
        <div class="terputus">Sinyal HP terputus…</div>
        <button class="tutup" type="button" title="Putuskan HP ini">✕</button>
        <div class="isi">
          <div class="nomor">SLOT {{ $n }}</div>
          <div class="qr"><img alt="QR slot {{ $n }}"></div>
          <div class="petunjuk">Buka aplikasi <b>SI-ASET</b><br>lalu pindai QR ini</div>
        </div>
      </div>
      <div class="label">
        <div class="nama">Belum ada HP</div>
        <div class="peran"><i></i><span>Menunggu</span></div>
        <div class="sinyal"></div>
      </div>
    </div>
    @endfor
  </main>

  <footer>
    <span>Sesi <b>{{ substr($sesi, 0, 6) }}</b> · muat ulang halaman untuk membuat QR baru</span>
    <span>Hanya gambar layar terakhir yang disimpan sementara, dihapus saat HP diputus</span>
    @if ($apk)<span>Unduh APK: <b>{{ parse_url(route('unduh-apk'), PHP_URL_HOST) }}/unduh-apk</b></span>@endif
    <span class="galat" id="galat"></span>
  </footer>
</div>

<script>
(() => {
  const SESI = @json($sesi);
  const KUNCI = @json($kunciLayar);
  const API = @json(url('/api/v1/mirror/layar/'.$sesi));
  const QR = (n, v) => @json(url('/mirror/qr/'.$sesi)) + `/${n}.svg?k=${encodeURIComponent(KUNCI)}&v=${v}`;
  const QR_ADA = @json($qrTersedia);
  const NAMA_PERAN = { admin: 'Admin', kepala_kantor: 'Kepala Kantor', manajer: 'Manajer', staf: 'Staf Teknisi' };
  const TINGKAT = { 1: 'Jernih', 2: 'Normal', 3: 'Hemat', 4: 'Darurat' };
  const BATAS_LEMAH = 10;   // detik tanpa kabar dari HP: tampilkan "Sinyal terputus"
  const BATAS_LEPAS = 90;   // detik tanpa kabar: anggap HP sudah pergi, kosongkan slot

  // ---------- skala kanvas & jam ----------
  const kanvas = document.getElementById('kanvas');
  const skala = () => kanvas.style.transform = `translate(-50%, -50%) scale(${Math.min(innerWidth / 1920, innerHeight / 1080)})`;
  addEventListener('resize', skala); skala();
  const jam = () => document.getElementById('jam').textContent = new Date().toLocaleTimeString('id-ID', { hour: '2-digit', minute: '2-digit', second: '2-digit' });
  setInterval(jam, 1000); jam();
  const penuh = () => (document.fullscreenElement ? document.exitFullscreen() : document.documentElement.requestFullscreen()).catch(() => {});
  document.getElementById('tombolPenuh').onclick = penuh;
  document.addEventListener('dblclick', penuh);
  let diam; addEventListener('mousemove', () => { document.body.classList.remove('tanpa-kursor'); clearTimeout(diam); diam = setTimeout(() => document.body.classList.add('tanpa-kursor'), 4000); });

  // ---------- API ----------
  let galatTimer;
  const galat = (t) => {
    if (!t) return;
    console.warn('[mirror]', t);
    document.getElementById('galat').textContent = t;
    clearTimeout(galatTimer);
    galatTimer = setTimeout(() => document.getElementById('galat').textContent = '', 15000);
  };
  async function api(jalur, opsi = {}) {
    const res = await fetch(API + jalur, {
      ...opsi,
      headers: { 'Accept': 'application/json', 'Content-Type': 'application/json', 'X-Kunci-Layar': KUNCI },
      cache: 'no-store',
    });
    const isi = await res.json().catch(() => ({}));
    if (!res.ok) { const e = new Error(isi.pesan || `Server merespons ${res.status}`); e.kode = res.status; throw e; }
    return isi.data;
  }

  let iceServers = [{ urls: ['stun:stun.cloudflare.com:3478'] }];
  async function muatIce() { try { iceServers = (await api('/ice')).ice_servers; } catch (_) {} }

  // ---------- slot ----------
  const slot = {};   // nomor -> { el, versi, pc, statusLokal }
  document.querySelectorAll('.slot').forEach((el) => {
    const n = +el.dataset.nomor;
    slot[n] = { el, versi: -1, pc: null, putusSejak: null, mode: null, urut: 0, ambil: false, url: null };
    el.querySelector('.tutup').onclick = () => kosongkan(n);
  });

  function tampil(n, status, pengguna) {
    const s = slot[n], el = s.el;
    el.classList.remove('kosong', 'menyambung', 'tersambung', 'lemah');
    el.classList.add(status);
    el.classList.toggle('mode-gambar', s.mode === 'gambar');
    if (status === 'kosong') el.querySelector('.sinyal').textContent = '';
    const peran = el.querySelector('.peran');
    peran.className = 'peran' + (pengguna?.peran_kode ? ' ' + pengguna.peran_kode : '');
    el.querySelector('.nama').textContent = pengguna ? pengguna.nama : 'Belum ada HP';
    el.querySelector('.peran span').textContent = pengguna
      ? (NAMA_PERAN[pengguna.peran_kode] || pengguna.peran) + (status === 'menyambung' ? ' · menyambung…' : '')
      : 'Menunggu';
    const isi = el.querySelector('.isi');
    if (status === 'kosong') {
      isi.innerHTML = `<div class="nomor">SLOT ${n}</div>` +
        (QR_ADA ? `<div class="qr"><img alt="QR slot ${n}" src="${QR(n, s.versi)}"></div>` : `<div class="petunjuk">Pustaka QR belum terpasang di server</div>`) +
        `<div class="petunjuk">Buka aplikasi <b>SI-ASET</b><br>lalu pindai QR ini</div>`;
    } else if (status === 'menyambung' || (status === 'tersambung' && !s.terhubung)) {
      const teks = s.mode === 'gambar' ? 'Menunggu gambar layar' : 'Menyambungkan';
      isi.innerHTML = `<div class="putar"></div><div class="petunjuk">${teks}<br><b>${escapeHtml(pengguna?.nama || '')}</b></div>`;
    }
    hitung();
  }

  function hitung() {
    const jml = Object.values(slot).filter((s) => s.terhubung).length;
    const el = document.getElementById('ringkas');
    el.className = 'chip' + (jml ? ' hijau' : '');
    el.innerHTML = `<i></i>${jml} / ${Object.keys(slot).length} tersambung`;
  }

  function tutupPc(n) {
    const s = slot[n];
    if (s.pc) { s.pc.onconnectionstatechange = null; s.pc.ontrack = null; s.pc.close(); }
    s.pc = null; s.terhubung = false; s.putusSejak = null;
    s.el.querySelector('video').srcObject = null;
    // Mode gambar: buang gambar terakhir dari layar dan memori.
    const img = s.el.querySelector('img.layar');
    img.removeAttribute('src');
    if (s.url) URL.revokeObjectURL(s.url);
    s.url = null; s.urut = 0; s.mode = null;
  }

  // ---------- mode gambar ----------
  // Ambil gambar baru hanya bila nomor urutnya berubah, satu permintaan per slot pada satu waktu.
  async function ambilGambar(n, urut) {
    const s = slot[n];
    if (s.ambil) return;
    s.ambil = true;
    try {
      const res = await fetch(`${API}/slot/${n}/gambar?u=${urut}`, { headers: { 'X-Kunci-Layar': KUNCI }, cache: 'no-store' });
      if (!res.ok || s.mode !== 'gambar') return;
      const blob = await res.blob();
      const url = URL.createObjectURL(blob);
      const img = s.el.querySelector('img.layar');
      // Pasang setelah gambar siap agar pergantian tidak berkedip.
      await new Promise((ok) => { const pra = new Image(); pra.onload = pra.onerror = ok; pra.src = url; });
      if (s.mode !== 'gambar') { URL.revokeObjectURL(url); return; }
      img.src = url;
      if (s.url) URL.revokeObjectURL(s.url);
      s.url = url; s.urut = urut;
      if (!s.terhubung) { s.terhubung = true; tampil(n, 'tersambung', s.pengguna); }
    } catch (_) {
      // gangguan jaringan sesaat: dicoba lagi pada putaran berikutnya
    } finally { s.ambil = false; }
  }

  function perbaruiGambar(n, info) {
    const s = slot[n];
    const sinyal = s.el.querySelector('.sinyal');
    if (!info) { sinyal.className = 'sinyal'; sinyal.textContent = 'Menunggu gambar pertama…'; return; }
    if (info.urut > 0 && info.urut !== s.urut) ambilGambar(n, info.urut);

    const t = info.tingkat || 2;
    const respon = info.ms != null ? ` · ${(info.ms / 1000).toLocaleString('id-ID', { maximumFractionDigits: 1 })} dtk` : '';
    sinyal.className = 'sinyal t' + t;
    sinyal.textContent = `● ${TINGKAT[t] || '-'}${respon}`;

    const lemah = info.umur > BATAS_LEMAH;
    s.el.classList.toggle('lemah', lemah);
    if (lemah) { sinyal.className = 'sinyal t4'; sinyal.textContent = `● Terputus ${Math.round(info.umur)} dtk`; }
    if (info.umur > BATAS_LEPAS) kosongkan(n);
  }

  async function kosongkan(n) {
    tutupPc(n);
    try { await api(`/slot/${n}/kosongkan`, { method: 'POST', body: '{}' }); } catch (_) {}
    poll();
  }

  async function terimaOffer(n, data) {
    const s = slot[n];
    tutupPc(n);
    s.versiDijawab = data.versi;
    const pc = new RTCPeerConnection({ iceServers });
    s.pc = pc;
    pc.ontrack = (ev) => {
      const v = s.el.querySelector('video');
      v.srcObject = ev.streams[0] || new MediaStream([ev.track]);
      v.play().catch(() => {});
    };
    pc.onconnectionstatechange = () => {
      const st = pc.connectionState;
      if (st === 'connected') {
        s.terhubung = true; s.putusSejak = null;
        s.el.classList.remove('menyambung'); s.el.classList.add('tersambung');
        tampil(n, 'tersambung', s.pengguna);
      } else if (st === 'failed') {
        galat(`Slot ${n}: koneksi gagal. Periksa jaringan atau pengaturan TURN.`);
        kosongkan(n);
      } else if (st === 'disconnected') {
        s.putusSejak = Date.now();
      }
    };
    try {
      await pc.setRemoteDescription({ type: 'offer', sdp: data.offer });
      const answer = await pc.createAnswer();
      await pc.setLocalDescription(answer);
      await tungguIce(pc);
      await api(`/slot/${n}/jawaban`, { method: 'POST', body: JSON.stringify({ versi: data.versi, answer: pc.localDescription.sdp }) });
    } catch (e) {
      galat(`Slot ${n}: ${e.message}`);
      if (e.kode !== 409) kosongkan(n);
    }
  }

  // Kirim answer sekali jadi (tanpa trickle ICE): tunggu kandidat terkumpul, paling lama 4 detik.
  function tungguIce(pc) {
    if (pc.iceGatheringState === 'complete') return Promise.resolve();
    return new Promise((ok) => {
      const t = setTimeout(ok, 4000);
      pc.addEventListener('icegatheringstatechange', () => { if (pc.iceGatheringState === 'complete') { clearTimeout(t); ok(); } });
    });
  }

  function escapeHtml(t) { return String(t).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c])); }

  // ---------- polling status ----------
  let sibuk = false;
  async function poll() {
    if (sibuk) return; sibuk = true;
    try {
      const data = await api('');
      for (const d of data.slot) {
        const s = slot[d.nomor];
        s.pengguna = d.pengguna;
        if (d.versi !== s.versi) {
          // Slot berubah (HP baru, HP berhenti, atau direset): mulai ulang tampilan slot ini.
          tutupPc(d.nomor);
          s.versi = d.versi;
          s.mode = d.mode;
          // Mode gambar baru dianggap tampil setelah gambar pertama tiba.
          tampil(d.nomor, d.mode === 'gambar' && d.status === 'tersambung' ? 'menyambung' : d.status, d.pengguna);
        }
        if (d.mode === 'gambar' && d.status === 'tersambung') perbaruiGambar(d.nomor, d.gambar);
        if (d.status === 'menyambung' && d.offer && s.versiDijawab !== d.versi) {
          tampil(d.nomor, 'menyambung', d.pengguna);
          terimaOffer(d.nomor, d);
        }
        // Putus lebih dari 10 detik dianggap selesai: kosongkan agar QR muncul lagi.
        if (s.putusSejak && Date.now() - s.putusSejak > 10000) kosongkan(d.nomor);
      }
    } catch (e) {
      galat(e.kode === 410 ? 'Sesi berakhir, memuat ulang…' : `Gagal menghubungi server: ${e.message}`);
      if (e.kode === 410 || e.kode === 403) setTimeout(() => location.reload(), 3000);
    } finally { sibuk = false; }
  }

  muatIce().then(() => { poll(); setInterval(poll, 1000); });
  setInterval(muatIce, 30 * 60 * 1000);
})();
</script>
</body>
</html>
