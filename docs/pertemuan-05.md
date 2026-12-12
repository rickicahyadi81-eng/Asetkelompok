# Pertemuan 5: Konsep Overview Project, Kebutuhan Sistem, dan Logika Algoritma

**Laporan:** `Kelompok 1 - Laporan Tugas Pertemuan 5` (docx/pdf, di luar repo)
**Kode:** belum ada. Tahap ini masih berupa analisis dan desain.

## Isi
- Gambaran umum aplikasi aset (nama awal: Asetra, kemudian SI-ASET), aktor sistem, dan fitur utama.
- Struktur kode kantor dan divisi, format nomor indeks barang, dan QR Code.
- Alur persetujuan BAST dan pengadaan, metode depresiasi, teknologi yang dipakai, kamus entitas.
- Kebutuhan fungsional dan non-fungsional.
- Logika algoritma:
  - pembuatan nomor indeks + QR
  - pemindaian QR/barcode
  - penugasan dan validasi kegiatan
  - persetujuan BAST/pengadaan
  - perhitungan depresiasi dan peremajaan

## Jejak di kode (pertemuan berikutnya)
- Nomor indeks: `app/Services/NomorIndexService.php` (`AST/{kode_kantor}/{YYYYMM}/{urut}`)
- Depresiasi: `app/Services/DepresiasiService.php`
