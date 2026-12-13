# apk_release

Hasil build APK release SI-ASET. Diisi otomatis oleh `build-apk.ps1` di folder utama proyek:

```powershell
powershell -ExecutionPolicy Bypass -File .\build-apk.ps1
```

- Folder ini hanya menyimpan **satu APK terbaru** (`SI-ASET-v<versi>-build<n>.apk`) + `info.json`.
- APK di sini otomatis bisa diunduh dari War Room (tombol **Unduh Aplikasi** + QR code) atau lewat `/unduh-apk`.
- Folder ini tidak bisa dibuka langsung dari browser; file hanya keluar lewat route `/unduh-apk`.
- APK terbaru ikut di-commit ke GitHub. Setelah build ulang: `git add apk_release` lalu commit & push; hosting cukup `git pull` (atau unggah isi folder ini secara manual).
