<!DOCTYPE html>
<html lang="id">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="robots" content="noindex, nofollow">
<title>Mirror ke TV · SI-ASET</title>
<style>
  body { margin: 0; min-height: 100vh; display: grid; place-items: center; background: #050b18; color: #e6eefc;
         font-family: "Segoe UI", system-ui, Roboto, sans-serif; padding: 24px; box-sizing: border-box; }
  .kartu { max-width: 420px; background: rgba(14,27,52,.85); border: 1px solid rgba(120,160,230,.16); border-radius: 20px; padding: 28px; }
  .logo { width: 52px; height: 52px; border-radius: 14px; background: #ff7a1a; display: grid; place-items: center; font-weight: 900; font-size: 22px; }
  h1 { font-size: 22px; margin: 18px 0 8px; }
  p, li { color: #8ea3c7; line-height: 1.6; font-size: 15px; }
  ol { padding-left: 20px; }
  b { color: #e6eefc; }
  a.tombol { display: block; text-align: center; margin-top: 18px; padding: 14px; border-radius: 12px; background: #ff7a1a; color: #fff; font-weight: 800; text-decoration: none; }
</style>
</head>
<body>
  <div class="kartu">
    <div class="logo">SA</div>
    <h1>QR ini untuk aplikasi SI-ASET</h1>
    <p>QR di layar TV dipindai dari dalam aplikasi, bukan dari kamera biasa.</p>
    <ol>
      <li>Buka aplikasi <b>SI-ASET</b> dan login.</li>
      <li>Ketuk ikon <b>📺 Mirror</b> di pojok kanan atas beranda (atau <b>Profil → Mirror ke TV</b>).</li>
      <li>Pindai QR yang tampil di layar TV.</li>
    </ol>
    @if ($apk)
      <a class="tombol" href="{{ route('unduh-apk') }}">Belum punya aplikasinya? Unduh APK</a>
    @endif
  </div>
</body>
</html>
