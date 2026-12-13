<#
  Build APK release SI-ASET lalu simpan ke folder apk_release/.
  APK di folder itu otomatis tersedia untuk diunduh dari War Room
  (tombol "Unduh APK" dan QR code) lewat alamat /unduh-apk.

  Cara pakai (dari folder utama proyek):
      powershell -ExecutionPolicy Bypass -File .\build-apk.ps1

  Untuk server lokal (bukan hosting), tambahkan alamat API:
      powershell -ExecutionPolicy Bypass -File .\build-apk.ps1 -ApiUrl http://10.0.2.2:8000/api/v1
#>
param(
    [string]$ApiUrl = '',
    [string]$Flutter = 'flutter'
)

$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$android = Join-Path $root 'android'
$tujuan = Join-Path $root 'apk_release'

# Cari flutter: dari PATH, atau lokasi umum C:\src\flutter
if (-not (Get-Command $Flutter -ErrorAction SilentlyContinue)) {
    $cadangan = 'C:\src\flutter\bin\flutter.bat'
    if (Test-Path $cadangan) { $Flutter = $cadangan } else { throw 'Flutter tidak ditemukan. Tambahkan flutter ke PATH atau isi -Flutter <path>.' }
}

# Versi dari pubspec.yaml, contoh "1.0.0+1" -> versi 1.0.0, build 1
$baris = Select-String -Path (Join-Path $android 'pubspec.yaml') -Pattern '^version:\s*(\S+)' | Select-Object -First 1
if (-not $baris) { throw 'Baris version: tidak ditemukan di android/pubspec.yaml' }
$versiLengkap = $baris.Matches[0].Groups[1].Value
$versi, $build = $versiLengkap -split '\+', 2
if (-not $build) { $build = '1' }

Write-Host "==> Build APK release SI-ASET v$versi (build $build)" -ForegroundColor Cyan
# Hanya prosesor HP sungguhan (arm 32-bit & arm64). x86_64 cuma untuk emulator dan membuat
# APK melewati batas file GitHub 100 MB, padahal hosting mengambil APK lewat git pull.
$argumen = @('build', 'apk', '--release', '--target-platform', 'android-arm,android-arm64')
if ($ApiUrl) {
    $argumen += "--dart-define=API_BASE_URL=$ApiUrl"
    Write-Host "    API: $ApiUrl"
} else {
    Write-Host '    API: server hosting (default aplikasi)'
}

Push-Location $android
try {
    & $Flutter @argumen
    if ($LASTEXITCODE -ne 0) { throw "flutter build gagal (kode $LASTEXITCODE)" }
} finally {
    Pop-Location
}

$sumber = Join-Path $android 'build\app\outputs\flutter-apk\app-release.apk'
if (-not (Test-Path $sumber)) { throw "APK hasil build tidak ditemukan: $sumber" }

# Cek ukuran SEBELUM menimpa APK lama di apk_release/.
$batasGitHub = 100MB
$ukuranBaru = (Get-Item $sumber).Length
if ($ukuranBaru -ge $batasGitHub) {
    throw ("APK {0:N1} MB melebihi batas GitHub 100 MB: push akan ditolak dan hosting tidak mendapat APK baru. APK lama tidak diubah." -f ($ukuranBaru / 1MB))
}

New-Item -ItemType Directory -Force -Path $tujuan | Out-Null
# Simpan satu APK terbaru saja agar repositori tidak membengkak.
Get-ChildItem -Path $tujuan -Filter '*.apk' | Remove-Item -Force

$namaFile = "SI-ASET-v$versi-build$build.apk"
$hasil = Join-Path $tujuan $namaFile
Copy-Item $sumber $hasil -Force

$file = Get-Item $hasil
$info = [ordered]@{
    nama_file = $namaFile
    versi     = $versi
    build     = [int]$build
    ukuran    = $file.Length
    sha256    = (Get-FileHash $hasil -Algorithm SHA256).Hash.ToLower()
    api       = $(if ($ApiUrl) { $ApiUrl } else { 'hosting (default)' })
    dibuat    = (Get-Date).ToString('yyyy-MM-ddTHH:mm:sszzz', [Globalization.CultureInfo]::InvariantCulture)
}
# UTF-8 tanpa BOM agar bisa dibaca PHP (json_decode gagal bila ada BOM)
[IO.File]::WriteAllText((Join-Path $tujuan 'info.json'), ($info | ConvertTo-Json), (New-Object Text.UTF8Encoding $false))

$mb = [math]::Round($file.Length / 1MB, 1)
Write-Host ''
Write-Host "==> Selesai: apk_release\$namaFile ($mb MB)" -ForegroundColor Green
Write-Host '    Unduh dari War Room atau buka /unduh-apk di browser.'
