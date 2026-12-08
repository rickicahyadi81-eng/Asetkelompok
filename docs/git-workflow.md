# Alur Kerja Git Tim SI-ASET

## 1. Branch
- `main` adalah kode yang stabil dan sudah dikumpulkan. **Jangan commit langsung ke `main`.**
- Pekerjaan baru dilakukan di branch sendiri, dibuat dari `main` terbaru:
  - `feat/<nama-fitur>`: fitur baru, contoh `feat/firebase-backend-100`
  - `fix/<masalah>`: perbaikan bug, contoh `fix/kontrak-api-ttd-penugasan-pengadaan`
  - `docs/<topik>`: dokumentasi atau laporan

```bash
git checkout main
git pull origin main
git checkout -b feat/nama-fitur
```

## 2. Commit kecil dan jelas
- Satu commit untuk satu perubahan yang utuh. Jangan menumpuk ribuan baris dalam satu commit.
- Format pesan: `Jenis: ringkasan singkat`, lalu baris kosong, lalu penjelasan bila perlu.
  - Jenis: `Feat`, `Fix`, `Docs`, `Refactor`, `Test`, `Chore`.
  - Contoh: `Fix: simpan tanda tangan BAST sebagai file PNG`
- Setiap anggota commit dengan akunnya sendiri supaya kontribusinya tercatat:

```bash
git config user.name "Nama Lengkap"
git config user.email "email-github@contoh.com"
```

## 3. Pull Request ke `main`
1. Push branch: `git push -u origin feat/nama-fitur`
2. Buka Pull Request di GitHub ke `main` dan jelaskan apa yang diubah serta cara mengujinya.
3. Minimal satu anggota lain meninjau, lalu merge.

Supaya semua anggota bisa push branch, pemilik repo menambahkan anggota sebagai **Collaborator** (Settings → Collaborators).

## 4. Tag per pertemuan
Saat tugas pertemuan dikumpulkan, beri tag pada commit yang dipakai untuk laporan:

```bash
git tag -a pertemuan-10 -m "Kode Tugas Pertemuan 10: backend 100% + Firebase"
git push origin pertemuan-10
```

Lalu buat **GitHub Release** dari tag itu dan lampirkan PDF laporan final. Kode dan laporan tiap pertemuan bisa dibuka kembali kapan saja:

```bash
git checkout pertemuan-9
```

Daftar tag dan isinya ada di [`docs/README.md`](README.md).

## 5. File yang tidak boleh di-commit
- `.env`, `android/android/app/google-services.json`, service account Firebase (`*.json` kredensial), `vendor/`, `node_modules/`, `android/build/`.
- File laporan `.docx` dan `.pdf` disimpan di GitHub Release, bukan di repo.

## 6. Cadangan saat belum bisa push
Kalau belum punya akses push, bungkus semua branch dalam satu file dan simpan atau kirim ke anggota lain:

```bash
git bundle create asetkelompok-$(date +%F).bundle --all
git bundle verify asetkelompok-$(date +%F).bundle
```

Memulihkan dari bundle:

```bash
git clone asetkelompok-2026-12-08.bundle asetkelompok
# atau ke repo yang sudah ada:
git fetch /path/ke/file.bundle 'refs/heads/*:refs/remotes/bundle/*'
```
