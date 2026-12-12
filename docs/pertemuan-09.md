# Pertemuan 9: Arsitektur Diagram, Backend Laravel 12 + MySQL, dan Simulasi UI Android

**Laporan:** `Laporan_Tugas_Pertemuan_9_Mobile_Apps_SI-ASET` (di luar repo)
**Kode:** tag `pertemuan-9` → `5d4e293` (4 Des 2026). Ini kode yang dipakai untuk uji emulator dan screenshot laporan.

## Isi
- Diagram arsitektur mobile app.
- Backend RESTful API Laravel 12 + Sanctum, MySQL database `asetkelompok` (35 tabel), 49 endpoint `/api/v1`.
- Simulasi UI di emulator Android (Medium Phone API 37) dengan data MySQL asli. Capaian sistem dilaporkan 70%, lalu 88,75%.

## Perbaikan hasil uji emulator (commit `5d4e293`)
- Tanda tangan BAST disimpan sebagai file PNG di `storage/app/public/tanda_tangan`. Sebelumnya gagal dengan error "Data too long" pada kolom `file_tanda_tangan`. PDF BAST membaca gambar lewat accessor `gambar_data_uri`.
- Endpoint detail baru: `GET /bast/{id}`, `GET /penugasan/{id}`.
- Kontrak status dan field Flutter–Laravel disamakan:
  - penugasan (`sedang_dikerjakan`, `revisi`, validasi `keputusan` + `catatan`)
  - pengadaan (`menunggu_persetujuan_kepala_kantor`, `putusan`)
  - BAST (`menunggu_persetujuan_manajer`, `selesai_disahkan`)
- Pelaksanaan tugas: foto bukti dari kamera/galeri dikirim multipart dengan kondisi per aset.
- Laporan: distribusi kategori, kondisi, dan tabel penyusutan diambil dari MySQL.

## Bukti
- Screenshot UI emulator dan terminal disimpan di luar repo (folder laporan T9 milik anggota).
